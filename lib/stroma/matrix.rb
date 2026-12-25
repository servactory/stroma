# frozen_string_literal: true

module Stroma
  # The DSL modules of one library, registered under keys. Keys belong to one matrix: two libraries can use
  # the same key for different modules.
  #
  # A class works with one matrix. Including the DSL of another one replaces the first, and `stroma.hooks` and
  # `stroma.settings` of the class become empty.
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
      # Runs the block, closes the registration, builds {#dsl} and freezes the matrix. Inside the block call
      # only {#register}: {#entries}, {#keys} and {#key?} raise there, and {#dsl} is `nil`.
      #
      # The block runs through `instance_eval`: methods and instance variables of the surrounding object are
      # out of reach.
      #
      # @param name [Symbol, String] shown in error messages and in `ancestors`, does not have to be unique
      # @return [Matrix] a frozen matrix
      def define(name, &block)
        new(name, &block)
      end
    end

    # @return [Symbol]
    attr_reader :name

    # @return [Registry] the object that {#entries}, {#keys} and {#key?} read from
    attr_reader :registry

    # The module to include in the base class of the library. It adds the class methods `stroma` (the {State}
    # of the class), `stroma_matrix` (this matrix) and the private `extensions` (runs its block in
    # a {Hooks::Factory}).
    #
    # It also adds `inherited`, which gives every subclass the matrix and a copy of the hooks and settings.
    # If the base class defines its own `inherited` without `super`, subclasses get none of them.
    #
    # @return [Module]
    attr_reader :dsl

    # Does the same as {.define}.
    #
    # @param name [Symbol, String]
    def initialize(name, &block)
      @name = name.to_sym
      @registry = Registry.new(@name)

      instance_eval(&block) if block_given?
      @registry.finalize!
      @dsl = DSL::Generator.call(self)
      freeze
    end

    # Adds a module to the DSL of the library. Call it inside the {.define} block. The module registered last
    # is the highest in the ancestors, so its methods run first.
    #
    # Stroma calls `extension.included` for the class that includes {#dsl} and can call it again for subclasses,
    # so it must be safe to repeat. `extension` itself is added to the ancestors only in subclasses of a class
    # that has hooks: include instance methods from `included`.
    #
    # @param key [Symbol, String] key for hooks and settings to refer to
    # @param extension [Module] a class is accepted too, but then subclassing a class with hooks raises TypeError
    # @return [void]
    # @raise [Exceptions::RegistryFrozen] if called after the {.define} block has finished
    # @raise [Exceptions::KeyAlreadyRegistered] if `key` is taken
    # @raise [Exceptions::InvalidExtension] if `extension` is neither a module nor a class
    def register(key, extension)
      @registry.register(key, extension)
    end

    # @return [Array<Entry>] the entries in registration order, frozen
    # @raise [Exceptions::RegistryNotFinalized] if called inside the {.define} block
    def entries
      registry.entries
    end

    # @return [Array<Symbol>] the keys in registration order, frozen
    # @raise [Exceptions::RegistryNotFinalized] if called inside the {.define} block
    def keys
      registry.keys
    end

    # @param key [Symbol, String]
    # @return [Boolean]
    # @raise [Exceptions::RegistryNotFinalized] if called inside the {.define} block
    def key?(key)
      registry.key?(key)
    end
  end
end
