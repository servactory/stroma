# frozen_string_literal: true

module Stroma
  module Hooks
    # @api private
    class Collection
      extend Forwardable

      def_delegators :@collection, :each, :map, :size, :empty?

      def initialize(collection = Set.new)
        @collection = collection
      end

      def initialize_copy(original)
        super
        @collection = original.collection.dup
      end

      def add(type, target_key, extension)
        @collection << Hook.new(type:, target_key:, extension:)
      end

      def before(key)
        @collection.select { |hook| hook.before? && hook.target_key == key }
      end

      def after(key)
        @collection.select { |hook| hook.after? && hook.target_key == key }
      end

      protected

      attr_reader :collection
    end
  end
end
