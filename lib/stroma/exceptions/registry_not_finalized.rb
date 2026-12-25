# frozen_string_literal: true

module Stroma
  module Exceptions
    # Raised by {Matrix#entries}, {Matrix#keys} and {Matrix#key?} inside the {Matrix.define} block.
    class RegistryNotFinalized < Base
    end
  end
end
