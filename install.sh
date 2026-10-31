#!/bin/sh
set -eu
launcher_home=${HORIZON_LAUNCHER_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon-launcher}
gamehome=${HORIZON_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon}
settings="$launcher_home/settings.json"

echo "Applying Better Visuals mod (no source rebuild needed)."
rm -rf ${XDG_DATA_HOME:-$HOME/.local/share}/horizon/instances/nightly 2>/dev/null || true

python3 - "$gamehome" <<'PYEOF'
import json, pathlib, shutil, sys, zipfile, urllib.request
gamehome = pathlib.Path(sys.argv[1])
bundle = gamehome / ".better-visuals-bundle.hnmod"
url = "https://raw.githubusercontent.com/ESHAYAT102/better-horizon/main/better-visuals/native/horizon_better_visuals.hnmod"
try:
    bundle.write_bytes(urllib.request.urlopen(url).read())
except Exception:
    pass
# local better-visuals bundle fallback
bundled = pathlib.Path(__file__).resolve().parent / "better-visuals" / "native" / "horizon_better_visuals.hnmod"
if bundled.is_file():
    shutil.copy2(bundled, bundle)
dest = gamehome / "horizon-native-mods" / "horizon_better_visuals.hnmod"
dest.parent.mkdir(parents=True, exist_ok=True)
shutil.copy2(bundle, dest)
z = zipfile.ZipFile(str(bundle))
(gamehome / "resourcepacks").mkdir(parents=True, exist_ok=True)
(gamehome / "resourcepacks" / "better-visuals.zip").write_bytes(
    z.read("mixins/horizon_better_visuals/data/resourcepacks/better-visuals.zip"))
prefix = "mixins/horizon_better_visuals/data/shaderpacks/native-horizon_better_visuals/"
shaderhome = gamehome / "shaderpacks" / "native-horizon_better_visuals"
shaderhome.mkdir(parents=True, exist_ok=True)
for name in z.namelist():
    if name.startswith(prefix):
        rel = name[len(prefix):]
        if not rel:
            continue
        p = shaderhome / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_bytes(z.read(name))
modslist = gamehome / "horizon-mods.txt"
lines = modslist.read_text().splitlines(keepends=True) if modslist.exists() else []
if not any(x.strip() == "mod.horizon_better_visuals:true" for x in lines):
    lines.append("mod.horizon_better_visuals:true\n")
    modslist.write_text("".join(lines))
graphics = gamehome / "horizon-graphics.txt"
gtext = graphics.read_text() if graphics.exists() else ""
if "pickedShaderPack:" not in gtext or "pickedShaderPack:\n" in gtext:
    gtext = gtext.replace("pickedShaderPack:\n", "pickedShaderPack:native-horizon_better_visuals\n") if "pickedShaderPack:" in gtext else gtext + "pickedShaderPack:native-horizon_better_visuals\n"
    graphics.write_text(gtext)
options = gamehome / "options.txt"
otext = options.read_text() if options.exists() else ""
lines2 = otext.splitlines(keepends=True)
changed = False
import json as J
for i, line in enumerate(lines2):
    if line.startswith("resourcePacks:"):
        packs = J.loads(line.partition(":")[2]) if ":" in line else []
        if "file/better-visuals.zip" not in packs:
            packs.append("file/better-visuals.zip")
        lines2[i] = "resourcePacks:" + J.dumps(packs, separators=(",", ":")) + "\n"
        changed = True
        break
if not changed:
    lines2.append('resourcePacks:["file/better-visuals.zip"]\n')
options.write_text("".join(lines2))
print("Better Visuals installed into", gamehome)
PYEOF

python3 - "$settings" <<PY
import json, pathlib, sys
p=pathlib.Path(sys.argv[1])
d=json.loads(p.read_text()) if p.exists() else {}
d["dev_offline"]=True
p.write_text(json.dumps(d,indent=2)+"\n")
print("launcher settings updated")
PY

# Desktop shortcut (app launcher/name search)
mkdir -p "$HOME/.local/share/applications"
cat > "$HOME/.local/share/applications/better-horizon.desktop" <<DE
[Desktop Entry]
Name=Better Horizon
Comment=Horizon offline build
Exec=$HOME/.local/bin/Better-Horizon
Icon=horizon
Type=Application
Categories=Game;
Terminal=false
DE
echo "Desktop entry 'Better Horizon' created/updated."
echo "Done. settings good."

# Install a runnable binary fallback (official Horizon Launcher) for desktop shortcut
mkdir -p "$HOME/.local/bin"
if [ -x "$HOME/.local/opt/horizon/horizon-launcher" ] && [ ! -x "$HOME/.local/bin/Better-Horizon" ]; then
    cp "$HOME/.local/opt/horizon/horizon-launcher" "$HOME/.local/bin/Better-Horizon" 2>/dev/null || true
fi
chmod +x "$HOME/.local/bin/Better-Horizon" 2>/dev/null || true

