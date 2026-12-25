# frozen_string_literal: true

require "open3"
require "rbconfig"

RSpec.describe "Stroma in a clean Ruby process" do
  def run_ruby(script)
    load_path = [File.expand_path("../../lib", __dir__), *Gem.loaded_specs.fetch("zeitwerk").full_require_paths]

    Open3.capture2e(
      { "RUBYOPT" => nil, "RUBYLIB" => nil },
      RbConfig.ruby, "--disable=gems", *load_path.flat_map { |path| ["-I", path] }, "-e", script
    )
  end

  it "passes hooks and settings to a subclass when Forwardable was not loaded beforehand", :aggregate_failures do
    output, status = run_ruby(<<~RUBY)
      abort "Forwardable is already loaded" if defined?(Forwardable)

      require "stroma"

      matrix = Stroma::Matrix.define(:test) { register :inputs, Module.new }
      hook = Module.new
      parent = Class.new do
        include matrix.dsl
        extensions { before :inputs, hook }
        stroma.settings[:inputs][:extension][:limit] = 10
      end
      child = Class.new(parent)

      print [child.include?(hook), child.stroma.settings[:inputs][:extension][:limit]]
    RUBY

    expect(output).to eq("[true, 10]")
    expect(status).to be_success
  end

  it "prints nothing and exits successfully when every file is eager loaded", :aggregate_failures do
    output, status = run_ruby('require "stroma"; Zeitwerk::Loader.eager_load_all')

    expect(output).to eq("")
    expect(status).to be_success
  end
end
