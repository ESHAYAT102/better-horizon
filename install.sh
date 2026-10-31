#!/bin/sh
set -eu
launcher_home=${HORIZON_LAUNCHER_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon-launcher}
gamehome=${HORIZON_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon}
settings="$launcher_home/settings.json"

echo "Applying Better Visuals mod to the existing Horizon install (no rebuild)."
rm -rf "${XDG_DATA_HOME:-$HOME/.local/share}/horizon/instances/nightly" 2>/dev/null || true
sh "$(dirname "$0")/setup-mods.sh"
python3 - "$settings" <<'PY'
import json, pathlib
p=pathlib.Path(__import__('sys').argv[1])
d=json.loads(p.read_text()) if p.exists() else {}
d['dev_offline']=True
p.write_text(json.dumps(d,indent=2)+'\n')
print('launcher settings updated')
PY

launcherpath="$HOME/.local/bin/Better-Horizon"
launcherhome="$HOME/.local/share/applications"
zipdir='/tmp/better-horizon-launcher-0040035'
if command -v unzip >/dev/null 2>&1; then :; fi
mkdir -p "$HOME/.local/bin" "$launcherhome"
if curl -fsSL -o /tmp/better-horizon-launcher 'https://github.com/ESHAYAT102/better-horizon/releases/download/horizon/better-horizon' 2>/dev/null; then
  chmod +x /tmp/better-horizon-launcher
  cp /tmp/better-horizon-launcher "$launcherpath"
  cat > "$launcherhome/Better-Horizon.desktop" <<DE
[Desktop Entry]
Name=Better Horizon
Exec=$launcherpath
Type=Application
Categories=Game;
Terminal=false
DE
  echo "Better Horizon launcher installed to $launcherpath"
else
  echo "could not download launcher binary; using stock Horizon launcher only" >&2
fi
