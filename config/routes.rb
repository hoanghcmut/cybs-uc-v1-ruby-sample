# frozen_string_literal: true

Rails.application.routes.draw do
  root to: redirect("/rubydemo/index.html")
  get "/rubydemo", to: redirect("/rubydemo/index.html")
  get "/rubydemo/", to: redirect("/rubydemo/index.html")

  scope "/rubydemo/api", controller: :demo_api, defaults: { format: :json } do
    get "/config", action: :config
    get "/payload-template", action: :payload_template
    post "/capture-context", action: :create_capture_context
    get "/checkout-session/:key", action: :checkout_session
    delete "/checkout-session/:key", action: :clear_checkout_session
  end
end
