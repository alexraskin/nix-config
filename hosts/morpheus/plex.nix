{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  dataDir = "/var/lib/plexmediaserver";
  tailscaleIp = "100.73.219.120";
  envFile = config.age.secrets.plex-env.path;

  runtimeInputs = with pkgs; [
    coreutils
    curl
    gnugrep
    gnused
    gnutar
    gzip
    findutils
    util-linux
    systemd
    inetutils
  ];
  plex-backup = pkgs.writeShellApplication {
    name = "plex-backup";
    inherit runtimeInputs;
    text = builtins.readFile ./plex-backup.sh;
  };
  plex-backup-cleanup = pkgs.writeShellApplication {
    name = "plex-backup-cleanup";
    inherit runtimeInputs;
    text = builtins.readFile ./plex-backup-cleanup.sh;
  };

  backupService = description: exe: {
    inherit description;
    unitConfig.RequiresMountsFor = "/mnt/plex_backup";
    restartIfChanged = false;
    environment = {
      PLEX_DATA_DIR = dataDir;
      PLEX_UNIT = "docker-plex.service";
      EXPORTER_UNIT = "docker-prom-plex-exporter.service";
      BACKUP_DIR = "/mnt/plex_backup";
    };
    serviceConfig = {
      Type = "oneshot";
      EnvironmentFile = envFile;
      ExecStart = lib.getExe exe;
      TimeoutStartSec = "4h";
      # Runs as root (it stops/starts Plex), so if a planted symlink on the
      # share is ever followed, the write can only land on the share itself.
      ProtectSystem = "strict";
      ReadWritePaths = [ "/mnt/plex_backup" ];
      ProtectHome = true;
      PrivateTmp = true;
      NoNewPrivileges = true;
    };
  };
in
{
  imports = [ inputs.agenix.nixosModules.default ];

  age.secrets.plex-env.file = ../../secrets/morpheus-plex.env.age;

  systemd.tmpfiles.rules = [
    "d ${dataDir} 0755 alex users -"
    "d /var/cache/plex-transcode 0755 alex users -"
  ];

  virtualisation.oci-containers.containers = {
    plex = {
      image = "plexinc/pms-docker:1.43.6.11212-fa660d0cd@sha256:78be67b5a53da4ca21c9c78614486b9e54a39715f2c4eb558b451c7ff49e02ff";
      pull = "always";
      environment = {
        PUID = "1000";
        PGID = "1000";
        TZ = config.time.timeZone;
      };
      volumes = [
        "/etc/localtime:/etc/localtime:ro"
        "${dataDir}:/config"
        "/var/cache/plex-transcode:/transcode"
        "/mnt/media/Media:/media:ro"
      ];
      extraOptions = [
        "--network=host"
        "--device=/dev/dri:/dev/dri"
      ];
    };

    prom-plex-exporter = {
      image = "ghcr.io/jsclayton/prometheus-plex-exporter:latest";
      pull = "always";
      # Docker's DNAT bypasses the host firewall, so bind to the tailnet
      # address instead of all interfaces; Prometheus scrapes over Tailscale.
      ports = [ "${tailscaleIp}:9001:9000" ];
      environmentFiles = [ envFile ];
      environment.PLEX_SERVER = "http://host.docker.internal:32400";
      dependsOn = [ "plex" ];
      extraOptions = [ "--add-host=host.docker.internal:host-gateway" ];
    };
  };

  systemd.services.docker-plex.unitConfig.RequiresMountsFor = [ "/mnt/media/Media" ];

  systemd.services.docker-prom-plex-exporter = {
    # the bind address only exists once Tailscale is up
    after = [ "tailscale-online.service" ];
    requires = [ "tailscale-online.service" ];
    # dependsOn only orders on container start; wait until Plex actually answers
    preStart = ''
      ${pkgs.coreutils}/bin/timeout 60 ${pkgs.bash}/bin/sh -c \
        'until ${pkgs.curl}/bin/curl -sf -o /dev/null http://127.0.0.1:32400/identity; do sleep 1; done'
    '';
    unitConfig.StartLimitIntervalSec = 0;
    serviceConfig.RestartSec = "15s";
  };

  systemd.services.tailscale-serve-plex = {
    after = [ "tailscale-online.service" ];
    requires = [ "tailscale-online.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      Restart = "on-failure";
      RestartSec = 10;
    };
    script = "${config.services.tailscale.package}/bin/tailscale serve --bg --https=443 http://127.0.0.1:32400";
  };

  networking.firewall = {
    allowedTCPPorts = [
      32400 # plex
      8324 # plex companion
      32469 # dlna
    ];
    allowedUDPPorts = [
      1900 # dlna
      32410 # gdm discovery
      32412
      32413
      32414
    ];
    interfaces.docker0.allowedTCPPorts = [ 32400 ];
  };

  systemd.services.plex-backup = backupService "Back up the Plex library to the NAS" plex-backup;
  systemd.services.plex-backup-cleanup = backupService "Prune old Plex backups" plex-backup-cleanup;

  systemd.timers.plex-backup = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-1/4 22:00:00 America/Denver";
      Persistent = true;
    };
  };
  systemd.timers.plex-backup-cleanup = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-1/4 04:00:00";
      Persistent = true;
    };
  };
}
