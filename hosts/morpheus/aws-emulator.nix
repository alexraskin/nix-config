{
  config,
  inputs,
  pkgs,
  primaryUser,
  ...
}:
let
  port = toString config.services.aws-emulator.port;
in
{
  imports = [ inputs.aws-emulator.nixosModules.default ];
  nixpkgs.overlays = [ inputs.aws-emulator.overlays.default ];

  services.aws-emulator.enable = true;

  # Upstream pins a hash for AWS's mutable LTS/latest URL, which breaks whenever
  # AWS ships a new build. Signature verified against the pinned AWS key
  # (98BCF336A3BE53B734E967C52E5BF49BD940F624). Drop once the flake catches up.
  services.aws-emulator.package = pkgs.aws-emulator.overrideAttrs {
    version = "1.0.1111";
    src = pkgs.fetchurl {
      url = "https://downloads.aws.com/aws-emulator/packages/aws-emulator/LTS/latest/aws-emulator_amd64.deb";
      hash = "sha256-ESRd0qVd6Z8Z+uKONA88MwhmgZmOrzFGhREP+zkvhc0=";
    };
  };

  users.users.${primaryUser}.extraGroups = [ "aws-emulator" ];

  home-manager.users.${primaryUser}.programs.zsh.initContent = ''
    awsemu() {
      local dir="/run/aws-emulator/.aws/emulator/${port}"
      AWS_CONFIG_FILE="$dir/config" \
      AWS_SHARED_CREDENTIALS_FILE="$dir/emulator_credentials" \
        aws "$@"
    }
  '';
}
