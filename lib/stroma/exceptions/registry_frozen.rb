# frozen_string_literal: true

module Stroma
  module Exceptions
    # Raised by {Matrix#register} after the {Matrix.define} block has finished. Register every module inside
    # the block: a matrix cannot be opened again.
    #
    # @example
    #   STROMA = Stroma::Matrix.define(:my_lib) { register :inputs, Inputs::DSL }
    #   STROMA.register(:actions, Actions::DSL)
    #   # raises RegistryFrozen: Registry for :my_lib is finalized
    class RegistryFrozen < Base
    end
  end
end
