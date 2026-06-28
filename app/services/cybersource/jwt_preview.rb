# frozen_string_literal: true

require "base64"
require "json"

module Cybersource
  module JwtPreview
    module_function

    # Preview only. This does not validate the JWT signature and must not be used
    # as an authorization decision.
    def decode(jwt)
      header, payload, = jwt.to_s.split(".")
      return { header: nil, payload: nil } if header.to_s.empty? || payload.to_s.empty?

      { header: decode_segment(header), payload: decode_segment(payload) }
    rescue StandardError
      { header: nil, payload: nil }
    end

    def context_data(payload)
      return {} unless payload.is_a?(Hash)

      Array(payload["ctx"]).each do |entry|
        data = entry["data"] if entry.is_a?(Hash)
        return data if data.is_a?(Hash)
      end
      {}
    end

    def decode_segment(segment)
      padded = segment.to_s.tr("-_", "+/")
      padded += "=" * ((4 - padded.length % 4) % 4)
      JSON.parse(Base64.strict_decode64(padded))
    end
  end
end
