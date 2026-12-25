# frozen_string_literal: true

module Stroma
  module Exceptions
    # Raised by {Hooks::Factory#before} and {Hooks::Factory#after} for a key the matrix does not have.
    class UnknownHookTarget < Base
    end
  end
end
