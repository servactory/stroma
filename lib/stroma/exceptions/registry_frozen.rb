# frozen_string_literal: true

module Stroma
  module Exceptions
    # Raised by {Matrix#register} after the {Matrix.define} block has finished.
    class RegistryFrozen < Base
    end
  end
end
