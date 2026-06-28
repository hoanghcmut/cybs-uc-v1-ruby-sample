# frozen_string_literal: true

require "json"
require "securerandom"

class DemoApiController < ApplicationController
  def config
    render json: {
      ok: true,
      appOrigin: Cybersource::AppOrigin.value,
      demoPath: "/rubydemo",
      expiresInMinutes: Cybersource::CheckoutSessionStore::TTL_SECONDS / 60
    }
  end

  def payload_template
    render json: Cybersource::PayloadTemplate.default(origin: Cybersource::AppOrigin.value)
  end

  def create_capture_context
    body = JSON.parse(request.raw_post)
    request_payload = body.fetch("captureContextRequest")
    request_payload = JSON.parse(request_payload) if request_payload.is_a?(String)
    raise Cybersource::ValidationError, "Capture Context payload must be a JSON object." unless request_payload.is_a?(Hash)

    display_mode = normalized_display_mode(body["displayMode"])
    result = Cybersource::CaptureContextService.new.create(request_payload)
    unless result.success?
      return render json: failure_payload(result), status: result.status_code || :bad_gateway
    end

    key = SecureRandom.urlsafe_base64(32)
    Cybersource::CheckoutSessionStore.write(
      key,
      {
        "capture_context" => result.capture_context,
        "display_mode" => display_mode,
        "order" => order_summary(request_payload)
      }
    )

    render json: {
      ok: true,
      checkoutKey: key,
      displayMode: display_mode,
      effectiveTargetOrigin: Cybersource::AppOrigin.value,
      expiresInMinutes: Cybersource::CheckoutSessionStore::TTL_SECONDS / 60,
      cyberSourceStatusCode: result.status_code,
      cyberSourceResponse: result.parsed_response
    }, status: :created
  rescue JSON::ParserError => e
    render json: { ok: false, message: "Request body must be valid JSON.", error: e.message }, status: :unprocessable_entity
  rescue KeyError => e
    render json: { ok: false, message: "Missing Capture Context request.", error: e.message }, status: :bad_request
  rescue Cybersource::ConfigurationError, Cybersource::ValidationError => e
    render json: { ok: false, message: "Unable to create the Unified Checkout Capture Context.", error: e.message }, status: :unprocessable_entity
  rescue StandardError => e
    Rails.logger.error("Capture Context error: #{e.class}: #{e.message}")
    render json: { ok: false, message: "Unable to create the Unified Checkout Capture Context.", error: e.message }, status: :internal_server_error
  end

  def checkout_session
    record = Cybersource::CheckoutSessionStore.fetch(params[:key])
    return render json: missing_session_payload, status: :not_found unless record

    token = record.fetch("capture_context")
    context = Cybersource::JwtPreview.context_data(Cybersource::JwtPreview.decode(token)[:payload])

    render json: {
      ok: true,
      captureContext: token,
      displayMode: record.fetch("display_mode", "SIDEBAR"),
      order: record.fetch("order", {}),
      clientLibrary: context["clientLibrary"],
      clientLibraryIntegrity: context["clientLibraryIntegrity"]
    }
  end

  def clear_checkout_session
    Cybersource::CheckoutSessionStore.delete(params[:key])
    render json: { ok: true }
  end

  private

  def normalized_display_mode(value)
    value.to_s.upcase == "EMBEDDED" ? "EMBEDDED" : "SIDEBAR"
  end

  def order_summary(payload)
    details = payload.dig("data", "orderInformation", "amountDetails") || {}
    {
      "totalAmount" => details["totalAmount"] || "10.00",
      "currency" => details["currency"] || "USD"
    }
  end

  def missing_session_payload
    {
      ok: false,
      message: "No active Capture Context was found. Return to /rubydemo and create a new one."
    }
  end

  def failure_payload(result)
    {
      ok: false,
      message: "CyberSource did not create a Capture Context.",
      error: result.error_message || "Unknown CyberSource error.",
      cyberSourceStatusCode: result.status_code,
      cyberSourceResponse: result.parsed_response
    }
  end
end
