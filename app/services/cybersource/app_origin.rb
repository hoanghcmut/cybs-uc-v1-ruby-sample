# frozen_string_literal: true

require "uri"

module Cybersource
  class ConfigurationError < StandardError; end
  class ValidationError < StandardError; end

  module AppOrigin
    module_function

    def value
      raw = ENV.fetch("APP_ORIGIN", "https://localhost:#{ENV.fetch('HTTPS_PORT', '9999')}")
      uri = URI.parse(raw)
      valid_scheme = %w[http https].include?(uri.scheme&.downcase)
      valid_path = uri.path.to_s.empty? || uri.path == "/"
      unless valid_scheme && uri.host && uri.userinfo.nil? && valid_path
        raise ConfigurationError, "APP_ORIGIN must be an absolute origin without a path. Received: #{raw}"
      end

      scheme = uri.scheme.downcase
      host = uri.host.downcase
      port = uri.port
      default_port = scheme == "https" ? 443 : 80
      "#{scheme}://#{host}#{port == default_port ? '' : ":#{port}"}"
    rescue URI::InvalidURIError
      raise ConfigurationError, "APP_ORIGIN must be an absolute origin. Received: #{raw}"
    end
  end
end
