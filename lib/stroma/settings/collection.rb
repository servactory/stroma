# frozen_string_literal: true

module Stroma
  module Settings
    # Extension settings, addressed by entry key, extension name and option.
    #
    # @example
    #   stroma.settings[:actions][:authorization][:method_name] = :authorize
    class Collection
      extend Forwardable

      def_delegators :@storage, :each, :keys, :size, :empty?, :map

      def initialize(storage = {})
        @storage = storage
      end

      def initialize_copy(original)
        super
        @storage = original.storage.transform_values(&:dup)
      end

      # Reading a missing key creates it.
      def [](registry_key)
        @storage[registry_key.to_sym] ||= RegistrySettings.new
      end

      def to_h
        @storage.transform_values(&:to_h)
      end

      protected

      attr_reader :storage
    end
  end
end
