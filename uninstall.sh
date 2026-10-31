#!/bin/sh
set -eu
gamehome=${HORIZON_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon}
modsdir="$gamehome/horizon-native-mods"
printf '%s\n' "Removing Better Horizon bundle assets from $gamehome"
rm -f "$modsdir/horizon_better_visuals.hnmod"
rm -f "$gamehome/resourcepacks/better-visuals.zip"
if [ -d "$gamehome/shaderpacks/better-visuals" ]; then
    rm -rf "$gamehome/shaderpacks/better-visuals"
fi
if [ -d "$gamehome/shaderpacks/native-horizon_better_visuals" ]; then
    rm -rf "$gamehome/shaderpacks/native-horizon_better_visuals"
fi
printf '%s\n' 'Better Horizon assets removed; stock Horizon and instances left alone.'
