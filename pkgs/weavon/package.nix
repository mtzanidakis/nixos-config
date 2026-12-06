{
  lib,
  stdenv,
  rustPlatform,
  fetchFromGitHub,
  installShellFiles,
  bashInteractive,
  curl,
  gitMinimal,
  versionCheckHook,
  nix-update-script,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "weavon";
  version = "0.2.0";

  src = fetchFromGitHub {
    owner = "weavon";
    repo = "weavon";
    tag = "v${finalAttrs.version}";
    hash = "sha256-jTxaqgPyaiYkakSb1GhGvc6udOFX1/eWVace8c5G2us=";
  };

  cargoHash = "sha256-lvONh55pTw+OzQfVe085GqAz0eTr84T2sgBuTWyNKMY=";

  patches = [
    # GNU ld drops the Lua objects that only mlua refers to, because the rlib
    # that carries them comes before the rlib of mlua on the link line. The
    # upstream binaries avoid this with rust-lld or fat LTO.
    ./link-all-of-lua.patch
  ];

  nativeBuildInputs = [ installShellFiles ];

  cargoBuildFlags = [
    "--package=weavon-cli"
    "--bin=weavon"
  ];
  cargoTestFlags = [ "--package=weavon-cli" ];

  nativeCheckInputs = [
    # The completion test needs compgen, which the bash of stdenv lacks.
    bashInteractive
    curl
    gitMinimal
  ];

  checkFlags = map (name: "--skip=${name}") [
    # The conformance harness starts each case through /usr/bin/perl with a
    # fixed FHS PATH.
    "each_unit_of_the_baseline_passes"
    # These write scripts that call /bin/cat.
    "pdf_can_write_to_piped_stdout"
    "pdf_engines_get_template_variables_and_metadata"
    "pdf_json_filter_gets_the_intermediate_writer"
    "pdf_lua_filter_gets_the_writer_format_and_template"
    "pdf_uses_the_selected_writer_and_engine"
    "sandbox_pdf_runs_the_engine_and_stages_a_local_image"
    # Looks for git in /usr/bin:/bin.
    "git_setup_preserves_symlinked_hooks_and_diff_overrides"
    # Runs /usr/bin/script.
    "pdf_without_an_output_option_refuses_a_terminal"
    # Compiles a filter for wasm32-unknown-unknown.
    "a_rust_reactor_filter_runs_in_the_interpreter"
    # Runs a fake wasmtime script with an empty PATH.
    "the_wasmtime_fallback_has_hard_limits_and_a_clean_environment"
  ];

  postInstall = lib.optionalString (stdenv.buildPlatform.canExecute stdenv.hostPlatform) ''
    installShellCompletion --cmd weavon \
      --bash <($out/bin/weavon completions bash) \
      --fish <($out/bin/weavon completions fish) \
      --zsh <($out/bin/weavon completions zsh)
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Document converter compatible with Pandoc, with an embedded PDF engine and Lua filters";
    homepage = "https://weavon.org/";
    changelog = "https://github.com/weavon/weavon/blob/v${finalAttrs.version}/CHANGELOG.md";
    license = with lib.licenses; [
      asl20
      mit
    ];
    maintainers = [ ];
    mainProgram = "weavon";
  };
})
