{
  lib,
  pkgs,
  primaryUser,
  ...
}:
{
  users.users.${primaryUser}.extraGroups = [ "dialout" ];

  home-manager.users.${primaryUser} = {
    imports = [
      ../../home/apps/aws/aws.nix
      ../../home/apps/claude/claude.nix
      ../../home/apps/codex/codex.nix
      ../../home/apps/gnupg/gnupg.nix
    ];

    programs.git.settings = {
      gpg.format = "ssh";
      user.signingkey = lib.mkForce "~/.ssh/id_ed25519.pub";
      commit.gpgsign = lib.mkForce true;
      tag.gpgsign = true;
    };

    # Tailscale SSH sessions skip pam_systemd, so XDG_RUNTIME_DIR is unset and
    # clients like gpg can't find the agent socket under /run/user/$UID.
    programs.zsh.envExtra = ''
      export XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$UID}"
    '';

    home.packages = [ pkgs._1password-cli ];

    programs.gh = {
      enable = true;
      settings.git_protocol = "ssh";
    };

    programs.mise.globalConfig = {
      settings.node.compile = false;
      settings.python.compile = false;

      tools.helm = "3";

      # s1m isn't in the mise registry; the alias gives it a short name.
      tool_alias.s1m = "github:alexraskin/s1m";
      tools.s1m = "latest";
      settings.minimum_release_age_excludes = [ "s1m" ];
    };
  };
}
