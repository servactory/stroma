# frozen_string_literal: true

module Stroma
  module Exceptions
    # Raised by {Matrix#entries}, {Matrix#keys} and {Matrix#key?} inside the {Matrix.define} block, where
    # the list is not complete yet. Read them from the matrix that {Matrix.define} returns.
    #
    # @example
    #   Stroma::Matrix.define(:my_lib) do
    #     register :inputs, Inputs::DSL
    #     keys
    #   end
    #   # raises RegistryNotFinalized: Registry for :my_lib not finalized
    class RegistryNotFinalized < Base
    end
  end
end
