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
    #
    # @param mod [Module] a module that is not assigned to a constant
    # @param name [String] used until the module is assigned to a constant
    # @return [void]
    def name_module(mod, name)
      mod.set_temporary_name(name)
    end
  end
end
