# AWS ships several builds a day to one mutable URL and keeps no versioned ones,
# so a fetchurl hash can't stay valid. The service downloads the latest build when
# it starts instead, and falls back to the previous one if that fails.
# To update: sudo systemctl restart aws-emulator (clears the emulator's state).
{
  lib,
  pkgs,
  primaryUser,
  ...
}:
let
  port = "9297";
  connectionDir = "/run/aws-emulator/.aws/emulator/${port}";
  binary = "/var/lib/aws-emulator/aws-emulator";

  # From https://downloads.aws.com/keys/gpg/current.asc
  # Fingerprint 98BC F336 A3BE 53B7 34E9 67C5 2E5B F49B D940 F624, as published in the AWS docs.
  keyring = pkgs.runCommand "aws-emulator-keyring.gpg" { nativeBuildInputs = [ pkgs.gnupg ]; } ''
    gpg --homedir "$(mktemp -d)" --dearmor < ${./aws-emulator.asc} > $out
  '';

  update = pkgs.writeShellApplication {
    name = "aws-emulator-update";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.curl
      pkgs.diffutils
      pkgs.dpkg
      pkgs.gnupg
    ];
    text = ''
      url=https://downloads.aws.com/aws-emulator/packages/aws-emulator/LTS/latest/aws-emulator_amd64.deb
      cd /var/lib/aws-emulator
      rm -rf staging
      mkdir staging

      fail() {
        rm -rf staging
        if [ -x aws-emulator ]; then
          echo "$1; keeping the installed build" >&2
          exit 0
        fi
        echo "$1; no installed build to fall back to" >&2
        exit 1
      }
      fetch() {
        curl -fsSL --retry 3 --connect-timeout 10 --speed-limit 10000 --speed-time 30 -o "$2" "$1"
      }

      fetch "$url.sig" staging/deb.sig || fail "signature download failed"
      if [ -x aws-emulator ] && cmp -s staging/deb.sig installed.sig; then
        rm -rf staging
        exit 0
      fi

      fetch "$url" staging/deb || fail "package download failed"
      gpgv --homedir staging --keyring ${keyring} staging/deb.sig staging/deb \
        || fail "signature verification failed"
      dpkg-deb -x staging/deb staging/root || fail "package extraction failed"
      mv staging/root/opt/aws-emulator/bin/aws-emulator aws-emulator || fail "install failed"
      mv staging/deb.sig installed.sig
      echo "installed aws-emulator $(dpkg-deb -f staging/deb Version)"
      rm -rf staging
    '';
  };

  ready = pkgs.writeShellScript "aws-emulator-ready" ''
    for _ in $(${pkgs.coreutils}/bin/seq 1 30); do
      if [ -e ${connectionDir}/config ] && ${lib.getExe pkgs.curl} -sf --max-time 3 -o /dev/null \
        --cacert ${connectionDir}/ca.pem https://127.0.0.1:${port}/__admin/health; then
        exec ${pkgs.coreutils}/bin/chmod -R g+rX /run/aws-emulator/.aws
      fi
      ${pkgs.coreutils}/bin/sleep 1
    done
    echo "aws-emulator not healthy after 30 s" >&2
    exit 1
  '';
in
{
  # The downloaded binary expects /lib64/ld-linux-x86-64.so.2.
  programs.nix-ld.enable = true;

  users.users.aws-emulator = {
    isSystemUser = true;
    group = "aws-emulator";
  };
  users.groups.aws-emulator = { };
  users.users.${primaryUser}.extraGroups = [ "aws-emulator" ];

  systemd.services.aws-emulator = {
    description = "AWS Emulator";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    environment = {
      HOME = "/run/aws-emulator";
      EMULATOR_TELEMETRY = "off";
    };
    serviceConfig = {
      Type = "exec";
      User = "aws-emulator";
      Group = "aws-emulator";
      ExecStartPre = lib.getExe update;
      ExecStart = "${binary} -b 127.0.0.1 -p ${port} -a on";
      ExecStartPost = ready;
      TimeoutStartSec = "15min";
      Restart = "on-failure";
      RestartSec = "30s";
      StateDirectory = "aws-emulator";
      StateDirectoryMode = "0750";
      RuntimeDirectory = "aws-emulator";
      RuntimeDirectoryMode = "0750";
      UMask = "0027";
      NoNewPrivileges = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateTmp = true;
      PrivateDevices = true;
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectKernelLogs = true;
      ProtectControlGroups = true;
      ProtectClock = true;
      ProtectHostname = true;
      RestrictAddressFamilies = [
        "AF_INET"
        "AF_INET6"
        "AF_UNIX"
        "AF_NETLINK"
      ];
      RestrictNamespaces = true;
      RestrictRealtime = true;
      RestrictSUIDSGID = true;
      LockPersonality = true;
      SystemCallArchitectures = "native";
      CapabilityBoundingSet = "";
    };
  };

  home-manager.users.${primaryUser}.programs.zsh.initContent = ''
    awsemu() {
      local dir="${connectionDir}"
      AWS_CONFIG_FILE="$dir/config" \
      AWS_SHARED_CREDENTIALS_FILE="$dir/emulator_credentials" \
        aws "$@"
    }
  '';
}
