# frozen_string_literal: true

RSpec.describe Stroma::Hooks::Collection do
  let(:hooks) { described_class.new }
  let(:first_module) { Module.new }
  let(:second_module) { Module.new }

  describe "#add" do
    it "adds a hook to the collection" do
      hooks.add(:before, :actions, first_module)
      expect(hooks.before(:actions).size).to eq(1)
    end

    it "allows multiple hooks for the same key" do
      hooks.add(:before, :actions, first_module)
      hooks.add(:before, :actions, second_module)
      expect(hooks.before(:actions).size).to eq(2)
    end
  end

  describe "#before" do
    before do
      hooks.add(:before, :actions, first_module)
      hooks.add(:after, :actions, second_module)
      hooks.add(:before, :outputs, second_module)
    end

    it "returns only before hooks for the specified key", :aggregate_failures do
      result = hooks.before(:actions)
      expect(result.size).to eq(1)
      expect(result.first.extension).to eq(first_module)
    end

    it "returns empty array for key without before hooks" do
      expect(hooks.before(:inputs)).to eq([])
    end
  end

  describe "#after" do
    before do
      hooks.add(:before, :actions, first_module)
      hooks.add(:after, :actions, second_module)
    end

    it "returns only after hooks for the specified key", :aggregate_failures do
      result = hooks.after(:actions)
      expect(result.size).to eq(1)
      expect(result.first.extension).to eq(second_module)
    end

    it "returns empty array for key without after hooks" do
      expect(hooks.after(:inputs)).to eq([])
    end
  end

  describe "#empty?" do
    it "returns true for new hooks collection" do
      expect(hooks.empty?).to be(true)
    end

    it "returns false after adding a hook" do
      hooks.add(:before, :actions, first_module)
      expect(hooks.empty?).to be(false)
    end
  end

  describe "#dup" do
    let(:copy) { hooks.dup }

    before do
      hooks.add(:before, :actions, first_module)
      hooks.add(:after, :outputs, second_module)
    end

    it "creates a copy with the same hooks", :aggregate_failures do
      expect(copy.before(:actions).size).to eq(1)
      expect(copy.after(:outputs).size).to eq(1)
    end

    it "creates an independent copy", :aggregate_failures do
      copy.add(:before, :inputs, second_module)
      expect(hooks.before(:inputs)).to be_empty
      expect(copy.before(:inputs).size).to eq(1)
    end
  end

  describe "#clone" do
    it "returns a copy that does not change the original" do
      hooks.add(:before, :actions, first_module)

      hooks.clone.add(:after, :actions, second_module)

      expect(hooks.map(&:extension)).to eq([first_module])
    end
  end

  describe "#size" do
    it "returns 0 for new collection" do
      expect(hooks.size).to eq(0)
    end

    it "returns count of hooks" do
      hooks.add(:before, :actions, first_module)
      hooks.add(:after, :actions, second_module)
      expect(hooks.size).to eq(2)
    end
  end

  describe "#each" do
    before do
      hooks.add(:before, :actions, first_module)
      hooks.add(:after, :outputs, second_module)
    end

    it "yields hooks in the order they were added" do
      expect { |block| hooks.each(&block) }.to yield_successive_args(
        Stroma::Hooks::Hook.new(type: :before, target_key: :actions, extension: first_module),
        Stroma::Hooks::Hook.new(type: :after, target_key: :outputs, extension: second_module)
      )
    end
  end

  describe "#map" do
    it "returns the block's result for each hook" do
      hooks.add(:before, :actions, first_module)
      hooks.add(:after, :outputs, second_module)

      expect(hooks.map(&:target_key)).to eq(%i[actions outputs])
    end
  end

  describe "protected interface" do
    it "does not expose collection publicly" do
      expect { hooks.collection }.to raise_error(NoMethodError)
    end
  end
end
