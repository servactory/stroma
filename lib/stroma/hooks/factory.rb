# frozen_string_literal: true

module Stroma
  module Hooks
    # Receives the `extensions` block of a class.
    #
    # Hooks take effect in subclasses created after the block has run. The class that declares
    # them and the subclasses it already has do not change.
    #
    # @example
    #   class ApplicationService < MyLib::Base
    #     extensions do
    #       before :actions, Authorization, Rollbackable
    #     end
    #   end
    class Factory
      def initialize(hooks, matrix)
        @hooks = hooks
        @matrix = matrix
      end

      # Places `extensions` above the `key` entry in the ancestors, the first one on top.
      #
      # @raise [Exceptions::UnknownHookTarget] if `key` is not registered
      # @raise [Exceptions::InvalidExtension] if an extension is a class or not a module
      def before(key, *extensions)
        target_key = resolve_key!(key)
        extensions.each { |extension| @hooks.add(:before, target_key, extension) }
      end

      # Places `extensions` below the `key` entry in the ancestors, the first one on top.
      # A subclass that already inherits the entries gets them above all entries instead,
      # still below the `before` hooks for `key` declared in the same class.
      #
      # @raise [Exceptions::UnknownHookTarget] if `key` is not registered
      # @raise [Exceptions::InvalidExtension] if an extension is a class or not a module
      def after(key, *extensions)
        target_key = resolve_key!(key)
        extensions.each { |extension| @hooks.add(:after, target_key, extension) }
      end

      private

      def resolve_key!(key)
        return key.to_sym if key.respond_to?(:to_sym) && @matrix.key?(key)

        raise Exceptions::UnknownHookTarget,
              "Unknown hook target #{key.inspect} for #{@matrix.name.inspect}. " \
              "Valid: #{@matrix.keys.map(&:inspect).join(', ')}"
      end
    end
  end
end
