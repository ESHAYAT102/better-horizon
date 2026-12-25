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
import fcntl, hashlib, io, json, os, pathlib, shutil, sys, tarfile, tempfile, zipfile, urllib.request
gamehome = pathlib.Path(sys.argv[1])
launcherhome = pathlib.Path(sys.argv[2])
base = launcherhome / 'versions/v0.2.97'
if not (base / '.local/horizon-client/26.3').is_dir():
    raise SystemExit('Prepare official Horizon v0.2.97 in the launcher first, then rerun this installer. No files changed.')

version = 'native-better-visuals-0.1.3'
preferences = dict(selected=version, instance='horizon', dev_offline=True, install_new_versions=False)
settings_path = launcherhome / 'settings.json'
instances_path = launcherhome / 'instances.json'
state_path = launcherhome / '.better-horizon-install.json'

def read_object(path):
    data = json.loads(path.read_text()) if path.exists() else {}
    if not isinstance(data, dict):
        raise SystemExit(f'Expected a JSON object in {path}.')
    return data

def write_text(path, content):
    target = path.resolve()
    temporary = tempfile.NamedTemporaryFile(mode='w', dir=target.parent, delete=False)
    try:
        with temporary:
            temporary.write(content)
            if target.exists():
                os.fchmod(temporary.fileno(), target.stat().st_mode & 0o777)
        os.replace(temporary.name, target)
    finally:
        pathlib.Path(temporary.name).unlink(missing_ok=True)

def write_json(path, data):
    write_text(path, json.dumps(data, indent=2) + '\n')

def original_value(data, key):
    return {'value': data[key]} if key in data else {}

# Serialize install/uninstall for the same launcher home without creating a lock file.
lock = os.open(launcherhome, os.O_RDONLY)
fcntl.flock(lock, fcntl.LOCK_EX)
bundle = gamehome / ".better-visuals-bundle.hnmod"
dest = gamehome / "horizon-native-mods" / "horizon_better_visuals.hnmod"
pack_path = gamehome / "resourcepacks" / "better-visuals.zip"
shaderhome = gamehome / "shaderpacks" / "native-horizon_better_visuals"
assets_exist = any(path.exists() or path.is_symlink() for path in (dest, pack_path, shaderhome))
# Older installers left no record. Their uninstaller left only the bundle copy behind.
legacy_install = not state_path.exists() and assets_exist and (bundle.exists() or dest.exists())
if state_path.exists():
    state = read_object(state_path)
    if state.get('gamehome') != str(gamehome.resolve()):
        raise SystemExit('Use the same HORIZON_HOME as the existing Better Horizon install, or uninstall it first.')
else:
    state = None
    if assets_exist and not legacy_install:
        raise SystemExit('Better Visuals assets already exist without an install record. Move them aside before installing.')

instances = read_object(instances_path)
profiles = instances.get('instances', {})
profile = profiles.get('horizon', {})
settings = read_object(settings_path)
modslist = gamehome / "horizon-mods.txt"
mod_lines = modslist.read_text().splitlines() if modslist.exists() else []
mod_entry = 'mod.horizon_better_visuals:true'
add_mod = not any(line.startswith('mod.horizon_better_visuals:') for line in mod_lines)
graphics = gamehome / "horizon-graphics.txt"
graphics_lines = graphics.read_text().splitlines() if graphics.exists() else []
shader_previous = next((line for line in graphics_lines if line.startswith('pickedShaderPack:')), None)
add_shader = shader_previous in (None, 'pickedShaderPack:')
shader_entry = 'pickedShaderPack:native-horizon_better_visuals'
options = gamehome / "options.txt"
option_lines = options.read_text().splitlines() if options.exists() else []
pack_index = next((i for i, line in enumerate(option_lines) if line.startswith('resourcePacks:')), None)
packs = [] if pack_index is None else json.loads(option_lines[pack_index].partition(':')[2])
if not isinstance(packs, list) or not all(isinstance(pack, str) for pack in packs):
    raise SystemExit(f'Expected a resource pack list in {options}.')
pack_name = 'file/better-visuals.zip'
add_pack = pack_name not in packs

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
    release + 'horizon_better_visuals-0.1.4.hnmod',
    '14755b773a842b130764ba38b4dfacfb01ef28818e75ce4c6e5b2eedec805faa')
launcher_archive = download(release + 'better-horizon-linux-x86_64.tar.gz',
    '3dba68b6783da8813394b6bcaa04bb62365498e17b0fdd8ee20de339eb4bc3eb')
with tarfile.open(fileobj=io.BytesIO(launcher_archive), mode='r:gz') as archive:
    member = archive.getmember('better-horizon')
    if not member.isfile():
        raise SystemExit('Launcher archive does not contain a regular executable.')
    launcher = archive.extractfile(member).read()
with zipfile.ZipFile(io.BytesIO(bundle_data)) as bundle_zip:
    pack_data = bundle_zip.read("mixins/horizon_better_visuals/data/resourcepacks/better-visuals.zip")
    prefix = "mixins/horizon_better_visuals/data/shaderpacks/native-horizon_better_visuals/"
    shader_files = {
        name[len(prefix):]: bundle_zip.read(name)
        for name in bundle_zip.namelist() if name.startswith(prefix) and not name.endswith('/')
    }
if state is None:
    state = {
        'gamehome': str(gamehome.resolve()),
        'settings': {key: original_value(settings, key) for key in preferences},
        'settings_file_existed': settings_path.exists(),
        'instances_file_existed': instances_path.exists(),
        'instances_key_existed': 'instances' in instances,
        'profile_existed': 'horizon' in profiles,
        'profile_version': original_value(profile, 'version'),
        'added_mod_switch': add_mod and not legacy_install,
        'added_shader_selection': add_shader and not legacy_install,
        'previous_shader': shader_previous,
        'added_pack_selection': add_pack and not legacy_install,
        'pack_key_existed': pack_index is not None,
        # The oldest installers never installed or selected the bundled client.
        'complete': legacy_install and (launcherhome / 'versions' / version / 'horizon-client').exists(),
    }
    if settings.get('selected') == version:
        state['settings']['selected'] = {'value': 'v0.2.97'}
    if profile.get('version') == version:
        state['profile_version'] = {'value': 'v0.2.97'}
    # Record the preferences before any changes, including on a partial install.
    write_json(state_path, state)

binhome = pathlib.Path.home() / '.local/bin'
binhome.mkdir(parents=True, exist_ok=True)
launcher_temp = binhome / 'Better-Horizon.download'
launcher_temp.write_bytes(launcher)
launcher_temp.chmod(0o755)
launcher_temp.replace(binhome / 'Better-Horizon')
gamehome.mkdir(parents=True, exist_ok=True)
bundle.write_bytes(bundle_data)
dest.parent.mkdir(parents=True, exist_ok=True)
shutil.copy2(bundle, dest)
pack_path.parent.mkdir(parents=True, exist_ok=True)
pack_path.write_bytes(pack_data)
shaderhome.mkdir(parents=True, exist_ok=True)
for name, data in shader_files.items():
    path = shaderhome / name
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
if not state.get('complete'):
    if state['added_mod_switch'] and add_mod:
        write_text(modslist, '\n'.join([*mod_lines, mod_entry]) + '\n')
    if state['added_shader_selection'] and add_shader:
        if shader_previous is None:
            graphics_lines.append(shader_entry)
        else:
            graphics_lines[graphics_lines.index(shader_previous)] = shader_entry
        write_text(graphics, '\n'.join(graphics_lines) + '\n')
    if state['added_pack_selection'] and add_pack:
        pack_line = 'resourcePacks:' + json.dumps([*packs, pack_name], separators=(",", ":"))
        if pack_index is None:
            option_lines.append(pack_line)
        else:
            option_lines[pack_index] = pack_line
        write_text(options, '\n'.join(option_lines) + '\n')
print("Better Visuals installed into", gamehome)

# Reuse the player's prepared resources, never distribute Mojang assets or replace stock.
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

# The default instance overrides settings.selected: update both on first install.
if not state.get('complete'):
    if original_value(profile, 'version') == state['profile_version']:
        instances.setdefault('instances', {}).setdefault('horizon', {})['version'] = version
        write_json(instances_path, instances)
    for key, previous in state['settings'].items():
        if original_value(settings, key) == previous:
            settings[key] = preferences[key]
    write_json(settings_path, settings)
    state['complete'] = True
    write_json(state_path, state)
    print('Selected the precompiled Better Visuals client. Reopen Better Horizon.')
else:
    print('Reinstalled the Better Visuals client. Existing launcher and game preferences were kept.')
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
echo "Done. Select the Better Visuals client in Better Horizon if it is not already selected."
