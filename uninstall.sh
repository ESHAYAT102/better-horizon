#!/bin/sh
set -eu
gamehome=${HORIZON_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon}
launcher_home=${HORIZON_LAUNCHER_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/horizon-launcher}
python3 - "$gamehome" "$launcher_home" <<'PY'
import fcntl, json, os, pathlib, shutil, sys, tempfile

gamehome, launcherhome = map(pathlib.Path, sys.argv[1:])
version = 'native-better-visuals-0.1.3'
settings_path = launcherhome / 'settings.json'
instances_path = launcherhome / 'instances.json'
state_path = launcherhome / '.better-horizon-install.json'
bundle_path = gamehome / '.better-visuals-bundle.hnmod'
mod_path = gamehome / 'horizon-native-mods/horizon_better_visuals.hnmod'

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
            os.fchmod(temporary.fileno(), target.stat().st_mode & 0o777)
        os.replace(temporary.name, target)
    finally:
        pathlib.Path(temporary.name).unlink(missing_ok=True)

def save_object(path, previous, data, existed=True):
    if data == previous:
        return
    if not data and not existed:
        path.unlink(missing_ok=True)
    else:
        write_text(path, json.dumps(data, indent=2) + '\n')

def restore(data, key, installed, previous):
    if key in data and data[key] == installed:
        if 'value' in previous:
            data[key] = previous['value']
        else:
            data.pop(key)

if launcherhome.is_dir():
    lock = os.open(launcherhome, os.O_RDONLY)
    fcntl.flock(lock, fcntl.LOCK_EX)
state = read_object(state_path) if state_path.exists() else None
if state is not None and state.get('gamehome') != str(gamehome.resolve()):
    raise SystemExit('Use the same HORIZON_HOME as the Better Horizon install. No files changed.')
if state is None and not bundle_path.exists() and not mod_path.exists():
    print('No Better Horizon install found for these paths.')
    raise SystemExit(0)

# Parse preferences before changing any files.
settings = read_object(settings_path)
instances = read_object(instances_path)
old_settings = settings.copy()
old_instances = json.loads(json.dumps(instances))
profiles = instances.get('instances', {})
profile = profiles.get('horizon', {})
game_edits = {}

if state is None:
    # Older installers did not record previous preferences. Only switch away
    # from their known bundled version; there is no safe prior value to infer.
    restore(settings, 'selected', version, {'value': 'v0.2.97'})
    for instance in profiles.values():
        restore(instance, 'version', version, {'value': 'v0.2.97'})
    print('Legacy installation: previous launcher and game preferences were not recorded.')
else:
    preferences = dict(selected=version, instance='horizon', dev_offline=True, install_new_versions=False)
    for key, value in preferences.items():
        restore(settings, key, value, state['settings'][key])
    if profile.get('version') == version:
        restore(profile, 'version', version, state['profile_version'])
        if not profile and not state['profile_existed']:
            profiles.pop('horizon')
        if not profiles and not state['instances_key_existed']:
            instances.pop('instances')

    for filename, added, entry, previous in (
        ('horizon-mods.txt', state['added_mod_switch'], 'mod.horizon_better_visuals:true', None),
        ('horizon-graphics.txt', state['added_shader_selection'],
         'pickedShaderPack:native-horizon_better_visuals', state['previous_shader']),
    ):
        path = gamehome / filename
        if added and path.is_file():
            lines = path.read_text().splitlines()
            if entry in lines:
                if previous is None:
                    lines.remove(entry)
                else:
                    lines[lines.index(entry)] = previous
                game_edits[path] = lines

    options = gamehome / 'options.txt'
    if state['added_pack_selection'] and options.is_file():
        lines = options.read_text().splitlines()
        for index, line in enumerate(lines):
            if not line.startswith('resourcePacks:'):
                continue
            packs = json.loads(line.partition(':')[2])
            if not isinstance(packs, list):
                raise SystemExit(f'Expected a resource pack list in {options}.')
            if 'file/better-visuals.zip' in packs:
                packs.remove('file/better-visuals.zip')
                if packs or state['pack_key_existed']:
                    lines[index] = 'resourcePacks:' + json.dumps(packs, separators=(',', ':'))
                else:
                    lines.pop(index)
                game_edits[options] = lines
            break

save_object(settings_path, old_settings, settings, state is None or state['settings_file_existed'])
save_object(instances_path, old_instances, instances, state is None or state['instances_file_existed'])
for path, lines in game_edits.items():
    write_text(path, ''.join(line + '\n' for line in lines))

for path in (mod_path, gamehome / 'resourcepacks/better-visuals.zip'):
    path.unlink(missing_ok=True)
shaderhome = gamehome / 'shaderpacks/native-horizon_better_visuals'
if shaderhome.is_symlink():
    shaderhome.unlink()
elif shaderhome.is_dir():
    shutil.rmtree(shaderhome)
bundle_path.unlink(missing_ok=True)
state_path.unlink(missing_ok=True)
print('Better Horizon bundle assets removed. Downloaded launcher and client files were kept.')
PY
