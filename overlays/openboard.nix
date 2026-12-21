# OpenBoard (igorsyrbu/openboard), not the whiteboard app the `openboard` brew cask installs.
# To bump: change version and refresh the hash with `nix store prefetch-file <url>`.
final: prev: {
  openboard = prev.stdenvNoCC.mkDerivation rec {
    pname = "openboard";
    version = "0.2.0";

    src = prev.fetchurl {
      url = "https://github.com/igorsyrbu/openboard/releases/download/v${version}/OpenBoard-${version}.dmg";
      hash = "sha256-pD2JUFsHGjnhg1OOm1vSQeHYroxWmwlNFpRcaiCQTDI=";
    };

    nativeBuildInputs = [ prev._7zz ];
    sourceRoot = ".";
    unpackPhase = "7zz x -snld $src";

    installPhase = ''
      mkdir -p $out/Applications
      cp -R "$(find . -maxdepth 2 -name 'OpenBoard.app' | head -1)" $out/Applications/

      # The CLI is the app binary run under the name `openboard`; the bundle ships that link.
      mkdir -p $out/bin
      ln -s $out/Applications/OpenBoard.app/Contents/Helpers/openboard $out/bin/openboard
    '';

    meta = {
      description = "Local-first project manager with a CLI and MCP server";
      homepage = "https://github.com/igorsyrbu/openboard";
      platforms = prev.lib.platforms.darwin;
      sourceProvenance = [ prev.lib.sourceTypes.binaryNativeCode ];
    };
  };
}
