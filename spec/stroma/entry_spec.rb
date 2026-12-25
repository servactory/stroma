# frozen_string_literal: true

RSpec.describe Stroma::Entry do
  it "is frozen" do
    expect(described_class.new(key: :test, extension: Module.new)).to be_frozen
  end
end
