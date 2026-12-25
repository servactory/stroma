# frozen_string_literal: true

require "forwardable"
require "zeitwerk"

loader = Zeitwerk::Loader.for_gem
loader.inflector.inflect(
  "dsl" => "DSL"
)
loader.setup

module Stroma; end

require "stroma/engine" if defined?(Rails::Engine)
