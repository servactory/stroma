# frozen_string_literal: true

module Stroma
  # A module registered in a {Matrix}, with its key. {Matrix#register} creates entries, {Matrix#entries}
  # returns them.
  #
  # @example
  #   MyLib::Base.stroma_matrix.entries.map(&:key) # => [:inputs, :actions]
  #
  # @attr_reader key [Symbol]
  # @attr_reader extension [Module] the registered module
  Entry = Data.define(:key, :extension)
end
