# frozen_string_literal: true

module Stroma
  module Settings
    # Settings of one extension: `stroma.settings[:actions][:authorization]`. Options are read and written
    # with `[]` and `[]=`, as in a Hash.
    class Setting
      extend Forwardable

      def_delegators :@data, :[], :[]=, :key?, :keys, :each, :empty?, :size, :map

      def initialize(data = {})
        @data = data
      end

      def initialize_copy(original)
        super
        @data = deep_dup(original.data)
      end

      # @return [Hash{Symbol => Object}] a copy, nested hashes, arrays and strings included
      def to_h
        deep_dup(@data)
      end

      # Looks `key` up as given, then as a symbol. `[]` and `key?` look it up only as given.
      #
      # @param key [Symbol, String] name of an option
      # @return [Object] the option or the default
      # @raise [KeyError] if the option is missing and no default is given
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
      # BasicObject has no `dup`.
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
