# frozen_string_literal: true

module Stroma
  # Hooks and settings of one class, returned by its `stroma` method. A subclass starts with a copy: hooks
  # and settings added later in either class do not reach the other.
  #
  # @example
  #   DeleteUser.stroma.hooks.before(:actions).map(&:extension) # => [Authorization]
  #   DeleteUser.stroma.settings[:actions][:authorization][:method_name] # => :admin?
  class State
    # @return [Hooks::Collection]
    attr_reader :hooks

    # @return [Settings::Collection]
    attr_reader :settings

    # Starts without hooks and settings. A subclass gets a copy of its parent's state.
    def initialize
      @hooks = Hooks::Collection.new
      @settings = Settings::Collection.new
    end

    # @param original [State]
    # @return [void]
    def initialize_copy(original)
      super
      @hooks = original.hooks.dup
      @settings = original.settings.dup
    end
  end
end
