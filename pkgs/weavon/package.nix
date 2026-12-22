{
  lib,
  stdenv,
  rustPlatform,
  fetchFromGitHub,
  installShellFiles,
  bashInteractive,
  curl,
  gitMinimal,
  perl,
  python3,
  rustc,
  versionCheckHook,
  nix-update-script,
}:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "weavon";
  version = "0.3.2";

  src = fetchFromGitHub {
    owner = "weavon";
    repo = "weavon";
    tag = "v${finalAttrs.version}";
    hash = "sha256-cuIw0bOMxrKeVCtTofP2co7o8T6DXD0bmcl1qQJH+dI=";
  };

  cargoHash = "sha256-O6f326+AtD8Shq3h+yzK8xBOXRJhdbJkUIkylfBxOxM=";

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
    perl
    python3
    # rustc links the WebAssembly filter of a test with it.
    rustc.llvmPackages.lld
  ];

  # The conformance harness runs each case through the sh of the PATH with
  # LC_ALL=en_US.UTF-8. Bash warns on stderr that the sandbox lacks this
  # locale, which fails every case. /bin/sh does not.
  preCheck = ''
    mkdir "$TMPDIR/sh"
    ln -s /bin/sh "$TMPDIR/sh/sh"
    export PATH="$TMPDIR/sh:$PATH"
  '';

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
