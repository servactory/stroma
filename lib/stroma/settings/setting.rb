# frozen_string_literal: true

module Stroma
  module Settings
    # Options of one extension: `stroma.settings[:actions][:authorization]`. Their names are not declared
    # anywhere: a misspelled name reads as `nil`. {#fetch} without a default raises KeyError for it.
    #
    # A subclass gets a copy. Hashes, arrays and strings are copied at every level of nesting, except hash keys.
    # Classes, modules, `Singleton` instances, methods, encodings, threads, ractors, queues, condition variables and
    # objects without `dup` are shared with the parent.
    #
    # Any other object is copied with its own `dup`. For a Set or a Struct it copies only the top level: the
    # objects inside stay shared with the parent. If `dup` raises, so does the definition of the subclass.
    #
    # @example
    #   setting = stroma.settings[:actions][:authorization]
    #   setting[:method_name] = :admin?
    #   setting[:method_name]      # => :admin?
    #   setting[:method]           # => nil
    #   setting.key?(:method_name) # => true
    class Setting
      extend Forwardable

      # @!method [](key)
      #   @param key [Symbol] name of an option; a string is not converted
      #   @return [Object, nil]
      # @!method []=(key, value)
      #   @param key [Symbol] name of an option; a string is not converted
      #   @param value [Object]
      #   @return [Object]
      # @!method key?(key)
      #   @param key [Symbol] name of an option; a string is not converted
      #   @return [Boolean]
      # @!method keys
      #   @return [Array<Symbol>]
      # @!method each
      #   @yieldparam key [Symbol]
      #   @yieldparam value [Object]
      #   @return [Hash{Symbol => Object}]
      # @!method empty?
      #   @return [Boolean]
      # @!method size
      #   @return [Integer]
      # @!method map
      #   @yieldparam key [Symbol]
      #   @yieldparam value [Object]
      #   @return [Array<Object>]
      def_delegators :@data, :[], :[]=, :key?, :keys, :each, :empty?, :size, :map

      # @param data [Hash{Symbol => Object}] used as it is, not copied
      def initialize(data = {})
        @data = data
      end

      # @param original [Setting]
      # @return [void]
      def initialize_copy(original)
        super
        @data = deep_dup(original.data)
      end

      # @return [Hash{Symbol => Object}] a copy, made like the one for a subclass
      def to_h
        deep_dup(@data)
      end

      # Looks `key` up as given, then as a symbol.
      #
      # @param key [Symbol, String] name of an option
      # @yieldparam key [Symbol] the missing name
      # @return [Object] the option or the default
      # @raise [KeyError] if the option is missing and no default is given
      #
      # @example
      #   setting = stroma.settings[:actions][:retryable]
      #   setting.fetch(:attempts, 3)            # => 3
      #   setting.fetch(:attempts) { |key| key } # => :attempts
      #   setting.fetch(:attempts)
      #   # raises KeyError: key not found: :attempts
      def fetch(key, ...)
        key = key.to_sym if !@data.key?(key) && key.respond_to?(:to_sym)
        # Steep cannot choose an overload of `Hash#fetch` for arguments forwarded with `...`.
        @data.fetch(key, ...) # steep:ignore UnresolvedOverloading
      end

      protected

      # Lets {#initialize_copy} read the data of the original.
      attr_reader :data

      private

      # Returns a copy, with copied values for a hash and copied items for an array, or `value` itself if it is shared.
      def deep_dup(value)
        copy = dup_or_share(value)
        return copy if copy.equal?(value)

        case copy
        when Hash then deep_dup_hash_contents(copy)
        when Array then copy.map! { |item| deep_dup(item) }
        else copy
        end
      end

      # Changes `hash`, which is a copy already: its values and default are replaced with copies, its keys are not.
      def deep_dup_hash_contents(hash)
        hash.default = deep_dup(hash.default) unless hash.default.nil?
        hash.transform_values! { |value| deep_dup(value) }
      end

      # A copied class is another class: `is_a?` and `rescue` no longer match the original.
      # `dup` raises for the other values listed; for Method and UnboundMethod only in Ruby 3.3.0.
      def dup_or_share(value)
        case value
        when Module, Singleton, Method, UnboundMethod, Encoding, Thread, Queue, ConditionVariable, Ractor then value
        else value.respond_to?(:dup) ? value.dup : value
        end
      end
    end
  end
end
