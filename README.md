<p align="center">
  <a href="https://servactory.com" target="_blank">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/servactory/stroma/main/.github/logo-dark.svg">
      <source media="(prefers-color-scheme: light)" srcset="https://raw.githubusercontent.com/servactory/stroma/main/.github/logo-light.svg">
      <img alt="Stroma" src="https://raw.githubusercontent.com/servactory/stroma/main/.github/logo-light.svg" width="350" height="70" style="max-width: 100%;">
    </picture>
  </a>
</p>

<p align="center">
  A foundation for building modular, extensible DSLs in Ruby.
</p>

<p align="center">
  <a href="https://rubygems.org/gems/stroma"><img src="https://img.shields.io/gem/v/stroma?logo=rubygems&logoColor=fff" alt="Gem version"></a>
  <a href="https://github.com/servactory/stroma/releases"><img src="https://img.shields.io/github/release-date/servactory/stroma" alt="Release Date"></a>
  <a href="https://rubygems.org/gems/stroma"><img src="https://img.shields.io/gem/dt/stroma" alt="Downloads"></a>
  <a href="https://www.ruby-lang.org"><img src="https://img.shields.io/badge/Ruby-3.3+-red" alt="Ruby version"></a>
</p>

<!--
## 📚 Documentation

See [stroma.servactory.com](https://stroma.servactory.com) for documentation, including:

- Architecture overview
- Registry and DSL modules
- Hooks and extensions
- Settings hierarchy
- API reference
-->

## 💡 Why Stroma?

Stroma gives library authors a way to compose a DSL from modules and let users extend it:

- 🔌 **Module Registration** - Register DSL modules under keys in one matrix
- 🧱 **Structured Composition** - One `include` in the base class sets up every registered module
- 🏛️ **Inheritance Safe** - Each subclass gets its own copy of hooks and settings
- 🪝 **Extension Hooks** - Optional `before`/`after` hooks place user modules around a registered one
- ⚙️ **Extension Settings** - Three-level storage for extension configuration
- 🔒 **Thread Safe** - The registry is immutable once defined and can be read from any thread. This does not cover `stroma.settings`: reading it creates missing levels

## 🧬 Concept

**Core lifecycle:**
1. **Define** - Create a matrix and register DSL modules in it
2. **Include** - Include the matrix's DSL in your base class; this calls `included` of every registered module
3. **Extend** (optional) - Add cross-cutting logic via `before`/`after` hooks

## 🚀 Quick Start

### Installation

```ruby
spec.add_dependency "stroma", ">= 0.5"
```

### Define your library's DSL

Write a module for each part of the DSL. This library has two: `input` declares an attribute, `make` adds a step to run.

```ruby
require "stroma"

module MyLib
  module Inputs
    module DSL
      def self.included(base)
        base.extend(ClassMethods)
        base.include(InstanceMethods)
      end

      module ClassMethods
        def input(name)
          attr_accessor name
        end
      end

      module InstanceMethods
        def initialize(**inputs)
          inputs.each { |name, value| public_send(:"#{name}=", value) }
        end
      end
    end
  end

  module Actions
    module DSL
      def self.included(base)
        base.extend(ClassMethods)
        base.include(InstanceMethods)
      end

      module ClassMethods
        def make(method_name)
          (stroma.settings[:actions][:steps][:names] ||= []) << method_name
        end

        def call(**inputs)
          new(**inputs).call
        end
      end

      module InstanceMethods
        def call
          names = self.class.stroma.settings[:actions][:steps].fetch(:names, [])
          names.map { |name| send(name) }.last
        end
      end
    end
  end
end
```

Include instance methods from `included`, as above. Do not define them directly in `Inputs::DSL`: Stroma adds the registered module itself to `ancestors` only in subclasses of a class that declares a hook.

Stroma can call `included` again on subclasses, so it must be safe to repeat. `extend` and `include` are; assigning an initial value is not.

Register the modules in a matrix:

```ruby
module MyLib
  STROMA = Stroma::Matrix.define(:my_lib) do
    register :inputs, MyLib::Inputs::DSL
    register :actions, MyLib::Actions::DSL
  end
  private_constant :STROMA
end
```

### Create base class

```ruby
module MyLib
  class Base
    include STROMA.dsl
  end
end
```

### Usage

```ruby
class GreetUser < MyLib::Base
  input :name

  make :greet

  private

  def greet
    "Hello, #{name}!"
  end
end

GreetUser.call(name: "Ada") # => "Hello, Ada!"
```

## 🧩 Building Extensions

An extension is a Ruby module that a class places before or after a registered module. It overrides a method of your library, here `call`, and continues with `super`.

### Define an extension

```ruby
module Authorization
  def self.included(base)
    base.extend(ClassMethods)
    base.include(InstanceMethods)
  end

  module ClassMethods
    def authorize_with(method_name)
      stroma.settings[:actions][:authorization][:method_name] = method_name
    end
  end

  module InstanceMethods
    def call
      method_name = self.class.stroma.settings[:actions][:authorization][:method_name]
      raise "Not authorized" if method_name && !send(method_name)

      super
    end
  end
end
```

The three levels of `stroma.settings` are the registered key, the extension and the option.

### Register the extension

```ruby
class ApplicationService < MyLib::Base
  extensions do
    before :actions, Authorization
  end
end
```

`before` and `after` accept several modules: `before :actions, ModA, ModB`. An unknown key or an argument that is not a module raises a subclass of `Stroma::Exceptions::Base` where the hook is declared.

### Use in a service

```ruby
class DeleteUser < ApplicationService
  authorize_with :admin?

  input :role

  make :delete_user

  private

  def admin?
    role == :admin
  end

  def delete_user
    "deleted"
  end
end

DeleteUser.call(role: :admin) # => "deleted"
DeleteUser.call(role: :guest) # raises "Not authorized"
```

Servactory has [examples of extensions](https://github.com/servactory/servactory/tree/main/examples/application_service/extensions) for transactions, authorization, rollback and more.

### Hook order

```ruby
module Transaction
  def call
    puts "begin"
    super.tap { puts "commit" }
  end
end

module Audit
  def call = super.tap { puts "audit" }
end

module Notify
  def call = super.tap { puts "notify" }
end

class BillingService < MyLib::Base
  extensions do
    before :actions, Transaction
    after :actions, Audit, Notify
  end
end

class ChargeCard < BillingService
  make :charge

  private

  def charge = puts("charge")
end

ChargeCard.call # prints begin, charge, notify, audit, commit
```

Ruby looks `call` up in `ChargeCard.ancestors`, from left to right:

```
ChargeCard → Transaction → Actions::DSL → Audit → Notify → Inputs::DSL → BillingService → MyLib::Base → Actions::DSL::InstanceMethods
```

`Actions::DSL::InstanceMethods` holds the `call` that runs the steps, so every hook is outside it.

- **`before` and `after` set a place in this chain, not a moment.** Either kind can run code on both sides of `super`. Code before `super` runs from left to right, code after it from right to left, which is why `notify` precedes `audit`.
- **Within one class, `before` hooks of a key are outside its `after` hooks.** Here `Notify` runs before the commit. To notify after it, declare `before :actions, Notify, Transaction`: of several hooks of one kind that a class declares for a key, the first is outermost.
- **The last registered module is outermost.** `:actions` is registered after `:inputs`, so it and its hooks are outside `:inputs` and its hooks.
- **Without `super` the chain stops.** Everything to the right is skipped, without an error. This also applies to a `call` defined in `ChargeCard`, which comes before every hook, and to one defined directly in `Actions::DSL`, which would cut off `Audit` and `Notify`.
- **Hooks apply to subclasses created after the declaration.** `BillingService` itself and subclasses that already exist do not get them.
- **Hooks of a subclass wrap everything it inherits.** If `ChargeCard` declares an `after` hook, its subclasses run that hook outside `Transaction`. Declare extensions whose relative order matters in one class.
- **A module appears in the chain once.** Declaring an inherited hook again does not move it.

### Settings and inheritance

A subclass copies the hooks and settings of its parent when it is created. Hashes, arrays and strings are copied at every level of nesting, except hash keys. Classes, modules, methods, threads and a few other kinds of objects are shared with the parent; any other object is copied with `dup`, and if `dup` raises, defining the subclass raises the same error.

Stroma calls `included` of an extension on every subclass that gets the hook, after copying the settings. Assigning a default there would overwrite the inherited value, so set it only when it is missing:

```ruby
module Retryable
  def self.included(base)
    settings = base.stroma.settings[:actions][:retryable]
    settings[:attempts] = 3 unless settings.key?(:attempts)
  end
end
```

### Rails

If your application defines a matrix itself:

- Do not register modules from `app/` in a matrix defined outside the autoload paths: after a reload the matrix keeps the old modules. Keep the matrix in `app/` too, or move the modules out of the autoload paths.
- Declare hooks in the body of the base class. In production, hooks declared in `after_initialize` miss the subclasses that eager loading has already created.

### RBS

The gem includes its signatures. `rbs collection install` finds them through `Gemfile.lock`, with no entry for Stroma in `rbs_collection.yaml`.

Steep does not see the class methods that `include STROMA.dsl` and extensions add. Declare `Stroma::DSL::_ClassMethods` in the base class and in every `ClassMethods` module that calls `stroma`. Declare `class` in every `InstanceMethods` module that calls `self.class.stroma`, and extend each class that uses an extension with its `ClassMethods`:

```rbs
module MyLib
  class Base
    extend Stroma::DSL::_ClassMethods
  end
end

module Authorization
  module ClassMethods : Class, Stroma::DSL::_ClassMethods
    def authorize_with: (Symbol method_name) -> void
  end

  module InstanceMethods
    def class: () -> (Class & Stroma::DSL::_ClassMethods)
  end
end

class DeleteUser < ApplicationService
  extend Authorization::ClassMethods
end
```

## 💎 Projects Using Stroma

- [Servactory](https://github.com/servactory/servactory) — Service objects framework for Ruby applications

## 🤝 Contributing

We welcome contributions! Check out our [Contributing Guide](https://github.com/servactory/stroma/blob/main/CONTRIBUTING.md) to get started.

**Ways to contribute:**
- 🐛 Report bugs and issues
- 💡 Suggest new features
- 📝 Improve documentation
- 🧪 Add test cases
- 🔧 Submit pull requests

## 🙏 Acknowledgments

Special thanks to all our [contributors](https://github.com/servactory/stroma/graphs/contributors)!

## 📄 License

Stroma is available as open source under the terms of the [MIT License](./LICENSE).
