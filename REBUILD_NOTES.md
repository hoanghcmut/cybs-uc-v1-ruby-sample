# Rebuild notes

This archive replaces earlier Rails variants that failed on Windows.

## Removed from runtime

- ERB page rendering and ActionView templates
- Propshaft and Sprockets
- importmap, Node.js, Yarn, and JavaScript build steps
- WEBrick
- cookie-based storage of the Capture Context JWT

## Why the previous `inheritable_copy` failure no longer applies

The previous failure was thrown while Rails initialized an ActionView context to render an `.erb` template. This rebuild loads only `active_model/railtie` and `action_controller/railtie`; every application endpoint returns JSON, while the pages are static files under `public/rubydemo`. No ActionView template is rendered by the demo flow.

## Windows dependencies

- `tzinfo-data` is included unconditionally.
- Puma is run through `ruby bin/https` using `ssl_bind`.
- The certificate scripts use the Ruby standard library OpenSSL implementation.
