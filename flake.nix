{
  description = "NixOS configuration";

  inputs = {
    # nixos-unstable from the project-hosted channel tarball rather than
    # GitHub: smaller (zstd), no GitHub rate limits, ships programs.sqlite.
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    # No nixpkgs follows here: catppuccin.cachix only has the ports built
    # against catppuccin's own nixpkgs, and a miss makes cross-arch hosts
    # (mika) need an aarch64 builder just to evaluate.
    catppuccin.url = "github:catppuccin/nix";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    claude-code = {
      url = "github:sadjow/claude-code-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Agent skills, consumed as plain source trees by home/dev/ai.nix.
    skills-mtzanidakis = {
      url = "github:mtzanidakis/skills";
      flake = false;
    };
    skills-vercel = {
      url = "github:vercel-labs/skills";
      flake = false;
    };
  };

  outputs = inputs @ {
    nixpkgs,
    home-manager,
    catppuccin,
    claude-code,
    ...
  }: let
    claude-code-overlay = {nixpkgs.overlays = [claude-code.overlays.default];};
  in {
    nixosConfigurations = {
      bini = nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        modules = [
          ./hosts/bini/configuration.nix
          claude-code-overlay
          catppuccin.nixosModules.catppuccin
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs = {inherit inputs;};
              users.manolis.imports = [
                ./hosts/bini/home.nix
                catppuccin.homeModules.catppuccin
              ];
            };
          }
        ];
      };

      etsi = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./hosts/etsi/configuration.nix
          claude-code-overlay
          catppuccin.nixosModules.catppuccin
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs = {inherit inputs;};
              users.manolis.imports = [
                ./hosts/etsi/home.nix
                catppuccin.homeModules.catppuccin
              ];
            };
          }
        ];
      };

      gizu = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./hosts/gizu/configuration.nix
          claude-code-overlay
          catppuccin.nixosModules.catppuccin
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs = {inherit inputs;};
              users.manolis.imports = [
                ./hosts/gizu/home.nix
                catppuccin.homeModules.catppuccin
              ];
            };
          }
        ];
      };

      kana = nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        modules = [
          ./hosts/kana/configuration.nix
          claude-code-overlay
          catppuccin.nixosModules.catppuccin
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs = {inherit inputs;};
              users.manolis.imports = [
                ./hosts/kana/home.nix
                catppuccin.homeModules.catppuccin
              ];
            };
          }
        ];
      };

      kiki = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./hosts/kiki/configuration.nix
          claude-code-overlay
          catppuccin.nixosModules.catppuccin
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs = {inherit inputs;};
              users.manolis.imports = [
                ./hosts/kiki/home.nix
                catppuccin.homeModules.catppuccin
              ];
            };
          }
        ];
      };

      mika = nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        modules = [
          ./hosts/mika/configuration.nix
          claude-code-overlay
          catppuccin.nixosModules.catppuccin
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs = {inherit inputs;};
              users.manolis.imports = [
                ./hosts/mika/home.nix
                catppuccin.homeModules.catppuccin
              ];
            };
          }
        ];
      };

      suna = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./hosts/suna/configuration.nix
          claude-code-overlay
          catppuccin.nixosModules.catppuccin
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs = {inherit inputs;};
              users.manolis.imports = [
                ./hosts/suna/home.nix
                catppuccin.homeModules.catppuccin
              ];
            };
          }
        ];
      };

      teko = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./hosts/teko/configuration.nix
          claude-code-overlay
          catppuccin.nixosModules.catppuccin
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs = {inherit inputs;};
              users.manolis.imports = [
                ./hosts/teko/home.nix
                catppuccin.homeModules.catppuccin
              ];
            };
          }
        ];
      };

      zumi = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./hosts/zumi/configuration.nix
          claude-code-overlay
          catppuccin.nixosModules.catppuccin
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs = {inherit inputs;};
              users.manolis.imports = [
                ./hosts/zumi/home.nix
                catppuccin.homeModules.catppuccin
              ];
            };
          }
        ];
      };
    };

    # `nix run .#verify-claude-code`, which `make update` runs: checks the
    # claude-code input against Anthropic's signed release manifest.
    apps = nixpkgs.lib.genAttrs ["x86_64-linux" "aarch64-linux"] (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      verify-claude-code = {
        type = "app";
        meta.description = "Check the claude-code input against Anthropic's signed release manifest";
        # nix itself comes from the host's PATH, to match its daemon.
        program = nixpkgs.lib.getExe (pkgs.writeShellApplication {
          name = "verify-claude-code";
          runtimeInputs = with pkgs; [coreutils curl diffutils findutils gawk git gnupg jq];
          text = builtins.readFile ./scripts/verify-claude-code.sh;
        });
      };
    });
  };
}
