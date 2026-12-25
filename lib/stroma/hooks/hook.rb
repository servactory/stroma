# frozen_string_literal: true

module Stroma
  module Hooks
    VALID_HOOK_TYPES = %i[before after].freeze
    private_constant :VALID_HOOK_TYPES

    # A module to place before or after an entry, with the key of that entry. `stroma.hooks` returns the hooks
    # of a class.
    #
    # @example
    #   hook = ApplicationService.stroma.hooks.before(:actions).first
    #   hook.extension # => Authorization
    #   hook.before?   # => true
    #
    # @attr_reader type [Symbol] `:before` or `:after`
    # @attr_reader target_key [Symbol]
    # @attr_reader extension [Module]
    Hook = Data.define(:type, :target_key, :extension) do
      # @param type [Symbol] `:before` or `:after`
      # @param target_key [Symbol] not checked against a matrix
      # @param extension [Module]
      # @raise [Exceptions::InvalidHookType] if `type` is neither `:before` nor `:after`
      # @raise [Exceptions::InvalidExtension] if `extension` is a class or not a module
      def initialize(type:, target_key:, extension:)
        unless VALID_HOOK_TYPES.include?(type)
          raise Exceptions::InvalidHookType,
                "Invalid hook type: #{type.inspect}. Valid types: #{VALID_HOOK_TYPES.map(&:inspect).join(', ')}"
        end

        unless extension.is_a?(Module) && !extension.is_a?(Class)
          raise Exceptions::InvalidExtension,
                "Extension for #{type} #{target_key.inspect} must be a module, " \
                "got #{extension.inspect} (#{extension.class})"
        end

        super
      end

      # @return [Boolean]
      def before?
        type == :before
      end

      # @return [Boolean]
      def after?
        type == :after
      end
    end
  end
end
