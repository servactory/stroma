# frozen_string_literal: true

RSpec.describe Stroma::VERSION do
  it "is a three-part release number with an optional prerelease part" do
    expect(Stroma::VERSION::STRING).to match(/\A\d+\.\d+\.\d+(\.\w+)?\z/)
  end
end
