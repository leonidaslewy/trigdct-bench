#!/usr/bin/env bash
# R terminal for the VS Code R extension: runs the R pinned by the Nix flake,
# so interactive cells see the same packages as `make analyze`.
# VS Code may start this script without the login-shell PATH, so load Nix here.
if ! command -v nix >/dev/null 2>&1; then
  for f in /etc/profile.d/nix.sh /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh \
           "$HOME/.nix-profile/etc/profile.d/nix.sh"; do
    # shellcheck disable=SC1090
    [ -r "$f" ] && . "$f"
  done
  export PATH="/nix/var/nix/profiles/default/bin:$PATH"
fi
cd "$(dirname "$0")/../.." || exit 1
exec nix develop --command R "$@"
