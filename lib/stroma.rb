# frozen_string_literal: true

require "forwardable"
require "singleton"
require "zeitwerk"

loader = Zeitwerk::Loader.for_gem
loader.inflector.inflect(
  "dsl" => "DSL"
)
loader.setup

# Builds the DSL of a library from modules and lets classes add their own modules around them.
# Start with {Matrix.define}.
module Stroma; end
