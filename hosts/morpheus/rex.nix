{ inputs, primaryUser, ... }:
{
  imports = [ inputs.rex.nixosModules.default ];

  services.rex = {
    enable = true;
    user = primaryUser;
    group = "users";
    tailscale = {
      enable = true;
      hostname = "rex";
    };
  };
}
