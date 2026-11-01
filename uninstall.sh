#!/bin/sh
set -eu
gamehome=${HORIZON_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon}
launcher_home=${HORIZON_LAUNCHER_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon-launcher}
python3 - "$launcher_home" <<'PY'
import json, pathlib, sys
home = pathlib.Path(sys.argv[1])
version = 'native-better-visuals-0.1.3'
settings_path = home / 'settings.json'
if settings_path.exists():
    settings = json.loads(settings_path.read_text())
    if settings.get('selected') == version:
        settings['selected'] = 'v0.2.97'
        settings_path.write_text(json.dumps(settings, indent=2) + '\n')
instances_path = home / 'instances.json'
if instances_path.exists():
    instances = json.loads(instances_path.read_text())
    for instance in instances.get('instances', {}).values():
        if instance.get('version') == version:
            instance['version'] = 'v0.2.97'
    instances_path.write_text(json.dumps(instances, indent=2) + '\n')
PY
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
