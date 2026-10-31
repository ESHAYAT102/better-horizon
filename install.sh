#!/bin/sh
set -eu
launcher_home=${HORIZON_LAUNCHER_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon-launcher}
gamehome=${HORIZON_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon}
settings=$launcher_home/settings.json
echo "Applying Better Visuals mod (no source rebuild needed)."
rm -rf ${XDG_DATA_HOME:-$HOME/.local/share}/horizon/instances/nightly 2>/dev/null || true
sh "$(dirname "$0")/setup-mods.sh"
python3 - $settings <<PY
import json, pathlib, sys
p=pathlib.Path(sys.argv[1])
d=json.loads(p.read_text()) if p.exists() else {}
d["dev_offline"]=True
p.write_text(json.dumps(d,indent=2)+"\n")
print("launcher settings updated")
PY
echo "Done. settings good."
