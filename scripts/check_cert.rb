# frozen_string_literal: true

require "openssl"

root = File.expand_path("..", __dir__)
cert_path = File.join(root, "certs", "localhost.pem")
key_path = File.join(root, "certs", "localhost-key.pem")
abort "Missing #{cert_path}. Run ruby scripts/generate_cert.rb" unless File.file?(cert_path)
abort "Missing #{key_path}. Run ruby scripts/generate_cert.rb" unless File.file?(key_path)

cert = OpenSSL::X509::Certificate.new(File.binread(cert_path))
key = OpenSSL::PKey.read(File.binread(key_path))
abort "Certificate key does not match private key." unless cert.public_key.to_der == key.public_key.to_der
abort "Certificate is expired." if cert.not_after <= Time.now
abort "Certificate does not include localhost SAN." unless cert.extensions.any? { |ext| ext.oid == "subjectAltName" && ext.value.include?("DNS:localhost") }
puts "Certificate valid until #{cert.not_after.utc}."
