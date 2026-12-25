# frozen_string_literal: true

module Stroma
  module Hooks
    # Adds the hooks of a new subclass to its ancestors. The `inherited` method that {DSL::Generator} builds
    # calls it for every subclass.
    #
    # The result depends on the subclass:
    # - It has no hooks: nothing is included.
    # - It has hooks, but some entries are not in its ancestors: all entries are included, each between
    #   its hooks. An entry that is already there stays where it is, and all its hooks go above it.
    # - Its parent already has the entries: only the hooks are included. Those the parent has stay where they
    #   are, the others go above everything the subclass inherits.
    #
    # @api private
    class Applier
      class << self
        # A repeated call leaves the ancestors as they are, but calls `included` of the hook modules again.
        #
        # @param target_class [Class] the new subclass, changed in place
        # @param hooks [Collection]
        # @param matrix [Matrix]
        # @return [void]
        def apply!(target_class, hooks, matrix)
          new(target_class, hooks, matrix).apply!
        end
      end

      # @param (see .apply!)
      def initialize(target_class, hooks, matrix)
        @target_class = target_class
        @hooks = hooks
        @matrix = matrix
      end

      # @return [void]
      def apply!
        return if @hooks.empty?

        if entries_in_ancestors?
          include_hooks_only
        else
          include_entries_with_hooks
        end
      end

      private

      # `all?`, not `any?`: if only some entries are present, the rest still have to be included.
      # Ruby skips a module that is already there but calls its `included` again.
      def entries_in_ancestors?
        ancestors = @target_class.ancestors
        @matrix.entries.all? { |e| ancestors.include?(e.extension) }
      end

      # Each `include` goes above the previous one, so the ancestors are built from the bottom up:
      # `after` hooks, the entry, `before` hooks. `reverse_each` puts the first registered hook on top.
      def include_entries_with_hooks
        @matrix.entries.each do |entry|
          @hooks.after(entry.key).reverse_each { |hook| @target_class.include(hook.extension) }
          @target_class.include(entry.extension)
          @hooks.before(entry.key).reverse_each { |hook| @target_class.include(hook.extension) }
        end
      end

      # `include` cannot place a module below an inherited one, so every new hook, `after` included,
      # goes above all entries.
      def include_hooks_only
        @matrix.entries.each do |entry|
          @hooks.after(entry.key).reverse_each { |hook| @target_class.include(hook.extension) }
          @hooks.before(entry.key).reverse_each { |hook| @target_class.include(hook.extension) }
        end
      end
    end
  end
end
