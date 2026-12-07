{
  lib,
  stdenv,
  rustPlatform,
  fetchFromGitHub,
  installShellFiles,
  bashInteractive,
  curl,
  coreutils,
  diffutils,
  gnused,
  gitMinimal,
  perl,
  python3,
  util-linux,
  versionCheckHook,
  nix-update-script,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "weavon";
  version = "0.3.0";

  src = fetchFromGitHub {
    owner = "weavon";
    repo = "weavon";
    tag = "v${finalAttrs.version}";
    hash = "sha256-u85HLj2OW/8UQ6SCLf61hRyjKT+DjydY9QOpjscFoHM=";
  };

  cargoHash = "sha256-5o5wz2CvsUJfD9YpZr/SMnOguC1pWZLurVfABo9nTEk=";

  nativeBuildInputs = [ installShellFiles ];

  cargoBuildFlags = [
    "--package=weavon-cli"
    "--bin=weavon"
  ];
  cargoTestFlags = [ "--package=weavon-cli" ];

  # Some tests name perl and their PATH by FHS paths.
  postPatch = ''
    substituteInPlace crates/weavon-harness/src/exec.rs \
      --replace-fail /usr/bin/perl ${lib.getExe perl} \
      --replace-fail '"/usr/bin:/bin:/usr/sbin:/sbin"' '"${
        lib.makeBinPath [
          coreutils
          gnused
        ]
      }"'
    # These two conformance cases write a filter that starts with
    # #!/usr/bin/env, and a change to a case makes its stored result stale.
    sed -i spec/baseline.json \
      -e '/filter-python-changes-the-document#cmd/d' \
      -e '/filter-sees-metadata-and-shifted-headings#cmd/d'
    substituteInPlace crates/weavon-cli/tests/cli_ergonomics_regressions.rs \
      --replace-fail /usr/bin:/bin:/opt/homebrew/bin ${
        lib.makeBinPath [
          coreutils
          gitMinimal
        ]
      }
    substituteInPlace crates/weavon-cli/tests/wasm_filter.rs \
      --replace-fail :/usr/bin:/bin :${coreutils}/bin
  '';

  nativeCheckInputs = [
    # The completion test needs compgen, which the bash of stdenv lacks.
    bashInteractive
    curl
    diffutils
    gitMinimal
    util-linux
    # The conformance harness reads the file trees of its cases with it.
    python3
  ];

  checkFlags = map (name: "--skip=${name}") [
    # Compiles a filter for wasm32-unknown-unknown.
    "a_rust_reactor_filter_runs_in_the_interpreter"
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
