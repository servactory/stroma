# frozen_string_literal: true

module Stroma
  # Entries of one {Matrix}. Accepts them until {#finalize!} and can be read only after it.
  #
  # The matrix creates its registry, fills it and finalizes it. Outside Stroma use {Matrix#entries},
  # {Matrix#keys} and {Matrix#key?} instead.
  #
  # @example
  #   registry = Stroma::Registry.new(:my_lib)
  #   registry.register(:inputs, Inputs::DSL)
  #   registry.finalize!
  #   registry.keys # => [:inputs]
  #
  # @api private
  class Registry
    # @return [Symbol] shown in error messages
    attr_reader :matrix_name

    # @param matrix_name [Symbol, String]
    def initialize(matrix_name)
      @matrix_name = matrix_name.to_sym
      @entries = []
      @finalized = false
    end

    # @param key [Symbol, String] stored as a symbol
    # @param extension [Module]
    # @return [void]
    # @raise [Exceptions::RegistryFrozen] after {#finalize!}
    # @raise [Exceptions::KeyAlreadyRegistered] if `key` is taken
    # @raise [Exceptions::InvalidExtension] if `extension` is neither a module nor a class
    def register(key, extension)
      if @finalized
        raise Exceptions::RegistryFrozen,
              "Registry for #{@matrix_name.inspect} is finalized"
      end

      key = key.to_sym
      ensure_key_available!(key)
      ensure_module!(key, extension)

      @entries << Entry.new(key:, extension:)
    end

    # Closes the registration and allows reading. A repeated call does nothing.
    #
    # @return [void]
    def finalize!
      return if @finalized

      @entries.freeze
      @keys = @entries.map(&:key).freeze
      @finalized = true
    end

    # @return [Array<Entry>] in registration order, frozen
    # @raise [Exceptions::RegistryNotFinalized] before {#finalize!}
    def entries
      ensure_finalized!
      @entries
    end

    # @return [Array<Symbol>] in registration order, frozen
    # @raise [Exceptions::RegistryNotFinalized] before {#finalize!}
    def keys
      ensure_finalized!
      @keys
    end

    # @param key [Symbol, String]
    # @return [Boolean]
    # @raise [Exceptions::RegistryNotFinalized] before {#finalize!}
    def key?(key)
      ensure_finalized!
      @keys.include?(key.to_sym)
    end

    private

    # Raises {Exceptions::KeyAlreadyRegistered} if an entry has the key. Expects a symbol, as the stored keys are.
    def ensure_key_available!(key)
      return if @entries.none? { |entry| entry.key == key }

      raise Exceptions::KeyAlreadyRegistered,
            "Key #{key.inspect} already registered in #{@matrix_name.inspect}"
    end

    # Raises {Exceptions::InvalidExtension} unless `extension` is a module. A class passes too.
    def ensure_module!(key, extension)
      return if extension.is_a?(Module)

      raise Exceptions::InvalidExtension,
            "Extension for #{key.inspect} in #{@matrix_name.inspect} must be a module, " \
            "got #{extension.inspect} (#{extension.class})"
    end

    # Raises {Exceptions::RegistryNotFinalized} before {#finalize!}, while the list can still grow.
    def ensure_finalized!
      return if @finalized

      raise Exceptions::RegistryNotFinalized,
            "Registry for #{@matrix_name.inspect} not finalized"
    end
  end
end
