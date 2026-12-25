# frozen_string_literal: true

module Stroma
  module Hooks
    VALID_HOOK_TYPES = %i[before after].freeze
    private_constant :VALID_HOOK_TYPES

    # @api private
    Hook = Data.define(:type, :target_key, :extension) do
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

      def before?
        type == :before
      end

      def after?
        type == :after
      end
    end
  end
end
