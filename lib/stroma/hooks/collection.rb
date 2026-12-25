# frozen_string_literal: true

module Stroma
  module Hooks
    # Hooks of one class, returned by `stroma.hooks`. Hooks copied from the parent come first, then those
    # of the class in declaration order. Adding the same hook again changes nothing.
    class Collection
      extend Forwardable

      # @!method each
      #   @yieldparam hook [Hook]
      #   @return [Set<Hook>]
      # @!method map
      #   @yieldparam hook [Hook]
      #   @return [Array<Object>]
      # @!method size
      #   @return [Integer]
      # @!method empty?
      #   @return [Boolean]
      def_delegators :@collection, :each, :map, :size, :empty?

      def initialize(collection = Set.new)
        @collection = collection
      end

      def initialize_copy(original)
        super
        @collection = original.collection.dup
      end

      # Does not check `target_key`, unlike {Factory#before} and {Factory#after}: a hook for an unknown key
      # or for a string is stored but never applied.
      #
      # @param type [Symbol] `:before` or `:after`
      # @param target_key [Symbol] key of a registered module
      # @param extension [Module]
      # @return [Set<Hook>] all hooks of the class
      # @raise [Exceptions::InvalidHookType] if `type` is neither `:before` nor `:after`
      # @raise [Exceptions::InvalidExtension] if `extension` is a class or not a module
      def add(type, target_key, extension)
        @collection << Hook.new(type:, target_key:, extension:)
      end

      # @param key [Symbol] key of a registered module; a string is not converted
      # @return [Array<Hook>] the `before` hooks for `key`
      def before(key)
        @collection.select { |hook| hook.before? && hook.target_key == key }
      end

      # @param key [Symbol] key of a registered module; a string is not converted
      # @return [Array<Hook>] the `after` hooks for `key`
      def after(key)
        @collection.select { |hook| hook.after? && hook.target_key == key }
      end

      protected

      attr_reader :collection
    end
  end
end
