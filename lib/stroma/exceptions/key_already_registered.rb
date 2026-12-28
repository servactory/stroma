# frozen_string_literal: true

module Stroma
  module Exceptions
    # Raised by {Matrix#register} for a key the matrix already has. A string and a symbol are the same key.
    # Register the second module under another key.
    #
    # @example
    #   Stroma::Matrix.define(:my_lib) do
    #     register :inputs, Inputs::DSL
    #     register "inputs", Actions::DSL
    #   end
    #   # raises KeyAlreadyRegistered: Key :inputs already registered in :my_lib
    class KeyAlreadyRegistered < Base
    end
  end
end
