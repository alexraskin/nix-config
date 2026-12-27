# romkatv's libgit2 fork (built only for gitstatus/powerlevel10k) fails under newer clang,
# which makes -Wincompatible-pointer-types an error (src/config_file.c __atomic_store).
# Drop this once nixpkgs fixes it upstream.
final: prev: {
  gitstatus = prev.gitstatus.override {
    callPackage =
      path: args:
      (prev.callPackage path args).overrideAttrs (old: {
        env = (old.env or { }) // {
          NIX_CFLAGS_COMPILE = "-Wno-error=incompatible-pointer-types";
        };
      });
  };
}
