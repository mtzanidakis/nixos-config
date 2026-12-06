{pkgs, ...}: {
  # Local package; nixpkgs does not have Moonfin.
  home.packages = [(pkgs.callPackage ../../pkgs/moonfin/package.nix {})];
}
