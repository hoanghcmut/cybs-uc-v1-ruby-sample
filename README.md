# Unified Checkout Rails API Demo — Windows

A Windows-ready **Ruby on Rails** demo for CyberSource Unified Checkout.

Open the demo at:

```text
https://localhost:9999/rubydemo
```

The browser UI is a small static frontend served from `public/rubydemo`. Rails is used for the server-side work: configuration, Capture Context validation, HTTP Signature authentication, CyberSource API calls, and short-lived checkout-record storage.

This design intentionally does **not** use ERB views, Propshaft, Sprockets, importmap, Node.js, Yarn, WEBrick, or browser cookies for the Capture Context JWT. It avoids the prior Windows failures involving Propshaft and `ActionView::Helpers::ControllerHelper`.

## Included behavior

- `/` redirects to `/rubydemo/index.html`.
- Opening `https://localhost:9999/rubydemo` redirects to the same start page.
- The Capture Context page offers **Sidebar** and **Embedded** display modes.
- The selected mode and Capture Context are stored server-side in the Rails memory cache for 20 minutes.
- The browser keeps only an opaque random checkout key in `sessionStorage` for the current tab.
- Checkout has no payment-display selector and no merchant-controlled mount button.
- Checkout loads the SDK, calls `createCheckout({ autoProcessing: true })`, and mounts Unified Checkout immediately.
- When Unified Checkout returns a result, the same mount area becomes a result card.
- Local HTTPS runs through Puma on port `9999` only.

## Prerequisites on Windows

1. RubyInstaller Ruby **3.2 or later**. Ruby 3.4 x64 is supported.
2. RubyGems access so Bundler can download the gems from `https://rubygems.org`.
3. Visual Studio Code, optional but recommended.
4. Administrator access only for trusting the development certificate.

Check Ruby from PowerShell:

```powershell
ruby -v
gem -v
```

The project includes `tzinfo-data`, which Rails needs on Windows because Windows does not ship the IANA timezone database.

## Run in VS Code

### 1. Extract and open the project

Extract the ZIP. In VS Code, choose **File → Open Folder** and open the folder that contains `Gemfile`, `app`, `config`, `public`, and `bin`.

Open **Terminal → New Terminal**. The terminal must be in the project root.

### 2. Install Bundler once

```powershell
gem install bundler
```

### 3. Perform one-time setup

```powershell
ruby bin/setup
```

This command:

- creates `.env` from `.env.example` when needed;
- generates `SECRET_KEY_BASE` automatically;
- runs `bundle install`;
- generates `certs/localhost.pem` and `certs/localhost-key.pem`;
- verifies that the project has no ActionView/Propshaft dependency and that required static files exist.

### 4. Add your CyberSource credentials

Open `.env` in VS Code and update these values:

```dotenv
CYBS_RUN_ENVIRONMENT=apitest.cybersource.com
CYBS_MERCHANT_ID=your_merchant_id
CYBS_KEY_ID=your_key_id
CYBS_SHARED_SECRET=your_base64_shared_secret
```

Keep these local values exactly as below:

```dotenv
APP_ORIGIN=https://localhost:9999
HTTPS_PORT=9999
```

`targetOrigins` must contain `https://localhost:9999` only. Do **not** add `/rubydemo` because CyberSource expects an origin, not a page path.

### 5. Trust the local HTTPS certificate

Close any existing browser tabs for `localhost`.

Open **PowerShell as Administrator**, change into the project folder, then run:

```powershell
certutil -addstore -f Root ".\certs\localhost.pem"
```

Restart Chrome or Edge afterwards. For a temporary local demo, browser warnings can be bypassed, but trusting the certificate is recommended because the Unified Checkout SDK requires HTTPS.

### 6. Start the HTTPS server

Back in the regular VS Code terminal:

```powershell
ruby bin/https
```

Successful startup should include a Puma listener similar to:

```text
Listening on ssl://0.0.0.0:9999
```

Open:

```text
https://localhost:9999/rubydemo
```

Use `Ctrl+C` to stop the server.

## VS Code tasks

The project contains `.vscode/tasks.json`. Open **Terminal → Run Task** and choose one of:

- `Ruby: Setup Unified Checkout demo`
- `Ruby: Start HTTPS Unified Checkout demo (:9999)`
- `Ruby: Verify project files`

The recommended Ruby extension is listed in `.vscode/extensions.json`.

## Important: start command

Use this command:

```powershell
ruby bin/https
```

Do not use these commands for this project:

```powershell
ruby app.rb
bundle exec rails server -p 9999
```

There is no `app.rb`, no WEBrick, and no HTTP listener. `bin/https` launches Puma with the TLS-only configuration in `config/puma.rb`.

## Windows messages that are safe to ignore

Puma may display these messages on Windows:

```text
SIGUSR2 not implemented, signal based restart unavailable!
SIGUSR1 not implemented, signal based restart unavailable!
SIGHUP not implemented, signal based logs reopening unavailable!
```

They are normal Windows limitations for Unix signal-based restart/log-reopen features. They do not prevent HTTPS Puma from serving the application.

## Troubleshooting

### `tzinfo-data is not present`

The Gemfile already includes it. Confirm that you ran the project install command:

```powershell
bundle install
bundle exec ruby -e "require 'tzinfo/data'; puts 'tzinfo-data loaded'"
```

### `cannot load such file -- webrick`

You are running the old plain-Ruby project, not this Rails project. Open the folder that contains this project’s `Gemfile` and run `ruby bin/https`.

### `uninitialized constant Propshaft`

This project does not use Propshaft. Ensure you extracted this archive into a new folder, then run:

```powershell
bundle install
ruby scripts/check_project.rb
ruby bin/https
```

### `undefined method inheritable_copy for an instance of String`

This project does not use `.erb` templates or ActionView rendering, so that prior error is removed. Make sure the browser URL is:

```text
https://localhost:9999/rubydemo
```

and verify the project:

```powershell
ruby scripts/check_project.rb
```

### Browser does not show HTTPS / shows connection refused

Check that the terminal says Puma is listening on `ssl://0.0.0.0:9999`. Then run:

```powershell
ruby scripts/check_cert.rb
netstat -ano | findstr :9999
```

Use `https://`, not `http://`.

### Capture Context API returns an error

Verify the `.env` credentials and confirm that `CYBS_SHARED_SECRET` is the Base64 shared secret from CyberSource. The response details are shown in the builder UI and in the VS Code terminal logs.

## Project layout

```text
app/controllers/demo_api_controller.rb           Rails JSON endpoints
app/services/cybersource/capture_context_service.rb  HTTP Signature + CyberSource request
app/services/cybersource/checkout_session_store.rb   20-minute server-side cache record
public/rubydemo/index.html                       Capture Context page
public/rubydemo/checkout.html                    Automatic Unified Checkout page
public/rubydemo/assets/*.js                      Browser workflow
public/rubydemo/assets/app.css                   UI styling
config/puma.rb                                   HTTPS-only Puma listener
bin/setup                                         Windows-friendly project setup
bin/https                                         Start command
```

## Security and production notes

This is a local integration sample. Do not deploy it unchanged. For production, use a real certificate, an external shared cache such as Redis, controlled secret management, request logging with redaction, rate limiting, strict host configuration, and an approved web-server/container deployment model. Do not commit `.env`, merchant credentials, or files in `certs/`.
