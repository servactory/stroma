# frozen_string_literal: true

module Stroma
  module Hooks
    # Adds the hooks of a new subclass to its ancestors, together with the entries if they are missing there.
    #
    # @api private
    class Applier
      class << self
        def apply!(target_class, hooks, matrix)
          new(target_class, hooks, matrix).apply!
        end
      end

      def initialize(target_class, hooks, matrix)
        @target_class = target_class
        @hooks = hooks
        @matrix = matrix
      end

      def apply!
        # Without hooks the entries stay out of the ancestors too.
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
