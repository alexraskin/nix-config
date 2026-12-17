# AWS's prebuilt binary, since nixpkgs lags behind (1.2.792.0 as of 2026-12).
# To bump: change version and refresh the hashes with `nix store prefetch-file <url>`.
final: prev:
let
  version = "1.2.936.0";
  base = "https://s3.amazonaws.com/session-manager-downloads/plugin/${version}";
  sources = {
    aarch64-darwin = {
      url = "${base}/mac_arm64/sessionmanager-bundle.zip";
      hash = "sha256-yslH2xopv/JKH4psnn3isQe1bGA0mffwsz721vzZoeA=";
    };
    x86_64-linux = {
      url = "${base}/ubuntu_64bit/session-manager-plugin.deb";
      hash = "sha256-8EJ3GnYO34OXwFvNFjF5tgAW7yw3TKuN89nakeXaYgA=";
    };
  };
  inherit (prev.stdenv.hostPlatform) system isDarwin;
in
{
  ssm-session-manager-plugin =
    if !(sources ? ${system}) then
      prev.ssm-session-manager-plugin
    else
      prev.stdenv.mkDerivation {
        pname = "ssm-session-manager-plugin";
        inherit version;
        src = prev.fetchurl sources.${system};

        nativeBuildInputs =
          if isDarwin then
            [ prev.unzip ]
          else
            [
              prev.dpkg
              prev.autoPatchelfHook
            ];

        unpackPhase =
          if isDarwin then
            "unzip -q $src && mv sessionmanager-bundle/bin/session-manager-plugin ."
          else
            "dpkg-deb -x $src . && mv usr/local/sessionmanagerplugin/bin/session-manager-plugin .";

        installPhase = ''
          install -Dm755 session-manager-plugin $out/bin/session-manager-plugin
        '';

        meta = prev.ssm-session-manager-plugin.meta // {
          sourceProvenance = [ prev.lib.sourceTypes.binaryNativeCode ];
          platforms = builtins.attrNames sources;
        };
      };
}
