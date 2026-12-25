# frozen_string_literal: true

module Stroma
  module DSL
    # @api private
    class Generator
      class << self
        def call(matrix)
          new(matrix).generate
        end
      end

      def initialize(matrix)
        @matrix = matrix
      end

      def generate # rubocop:disable Metrics/AbcSize, Metrics/MethodLength -- counts the generated methods
        matrix = @matrix
        class_methods = build_class_methods

        mod = Module.new do
          @stroma_matrix = matrix

          class << self
            attr_reader :stroma_matrix

            def included(base)
              mtx = stroma_matrix
              base.extend(self::ClassMethods)

              # `included` runs again when a class or its descendant repeats the `include`:
              # a new State would drop the hooks and settings it already has.
              unless base.instance_variable_get(:@stroma_matrix).equal?(mtx)
                base.instance_variable_set(:@stroma_matrix, mtx)
                base.instance_variable_set(:@stroma, State.new)
              end

              # Not `include`: hooks added in descendants could then only go above all entries.
              # Hooks::Applier includes the entries in a descendant, each between its hooks.
              mtx.entries.each { |entry| entry.extension.send(:included, base) }
            end
          end

          const_set(:ClassMethods, class_methods)
        end

        Utils.name_module(mod, "Stroma::DSL(#{matrix.name})")
        Utils.name_module(class_methods, "Stroma::DSL(#{matrix.name})::ClassMethods")

        mod
      end

      private

      def build_class_methods # rubocop:disable Metrics/MethodLength, Metrics/AbcSize -- counts the generated methods
        Module.new do
          attr_reader :stroma_matrix

          def stroma
            @stroma ||= State.new
          end

          def inherited(child)
            super
            child.instance_variable_set(:@stroma_matrix, stroma_matrix)
            child.instance_variable_set(:@stroma, stroma.dup)
            Hooks::Applier.apply!(child, child.stroma.hooks, stroma_matrix)
          end

          # Before Ruby 4.0, `dup` of a class does not call the `initialize_copy` below; `clone` does.
          # TODO: Remove this method when `required_ruby_version` reaches 4.0.
          def dup
            super.tap { |copy| copy.instance_variable_set(:@stroma, @stroma.dup) }
          end

          private

          def initialize_copy(original)
            super
            @stroma = @stroma.dup
          end

          def extensions(&block)
            Hooks::Factory.new(stroma.hooks, stroma_matrix).instance_eval(&block)
          end
        end
      end
    end
  end
end
