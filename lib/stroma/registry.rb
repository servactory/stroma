# frozen_string_literal: true

module Stroma
  # Entries of one {Matrix}. Accepts them until {#finalize!} and can be read only after it.
  #
  # @api private
  class Registry
    attr_reader :matrix_name

    def initialize(matrix_name)
      @matrix_name = matrix_name.to_sym
      @entries = []
      @finalized = false
    end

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

    def finalize!
      return if @finalized

      @entries.freeze
      @keys = @entries.map(&:key).freeze
      @finalized = true
    end

    def entries
      ensure_finalized!
      @entries
    end

    def keys
      ensure_finalized!
      @keys
    end

    def key?(key)
      ensure_finalized!
      @keys.include?(key.to_sym)
    end

    private

    def ensure_key_available!(key)
      return if @entries.none? { |entry| entry.key == key }

      raise Exceptions::KeyAlreadyRegistered,
            "Key #{key.inspect} already registered in #{@matrix_name.inspect}"
    end

    def ensure_module!(key, extension)
      return if extension.is_a?(Module)

      raise Exceptions::InvalidExtension,
            "Extension for #{key.inspect} in #{@matrix_name.inspect} must be a module, " \
            "got #{extension.inspect} (#{extension.class})"
    end

    def ensure_finalized!
      return if @finalized

      raise Exceptions::RegistryNotFinalized,
            "Registry for #{@matrix_name.inspect} not finalized"
    end
  end
end
