# Syncthing and the put.io downloader run as unprivileged accounts that share
# /srv/media through the `media` group, instead of as the admin user.
{ pkgs, primaryUser, ... }:
let
  media = "/srv/media";
  oldSyncthingConfig = "/home/${primaryUser}/.config/syncthing";
  syncthingConfig = "/var/lib/syncthing/.config/syncthing";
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
    requires = [ "media-migrate.service" ];
    after = [ "media-migrate.service" ];
    unitConfig.RequiresMountsFor = media;
    serviceConfig.UMask = "0002";
  };

  # One-time move off the admin account: keep Syncthing's device identity and
  # hand existing media to the service accounts. Safe to delete once run on hhbox.
  systemd.services.media-migrate = {
    description = "Move media services off the admin account";
    unitConfig.RequiresMountsFor = media;
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    path = [
      pkgs.coreutils
      pkgs.findutils
    ];
    script = ''
      if [ ! -e ${syncthingConfig}/cert.pem ] && [ -e ${oldSyncthingConfig}/cert.pem ]; then
        mkdir -p ${syncthingConfig}
        cp -a ${oldSyncthingConfig}/. ${syncthingConfig}/
        chown -R syncthing:media /var/lib/syncthing
        chmod 700 ${syncthingConfig}
      fi

      marker=/var/lib/media-migrated
      if [ ! -e "$marker" ]; then
        find ${media} -xdev -path ${media}/lost+found -prune -o -exec chown syncthing:media {} +
        find ${media} -xdev -path ${media}/lost+found -prune -o -exec chmod g+rwX {} +
        find ${media} -xdev -path ${media}/lost+found -prune -o -type d -exec chmod g+s {} +
        chown putio:media ${media}/.putio-incoming
        touch "$marker"
      fi
    '';
  };
}
