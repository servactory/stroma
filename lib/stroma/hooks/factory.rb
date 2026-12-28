# frozen_string_literal: true

module Stroma
  module Hooks
    # Declares the hooks of a class: `self` inside its `extensions` block.
    #
    # A hook module overrides a method of the library and continues with `super`. `before` and `after` set
    # the place of the module in the ancestors, not a moment: either kind can run code on both sides of `super`.
    #
    # Hooks take effect in subclasses created after the block has run, not in the class itself or its existing
    # subclasses. A module that is already in the ancestors stays where it is. `stroma.hooks` returns what has
    # been declared.
    #
    # If the block raises, the class stays defined, but without the hook that failed and those after it:
    # do not use the class after a `rescue`.
    #
    # Stroma calls `included` of a hook module for every subclass that has the hook, after copying the settings
    # of the parent. A default assigned there overwrites the inherited value: assign it only if the option
    # is missing.
    #
    # @example
    #   class ApplicationService < MyLib::Base
    #     extensions do
    #       before :actions, Authorization
    #       after :actions, Audit, Notify
    #     end
    #   end
    #
    #   class DeleteUser < ApplicationService; end
    #   DeleteUser.ancestors.take(5) # => [DeleteUser, Authorization, MyLib::Actions::DSL, Audit, Notify]
    class Factory
      # @param hooks [Collection] receives the declared hooks
      # @param matrix [Matrix] the keys that hooks can refer to
      def initialize(hooks, matrix)
        @hooks = hooks
        @matrix = matrix
      end

      # Places `extensions` above the `key` entry in the ancestors of subclasses, the first one on top.
      #
      # @param key [Symbol, String] key of a registered module
      # @param extensions [Array<Module>]
      # @return [void]
      # @raise [Exceptions::UnknownHookTarget] if `key` is not registered
      # @raise [Exceptions::InvalidExtension] if an extension is a class or not a module
      #
      # @example
      #   class ApplicationService < MyLib::Base
      #     extensions do
      #       before :actions, Authorization, Transactional
      #     end
      #   end
      #
      #   class DeleteUser < ApplicationService; end
      #   DeleteUser.ancestors.take(4) # => [DeleteUser, Authorization, Transactional, MyLib::Actions::DSL]
      def before(key, *extensions)
        target_key = resolve_key!(key)
        extensions.each { |extension| @hooks.add(:before, target_key, extension) }
      end

      # Places `extensions` below the `key` entry in the ancestors of subclasses, the first one on top.
      # If that entry is already in the ancestors of the class, as it is when the class has inherited hooks,
      # `extensions` go above everything the class inherits instead, but stay below the `before` hooks
      # it declares for `key`.
      #
      # @param key [Symbol, String] key of a registered module
      # @param extensions [Array<Module>]
      # @return [void]
      # @raise [Exceptions::UnknownHookTarget] if `key` is not registered
      # @raise [Exceptions::InvalidExtension] if an extension is a class or not a module
      #
      # @example The parent already has hooks
      #   class ApplicationService < MyLib::Base
      #     extensions do
      #       before :actions, Authorization
      #     end
      #   end
      #
      #   class AdminService < ApplicationService
      #     extensions do
      #       after :actions, Audit
      #     end
      #   end
      #
      #   class DeleteUser < AdminService; end
      #   DeleteUser.ancestors.take(5) # => [DeleteUser, Audit, AdminService, Authorization, MyLib::Actions::DSL]
      def after(key, *extensions)
        target_key = resolve_key!(key)
        extensions.each { |extension| @hooks.add(:after, target_key, extension) }
      end

      private

      # Returns the key as a symbol. Raises {Exceptions::UnknownHookTarget} if the matrix does not have it.
      def resolve_key!(key)
        return key.to_sym if key.respond_to?(:to_sym) && @matrix.key?(key)

        raise Exceptions::UnknownHookTarget,
              "Unknown hook target #{key.inspect} for #{@matrix.name.inspect}. " \
              "Valid: #{@matrix.keys.map(&:inspect).join(', ')}"
      end
    end
  end
end
