{ pkgs, lib, ... }:
{
  programs.mise = {
    enable = true;
    enableZshIntegration = true;

    globalConfig = {
      settings = {
        experimental = true;
        verbose = false;
        auto_install = true;
      };

      tools.node = "lts";
      tools.go = "1.27";
      tools.uv = "latest";
      tools.k9s = "latest";
      tools.flux2 = "latest";
      tools.kustomize = "latest";
    };
  };

  home.activation.setupMise = lib.hm.dag.entryAfter [ "writeBoundary" ] "";
}
