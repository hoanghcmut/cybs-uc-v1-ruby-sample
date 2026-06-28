# Validation performed for this archive

The build environment does not provide RubyGems network access, so a real `bundle install`, Puma boot, Windows process, or CyberSource request could not be executed here.

The following static checks were run:

- Ruby syntax check for every Ruby source and script.
- JavaScript syntax check for both browser workflow files.
- JSON parsing for the sample Capture Context payload.
- Certificate generation and certificate/key validation using Ruby OpenSSL.
- Preflight project check confirming that the Rails application file does not load `rails/all`, `action_view/railtie`, or Propshaft.
- ZIP content inspection confirming it contains no `.env`, private key, generated certificate, or `node_modules` directory.

Before using merchant credentials, run these commands locally on Windows:

```powershell
ruby bin/setup
ruby scripts/check_project.rb
ruby scripts/check_cert.rb
ruby bin/https
```
