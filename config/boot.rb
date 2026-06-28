# frozen_string_literal: true

ENV["BUNDLE_GEMFILE"] ||= File.expand_path("../Gemfile", __dir__)
require "bundler/setup"
require_relative "simple_env"

SimpleEnv.load(File.expand_path("../.env", __dir__))
