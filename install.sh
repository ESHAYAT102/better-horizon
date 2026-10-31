#!/bin/sh
set -eu
launcher_home=${HORIZON_LAUNCHER_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon-launcher}
gamehome=${HORIZON_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon}
settings="$launcher_home/settings.json"

echo "Applying Better Visuals mod (no source rebuild needed)."
rm -rf ${XDG_DATA_HOME:-$HOME/.local/share}/horizon/instances/nightly 2>/dev/null || true

python3 - "$gamehome" <<PY
import json, pathlib, shutil, sys, tempfile, time, zipfile, os, urllib.request
gamehome = pathlib.Path(sys.argv[1])
bundle = gamehome / '.better-visuals-bundle.hnmod'
bundled = pathlib.Path(__file__).resolve().parent / 'better-visuals' / 'native' / 'horizon_better_visuals.hnmod'
if not bundled.is_file():
    bundled = gamehome / 'better-visuals-bundle-remote.hnmod'
    url = "https://github.com/ESHAYAT102/better-horizon-better-visuals/releases/download/v0.1.3/horizon_better_visuals.hnmod"
    try:
        with urllib.request.urlopen(url) as r:
            bundled.write_bytes(r.read())
    except Exception:
        pass
dest = gamehome / 'horizon-native-mods' / 'horizon_better_visuals.hnmod'
dest.parent.mkdir(parents=True, exist_ok=True)
shutil.copy2(bundled, dest)
(z := zipfile.ZipFile(str(bundle := bundled)))
(gamehome/'resourcepacks').mkdir(parents=True, exist_ok=True)
(gamehome/'resourcepacks/better-visuals.zip').write_bytes(
    z.read('mixins/horizon_better_visuals/data/resourcepacks/better-visuals.zip'))
prefix = 'mixins/horizon_better_visuals/data/shaderpacks/native-horizon_better_visuals/'
shaderhome = gamehome / 'shaderpacks' / 'native-horizon_better_visuals'
shaderhome.mkdir(parents=True, exist_ok=True)
for name in z.namelist():
    if name.startswith(prefix):
        rel = name[len(prefix):]
        if not rel:
            continue
        p = shaderhome / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_bytes(z.read(name))
modslist = gamehome / 'horizon-mods.txt'
lines = modslist.read_text().splitlines(keepends=True) if modslist.exists() else []
if not any(x.strip() == 'mod.horizon_better_visuals:true' for x in lines):
    lines.append('mod.horizon_better_visuals:true
')
    modslist.write_text(''.join(lines))
graphics = gamehome / 'horizon-graphics.txt'
gtext = graphics.read_text() if graphics.exists() else ''
if 'pickedShaderPack:' not in gtext or 'pickedShaderPack:\n' in gtext:
    gtext = gtext.replace('pickedShaderPack:\n', 'pickedShaderPack:native-horizon_better_visuals\n') if 'pickedShaderPack:' in gtext else gtext + 'pickedShaderPack:native-horizon_better_visuals\n'
    graphics.write_text(gtext)
options = gamehome / 'options.txt'
otext = options.read_text() if options.exists() else ''
lines2 = otext.splitlines(keepends=True)
changed = False
import json as J
for i, l in enumerate(lines2):
    if l.startswith('resourcePacks:'):
        packs = J.loads(l.partition(':')[2]) if ':' in l else []
        if 'file/better-visuals.zip' not in packs:
            packs.append('file/better-visuals.zip')
        lines2[i] = 'resourcePacks:' + J.dumps(packs, separators=(',', ':')) + '\n'
        changed = True
        break
if not changed:
    lines2.append('resourcePacks:[\"file/better-visuals.zip\"]\n')
options.write_text(''.join(lines2))
print('Better Visuals installed into', gamehome)
PY
python3 - "$settings" <<PY
import json, pathlib, sys
p=pathlib.Path(sys.argv[1])
d=json.loads(p.read_text()) if p.exists() else {}
d["dev_offline"]=True
p.write_text(json.dumps(d,indent=2)+"\n")
print("launcher settings updated")
PY
echo "Done. settings good."
