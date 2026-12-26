# Temporary fixes for packages that don't build in the current nixos-unstable.
# Same changes as the upstream PRs; drop each one once its PR is in the channel,
# and the whole file (and its import in default.nix) when none are left.
{
  nixpkgs.overlays = [
    # hid-parser (needed by solaar) pins flit_core <4: NixOS/nixpkgs#607160
    (final: prev: {
      pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
        (pyfinal: pyprev: {
          hid-parser = pyprev.hid-parser.overridePythonAttrs {
            build-system = [pyfinal.flit-core_3];
          };
        })
      ];
    })

    # handbrake's ffmpeg patch A26 is already in ffmpeg 8.1.4:
    # NixOS/nixpkgs#607442. Its ffmpeg is private to the package, so filter the
    # patch list through the overrideAttrs that handbrake calls.
    (final: prev: {
      handbrake = prev.handbrake.override (args: {
        ffmpeg_8-full = prev.ffmpeg_8-full // {
          overrideAttrs = f:
            (prev.ffmpeg_8-full.overrideAttrs f).overrideAttrs (old: {
              patches = builtins.filter
                (p: !(final.lib.hasInfix "/contrib/ffmpeg/A26-" (toString p)))
                old.patches;
            });
        };
      });
    })

    # llama-cpp 1.2.0 downloads its own shaderc for vulkan builds, which the
    # sandbox blocks: NixOS/nixpkgs#605331. Also fixes whisper-cpp. The revs are
    # the ones in llama.cpp's ggml/src/ggml-vulkan/cmake/shaderc/sources.json.
    (final: prev: let
      inherit (final) lib fetchFromGitHub;

      shaderc = fetchFromGitHub {
        owner = "google";
        repo = "shaderc";
        rev = "b64fd42c4a2a9d501c47aca5d3571f7673a5e9cc";
        hash = "sha256-T9+bpLgBQc3XmyMKL3l2Us6ZJ2d7LZJL/FpSCgA3OfE=";
      };
      glslang = fetchFromGitHub {
        owner = "KhronosGroup";
        repo = "glslang";
        rev = "e1b562a8bed273a02f30b59b66a5d499793cede5";
        hash = "sha256-Dg51nelPWj19Ug1Eo2NFerDoSxEB0mo8VWsRWkNgcn8=";
      };
      spirv-tools = fetchFromGitHub {
        owner = "KhronosGroup";
        repo = "SPIRV-Tools";
        rev = "ef96ed763b43b59b33b31b362f09a02b729fa1c9";
        hash = "sha256-EYMtZe3gcskWKgJ1VTS89poc/RyuzmcnJiOys5qfrwU=";
      };
      spirv-headers = fetchFromGitHub {
        owner = "KhronosGroup";
        repo = "SPIRV-Headers";
        rev = "04fd3caa1e8267e4d95c806cad901181728e1006";
        hash = "sha256-RFOwYoGsiGKwUWQqhq2cruLM5oZZPALShn2cR7aUwGw=";
      };

      shadercDeps = final.runCommand "llama-cpp-shaderc-deps" {} ''
        cp -r ${shaderc} $out
        chmod -R +w $out
        mkdir -p $out/third_party
        ln -s ${glslang} $out/third_party/glslang
        ln -s ${spirv-tools} $out/third_party/spirv-tools
        ln -s ${spirv-headers} $out/third_party/spirv-headers
      '';
    in {
      # leaves builds without vulkan alone, so they still come from the cache
      llama-cpp = prev.llama-cpp.overrideAttrs (old: {
        cmakeFlags = old.cmakeFlags
          ++ lib.optional
          (lib.elem (lib.cmakeBool "GGML_VULKAN" true) old.cmakeFlags)
          (lib.cmakeFeature "GGML_VULKAN_SHADERC_SOURCE_DIR" "${shadercDeps}");
      });
    })
  ];
}
