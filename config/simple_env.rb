# frozen_string_literal: true

# Minimal .env loader to keep the demo dependency-light on Windows.
module SimpleEnv
  module_function

  def load(path)
    return unless File.file?(path)

    File.foreach(path, encoding: "UTF-8") do |line|
      line = line.sub(/^\uFEFF/, "").strip
      next if line.empty? || line.start_with?("#")

      key, value = line.split("=", 2)
      next if key.nil? || value.nil?

      value = value.strip
      value = value[1..-2] if quoted?(value)
      ENV[key.strip] = value
    end
  end

  def quoted?(value)
    value.length >= 2 && ((value.start_with?("\"") && value.end_with?("\"")) ||
      (value.start_with?("'") && value.end_with?("'")))
  end
end
