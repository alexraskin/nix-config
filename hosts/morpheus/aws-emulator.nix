{
  config,
  inputs,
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
