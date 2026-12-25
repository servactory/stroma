# frozen_string_literal: true

module Stroma
  module Exceptions
    # Raised by {Hooks::Collection#add} and {Hooks::Hook#initialize} for a type other than the symbols
    # `:before` and `:after`. {Hooks::Factory#before} and {Hooks::Factory#after} set the type themselves
    # and never raise it.
    #
    # @example
    #   ApplicationService.stroma.hooks.add(:around, :actions, Authorization)
    #   # raises InvalidHookType: Invalid hook type: :around. Valid types: :before, :after
    class InvalidHookType < Base; end
  end
end
