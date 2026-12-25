# frozen_string_literal: true

module Stroma
  module Hooks
    # DSL interface for registering hooks in extensions block.
    #
    # ## Purpose
    #
    # Provides before/after DSL methods for hook registration.
    # Validates target keys against the matrix's registry.
    # Delegates to Hooks::Collection for storage.
    #
    # ## Usage
    #
    # ```ruby
    # class MyService < MyLib::Base
    #   extensions do
    #     before :actions, ValidationModule, AuthModule
    #     after :outputs, LoggingModule
    #   end
    # end
    # ```
    #
    # ## Integration
    #
    # Created by DSL::Generator's extensions method.
    class Factory
      # Creates a new factory for registering hooks.
      #
      # @param hooks [Collection] The hooks collection to add to
      # @param matrix [Matrix] The matrix providing valid keys
      def initialize(hooks, matrix)
        @hooks = hooks
        @matrix = matrix
      end

      # Registers one or more before hooks for a target key.
      #
      # @param key [Symbol, String] The registry key to hook before
      # @param extensions [Array<Module>] Extension modules to include
      # @raise [Exceptions::UnknownHookTarget] If key is not registered
      # @raise [Exceptions::InvalidExtension] If an extension is a Class or not a Module
      # @return [void]
      #
      # @example
      #   before :actions, ValidationModule, AuthorizationModule
      def before(key, *extensions)
        target_key = resolve_key!(key)
        extensions.each { |extension| @hooks.add(:before, target_key, extension) }
      end

      # Registers one or more after hooks for a target key.
      #
      # @param key [Symbol, String] The registry key to hook after
      # @param extensions [Array<Module>] Extension modules to include
      # @raise [Exceptions::UnknownHookTarget] If key is not registered
      # @raise [Exceptions::InvalidExtension] If an extension is a Class or not a Module
      # @return [void]
      #
      # @example
      #   after :outputs, LoggingModule, AuditModule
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
