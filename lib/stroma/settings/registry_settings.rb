# frozen_string_literal: true

module Stroma
  module Settings
    # Settings of all extensions of one entry: `stroma.settings[:actions]`. This is the middle one of the three
    # levels of {Collection}.
    #
    # @example
    #   actions = stroma.settings[:actions]
    #   actions[:authorization][:method_name] = :admin?
    #   actions.keys # => [:authorization]
    #   actions.to_h # => { authorization: { method_name: :admin? } }
    class RegistrySettings
      extend Forwardable

      # @!method each
      #   @yieldparam key [Symbol]
      #   @yieldparam setting [Setting]
      #   @return [Hash{Symbol => Setting}]
      # @!method keys
      #   @return [Array<Symbol>]
      # @!method size
      #   @return [Integer]
      # @!method empty?
      #   @return [Boolean]
      # @!method map
      #   @yieldparam key [Symbol]
      #   @yieldparam setting [Setting]
      #   @return [Array<Object>]
      def_delegators :@storage, :each, :keys, :size, :empty?, :map

      # @param storage [Hash{Symbol => Setting}] used as it is, not copied
      def initialize(storage = {})
        @storage = storage
      end

      # Copies the nested settings too, by the rules of {Setting}.
      #
      # @param original [RegistrySettings]
      # @return [void]
      def initialize_copy(original)
        super
        @storage = original.storage.transform_values(&:dup)
      end

      # Reading a missing key creates it, so {#keys}, {#size} and {#empty?} include keys that were only read.
      #
      # @param extension_name [Symbol, String] any name the extension uses for its settings
      # @return [Setting]
      def [](extension_name)
        @storage[extension_name.to_sym] ||= Setting.new
      end

      # @return [Hash{Symbol => Hash{Symbol => Object}}] a copy, made by the rules of {Setting}
      def to_h
        @storage.transform_values(&:to_h)
      end

      protected

      # Lets {#initialize_copy} read the settings of the original.
      attr_reader :storage
    end
  end
end
