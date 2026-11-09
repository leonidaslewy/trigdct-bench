#!/usr/bin/env bash
# R terminal for the VS Code R extension: runs the R pinned by the Nix flake,
# so interactive cells see the same packages as `make analyze`.
cd "$(dirname "$0")/../.." || exit 1
exec nix develop --command R "$@"
