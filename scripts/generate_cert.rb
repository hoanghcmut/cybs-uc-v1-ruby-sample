# frozen_string_literal: true

require "fileutils"
require "openssl"

root = File.expand_path("..", __dir__)
cert_dir = File.join(root, "certs")
key_path = File.join(cert_dir, "localhost-key.pem")
cert_path = File.join(cert_dir, "localhost.pem")
FileUtils.mkdir_p(cert_dir)

key = OpenSSL::PKey::RSA.new(2048)
cert = OpenSSL::X509::Certificate.new
cert.version = 2
cert.serial = Random.rand(10_000..9_999_999)
name = OpenSSL::X509::Name.parse("/CN=localhost")
cert.subject = name
cert.issuer = name
cert.public_key = key.public_key
cert.not_before = Time.now - 60
cert.not_after = Time.now + (365 * 24 * 60 * 60)

factory = OpenSSL::X509::ExtensionFactory.new
factory.subject_certificate = cert
factory.issuer_certificate = cert
cert.add_extension(factory.create_extension("basicConstraints", "CA:FALSE", true))
cert.add_extension(factory.create_extension("keyUsage", "keyEncipherment,digitalSignature", true))
cert.add_extension(factory.create_extension("extendedKeyUsage", "serverAuth", false))
cert.add_extension(factory.create_extension("subjectKeyIdentifier", "hash", false))
cert.add_extension(factory.create_extension("subjectAltName", "DNS:localhost,IP:127.0.0.1,IP:::1", false))
cert.sign(key, OpenSSL::Digest.new("SHA256"))

File.binwrite(key_path, key.to_pem)
File.binwrite(cert_path, cert.to_pem)
puts "Created certificate: #{cert_path}"
puts "Trust it from an Administrator PowerShell with:"
puts "  certutil -addstore -f Root \"#{cert_path}\""
