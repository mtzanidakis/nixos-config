{pkgs, ...}: {
  imports = [
    ./alacritty.nix
    ./games.nix
    ./internet.nix
    ./multimedia.nix
    ./productivity.nix
  ];

  home.sessionVariables.NIXOS_OZONE_WL = "1";

  home.packages = with pkgs; [
    wl-clipboard
  ];
}
