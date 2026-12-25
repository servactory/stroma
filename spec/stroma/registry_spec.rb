# frozen_string_literal: true

RSpec.describe Stroma::Registry do
  describe "#initialize" do
    it "creates registry with matrix name" do
      registry = described_class.new(:test)
      expect(registry.matrix_name).to eq(:test)
    end

    it "converts a string matrix name to a symbol" do
      expect(described_class.new("test").matrix_name).to eq(:test)
    end
  end

  describe "#register" do
    let(:registry) { described_class.new(:test) }

    it "adds entry to registry" do
      extension = Module.new
      registry.register(:inputs, extension)
      registry.finalize!

      expect(registry.keys).to eq([:inputs])
    end

    it "raises KeyAlreadyRegistered for duplicate key" do
      registry.register(:inputs, Module.new)

      expect { registry.register(:inputs, Module.new) }.to raise_error(
        Stroma::Exceptions::KeyAlreadyRegistered,
        "Key :inputs already registered in :test"
      )
    end

    it "raises KeyAlreadyRegistered when a string key repeats a symbol key" do
      registry.register(:inputs, Module.new)

      expect { registry.register("inputs", Module.new) }.to raise_error(Stroma::Exceptions::KeyAlreadyRegistered)
    end

    it "raises KeyAlreadyRegistered when a symbol key repeats a string key" do
      registry.register("inputs", Module.new)

      expect { registry.register(:inputs, Module.new) }.to raise_error(Stroma::Exceptions::KeyAlreadyRegistered)
    end

    { "nil" => nil, "an array of modules" => [Module.new], "an instance" => Object.new }.each do |name, extension|
      it "raises InvalidExtension for #{name}" do
        expect { registry.register(:inputs, extension) }.to raise_error(
          Stroma::Exceptions::InvalidExtension,
          "Extension for :inputs in :test must be a module, got #{extension.inspect} (#{extension.class})"
        )
      end
    end

    it "accepts a class" do
      extension = Class.new
      registry.register(:inputs, extension)
      registry.finalize!

      expect(registry.entries.map(&:extension)).to eq([extension])
    end

    it "raises RegistryFrozen when finalized" do
      registry.finalize!

      expect { registry.register(:test, Module.new) }.to raise_error(
        Stroma::Exceptions::RegistryFrozen,
        "Registry for :test is finalized"
      )
    end
  end

  describe "#finalize!" do
    let(:registry) { described_class.new(:test) }

    it "keeps the keys when called again" do
      registry.register(:inputs, Module.new)
      registry.finalize!

      registry.finalize!

      expect(registry.keys).to eq([:inputs])
    end

    it "freezes entries" do
      registry.register(:inputs, Module.new)
      registry.finalize!

      expect(registry.entries).to be_frozen
    end

    it "freezes keys" do
      registry.register(:inputs, Module.new)
      registry.finalize!

      expect(registry.keys).to be_frozen
    end
  end

  describe "#entries" do
    let(:registry) { described_class.new(:test) }

    it "raises RegistryNotFinalized before finalize" do
      registry.register(:inputs, Module.new)

      expect { registry.entries }.to raise_error(
        Stroma::Exceptions::RegistryNotFinalized,
        "Registry for :test not finalized"
      )
    end

    it "returns entries after finalize", :aggregate_failures do
      extension = Module.new
      registry.register(:inputs, extension)
      registry.finalize!

      expect(registry.entries.first.key).to eq(:inputs)
      expect(registry.entries.first.extension).to eq(extension)
    end
  end

  describe "#keys" do
    let(:registry) { described_class.new(:test) }

    it "raises RegistryNotFinalized before finalize" do
      expect { registry.keys }.to raise_error(Stroma::Exceptions::RegistryNotFinalized)
    end

    it "returns all registered keys" do
      registry.register(:inputs, Module.new)
      registry.register(:outputs, Module.new)
      registry.finalize!

      expect(registry.keys).to eq(%i[inputs outputs])
    end
  end

  describe "#key?" do
    let(:registry) { described_class.new(:test) }

    before do
      registry.register(:inputs, Module.new)
      registry.finalize!
    end

    it "raises RegistryNotFinalized before finalize" do
      open_registry = described_class.new(:test)

      expect { open_registry.key?(:inputs) }.to raise_error(Stroma::Exceptions::RegistryNotFinalized)
    end

    it "returns true for registered key" do
      expect(registry.key?(:inputs)).to be(true)
    end

    it "returns true for a registered key given as a string" do
      expect(registry.key?("inputs")).to be(true)
    end

    it "returns false for unregistered key" do
      expect(registry.key?(:unknown)).to be(false)
    end
  end
end
