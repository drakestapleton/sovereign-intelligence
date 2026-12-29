#!/bin/sh
# All operations are inside main. An interrupted pipe before the final call installs nothing.
main() (
    set -eu
    umask 077
    if [ "$(uname -s)/$(uname -m)" != Linux/aarch64 ] || ! command -v nvidia-smi >/dev/null 2>&1; then
        echo 'This Sovereign Intelligence preview requires an NVIDIA DGX Spark running ARM64 Linux.' >&2
        exit 2
    fi
    [ "$(nvidia-smi --query-gpu=name --format=csv,noheader)" = 'NVIDIA GB10' ] || { echo 'This preview requires one NVIDIA GB10.' >&2; exit 2; }
    echo 'The 2026-11-18 preview pack is no longer hosted. Use install-si-2.0.sh from https://github.com/drakestapleton/sovereign-intelligence instead.' >&2
    exit 1
)
main "$@"
