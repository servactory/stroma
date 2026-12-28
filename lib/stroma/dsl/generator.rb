# frozen_string_literal: true

module Stroma
  module DSL
    # Builds the module that {Matrix#dsl} returns.
    #
    # A class that includes this module does not get the registered modules as ancestors: only their `included`
    # is called. {Hooks::Applier} includes them later, in subclasses that have hooks.
    #
    # The module adds the class methods that {Matrix#dsl} lists, and `dup` and `clone`, which give the copied
    # class a {State} of its own.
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
            # Lets `included` read the matrix: a method does not see the local variable `matrix`.
            attr_reader :stroma_matrix

            # Gives `base` the class methods and a {State}, then calls `included` of every registered module.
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
              mtx.entries.each { |entry| entry.extension.send(:included, base) }
            end
          end

          const_set(:ClassMethods, class_methods)
        end

        # An unnamed module shows up in `ancestors` as `#<Module:0x...>`. The parentheses are required:
        # `set_temporary_name` raises ArgumentError for a constant path such as `Stroma::DSL`.
        # Before Ruby 3.3.8 and 3.4.3, naming `mod` does not rename its `ClassMethods`.
        mod.set_temporary_name("Stroma::DSL(#{matrix.name})")
        class_methods.set_temporary_name("Stroma::DSL(#{matrix.name})::ClassMethods")

        mod
      end

      private

      # Returns the module that extends the class: the methods listed in {Matrix#dsl}, `dup` and `initialize_copy`.
      def build_class_methods # rubocop:disable Metrics/MethodLength, Metrics/AbcSize
        Module.new do
          # Returns the {Matrix} whose DSL the class included last, or the one it got from its parent.
          attr_reader :stroma_matrix

          # Returns the {State} of the class. If `inherited` did not run for a subclass, it starts empty.
          def stroma
            @stroma ||= State.new
          end

          # Gives the subclass the matrix and a copy of the hooks and settings, then applies the hooks to it.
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

          # Gives the copied class hooks and settings of its own, at first the same as those of the original.
          def initialize_copy(original)
            super
            @stroma = @stroma.dup
          end

          # Runs the block in a new {Hooks::Factory}, so `before` and `after` in it declare the hooks of this class.
          def extensions(&block)
            Hooks::Factory.new(stroma.hooks, stroma_matrix).instance_eval(&block)
          end
        end
      end
    end
  end
end
