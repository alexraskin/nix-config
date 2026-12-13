{ inputs, ... }:
{
  imports = [
    ./nix.nix
  ];

  nixpkgs.overlays = [ inputs.pog.overlays.default ];
}
