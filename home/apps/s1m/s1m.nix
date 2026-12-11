{ inputs, pkgs, ... }:
{
  home.packages = [ inputs.s1m.packages.${pkgs.stdenv.hostPlatform.system}.default ];
}
