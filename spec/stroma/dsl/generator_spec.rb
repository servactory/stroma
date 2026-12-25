# frozen_string_literal: true

RSpec.describe Stroma::DSL::Generator do
  let(:inputs_dsl) { Module.new }
  let(:outputs_dsl) { Module.new }

  let(:matrix) do
    inputs = inputs_dsl
    outputs = outputs_dsl
    Stroma::Matrix.define(:test) do
      register :inputs, inputs
      register :outputs, outputs
    end
  end

  describe ".call" do
    let(:dsl_module) { described_class.call(matrix) }

    it "returns a module" do
      expect(dsl_module).to be_a(Module)
    end

    it "stores matrix reference" do
      expect(dsl_module.stroma_matrix).to eq(matrix)
    end

    describe "module labeling" do
      it "labels DSL module with matrix name", :aggregate_failures do
        expect(dsl_module.inspect).to eq("Stroma::DSL(test)")
        expect(dsl_module.to_s).to eq("Stroma::DSL(test)")
      end

      it "labels ClassMethods with matrix name", :aggregate_failures do
        class_methods = dsl_module.const_get(:ClassMethods)
        expect(class_methods.inspect).to include("Stroma::DSL(test)")
        expect(class_methods.inspect).to include("ClassMethods")
      end

      it "names the module" do
        expect(dsl_module.name).to eq("Stroma::DSL(test)")
      end
    end
  end

  describe "generated module" do
    let(:base_class) do
      mtx = matrix
      Class.new { include mtx.dsl }
    end

    it "extends class with ClassMethods", :aggregate_failures do
      expect(base_class).to respond_to(:stroma)
      expect(base_class).to respond_to(:stroma_matrix)
      expect(base_class).to respond_to(:inherited)
    end

    it "does not include entry modules in base ancestors", :aggregate_failures do
      expect(base_class.ancestors).not_to include(inputs_dsl)
      expect(base_class.ancestors).not_to include(outputs_dsl)
    end

    it "creates stroma state" do
      expect(base_class.stroma).to be_a(Stroma::State)
    end

    it "stores matrix reference on class" do
      expect(base_class.stroma_matrix).to eq(matrix)
    end
  end

  describe "entry included callback" do
    let(:calls) { [] }
    let(:inputs_dsl) { entry_logging_included(:inputs) }
    let(:outputs_dsl) { entry_logging_included(:outputs) }

    def entry_logging_included(name)
      log = calls
      Module.new do
        define_singleton_method(:included) { |base| log << [name, base] }
      end
    end

    it "runs on the base class once per entry in registration order" do
      dsl = matrix.dsl
      base_class = Class.new { include dsl }

      expect(calls).to eq([[:inputs, base_class], [:outputs, base_class]])
    end

    it "runs again when the class includes the matrix again" do
      dsl = matrix.dsl
      base_class = Class.new { include dsl }
      calls.clear

      base_class.include(dsl)

      expect(calls).to eq([[:inputs, base_class], [:outputs, base_class]])
    end

    it "runs on each class that first receives the entries and not on its descendants" do
      dsl = matrix.dsl
      base_class = Class.new { include dsl }
      base_class.class_eval { extensions { before :inputs, Module.new } }
      first_child = Class.new(base_class) { extensions { before :outputs, Module.new } }
      second_child = Class.new(base_class)
      Class.new(first_child)

      expect(calls).to eq(
        [
          [:inputs, base_class], [:outputs, base_class],
          [:inputs, first_child], [:outputs, first_child],
          [:inputs, second_child], [:outputs, second_child]
        ]
      )
    end

    context "when the callback uses the matrix and the settings of the base class" do
      let(:inputs_dsl) do
        Module.new do
          def self.included(base)
            base.stroma.settings[:inputs][:entry][:matrix_name] = base.stroma_matrix.name
          end
        end
      end

      let(:outputs_dsl) { Module.new }

      it "finds both ready and keeps what it wrote" do
        dsl = matrix.dsl
        base_class = Class.new { include dsl }

        expect(base_class.stroma.settings.to_h).to eq({ inputs: { entry: { matrix_name: :test } } })
      end
    end
  end

  describe ".extensions" do
    let(:base_class) do
      dsl = matrix.dsl
      Class.new { include dsl }
    end

    let(:hook) { Module.new }

    it "is private" do
      expect { base_class.extensions }.to raise_error(NoMethodError, /private method/)
    end

    it "keeps the hooks of the first block when called again" do
      first_hook = hook
      second_hook = Module.new

      base_class.class_eval do
        extensions { before :inputs, first_hook }
        extensions { before :inputs, second_hook }
      end

      expect(base_class.stroma.hooks.before(:inputs).map(&:extension)).to eq([first_hook, second_hook])
    end

    it "does not apply hooks to the class that declares them" do
      before_hook = hook
      after_hook = Module.new

      base_class.class_eval do
        extensions do
          before :inputs, before_hook
          after :inputs, after_hook
        end
      end

      expect(base_class.ancestors - Object.ancestors).to eq([base_class, matrix.dsl])
    end

    it "runs a hook once when a child declares its parent's hook again" do
      log = []
      logging_hook = Module.new do
        define_method(:perform) do
          log << :hook
          super()
        end
      end
      base_class.define_method(:perform) { log << :base }
      base_class.class_eval { extensions { before :inputs, logging_hook } }
      child_class = Class.new(base_class) { extensions { before :inputs, logging_hook } }

      Class.new(child_class).new.perform

      expect(log).to eq(%i[hook base])
    end
  end

  describe ".inherited" do
    it "calls the inherited callback of the superclass" do
      log = []
      dsl = matrix.dsl
      superclass = Class.new { define_singleton_method(:inherited) { |child| log << child } }
      base_class = Class.new(superclass) { include dsl }
      child_class = Class.new(base_class)

      expect(log).to eq([base_class, child_class])
    end

    it "keeps settings that a hook's included callback writes to the child" do
      dsl = matrix.dsl
      hook = Module.new do
        def self.included(base)
          base.stroma.settings[:inputs][:auth][:enabled] = true
        end
      end
      base_class = Class.new do
        include dsl

        extensions { before :inputs, hook }
      end

      expect(Class.new(base_class).stroma.settings.to_h).to eq({ inputs: { auth: { enabled: true } } })
    end
  end

  describe "inheritance" do
    let(:extension_module) do
      Module.new do
        def self.included(base)
          base.define_singleton_method(:extension_method) { :extension_result }
        end
      end
    end

    let(:base_class) do
      mtx = matrix
      ext = extension_module
      Class.new do
        include mtx.dsl

        extensions do
          before :inputs, ext
        end
      end
    end

    let(:child_class) { Class.new(base_class) }

    it "includes entry modules in child via interleaving", :aggregate_failures do
      expect(child_class.ancestors).to include(inputs_dsl)
      expect(child_class.ancestors).to include(outputs_dsl)
    end

    it "applies hooks to child class" do
      expect(child_class.ancestors).to include(extension_module)
    end

    it "positions hook adjacent to its target entry in child" do
      ancestors = child_class.ancestors
      expect(ancestors.index(extension_module)).to be < ancestors.index(inputs_dsl)
    end

    it "propagates extension callback to child", :aggregate_failures do
      expect(child_class).to respond_to(:extension_method)
      expect(child_class.extension_method).to eq(:extension_result)
    end

    it "copies stroma state to child", :aggregate_failures do
      expect(child_class.stroma).not_to eq(base_class.stroma)
      expect(child_class.stroma).to be_a(Stroma::State)
    end

    it "preserves matrix reference" do
      expect(child_class.stroma_matrix).to eq(matrix)
    end
  end

  describe "multi-level inheritance" do
    let(:base_class) do
      mtx = matrix
      Class.new { include mtx.dsl }
    end

    context "with hooks at one level" do
      let(:auth_module) do
        Module.new do
          def self.included(base)
            base.define_singleton_method(:auth_configured) { true }
          end
        end
      end

      let(:mid_class) do
        base = base_class
        auth = auth_module
        Class.new(base) do
          extensions do
            before :inputs, auth
          end
        end
      end

      let(:leaf_class) { Class.new(mid_class) }

      it "does not include entries in base", :aggregate_failures do
        expect(base_class.ancestors).not_to include(inputs_dsl)
        expect(base_class.ancestors).not_to include(outputs_dsl)
      end

      it "does not include entries in mid class", :aggregate_failures do
        expect(mid_class.ancestors).not_to include(inputs_dsl)
        expect(mid_class.ancestors).not_to include(outputs_dsl)
      end

      it "interleaves entries with hooks in leaf class", :aggregate_failures do
        ancestors = leaf_class.ancestors

        expect(ancestors).to include(inputs_dsl, outputs_dsl, auth_module)
        expect(ancestors.index(auth_module)).to be < ancestors.index(inputs_dsl)
      end

      it "propagates hook callbacks to leaf" do
        expect(leaf_class).to respond_to(:auth_configured)
      end
    end

    context "with hooks at every level" do
      let(:auth_module) { Module.new }
      let(:logging_module) { Module.new }

      let(:mid_class) do
        base = base_class
        auth = auth_module
        Class.new(base) do
          extensions do
            before :inputs, auth
          end
        end
      end

      let(:leaf_class) do
        mid = mid_class
        logging = logging_module
        Class.new(mid) do
          extensions do
            after :inputs, logging
          end
        end
      end

      it "includes hooks and entries from all levels", :aggregate_failures do
        ancestors = Class.new(leaf_class).ancestors
        expect(ancestors).to include(auth_module, logging_module, inputs_dsl, outputs_dsl)
      end

      it "positions before hook above entry in MRO" do
        ancestors = Class.new(leaf_class).ancestors
        expect(ancestors.index(auth_module)).to be < ancestors.index(inputs_dsl)
      end
    end

    context "when grandchild has no own hooks" do
      let(:auth_module) { Module.new }

      let(:mid_class) do
        base = base_class
        auth = auth_module
        Class.new(base) do
          extensions do
            before :inputs, auth
          end
        end
      end

      let(:child_class) { Class.new(mid_class) }
      let(:grandchild) { Class.new(child_class) }

      it "propagates entries and hooks to grandchild", :aggregate_failures do
        expect(grandchild.ancestors).to include(inputs_dsl)
        expect(grandchild.ancestors).to include(outputs_dsl)
        expect(grandchild.ancestors).to include(auth_module)
      end
    end
  end

  describe "repeated include" do
    let(:first_hook) { Module.new }
    let(:second_hook) { Module.new }

    let(:base_class) do
      dsl = matrix.dsl
      hook = first_hook
      Class.new do
        include dsl

        extensions { before :inputs, hook }
        stroma.settings[:inputs][:auth][:role] = :user
      end
    end

    def declare_hook(target, key, hook)
      target.class_eval { extensions { before key, hook } }
    end

    context "when a class includes the same matrix" do
      before { base_class.include(matrix.dsl) }

      it "keeps its hooks" do
        expect(Class.new(base_class).ancestors).to include(first_hook)
      end

      it "keeps its settings" do
        expect(base_class.stroma.settings.to_h).to eq({ inputs: { auth: { role: :user } } })
      end

      it "applies hooks declared afterwards" do
        declare_hook(base_class, :outputs, second_hook)

        expect(Class.new(base_class).ancestors).to include(second_hook)
      end
    end

    context "when a subclass includes the matrix of its parent" do
      let(:child_class) { Class.new(base_class) }

      before { child_class.include(matrix.dsl) }

      it "keeps the inherited hooks" do
        expect(child_class.stroma.hooks.map(&:extension)).to eq([first_hook])
      end

      it "keeps the inherited settings" do
        expect(child_class.stroma.settings.to_h).to eq({ inputs: { auth: { role: :user } } })
      end

      it "leaves the parent without the hooks and settings added to the subclass", :aggregate_failures do
        declare_hook(child_class, :outputs, second_hook)
        child_class.stroma.settings[:inputs][:auth][:role] = :admin

        expect(base_class.stroma.hooks.map(&:extension)).to eq([first_hook])
        expect(base_class.stroma.settings.to_h).to eq({ inputs: { auth: { role: :user } } })
      end
    end

    context "when a class includes another matrix" do
      let(:events_dsl) { Module.new }

      let(:other_matrix) do
        events = events_dsl
        Stroma::Matrix.define(:other) { register :events, events }
      end

      before { base_class.include(other_matrix.dsl) }

      it "starts with no hooks and no settings", :aggregate_failures do
        expect(base_class.stroma.hooks).to be_empty
        expect(base_class.stroma.settings).to be_empty
      end

      it "applies hooks declared for the keys of that matrix" do
        declare_hook(base_class, :events, second_hook)
        child_class = Class.new(base_class)

        expect(child_class.ancestors.take_while { |mod| mod != base_class })
          .to eq([child_class, second_hook, events_dsl])
      end
    end
  end

  describe "class copy" do
    let(:original_hook) { Module.new }
    let(:added_hook) { Module.new }

    let(:original) do
      dsl = matrix.dsl
      hook = original_hook
      Class.new do
        include dsl

        extensions { before :inputs, hook }
        stroma.settings[:inputs][:auth][:role] = :user
      end
    end

    def add_hook_and_setting(target)
      hook = added_hook
      target.class_eval do
        extensions { before :outputs, hook }
        stroma.settings[:inputs][:auth][:role] = :admin
      end
    end

    %i[dup clone].each do |copy_method|
      context "when made with #{copy_method}" do
        let(:copy) { original.public_send(copy_method) }

        it "starts with the hooks and settings of the original", :aggregate_failures do
          expect(copy.stroma.hooks.map(&:extension)).to eq([original_hook])
          expect(copy.stroma.settings.to_h).to eq({ inputs: { auth: { role: :user } } })
        end

        it "leaves the original without the hooks and settings added to the copy", :aggregate_failures do
          add_hook_and_setting(copy)

          expect(original.stroma.hooks.map(&:extension)).to eq([original_hook])
          expect(original.stroma.settings.to_h).to eq({ inputs: { auth: { role: :user } } })
        end

        it "does not receive the hooks and settings added to the original afterwards", :aggregate_failures do
          copy
          add_hook_and_setting(original)

          expect(copy.stroma.hooks.map(&:extension)).to eq([original_hook])
          expect(copy.stroma.settings.to_h).to eq({ inputs: { auth: { role: :user } } })
        end

        it "leaves an original without hooks and settings empty when the copy includes the matrix again",
           :aggregate_failures do
          dsl = matrix.dsl
          empty_original = Class.new { include dsl }
          copy_of_empty = empty_original.public_send(copy_method)
          copy_of_empty.include(dsl)
          add_hook_and_setting(copy_of_empty)

          expect(empty_original.stroma.hooks).to be_empty
          expect(empty_original.stroma.settings).to be_empty
        end
      end
    end
  end

  describe "inheritance isolation" do
    let(:extension_module) { Module.new }

    let(:base_class) do
      mtx = matrix
      ext = extension_module
      Class.new do
        include mtx.dsl

        extensions do
          before :inputs, ext
        end
      end
    end

    let(:child_class) { Class.new(base_class) }

    it "child modifications do not affect base", :aggregate_failures do
      child_extension = Module.new

      child_class.class_eval do
        extensions do
          after :outputs, child_extension
        end
      end

      expect(base_class.stroma.hooks.after(:outputs)).to be_empty
      expect(child_class.stroma.hooks.after(:outputs)).not_to be_empty
    end

    it "child inherits base hooks", :aggregate_failures do
      expect(child_class.stroma.hooks.before(:inputs).size).to eq(1)
      expect(child_class.ancestors).to include(extension_module)
    end

    it "base modifications after child creation do not affect child" do
      child_before_count = child_class.stroma.hooks.before(:outputs).size
      new_extension = Module.new

      base_class.class_eval do
        extensions do
          before :outputs, new_extension
        end
      end

      expect(child_class.stroma.hooks.before(:outputs).size).to eq(child_before_count)
    end
  end
end
