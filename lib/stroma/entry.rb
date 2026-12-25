# frozen_string_literal: true

module Stroma
  # A module registered in a {Matrix}, with its key.
  #
  # @attr_reader key [Symbol]
  # @attr_reader extension [Module]
  Entry = Data.define(:key, :extension)
end
