# frozen_string_literal: true

require "delegate"

RSpec.describe Stroma::Settings::Setting do
  let(:setting) { described_class.new }

  describe "#[] and #[]=" do
    it "stores and retrieves values" do
      setting[:method_name] = :authorize
      expect(setting[:method_name]).to eq(:authorize)
    end

    it "returns nil for non-existent keys" do
      expect(setting[:unknown]).to be_nil
    end

    it "stores complex values" do
      setting[:options] = { enabled: true, timeout: 30 }
      expect(setting[:options]).to eq({ enabled: true, timeout: 30 })
    end

    it "returns the stored value itself, so in-place changes accumulate" do
      (setting[:list] ||= []) << 1
      setting[:list] << 2

      expect(setting[:list]).to eq([1, 2])
    end
  end

  describe "#key?" do
    it "returns false for non-existent key" do
      expect(setting.key?(:unknown)).to be(false)
    end

    it "returns true for existing key" do
      setting[:method_name] = :authorize
      expect(setting.key?(:method_name)).to be(true)
    end
  end

  describe "#keys" do
    it "returns empty array for new setting" do
      expect(setting.keys).to eq([])
    end

    it "returns all keys" do
      setting[:method_name] = :authorize
      setting[:enabled] = true
      expect(setting.keys).to contain_exactly(:method_name, :enabled)
    end
  end

  describe "#empty?" do
    it "returns true for new setting" do
      expect(setting.empty?).to be(true)
    end

    it "returns false after adding a value" do
      setting[:key] = :value
      expect(setting.empty?).to be(false)
    end
  end

  describe "#size" do
    it "returns 0 for new setting" do
      expect(setting.size).to eq(0)
    end

    it "returns count of keys" do
      setting[:a] = 1
      setting[:b] = 2
      expect(setting.size).to eq(2)
    end
  end

  describe "#to_h" do
    it "returns empty hash for new setting" do
      expect(setting.to_h).to eq({})
    end

    it "returns hash with all values" do
      setting[:method_name] = :authorize
      setting[:enabled] = true
      expect(setting.to_h).to eq({ method_name: :authorize, enabled: true })
    end

    it "returns a copy, not the original" do
      setting[:key] = :value
      result = setting.to_h
      result[:new_key] = :new_value
      expect(setting.key?(:new_key)).to be(false)
    end

    it "copies nested hashes" do
      setting[:options] = { enabled: true }

      setting.to_h[:options][:enabled] = false

      expect(setting[:options]).to eq({ enabled: true })
    end

    it "returns the stored class itself" do
      setting[:error_class] = ArgumentError

      expect(setting.to_h[:error_class]).to be(ArgumentError)
    end
  end

  describe "#fetch" do
    before do
      setting[:existing] = :value
    end

    it "returns value for existing key" do
      expect(setting.fetch(:existing)).to eq(:value)
    end

    it "returns default for non-existent key" do
      expect(setting.fetch(:unknown, :default)).to eq(:default)
    end

    it "yields block for non-existent key" do
      result = setting.fetch(:unknown) { |key| "no #{key}" }
      expect(result).to eq("no unknown")
    end

    it "raises KeyError when key not found and no default" do
      expect { setting.fetch(:unknown) }.to raise_error(KeyError)
    end

    it "returns a value stored under a string key" do
      setting["name"] = :value

      expect(setting.fetch("name", :default)).to eq(:value)
    end

    it "returns a value stored under a symbol for the matching string" do
      expect(setting.fetch("existing")).to eq(:value)
    end

    it "returns a value stored under a key that cannot become a symbol" do
      setting[1] = :value

      expect(setting.fetch(1)).to eq(:value)
    end

    it "returns default for a missing key that cannot become a symbol" do
      expect(setting.fetch(1, :default)).to eq(:default)
    end
  end

  describe "#each" do
    it "yields each key-value pair" do
      setting[:a] = 1
      setting[:b] = 2

      expect { |block| setting.each(&block) }.to yield_successive_args([:a, 1], [:b, 2])
    end
  end

  describe "#map" do
    it "passes each key-value pair to the block" do
      setting[:a] = 1
      setting[:b] = 2
      pairs = setting.map { |k, v| [k, v] }
      expect(pairs).to contain_exactly([:a, 1], [:b, 2])
    end
  end

  describe "#dup" do
    let(:copy) { setting.dup }

    before do
      setting[:method_name] = :authorize
      setting[:options] = { enabled: true }
    end

    it "creates a copy with the same values", :aggregate_failures do
      expect(copy[:method_name]).to eq(:authorize)
      expect(copy[:options]).to eq({ enabled: true })
    end

    it "creates an independent copy", :aggregate_failures do
      copy[:new_key] = :new_value
      expect(setting.key?(:new_key)).to be(false)
    end

    it "deep copies nested hashes" do
      copy[:options][:enabled] = false
      expect(setting[:options][:enabled]).to be(true)
    end

    it "deep copies hashes inside nested hashes" do
      setting[:options] = { retry: { limit: 3 } }

      copy[:options][:retry][:limit] = 5

      expect(setting[:options]).to eq({ retry: { limit: 3 } })
    end

    it "copies strings" do
      setting[:queue] = +"default"

      copy[:queue] << "_low"

      expect(setting[:queue]).to eq("default")
    end

    it "deep copies nested arrays" do
      setting[:list] = [1, [2, 3]]
      copy = setting.dup
      copy[:list][1][0] = 99
      expect(setting[:list][1][0]).to eq(2)
    end

    it "keeps the same class and module", :aggregate_failures do
      setting[:error_class] = ArgumentError
      setting[:mixin] = Comparable

      expect(copy[:error_class]).to be(ArgumentError)
      expect(copy[:mixin]).to be(Comparable)
    end

    it "keeps the same class inside an array and a hash", :aggregate_failures do
      setting[:rescue_from] = [ArgumentError]
      setting[:handlers] = { error: ArgumentError }

      expect(copy[:rescue_from].first).to be(ArgumentError)
      expect(copy[:handlers][:error]).to be(ArgumentError)
    end

    it "keeps the same class when its dup raises" do
      model = Class.new { def self.dup = raise("cannot copy a model") }
      setting[:model] = model

      expect(copy[:model]).to be(model)
    end

    it "shares a queue, a sized queue and a condition variable", :aggregate_failures do
      queue = Queue.new
      sized_queue = SizedQueue.new(1)
      condition = ConditionVariable.new
      setting[:queue] = queue
      setting[:sized_queue] = sized_queue
      setting[:condition] = condition

      expect(copy[:queue]).to be(queue)
      expect(copy[:sized_queue]).to be(sized_queue)
      expect(copy[:condition]).to be(condition)
    end

    it "shares a thread and a ractor", :aggregate_failures do
      setting[:thread] = Thread.current
      setting[:ractor] = Ractor.current

      expect(copy[:thread]).to be(Thread.current)
      expect(copy[:ractor]).to be(Ractor.current)
    end

    it "shares a method and an unbound method", :aggregate_failures do
      handler = "stroma".method(:upcase)
      unbound_handler = String.instance_method(:upcase)
      setting[:handler] = handler
      setting[:unbound_handler] = unbound_handler

      expect(copy[:handler]).to be(handler)
      expect(copy[:unbound_handler]).to be(unbound_handler)
    end

    it "shares an encoding" do
      setting[:encoding] = Encoding::UTF_8

      expect(copy[:encoding]).to be(Encoding::UTF_8)
    end

    it "shares a singleton instance" do
      store = Class.new { include Singleton }.instance
      setting[:store] = store

      expect(copy[:store]).to be(store)
    end

    it "shares a singleton instance that is a hash" do
      store = Class.new(Hash) { include Singleton }.instance
      setting[:store] = store

      expect(copy[:store]).to be(store)
    end

    it "keeps the values of a singleton instance that is a hash" do
      options = { enabled: true }
      store = Class.new(Hash) { include Singleton }.instance
      store[:options] = options
      setting[:store] = store

      setting.dup

      expect(store[:options]).to be(options)
    end

    it "shares an object that has no dup method" do
      connection = Class.new { undef_method :dup }.new
      setting[:connection] = connection

      expect(copy[:connection]).to be(connection)
    end

    it "copies a delegator together with its target" do
      setting[:list] = SimpleDelegator.new([1])

      copy[:list] << 2

      expect(setting[:list]).to eq([1])
    end

    it "keeps the default block of a nested hash", :aggregate_failures do
      setting[:groups] = Hash.new { |hash, key| hash[key] = [] }

      copy[:groups][:admins] << :alice

      expect(copy[:groups]).to eq({ admins: [:alice] })
      expect(setting[:groups]).to be_empty
    end

    it "copies the default of a nested hash", :aggregate_failures do
      default = [:guest]
      setting[:groups] = Hash.new(default)

      copy[:groups].default << :alice

      expect(copy[:groups][:unknown]).to eq(%i[guest alice])
      expect(setting[:groups][:unknown]).to eq([:guest])
    end

    it "keeps the class of Hash and Array subclasses", :aggregate_failures do
      hash_class = Class.new(Hash)
      array_class = Class.new(Array)
      setting[:options] = hash_class.new
      setting[:list] = array_class.new

      expect(copy[:options]).to be_an_instance_of(hash_class)
      expect(copy[:list]).to be_an_instance_of(array_class)
    end

    it "copies only the outer level of a set and a struct", :aggregate_failures do
      list = [1]
      setting[:set] = Set[list]
      setting[:struct] = Struct.new(:list, :limit).new(list, 1)

      copy[:set] << [2]
      copy[:struct].limit = 2

      expect(setting[:set]).to eq(Set[[1]])
      expect(setting[:struct].limit).to eq(1)
      expect(copy[:set].first).to be(list)
      expect(copy[:struct].list).to be(list)
    end

    it "makes mutable copies of a frozen array, hash and string", :aggregate_failures do
      setting[:list] = [1].freeze
      setting[:options] = { retries: 1 }.freeze
      setting[:queue] = "default"

      expect(copy[:list]).not_to be_frozen
      expect(copy[:options]).not_to be_frozen
      expect(copy[:queue]).not_to be_frozen
    end

    it "raises the error a value hits while copying itself" do
      setting[:broken] = Class.new { def initialize_copy(_original) = nil.missing_method }.new

      expect { copy }.to raise_error(NoMethodError, /missing_method/)
    end

    it "raises NoMethodError when a value fails to copy a queue it holds" do
      setting[:worker] = Class.new do
        def initialize = @jobs = Queue.new
        def initialize_copy(_original) = @jobs = @jobs.dup
      end.new

      expect { copy }.to raise_error(NoMethodError, /initialize_copy/)
    end

    it "raises TypeError when a value raises it while copying itself" do
      setting[:connection] = Class.new do
        def initialize_copy(_original) = raise(TypeError, "cannot copy a connection")
      end.new

      expect { copy }.to raise_error(TypeError, "cannot copy a connection")
    end
  end

  describe "#clone" do
    it "returns a copy that does not change the original", :aggregate_failures do
      setting[:list] = [1]
      copy = setting.clone

      copy[:enabled] = true
      copy[:list] << 2

      expect(setting.to_h).to eq({ list: [1] })
      expect(copy.to_h).to eq({ list: [1, 2], enabled: true })
    end
  end

  describe "protected interface" do
    it "does not expose data publicly" do
      expect { setting.data }.to raise_error(NoMethodError)
    end
  end
end
