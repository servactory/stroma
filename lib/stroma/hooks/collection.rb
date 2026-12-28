# frozen_string_literal: true

module Stroma
  module Hooks
    # Hooks of one class, returned by `stroma.hooks`. The class declares them in its `extensions` block,
    # see {Factory}. Hooks copied from the parent come first, then those of the class in declaration order.
    # Adding the same hook again changes nothing.
    #
    # @example
    #   hooks = ApplicationService.stroma.hooks
    #   hooks.before(:actions).map(&:extension) # => [Authorization]
    #   hooks.after(:actions).map(&:extension)  # => [Audit, Notify]
    #   hooks.size                              # => 3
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

      # @param collection [Set<Hook>] used as it is, not copied: {#add} changes it
      def initialize(collection = Set.new)
        @collection = collection
      end

      # @param original [Collection]
      # @return [void]
      def initialize_copy(original)
        super
        @collection = original.collection.dup
      end

      # Adds a hook for subclasses created later.
      #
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

      # Lets {#initialize_copy} read the hooks of the original.
      attr_reader :collection
    end
  end
end
