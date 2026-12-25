# frozen_string_literal: true

D = Steep::Diagnostic

target :lib do
  signature "sig"

  check "lib"

  configure_code_diagnostics(D::Ruby.strict)

  # Steep checks methods in the `Data.define` block as methods of Stroma::Hooks.
  ignore "lib/stroma/hooks/hook.rb"

  # Steep checks methods in `Module.new` blocks as methods of Generator.
  ignore "lib/stroma/dsl/generator.rb"
end

target :consumer do
  signature "sig/lib", "spec/types"

  check "spec/types"

  configure_code_diagnostics(D::Ruby.strict)
end
