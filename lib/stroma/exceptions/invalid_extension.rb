# frozen_string_literal: true

module Stroma
  module Exceptions
    # Raised by {Matrix#register} for an object that is not a module. Pass the module itself, not its name.
    #
    # {Hooks::Factory#before}, {Hooks::Factory#after}, {Hooks::Collection#add} and {Hooks::Hook#initialize}
    # raise it for a class too: Ruby cannot include a class. Move its methods to a module.
    #
    # @example A name instead of a module
    #   Stroma::Matrix.define(:my_lib) { register :inputs, "Inputs" }
    #   # raises InvalidExtension: Extension for :inputs in :my_lib must be a module, got "Inputs" (String)
    #
    # @example A class as a hook
    #   class ApplicationService < MyLib::Base
    #     extensions do
    #       before :actions, String
    #     end
    #   end
    #   # raises InvalidExtension: Extension for before :actions must be a module, got String (Class)
    class InvalidExtension < Base
    end
  end
end
