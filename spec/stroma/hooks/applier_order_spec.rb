# frozen_string_literal: true

RSpec.describe Stroma::Hooks::Applier do
  let(:inputs) { named_module("inputs") }
  let(:outputs) { named_module("outputs") }

  let(:matrix) do
    entries = { inputs:, outputs: }
    Stroma::Matrix.define(:test) do
      entries.each { |key, extension| register key, extension }
    end
  end

  def named_module(name)
    Module.new.set_temporary_name(name)
  end

  def ancestors_below(ancestor, descendant)
    descendant.ancestors.take_while { |mod| mod != ancestor }
  end

  context "when the parent hooks two entries" do
    let(:inputs_before) { [named_module("inputs before 1"), named_module("inputs before 2")] }
    let(:inputs_after) { [named_module("inputs after 1"), named_module("inputs after 2")] }
    let(:outputs_before) { [named_module("outputs before 1"), named_module("outputs before 2")] }
    let(:outputs_after) { [named_module("outputs after 1"), named_module("outputs after 2")] }

    let(:base_class) do
      dsl = matrix.dsl
      hooks = { inputs_before:, inputs_after:, outputs_before:, outputs_after: }
      Class.new do
        include dsl

        extensions do
          before :inputs, *hooks[:inputs_before]
          after :inputs, *hooks[:inputs_after]
          before :outputs, *hooks[:outputs_before]
          after :outputs, *hooks[:outputs_after]
        end
      end
    end

    it "surrounds each entry with its own hooks in declaration order, last entry first" do
      child_class = Class.new(base_class)

      expect(ancestors_below(base_class, child_class)).to eq(
        [
          child_class,
          outputs_before[0], outputs_before[1], outputs, outputs_after[0], outputs_after[1],
          inputs_before[0], inputs_before[1], inputs, inputs_after[0], inputs_after[1]
        ]
      )
    end
  end

  context "when a child whose ancestors hold the entries adds hooks to two entries" do
    let(:root_hook) { named_module("root hook") }
    let(:inputs_hooks) { [named_module("inputs hook 1"), named_module("inputs hook 2")] }
    let(:outputs_hooks) { [named_module("outputs hook 1"), named_module("outputs hook 2")] }

    let(:base_class) do
      dsl = matrix.dsl
      hook = root_hook
      Class.new do
        include dsl

        extensions { before :inputs, hook }
      end
    end

    def child_with_hooks(type)
      hooks = { inputs: inputs_hooks, outputs: outputs_hooks }
      Class.new(base_class) do
        extensions do
          hooks.each { |key, extensions| public_send(type, key, *extensions) }
        end
      end
    end

    it "puts before hooks above the child in declaration order, last entry first" do
      child_class = child_with_hooks(:before)
      grandchild_class = Class.new(child_class)

      expect(ancestors_below(base_class, grandchild_class)).to eq(
        [
          grandchild_class,
          outputs_hooks[0], outputs_hooks[1], inputs_hooks[0], inputs_hooks[1],
          child_class,
          outputs, root_hook, inputs
        ]
      )
    end

    it "puts after hooks above the child in declaration order, last entry first" do
      child_class = child_with_hooks(:after)
      grandchild_class = Class.new(child_class)

      expect(ancestors_below(base_class, grandchild_class)).to eq(
        [
          grandchild_class,
          outputs_hooks[0], outputs_hooks[1], inputs_hooks[0], inputs_hooks[1],
          child_class,
          outputs, root_hook, inputs
        ]
      )
    end
  end

  context "when a child whose ancestors hold the entries adds before and after hooks to one entry" do
    let(:root_hook) { named_module("root hook") }
    let(:before_hooks) { [named_module("before 1"), named_module("before 2")] }
    let(:after_hooks) { [named_module("after 1"), named_module("after 2")] }

    let(:base_class) do
      dsl = matrix.dsl
      hook = root_hook
      Class.new do
        include dsl

        extensions { before :inputs, hook }
      end
    end

    let(:child_class) do
      hooks = { before: before_hooks, after: after_hooks }
      Class.new(base_class) do
        extensions do
          before :outputs, *hooks[:before]
          after :outputs, *hooks[:after]
        end
      end
    end

    it "puts before hooks above after hooks, both above the child" do
      grandchild_class = Class.new(child_class)

      expect(ancestors_below(base_class, grandchild_class)).to eq(
        [
          grandchild_class,
          before_hooks[0], before_hooks[1], after_hooks[0], after_hooks[1],
          child_class,
          outputs, root_hook, inputs
        ]
      )
    end
  end

  context "when the entry, its hooks and the base class define the same method" do
    let(:log) { [] }
    let(:inputs) { logging_module(:entry) }

    let(:base_class) do
      dsl = matrix.dsl
      calls = log
      before_hooks = [logging_module(:before_1), logging_module(:before_2)]
      after_hooks = [logging_module(:after_1), logging_module(:after_2)]
      Class.new do
        include dsl

        extensions do
          before :inputs, *before_hooks
          after :inputs, *after_hooks
        end

        define_method(:perform) { calls << :base }
      end
    end

    def logging_module(name)
      calls = log
      Module.new do
        define_method(:perform) do
          calls << name
          super()
        end
      end
    end

    it "reaches them through super as before hooks, entry, after hooks, base" do
      Class.new(base_class).new.perform

      expect(log).to eq(%i[before_1 before_2 entry after_1 after_2 base])
    end
  end
end
