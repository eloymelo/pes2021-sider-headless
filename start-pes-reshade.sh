#!/usr/bin/env bash
set -euo pipefail

# Steam Launch Options: "/absolute/path/to/start-pes-reshade.sh" %command%
# Loads ReShade's dxgi.dll and d3dcompiler_47.dll from the game folder,
# then hands off to start-pes-via-sider.sh in the same directory.
here=$(dirname -- "$(readlink -f -- "$0")")
sider_wrapper="$here/start-pes-via-sider.sh"
if [[ ! -x "$sider_wrapper" ]]; then
    echo "Sider wrapper not found or not executable: $sider_wrapper" >&2
    exit 1
fi

export WINEDLLOVERRIDES="d3dcompiler_47=n;dxgi=n,b${WINEDLLOVERRIDES:+;$WINEDLLOVERRIDES}"
exec "$sider_wrapper" "$@"
