# frozen_string_literal: true

module Stroma
  module Exceptions
    # Raised by {Matrix#register} for a key the matrix already has.
    class KeyAlreadyRegistered < Base
    end
  end
end
