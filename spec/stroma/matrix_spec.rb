# frozen_string_literal: true

RSpec.describe Stroma::Matrix do
  describe ".define" do
    it "creates a frozen matrix with name", :aggregate_failures do
      matrix = described_class.define(:test) do
        register :inputs, Module.new
      end

      expect(matrix.name).to eq(:test)
      expect(matrix).to be_frozen
    end

    it "creates a matrix without entries when no block is given" do
      expect(described_class.define(:test).keys).to eq([])
    end
  end

  describe "#initialize" do
    it "converts a string name to a symbol" do
      expect(described_class.new("test").name).to eq(:test)
    end

    it "creates a frozen matrix with name", :aggregate_failures do
      matrix = described_class.new(:test) do
        register :inputs, Module.new
      end

      expect(matrix.name).to eq(:test)
      expect(matrix).to be_frozen
    end

    it "finalizes registry automatically", :aggregate_failures do
      matrix = described_class.new(:test) do
        register :inputs, Module.new
      end

      expect(matrix.registry).to be_a(Stroma::Registry)
      expect(matrix.keys).to eq([:inputs])
    end
  end

  describe "#register" do
    it "delegates to registry" do
      matrix = described_class.new(:test) do
        register :inputs, Module.new
        register :outputs, Module.new
      end

      expect(matrix.keys).to eq(%i[inputs outputs])
    end
  end

  describe "#dsl" do
    let(:matrix) do
      described_class.new(:test) do
        register :inputs, Module.new
      end
    end

    it "returns a module" do
      expect(matrix.dsl).to be_a(Module)
    end

    it "returns the same module on subsequent access" do
      first = matrix.dsl
      second = matrix.dsl
      expect(first).to be(second)
    end
  end

  describe "isolation" do
    let(:matrix_a) do
      described_class.new(:lib_a) do
        register :inputs, Module.new
        register :outputs, Module.new
      end
    end

    let(:matrix_b) do
      described_class.new(:lib_b) do
        register :inputs, Module.new
        register :events, Module.new
      end
    end

    it "has independent registries", :aggregate_failures do
      expect(matrix_a.keys).to eq(%i[inputs outputs])
      expect(matrix_b.keys).to eq(%i[inputs events])
    end

    it "allows same keys in different matrices" do
      expect do
        matrix_a
        matrix_b
      end.not_to raise_error
    end
  end
end
