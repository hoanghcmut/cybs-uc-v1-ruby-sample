# frozen_string_literal: true

threads_count = Integer(ENV.fetch("RAILS_MAX_THREADS", "3"))
threads threads_count, threads_count
environment ENV.fetch("RAILS_ENV", "development")
workers 0

project_root = File.expand_path("..", __dir__)
cert_path = File.join(project_root, "certs", "localhost.pem")
key_path = File.join(project_root, "certs", "localhost-key.pem")

unless File.file?(cert_path) && File.file?(key_path)
  abort "Missing local HTTPS certificate. Run: ruby scripts/generate_cert.rb"
end

# HTTPS-only. Do not add a port option to the Puma command; bin/https uses this
# configuration file so Puma binds only ssl://0.0.0.0:9999.
clear_binds!
ssl_bind ENV.fetch("HTTPS_HOST", "0.0.0.0"),
         Integer(ENV.fetch("HTTPS_PORT", "9999")),
         { cert: cert_path, key: key_path, verify_mode: "none" }
