{ inputs, ... }:
{
  imports = [
    ./nix.nix
  ];

  nixpkgs.overlays = [
    inputs.pog.overlays.default
    (import ../../overlays/ssm-session-manager-plugin.nix)
    (import ../../overlays/openboard.nix)
    (import ../../overlays/gitstatus.nix)
    (import ../../overlays/lldb.nix)
  ];
}
