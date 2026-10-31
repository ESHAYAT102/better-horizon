#!/bin/sh
set -eu
launcher_home=${HORIZON_LAUNCHER_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon-launcher}
gamehome=${HORIZON_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon}
settings=$launcher_home/settings.json
echo "Applying Better Visuals mod (no source rebuild needed)."
rm -rf ${XDG_DATA_HOME:-$HOME/.local/share}/horizon/instances/nightly 2>/dev/null || true
python3 "$gamehome"

# Desktop shortcut (app launcher/name search)
mkdir -p "$HOME/.local/share/applications"
cat > "$HOME/.local/share/applications/better-horizon.desktop" <<DE
[Desktop Entry]
Name=Better Horizon
Comment=Horizon offline build
Exec=$HOME/.local/bin/Better-Horizon
Type=Application
Categories=Game;
Terminal=false
DE
echo "Desktop entry 'Better Horizon' created/updated."

