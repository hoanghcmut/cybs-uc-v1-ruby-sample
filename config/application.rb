# frozen_string_literal: true

require_relative "boot"

# This is deliberately an API-only Rails application. It does not load ActionView
# or render ERB templates. The browser pages are static files under public/rubydemo,
# while Rails handles the Capture Context API and server-side signing only.
require "rails"
require "active_model/railtie"
require "action_controller/railtie"

module UnifiedCheckoutRailsApiDemo
  class Application < Rails::Application
    config.load_defaults 8.1
    config.api_only = true
    config.autoload_lib(ignore: %w[assets tasks])
    config.time_zone = "Asia/Ho_Chi_Minh"
    config.public_file_server.enabled = true
    config.cache_store = :memory_store
    config.hosts.clear

    secret = ENV.fetch("SECRET_KEY_BASE", "").strip
    if secret.empty? || secret == "replace_with_a_long_random_value"
      raise "SECRET_KEY_BASE is missing. Run `ruby bin/setup` or set it in .env."
    end
    config.secret_key_base = secret
  end
end
