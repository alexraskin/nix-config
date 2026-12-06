{ primaryUser, ... }:
let
  media = "/srv/media";
in
{
  users.groups.media = { };
  users.users.${primaryUser}.extraGroups = [ "media" ];

  # setgid so everything created underneath stays in the media group
  systemd.tmpfiles.rules = [
    "d ${media} 2775 root media -"
    "d ${media}/movies 2775 root media -"
    "d ${media}/tvshows 2775 root media -"
  ];

  services.syncthing = {
    enable = true;
    group = "media";
    guiAddress = "0.0.0.0:8384";
  };

  systemd.services.syncthing = {
    unitConfig.RequiresMountsFor = media;
    serviceConfig.UMask = "0002";
  };
}
