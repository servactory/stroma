# frozen_string_literal: true

module Stroma
  module Settings
    # Dynamic key-value storage for extension configuration.
    #
    # ## Purpose
    #
    # Provides a Hash-based container for storing extension-specific
    # configuration data. Uses Forwardable delegation for consistent API.
    # This is the leaf-level container in the settings hierarchy.
    #
    # ## Usage
    #
    # ```ruby
    # setting = Stroma::Settings::Setting.new
    # setting[:method_name] = :authorize
    # setting[:method_name]  # => :authorize
    # setting.key?(:method_name)  # => true
    # ```
    #
    # ## Integration
    #
    # Used by RegistrySettings to store individual extension settings.
    # Properly duplicated during class inheritance via initialize_copy.
    class Setting
      extend Forwardable

      # @!method [](key)
      #   Retrieves a value by key.
      #   @param key [Symbol] The key to look up
      #   @return [Object, nil] The stored value or nil
      # @!method []=(key, value)
      #   Stores a value by key.
      #   @param key [Symbol] The key to store under
      #   @param value [Object] The value to store
      # @!method key?(key)
      #   Checks if a key exists.
      #   @param key [Symbol] The key to check
      #   @return [Boolean] true if key exists
      # @!method keys
      #   Returns all stored keys.
      #   @return [Array<Symbol>] List of keys
      # @!method each
      #   Iterates over all key-value pairs.
      #   @yield [key, value] Each stored pair
      # @!method empty?
      #   Checks if no values are stored.
      #   @return [Boolean] true if empty
      # @!method size
      #   Returns the number of stored values.
      #   @return [Integer] Number of entries
      # @!method map
      #   Maps over all key-value pairs.
      #   @yield [key, value] Each stored pair
      #   @return [Array] Mapped results
      def_delegators :@data, :[], :[]=, :key?, :keys, :each, :empty?, :size, :map

      # Creates a new setting container.
      #
      # @param data [Hash] Initial data (default: empty Hash)
      def initialize(data = {})
        @data = data
      end

      # Creates a deep copy during inheritance.
      #
      # @param original [Setting] The original setting being duplicated
      # @return [void]
      def initialize_copy(original)
        super
        @data = deep_dup(original.data)
      end

      # Converts to a plain Hash.
      #
      # @return [Hash] Deep copy of internal data
      def to_h
        deep_dup(@data)
      end

      # Fetches a value with optional default.
      #
      # @param key [Symbol, String] The key to fetch
      # @yield Optional block for default value
      # @return [Object] The fetched value or default
      #
      # @example
      #   setting.fetch(:method_name, :default_method)
      #   setting.fetch(:method_name) { :computed_default }
      def fetch(key, ...)
        key = key.to_sym if !@data.key?(key) && key.respond_to?(:to_sym)
        # Steep cannot choose an overload of `Hash#fetch` for arguments forwarded with `...`.
        @data.fetch(key, ...) # steep:ignore UnresolvedOverloading
      end

      protected

      attr_reader :data

      private

      def deep_dup(value)
        copy = dup_or_share(value)
        return copy if copy.equal?(value)

        case copy
        when Hash then deep_dup_hash_contents(copy)
        when Array then copy.map! { |item| deep_dup(item) }
        else copy
        end
      end

      def deep_dup_hash_contents(hash)
        hash.default = deep_dup(hash.default) unless hash.default.nil?
        hash.transform_values! { |value| deep_dup(value) }
      end

      # A copied class is another class: `is_a?` and `rescue` no longer match the original.
      # Singleton and Thread instances raise TypeError on `dup`, and Queue has no `initialize_copy`.
      def dup_or_share(value)
        case value
        when Module then value
        else value.dup
        end
      rescue TypeError
        value
      rescue NoMethodError => e
        raise unless %i[dup initialize_copy].include?(e.name)

        value
      end
    end
  end
end
