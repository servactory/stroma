# frozen_string_literal: true

module Stroma
  module DSL
    # Builds the module that {Matrix#dsl} returns.
    #
    # A class that includes this module does not get the registered modules as ancestors: only their `included`
    # is called. {Hooks::Applier} includes them later, in subclasses that have hooks.
    #
    # The class gets these methods:
    # - `stroma_matrix`: the matrix, the same object in all subclasses.
    # - `stroma`: the {State}, a separate one in every class.
    # - `extensions`, private: runs its block in a {Hooks::Factory}.
    # - `inherited`: gives a subclass the matrix and a copy of the state, then applies the hooks.
    # - `dup` and `clone`: give the copied class a state of its own.
    #
    # @api private
    class Generator
      class << self
        # @param matrix [Matrix]
        # @return [Module] a new module on every call
        def call(matrix)
          new(matrix).generate
        end
      end

      # @param matrix [Matrix]
      def initialize(matrix)
        @matrix = matrix
      end

      # @return [Module]
      def generate # rubocop:disable Metrics/AbcSize, Metrics/MethodLength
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
              unless base.stroma_matrix.equal?(mtx)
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

      def build_class_methods # rubocop:disable Metrics/MethodLength, Metrics/AbcSize
        Module.new do
          attr_reader :stroma_matrix

          def stroma
            @stroma ||= State.new
          end

          def inherited(child)
            super
            child.instance_variable_set(:@stroma_matrix, stroma_matrix)
            child.instance_variable_set(:@stroma, stroma.dup)
            # Goes last: `included` of an entry or a hook can read and change the settings of the subclass.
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
