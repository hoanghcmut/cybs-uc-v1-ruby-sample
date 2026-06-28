# frozen_string_literal: true

require "base64"
require "digest"
require "json"
require "net/http"
require "openssl"
require "time"
require "uri"

module Cybersource
  class CaptureContextService
    Result = Struct.new(
      :success?, :status_code, :capture_context, :parsed_response,
      :raw_response, :error_message, keyword_init: true
    )

    ENDPOINT_PATH = "/uc/v1/sessions"
    SIGNED_HEADERS = %w[host date (request-target) digest v-c-merchant-id].freeze

    def create(payload)
      validate_target_origin!(payload)
      body = JSON.generate(payload)
      response = post(body)
      parsed = parse_response(response)
      token = extract_capture_context(parsed, response.body.to_s)
      success = response.code.to_i.between?(200, 299)

      Result.new(
        success?: success,
        status_code: response.code.to_i,
        capture_context: token,
        parsed_response: parsed,
        raw_response: response.body.to_s,
        error_message: success ? nil : extract_error(parsed, response.body.to_s)
      )
    rescue ConfigurationError, ValidationError => e
      Result.new(success?: false, error_message: e.message)
    rescue Net::OpenTimeout, Net::ReadTimeout, SocketError, OpenSSL::SSL::SSLError => e
      Result.new(success?: false, status_code: 502, error_message: "Network error while calling CyberSource: #{e.message}")
    end

    private

    def post(body)
      host = required_env("CYBS_RUN_ENVIRONMENT")
      unless host.match?(/\A[a-zA-Z0-9.-]+\z/)
        raise ConfigurationError, "CYBS_RUN_ENVIRONMENT must be a hostname, for example apitest.cybersource.com."
      end

      date = Time.now.httpdate
      digest = "SHA-256=#{Base64.strict_encode64(Digest::SHA256.digest(body))}"
      http = Net::HTTP.new(host, 443)
      http.use_ssl = true
      http.verify_mode = OpenSSL::SSL::VERIFY_PEER
      http.open_timeout = 10
      http.read_timeout = 30
      http.write_timeout = 30 if http.respond_to?(:write_timeout=)

      request = Net::HTTP::Post.new(ENDPOINT_PATH)
      request["host"] = host
      request["date"] = date
      request["digest"] = digest
      request["signature"] = signature_header(host: host, date: date, digest: digest)
      request["v-c-merchant-id"] = required_env("CYBS_MERCHANT_ID")
      request["content-type"] = "application/json"
      request["accept"] = "application/jwt, application/json, text/plain"
      request.body = body

      http.start { |client| client.request(request) }
    end

    def signature_header(host:, date:, digest:)
      merchant_id = required_env("CYBS_MERCHANT_ID")
      signing_string = [
        "host: #{host}",
        "date: #{date}",
        "(request-target): post #{ENDPOINT_PATH}",
        "digest: #{digest}",
        "v-c-merchant-id: #{merchant_id}"
      ].join("\n")

      shared_secret = Base64.strict_decode64(required_env("CYBS_SHARED_SECRET"))
      signature = Base64.strict_encode64(OpenSSL::HMAC.digest("sha256", shared_secret, signing_string))
      %(keyid="#{required_env('CYBS_KEY_ID')}", algorithm="HmacSHA256", headers="#{SIGNED_HEADERS.join(' ')}", signature="#{signature}")
    rescue ArgumentError
      raise ConfigurationError, "CYBS_SHARED_SECRET must be a valid Base64-encoded shared secret."
    end

    def required_env(name)
      value = ENV[name].to_s.strip
      if value.empty? || value.start_with?("your_")
        raise ConfigurationError, "Missing required .env value: #{name}"
      end
      value
    end

    def validate_target_origin!(payload)
      origins = payload["targetOrigins"]
      unless origins.is_a?(Array) && !origins.empty?
        raise ValidationError, "Capture Context payload must include targetOrigins."
      end

      expected = AppOrigin.value
      normalized = origins.filter_map do |origin|
        normalize_origin(origin)
      rescue StandardError
        nil
      end
      return if normalized.include?(expected)

      raise ValidationError, "targetOrigins must include #{expected}. Do not include /rubydemo in targetOrigins."
    end

    def normalize_origin(value)
      uri = URI.parse(value.to_s)
      valid_scheme = %w[http https].include?(uri.scheme&.downcase)
      valid_path = uri.path.to_s.empty? || uri.path == "/"
      raise ValidationError, "Invalid target origin." unless valid_scheme && uri.host && valid_path

      scheme = uri.scheme.downcase
      host = uri.host.downcase
      port = uri.port
      default_port = scheme == "https" ? 443 : 80
      "#{scheme}://#{host}#{port == default_port ? '' : ":#{port}"}"
    end

    def parse_response(response)
      body = response.body.to_s
      return JSON.parse(body) if response["content-type"].to_s.include?("json")

      body
    rescue JSON::ParserError
      body
    end

    def extract_capture_context(parsed, raw)
      return parsed if parsed.is_a?(String)
      return parsed["captureContext"] || parsed["token"] || parsed["jwt"] || raw if parsed.is_a?(Hash)

      raw
    end

    def extract_error(parsed, raw)
      return parsed["message"] || parsed["error"] || raw if parsed.is_a?(Hash)

      raw.to_s.empty? ? "CyberSource returned an unsuccessful response." : raw
    end
  end
end
