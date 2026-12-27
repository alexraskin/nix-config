# lldb 23's driver CMakeLists forces an ad-hoc `xcrun codesign` of bin/lldb on
# darwin, and codesign isn't available in the nix sandbox (pulled in by
# debugpy -> ms-python.python). The arm64 linker already ad-hoc signs, so drop
# the fallback. Remove this once nixpkgs fixes it upstream.
final: prev: {
  lldb = prev.lldb.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + prev.lib.optionalString prev.stdenv.hostPlatform.isDarwin ''
      substituteInPlace tools/driver/CMakeLists.txt \
        --replace-fail 'set(LLVM_CODESIGNING_IDENTITY "-")' ""
    '';
  });
}
