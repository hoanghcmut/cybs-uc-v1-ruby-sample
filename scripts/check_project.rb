# frozen_string_literal: true

require "json"

root = File.expand_path("..", __dir__)
required = %w[
  app/controllers/demo_api_controller.rb
  app/services/cybersource/capture_context_service.rb
  public/rubydemo/index.html
  public/rubydemo/checkout.html
  public/rubydemo/assets/app.css
  public/rubydemo/assets/builder.js
  public/rubydemo/assets/checkout.js
  certs/localhost.pem
  certs/localhost-key.pem
]

missing = required.reject { |path| File.file?(File.join(root, path)) }
abort "Missing required files:\n- #{missing.join("\n- ")}" unless missing.empty?

application = File.read(File.join(root, "config", "application.rb"))
abort "ActionView must not be loaded by this project." if application.include?("action_view/railtie") || application.include?("rails/all")
abort "Propshaft must not be referenced by this project." if application.downcase.include?("propshaft")

JSON.parse(File.read(File.join(root, "public", "rubydemo", "sample-payload.json")))
puts "Preflight passed: API-only Rails, static UI, HTTPS files, and JSON sample are present."
