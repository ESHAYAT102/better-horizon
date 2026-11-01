#!/bin/sh
set -eu
launcher_home=${HORIZON_LAUNCHER_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon-launcher}
gamehome=${HORIZON_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon}

echo "Applying Better Visuals mod (no source rebuild needed)."
case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) ;;
    *) echo 'The precompiled Better Visuals client currently requires Linux x86_64.' >&2; exit 1 ;;
esac

python3 - "$gamehome" "$launcher_home" <<'PYEOF'
import hashlib, io, json, pathlib, shutil, sys, tarfile, zipfile, urllib.request
gamehome = pathlib.Path(sys.argv[1])
launcherhome = pathlib.Path(sys.argv[2])
base = launcherhome / 'versions/v0.2.97'
if not (base / '.local/horizon-client/26.3').is_dir():
    raise SystemExit('Prepare official Horizon v0.2.97 in the launcher first, then rerun this installer. No files changed.')

def download(url, digest):
    with urllib.request.urlopen(url, timeout=120) as response:
        data = response.read()
    if hashlib.sha256(data).hexdigest() != digest:
        raise SystemExit('Download checksum mismatch; installation stopped.')
    return data

release = 'https://github.com/ESHAYAT102/better-horizon/releases/download/better-horizon-v0.2.27/'
client_archive = download(release + 'better-visuals-client-linux-x86_64.tar.gz',
    '076aeef80fb96d7cfaaac4cee2d9ac13b4add2b8a4bea338cd8e7adfc24c2ee6')
with tarfile.open(fileobj=io.BytesIO(client_archive), mode='r:gz') as archive:
    member = archive.getmember('horizon-client')
    if not member.isfile():
        raise SystemExit('Client archive does not contain a regular executable.')
    client = archive.extractfile(member).read()
if not client.startswith(b'\x7fELF') or b'horizon_better_visuals' not in client:
    raise SystemExit('Client download is not a Better Visuals Linux executable.')

bundle_data = download(
    'https://raw.githubusercontent.com/ESHAYAT102/better-horizon/main/better-visuals/native/horizon_better_visuals.hnmod',
    '1e5917742b4042b88290cdefbd511106003d1cf718c44b8a3ed0d5c10ace675a')
launcher_archive = download(release + 'better-horizon-linux-x86_64.tar.gz',
    '3dba68b6783da8813394b6bcaa04bb62365498e17b0fdd8ee20de339eb4bc3eb')
with tarfile.open(fileobj=io.BytesIO(launcher_archive), mode='r:gz') as archive:
    member = archive.getmember('better-horizon')
    if not member.isfile():
        raise SystemExit('Launcher archive does not contain a regular executable.')
    launcher = archive.extractfile(member).read()
binhome = pathlib.Path.home() / '.local/bin'
binhome.mkdir(parents=True, exist_ok=True)
launcher_temp = binhome / 'Better-Horizon.download'
launcher_temp.write_bytes(launcher)
launcher_temp.chmod(0o755)
launcher_temp.replace(binhome / 'Better-Horizon')
gamehome.mkdir(parents=True, exist_ok=True)
bundle = gamehome / ".better-visuals-bundle.hnmod"
bundle.write_bytes(bundle_data)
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
lines = modslist.read_text().splitlines() if modslist.exists() else []
lines = [line for line in lines if not line.startswith('mod.horizon_better_visuals:')]
lines.append('mod.horizon_better_visuals:true')
modslist.write_text('\n'.join(lines) + '\n')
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

# Reuse the player's prepared resources, never distribute Mojang assets or replace stock.
version = 'native-better-visuals-0.1.3'
versionhome = launcherhome / 'versions' / version
versionhome.mkdir(parents=True, exist_ok=True)
resources = versionhome / '.local'
if not resources.exists():
    resources.symlink_to((base / '.local').resolve(), target_is_directory=True)
temporary = versionhome / 'horizon-client.download'
temporary.write_bytes(client)
temporary.chmod(0o755)
temporary.replace(versionhome / 'horizon-client')
(versionhome / '.installed').touch()
(versionhome / 'native-mods.json').write_text(json.dumps({
    'base': 'v0.2.97', 'horizon': 'efc875c37e174ac27cebb712c2449c0fdc17a484',
    'mods': [{'id': 'horizon_better_visuals', 'version': '0.1.3'}]}))

# The default instance overrides settings.selected: update both, keeping the same worlds.
instances_path = launcherhome / 'instances.json'
instances = json.loads(instances_path.read_text()) if instances_path.exists() else {'instances': {}}
instances.setdefault('instances', {}).setdefault('horizon', {})['version'] = version
instances_path.write_text(json.dumps(instances, indent=2) + '\n')
settings_path = launcherhome / 'settings.json'
settings = json.loads(settings_path.read_text()) if settings_path.exists() else {}
settings.update(selected=version, instance='horizon', dev_offline=True, install_new_versions=False)
settings_path.write_text(json.dumps(settings, indent=2) + '\n')
print('Selected the precompiled Better Visuals client. Close the game and launcher, then reopen Better Horizon.')
PYEOF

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
echo "Done. Better Horizon will launch the Better Visuals client, not stock Horizon."
