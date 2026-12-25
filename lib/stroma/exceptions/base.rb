# frozen_string_literal: true

module Stroma
  module Exceptions
    # Superclass of all errors Stroma defines. Rescue it to handle any of them in one place.
    #
    # @example
    #   begin
    #     class ApplicationService < MyLib::Base
    #       extensions do
    #         before :action, Authorization
    #       end
    #     end
    #   rescue Stroma::Exceptions::Base => e
    #     e.class   # => Stroma::Exceptions::UnknownHookTarget
    #     e.message # => "Unknown hook target :action for :my_lib. Valid: :inputs, :actions"
    #   end
    class Base < StandardError
    end
  end
end
