{pkgs, ...}: {
  # Local package while the nixpkgs PR is open; switch to pkgs.weavon after.
  home.packages = [(pkgs.callPackage ../../pkgs/weavon/package.nix {})];
}
