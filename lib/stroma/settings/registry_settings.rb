# frozen_string_literal: true

module Stroma
  module Settings
    # Settings of all extensions of one entry: `stroma.settings[:actions]`.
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

      def initialize(storage = {})
        @storage = storage
      end

      def initialize_copy(original)
        super
        @storage = original.storage.transform_values(&:dup)
      end

      # Reading a missing key creates it.
      #
      # @param extension_name [Symbol, String] any name the extension uses for its settings
      # @return [Setting]
      def [](extension_name)
        @storage[extension_name.to_sym] ||= Setting.new
      end

      # @return [Hash{Symbol => Hash{Symbol => Object}}] a copy, nested hashes, arrays and strings included
      def to_h
        @storage.transform_values(&:to_h)
      end

      protected

      attr_reader :storage
    end
  end
end
