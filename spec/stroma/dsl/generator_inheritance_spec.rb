# frozen_string_literal: true

RSpec.describe Stroma::DSL::Generator do
  let(:inputs) { Module.new }

  let(:matrix) do
    extension = inputs
    Stroma::Matrix.define(:test) { register :inputs, extension }
  end

  let(:base_class) do
    dsl = matrix.dsl
    Class.new { include dsl }
  end

  def ancestors_below(ancestor, descendant)
    descendant.ancestors.take_while { |mod| mod != ancestor }
  end

  describe "settings" do
    it "gives each child its own copy of the parent's settings", :aggregate_failures do
      base_class.stroma.settings[:inputs][:auth][:method_name] = :authorize
      overriding_child = Class.new(base_class)
      extending_child = Class.new(base_class)

      overriding_child.stroma.settings[:inputs][:auth][:method_name] = :admin?
      extending_child.stroma.settings[:inputs][:cache][:ttl] = 60

      expect(base_class.stroma.settings.to_h).to eq({ inputs: { auth: { method_name: :authorize } } })
      expect(overriding_child.stroma.settings.to_h).to eq({ inputs: { auth: { method_name: :admin? } } })
      expect(extending_child.stroma.settings.to_h).to eq(
        { inputs: { auth: { method_name: :authorize }, cache: { ttl: 60 } } }
      )
    end

    it "lets an inherited extension read the settings of the class it is called on" do
      auth = Module.new do
        def role
          self.class.stroma.settings[:inputs][:auth][:role]
        end
      end
      base_class.class_eval { extensions { before :inputs, auth } }
      base_class.stroma.settings[:inputs][:auth][:role] = :user
      user_class = Class.new(base_class)
      admin_class = Class.new(base_class)
      admin_class.stroma.settings[:inputs][:auth][:role] = :admin

      expect([user_class.new.role, admin_class.new.role]).to eq(%i[user admin])
    end

    it "gives a child the very class its parent stored" do
      error_class = Class.new(StandardError)
      base_class.stroma.settings[:inputs][:auth][:error_class] = error_class
      child = Class.new(base_class)

      expect(child.stroma.settings[:inputs][:auth][:error_class]).to be(error_class)
    end

    it "creates a child when settings hold a value that cannot be copied" do
      queue = Queue.new
      base_class.stroma.settings[:inputs][:audit][:queue] = queue
      child = Class.new(base_class)

      expect(child.stroma.settings[:inputs][:audit][:queue]).to be(queue)
    end

    it "keeps items a child appends to an inherited array out of the parent", :aggregate_failures do
      (base_class.stroma.settings[:inputs][:auth][:roles] ||= []) << :user
      child = Class.new(base_class)
      (child.stroma.settings[:inputs][:auth][:roles] ||= []) << :admin

      expect(base_class.stroma.settings[:inputs][:auth][:roles]).to eq([:user])
      expect(child.stroma.settings[:inputs][:auth][:roles]).to eq(%i[user admin])
    end
  end

  describe "hooks" do
    it "applies hooks declared with string keys to a child" do
      before_hook = Module.new
      after_hook = Module.new
      base_class.class_eval do
        extensions do
          before "inputs", before_hook
          after "inputs", after_hook
        end
      end

      child = Class.new(base_class)

      expect(ancestors_below(base_class, child)).to eq([child, before_hook, inputs, after_hook])
    end

    it "applies a hook that is an instance of a Module subclass" do
      hook = Class.new(Module).new
      base_class.class_eval { extensions { before :inputs, hook } }
      child = Class.new(base_class)

      expect(ancestors_below(base_class, child)).to eq([child, hook, inputs])
    end

    it "applies a hook declared after a child was created to later children only", :aggregate_failures do
      late_hook = Module.new
      existing_child = Class.new(base_class)

      base_class.class_eval { extensions { before :inputs, late_hook } }
      grandchild = Class.new(existing_child)
      later_child = Class.new(base_class)

      expect(ancestors_below(base_class, existing_child)).to eq([existing_child])
      expect(ancestors_below(base_class, grandchild)).to eq([grandchild, existing_child])
      expect(ancestors_below(base_class, later_child)).to eq([later_child, late_hook, inputs])
    end
  end

  describe "copies of a class" do
    %i[dup clone].each do |copy_method|
      it "applies a hook added to a copy made with #{copy_method} only to children of the copy", :aggregate_failures do
        original_hook = Module.new
        copy_hook = Module.new
        base_class.class_eval { extensions { before :inputs, original_hook } }
        copy = base_class.public_send(copy_method)
        copy.class_eval { extensions { after :inputs, copy_hook } }

        child = Class.new(base_class)
        copy_child = Class.new(copy)

        expect(ancestors_below(base_class, child)).to eq([child, original_hook, inputs])
        expect(ancestors_below(copy, copy_child)).to eq([copy_child, original_hook, inputs, copy_hook])
      end
    end
  end

  describe "two matrices with the same key" do
    let(:other_inputs) { Module.new }
    let(:hook) { Module.new }
    let(:other_hook) { Module.new }

    let(:other_base_class) do
      extension = other_inputs
      other_matrix = Stroma::Matrix.define(:other) { register :inputs, extension }
      Class.new { include other_matrix.dsl }
    end

    before do
      { base_class => hook, other_base_class => other_hook }.each do |service_class, extension|
        service_class.class_eval { extensions { before :inputs, extension } }
      end
    end

    it "gives a child only the entry and hooks of its own matrix", :aggregate_failures do
      child = Class.new(base_class)
      other_child = Class.new(other_base_class)

      expect(ancestors_below(base_class, child)).to eq([child, hook, inputs])
      expect(ancestors_below(other_base_class, other_child)).to eq([other_child, other_hook, other_inputs])
    end

    it "keeps settings under that key separate", :aggregate_failures do
      base_class.stroma.settings[:inputs][:auth][:role] = :user
      other_base_class.stroma.settings[:inputs][:auth][:role] = :admin

      expect(base_class.stroma.settings.to_h).to eq({ inputs: { auth: { role: :user } } })
      expect(other_base_class.stroma.settings.to_h).to eq({ inputs: { auth: { role: :admin } } })
    end
  end
end
