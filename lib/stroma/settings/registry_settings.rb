# frozen_string_literal: true

module Stroma
  module Settings
    class RegistrySettings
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
      def [](extension_name)
        @storage[extension_name.to_sym] ||= Setting.new
      end

      def to_h
        @storage.transform_values(&:to_h)
      end

      protected

      attr_reader :storage
    end
  end
end
