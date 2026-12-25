# frozen_string_literal: true

RSpec.describe Stroma::Exceptions::InvalidExtension do
  it "inherits from Base" do
    expect(described_class.superclass).to eq(Stroma::Exceptions::Base)
  end
end
