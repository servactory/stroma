# frozen_string_literal: true

module Stroma
  # The DSL modules of one library, registered under keys.
  #
  # @example
  #   module MyLib
  #     STROMA = Stroma::Matrix.define(:my_lib) do
  #       register :inputs, Inputs::DSL
  #       register :actions, Actions::DSL
  #     end
  #     private_constant :STROMA
  #
  #     class Base
  #       include STROMA.dsl
  #     end
  #   end
  class Matrix
    class << self
      # The block runs through `instance_eval`: {#register} is called without a receiver,
      # and methods of the surrounding object are out of reach.
      def define(name, &block)
        new(name, &block)
      end
    end

    attr_reader :name, :registry, :dsl

    def initialize(name, &block)
      @name = name.to_sym
      @registry = Registry.new(@name)

      instance_eval(&block) if block_given?
      @registry.finalize!
      @dsl = DSL::Generator.call(self)
      freeze
    end

    # Works only inside the {.define} block.
    #
    # `extension.included` runs on every class that includes {#dsl} and again on every descendant
    # into which hooks bring the entries, so it must tolerate repeated calls. Without hooks `extension`
    # never enters the ancestors: include instance methods into the base from `included`.
    #
    # A class is accepted too, but only suits a hierarchy without hooks: hooks bring the entries in
    # with `include`, which raises TypeError for a class.
    #
    # @raise [Exceptions::RegistryFrozen] after the block has finished
    # @raise [Exceptions::KeyAlreadyRegistered] if `key` is taken
    # @raise [Exceptions::InvalidExtension] if `extension` is neither a module nor a class
    def register(key, extension)
      @registry.register(key, extension)
    end

    def entries
      registry.entries
    end

    def keys
      registry.keys
    end

    def key?(key)
      registry.key?(key)
    end
  end
end
