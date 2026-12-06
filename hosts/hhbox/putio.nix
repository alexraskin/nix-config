{
  config,
  lib,
  pkgs,
  ...
}:
let
  incoming = "/srv/media/.putio-incoming";
  feeds = {
    movies = "PUTIO_MOVIES_RSS_URL";
    tvshows = "PUTIO_TVSHOWS_RSS_URL";
  };
  putio-sync = pkgs.writeShellApplication {
    name = "putio-sync";
    runtimeInputs = [
      pkgs.curl
      pkgs.xmlstarlet
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.gnused
    ];
    text = builtins.readFile ./putio-sync.sh;
  };
in
{
  age.secrets.putio-env.file = ../../secrets/putio.env.age;

  systemd.tmpfiles.rules = [ "d ${incoming} 2775 putio media -" ];

  users.users.putio = {
    isSystemUser = true;
    group = "media";
  };

  systemd.services = lib.mapAttrs' (
    name: urlVar:
    lib.nameValuePair "putio-sync-${name}" {
      description = "Download new put.io ${name} from RSS";
      after = [
        "network-online.target"
        "media-migrate.service"
      ];
      wants = [ "network-online.target" ];
      requires = [ "media-migrate.service" ];
      unitConfig.RequiresMountsFor = "/srv/media";
      restartIfChanged = false;
      environment = {
        PUTIO_DEST = "/srv/media/${name}";
        PUTIO_INCOMING = "${incoming}/${name}";
        PUTIO_SORT_TV = if name == "tvshows" then "1" else "0";
      };
      serviceConfig = {
        Type = "oneshot";
        User = "putio";
        Group = "media";
        UMask = "0002";
        ProtectSystem = "strict";
        ProtectHome = true;
        ReadWritePaths = [ "/srv/media" ];
        PrivateTmp = true;
        NoNewPrivileges = true;
        EnvironmentFile = config.age.secrets.putio-env.path;
        StateDirectory = "putio-sync/${name}";
        TimeoutStartSec = "infinity";
      };
      script = ''
        PUTIO_RSS_URL="''$${urlVar}" exec ${lib.getExe putio-sync}
      '';
    }
  ) feeds;

  systemd.timers = lib.mapAttrs' (
    name: _:
    lib.nameValuePair "putio-sync-${name}" {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "2min";
        OnUnitInactiveSec = "30min";
      };
    }
  ) feeds;
}
