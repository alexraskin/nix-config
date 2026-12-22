{
  pkgs,
  lib,
  inputs,
  ...
}:
{
  home.packages =
    with pkgs;
    [
      age
      inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default
      curl
      wget
      htop
      tree
      ripgrep
      jq

      mise
      yt-dlp
      ffmpeg
    ]
    ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [ openboard ];
}
