# frozen_string_literal: true

module Stroma
  # A module registered in a {Matrix}, with its key.
  #
  # @param key [Symbol]
  # @param extension [Module]
  Entry = Data.define(:key, :extension)
end
