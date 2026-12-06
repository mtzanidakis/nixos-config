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
  version = "0.2.0";

  src = fetchFromGitHub {
    owner = "weavon";
    repo = "weavon";
    tag = "v${finalAttrs.version}";
    hash = "sha256-jTxaqgPyaiYkakSb1GhGvc6udOFX1/eWVace8c5G2us=";
  };

  cargoHash = "sha256-lvONh55pTw+OzQfVe085GqAz0eTr84T2sgBuTWyNKMY=";

  patches = [
    # GNU ld drops the Lua objects that only mlua-sys refers to, so the link
    # fails without rust-lld or fat LTO. This is the build.rs part of upstream
    # commit e23ac0f530f8cf2a49b1b8f8016d376f1fc47a79; drop it after 0.2.0.
    ./link-all-of-lua.patch
  ];

  nativeBuildInputs = [ installShellFiles ];

  cargoBuildFlags = [
    "--package=weavon-cli"
    "--bin=weavon"
  ];
  cargoTestFlags = [ "--package=weavon-cli" ];

  # The tests name programs by their FHS paths.
  postPatch = ''
    substituteInPlace crates/weavon-harness/src/exec.rs \
      --replace-fail /usr/bin/perl ${lib.getExe perl} \
      --replace-fail /bin/kill ${lib.getExe' coreutils "kill"} \
      --replace-fail /usr/bin:/bin:/usr/sbin:/sbin ${
        lib.makeBinPath [
          coreutils
          gnused
        ]
      }
    # These two conformance cases write a filter that starts with
    # #!/usr/bin/env, and a change to a case makes its stored result stale.
    sed -i spec/baseline.json \
      -e '/filter-python-changes-the-document#cmd/d' \
      -e '/filter-sees-metadata-and-shifted-headings#cmd/d'
    substituteInPlace crates/weavon-cli/tests/pdf.rs \
      --replace-fail /usr/bin/script ${lib.getExe' util-linux "script"} \
      --replace-fail /usr/bin ${coreutils}/bin \
      --replace-fail /bin/cat ${lib.getExe' coreutils "cat"} \
      --replace-fail 'cmp "$WEAVON' '${lib.getExe' diffutils "cmp"} "$WEAVON'
    substituteInPlace crates/weavon-cli/tests/wasm_filter.rs \
      --replace-fail :/usr/bin:/bin :${coreutils}/bin
    substituteInPlace crates/weavon-cli/tests/wave5_workflows.rs \
      --replace-fail /usr/bin:/bin ${
        lib.makeBinPath [
          coreutils
          gitMinimal
        ]
      }
  '';

  nativeCheckInputs = [
    # The completion test needs compgen, which the bash of stdenv lacks.
    bashInteractive
    curl
    gitMinimal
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
