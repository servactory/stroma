# frozen_string_literal: true

module MyLib
  module Actions
    module DSL
    end
  end

  STROMA = Stroma::Matrix.define(:my_lib) do
    register :actions, MyLib::Actions::DSL
  end
  private_constant :STROMA

  module Authorization
    def self.included(base)
      base.extend(ClassMethods)
    end

    module ClassMethods
      def authorize_with(method_name)
        stroma.settings[:actions][:authorization][:method_name] = method_name
      end
    end
  end

  class Base
    include STROMA.dsl

    extensions do
      before :actions, Authorization
    end
  end

  class UserService < Base
    authorize_with :check_permissions

    stroma.settings.each { |pair| pair.first.to_proc }
    stroma.settings[:actions].each { |pair| pair.first.to_proc }
    stroma.settings[:actions][:authorization].each { |pair| pair.first.to_proc }
    stroma.settings[:actions][:authorization].fetch("method_name")
  end
end
