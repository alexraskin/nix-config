{ inputs, pkgs, ... }:
{
  home.packages = [ inputs.codex-cli-nix.packages.${pkgs.system}.default ];

  home.file.".codex/skills/security-audit".source =
    "${inputs.security-audit-skill}/skills/security-audit";
}
