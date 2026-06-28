# frozen_string_literal: true

module Cybersource
  # The Capture Context can be larger than a browser cookie. This local demo stores
  # it in Rails.cache and retains only an opaque random key in browser sessionStorage.
  # Replace MemoryStore with Redis or another shared cache before multi-process use.
  module CheckoutSessionStore
    module_function

    TTL_SECONDS = 20 * 60
    PREFIX = "unified-checkout-rails-api-demo".freeze

    def write(key, value)
      Rails.cache.write(cache_key(key), value, expires_in: TTL_SECONDS)
    end

    def fetch(key)
      return if key.to_s.empty?

      Rails.cache.read(cache_key(key))
    end

    def delete(key)
      Rails.cache.delete(cache_key(key)) unless key.to_s.empty?
    end

    def cache_key(key)
      "#{PREFIX}:#{key}"
    end
  end
end
