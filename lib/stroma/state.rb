# frozen_string_literal: true

module Stroma
  # Hooks and settings of one class, returned by its `stroma` method.
  #
  # A subclass starts with a copy: hooks and settings added later in either class do not reach the other.
  class State
    attr_reader :hooks, :settings

    def initialize
      @hooks = Hooks::Collection.new
      @settings = Settings::Collection.new
    end

    def initialize_copy(original)
      super
      @hooks = original.hooks.dup
      @settings = original.settings.dup
    end
  end
end
