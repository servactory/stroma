# frozen_string_literal: true

RSpec.describe Stroma::Hooks::Factory do
  let(:hooks) { Stroma::Hooks::Collection.new }
  let(:matrix) do
    Stroma::Matrix.define(:test) do
      register :inputs, Module.new
      register :outputs, Module.new
      register :actions, Module.new
    end
  end
  let(:factory) { described_class.new(hooks, matrix) }
  let(:first_module) { Module.new }
  let(:second_module) { Module.new }

  describe "#before" do
    it "adds a before hook", :aggregate_failures do
      factory.before(:actions, first_module)
      expect(hooks.before(:actions).size).to eq(1)
      expect(hooks.before(:actions).first.extension).to eq(first_module)
    end

    it "adds multiple modules in argument order" do
      factory.before(:actions, first_module, second_module)
      expect(hooks.before(:actions).map(&:extension)).to eq([first_module, second_module])
    end

    it "files a hook given a string key under the registered symbol" do
      factory.before("actions", first_module)
      expect(hooks.before(:actions).map(&:extension)).to eq([first_module])
    end

    [nil, 1, []].each do |key|
      it "raises UnknownHookTarget for the key #{key.inspect}" do
        expect { factory.before(key, first_module) }.to raise_error(
          Stroma::Exceptions::UnknownHookTarget,
          "Unknown hook target #{key.inspect} for :test. Valid: :inputs, :outputs, :actions"
        )
      end
    end

    it "raises InvalidExtension for a class" do
      expect { factory.before(:actions, String) }.to raise_error(
        Stroma::Exceptions::InvalidExtension,
        "Extension for before :actions must be a module, got String (Class)"
      )
    end

    it "raises UnknownHookTarget for unknown key" do
      expect { factory.before(:unknown, first_module) }.to raise_error(
        Stroma::Exceptions::UnknownHookTarget,
        "Unknown hook target :unknown for :test. Valid: :inputs, :outputs, :actions"
      )
    end

    it "leaves the collection empty when the key is unknown", :aggregate_failures do
      expect { factory.before(:unknown, first_module) }.to raise_error(Stroma::Exceptions::UnknownHookTarget)
      expect(hooks).to be_empty
    end
  end

  describe "#after" do
    it "adds an after hook", :aggregate_failures do
      factory.after(:outputs, first_module)
      expect(hooks.after(:outputs).size).to eq(1)
      expect(hooks.after(:outputs).first.extension).to eq(first_module)
    end

    it "adds multiple modules in argument order" do
      factory.after(:outputs, first_module, second_module)
      expect(hooks.after(:outputs).map(&:extension)).to eq([first_module, second_module])
    end

    it "files a hook given a string key under the registered symbol" do
      factory.after("outputs", first_module)
      expect(hooks.after(:outputs).map(&:extension)).to eq([first_module])
    end

    [nil, 1, []].each do |key|
      it "raises UnknownHookTarget for the key #{key.inspect}" do
        expect { factory.after(key, first_module) }.to raise_error(
          Stroma::Exceptions::UnknownHookTarget,
          "Unknown hook target #{key.inspect} for :test. Valid: :inputs, :outputs, :actions"
        )
      end
    end

    it "raises InvalidExtension for a class" do
      expect { factory.after(:outputs, String) }.to raise_error(
        Stroma::Exceptions::InvalidExtension,
        "Extension for after :outputs must be a module, got String (Class)"
      )
    end

    it "raises UnknownHookTarget for unknown key" do
      expect { factory.after(:unknown, first_module) }.to raise_error(
        Stroma::Exceptions::UnknownHookTarget,
        "Unknown hook target :unknown for :test. Valid: :inputs, :outputs, :actions"
      )
    end

    it "leaves the collection empty when the key is unknown", :aggregate_failures do
      expect { factory.after(:unknown, first_module) }.to raise_error(Stroma::Exceptions::UnknownHookTarget)
      expect(hooks).to be_empty
    end
  end
end
