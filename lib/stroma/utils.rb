# frozen_string_literal: true

module Stroma
  # Names the modules that {DSL::Generator} builds.
  #
  # @api private
  module Utils
    module_function

    # An unnamed module shows up in `ancestors` as `#<Module:0x...>`.
    # Names carry parentheses, as in `Stroma::DSL(test)`, because `set_temporary_name`
    # raises ArgumentError for a constant path such as `Stroma::DSL`.
    def name_module(mod, name)
      mod.set_temporary_name(name)
    end
  end
end
