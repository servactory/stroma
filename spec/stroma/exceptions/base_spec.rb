# frozen_string_literal: true

RSpec.describe Stroma::Exceptions::Base do
  it "inherits from StandardError" do
    expect(described_class.superclass).to eq(StandardError)
  end
end
