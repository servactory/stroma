# frozen_string_literal: true

module Stroma
  module Exceptions
    # Raised by {Hooks::Collection#add} for a type other than `:before` and `:after`.
    class InvalidHookType < Base; end
  end
end
