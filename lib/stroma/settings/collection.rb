# frozen_string_literal: true

module Stroma
  module Settings
    # Settings of one class, returned by `stroma.settings`. Addressed by the key of a registered module,
    # the extension and the option.
    #
    # @example
    #   stroma.settings[:actions][:authorization][:method_name] = :admin?
    #   stroma.settings.to_h # => { actions: { authorization: { method_name: :admin? } } }
    class Collection
      extend Forwardable

      # @!method each
      #   @yieldparam key [Symbol]
      #   @yieldparam settings [RegistrySettings]
      #   @return [Hash{Symbol => RegistrySettings}]
      # @!method keys
      #   @return [Array<Symbol>]
      # @!method size
      #   @return [Integer]
      # @!method empty?
      #   @return [Boolean]
      # @!method map
      #   @yieldparam key [Symbol]
      #   @yieldparam settings [RegistrySettings]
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
      # @param registry_key [Symbol, String] key of a registered module, not checked against the matrix
      # @return [RegistrySettings]
      def [](registry_key)
        @storage[registry_key.to_sym] ||= RegistrySettings.new
      end

      # @return [Hash{Symbol => Hash{Symbol => Hash{Symbol => Object}}}]
      #   a copy, nested hashes, arrays and strings included
      def to_h
        @storage.transform_values(&:to_h)
      end

      protected

      attr_reader :storage
    end
  end
end
