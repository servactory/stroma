# frozen_string_literal: true

module Stroma
  module Settings
    # Settings of one class, returned by `stroma.settings`. Addressed by the key of a registered module,
    # the extension and the option.
    #
    # `stroma` is a class method: an instance method reads `self.class.stroma.settings`.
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

      # @param storage [Hash{Symbol => RegistrySettings}] used as it is, not copied
      def initialize(storage = {})
        @storage = storage
      end

      # Copies the nested settings too, by the rules of {Setting}.
      #
      # @param original [Collection]
      # @return [void]
      def initialize_copy(original)
        super
        @storage = original.storage.transform_values(&:dup)
      end

      # Reading a missing key creates it, so {#keys}, {#size} and {#empty?} include keys that were only read.
      #
      # @param registry_key [Symbol, String] key of a registered module, not checked against the matrix:
      #   a misspelled key returns empty settings
      # @return [RegistrySettings]
      def [](registry_key)
        @storage[registry_key.to_sym] ||= RegistrySettings.new
      end

      # @return [Hash{Symbol => Hash{Symbol => Hash{Symbol => Object}}}]
      #   a copy, made by the rules of {Setting}
      def to_h
        @storage.transform_values(&:to_h)
      end

      protected

      # Lets {#initialize_copy} read the settings of the original.
      attr_reader :storage
    end
  end
end
