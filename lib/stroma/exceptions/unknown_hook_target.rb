# frozen_string_literal: true

module Stroma
  module Exceptions
    # Raised by {Hooks::Factory#before} and {Hooks::Factory#after} for a key the matrix does not have. Use one
    # of the keys listed in the message; `stroma_matrix.keys` of the class returns the same list.
    #
    # @example
    #   class ApplicationService < MyLib::Base
    #     extensions do
    #       before :authorization, Authorization
    #     end
    #   end
    #   # raises UnknownHookTarget: Unknown hook target :authorization for :my_lib. Valid: :inputs, :actions
    class UnknownHookTarget < Base
    end
  end
end
