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
#
# The library registers its modules in a {Matrix} and includes {Matrix#dsl} in its base class. A class that
# inherits from it can then place modules before or after the registered ones, see {Hooks::Factory}, and keep
# options for them in `stroma.settings`, see {Settings::Collection}.
module Stroma; end
