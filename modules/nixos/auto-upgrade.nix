{ currentSystemName, ... }:
{
  system.autoUpgrade = {
    enable = true;
    flake = "github:alexraskin/nix-config#${currentSystemName}";
    dates = "Mon 04:00";
    randomizedDelaySec = "45min";
    allowReboot = true;
    rebootWindow = {
      lower = "03:00";
      upper = "06:00";
    };
  };
}
