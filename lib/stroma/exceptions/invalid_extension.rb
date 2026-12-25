# frozen_string_literal: true

module Stroma
  module Exceptions
    # Raised by {Matrix#register} for an object that is not a module. {Hooks::Factory#before},
    # {Hooks::Factory#after} and {Hooks::Collection#add} raise it for a class too.
    class InvalidExtension < Base
    end
  end
end
