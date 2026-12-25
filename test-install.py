"""Run with python3 test-install.py. No live launcher, downloads, or game files."""

import hashlib
import io
import json
import os
from pathlib import Path
import re
import subprocess
import tarfile
import tempfile
import unittest
import zipfile


ROOT = Path(__file__).resolve().parent


class InstallTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        root = Path(temporary.name)
        self.game = root / 'game'
        self.game.mkdir()
        self.launcher = root / 'launcher'
        (self.launcher / 'versions/v0.2.97/.local/horizon-client/26.3').mkdir(parents=True)
        self.settings = self.launcher / 'settings.json'
        self.instances = self.launcher / 'instances.json'
        self.env = dict(os.environ, HOME=str(root), HORIZON_HOME=str(self.game),
                        HORIZON_LAUNCHER_HOME=str(self.launcher))

        release = root / 'release'
        release.mkdir()
        archives = (
            ('better-visuals-client-linux-x86_64.tar.gz', 'horizon-client',
             b'\x7fELF horizon_better_visuals fixture'),
            ('better-horizon-linux-x86_64.tar.gz', 'better-horizon', b'fixture launcher'),
        )
        for filename, member, data in archives:
            with tarfile.open(release / filename, 'w:gz') as archive:
                info = tarfile.TarInfo(member)
                info.size = len(data)
                archive.addfile(info, io.BytesIO(data))
        with zipfile.ZipFile(release / 'horizon_better_visuals-0.1.4.hnmod', 'w') as bundle:
            base = 'mixins/horizon_better_visuals/data/'
            bundle.writestr(base + 'resourcepacks/better-visuals.zip', b'fixture pack')
            bundle.writestr(base + 'shaderpacks/native-horizon_better_visuals/test', b'fixture shader')

        installer = (ROOT / 'install.sh').read_text()
        installer = re.sub(r"^release = '.*'$", f"release = '{release.as_uri()}/'",
                           installer, flags=re.MULTILINE)
        for asset in release.iterdir():
            digest = hashlib.sha256(asset.read_bytes()).hexdigest()
            installer, count = re.subn(
                rf"('{re.escape(asset.name)}',\s*')[a-f0-9]{{64}}'", rf"\g<1>{digest}'", installer)
            self.assertEqual(count, 1)
        self.installer = root / 'install.sh'
        self.installer.write_text(installer)

    def run_script(self, script, success=True, env=None):
        result = subprocess.run(['sh', str(script)], env=env or self.env,
                                capture_output=True, text=True)
        self.assertEqual(result.returncode == 0, success, result.stdout + result.stderr)

    def test_restore_preferences_and_keep_later_changes(self):
        self.settings.write_text('{"selected":"other","instance":"private","dev_offline":false}')
        self.instances.write_text('{"instances":{"horizon":{"version":"previous"},"private":{"version":"keep"}}}')
        options = self.game / 'options.txt'
        options.write_text('resourcePacks:["file/old.zip"]\n')
        graphics = self.game / 'horizon-graphics.txt'
        graphics.write_text('pickedShaderPack:\n')
        self.run_script(self.installer)
        installed = json.loads(self.settings.read_text())
        self.assertEqual(installed['selected'], 'native-better-visuals-0.1.3')
        self.assertFalse(installed['install_new_versions'])
        self.settings.write_text(json.dumps(dict(installed, instance='new', unrelated=17)))
        options.write_text('resourcePacks:["file/better-visuals.zip","file/new.zip"]\n')
        self.run_script(self.installer)
        self.assertEqual(json.loads(self.settings.read_text())['instance'], 'new')
        self.run_script(ROOT / 'uninstall.sh', success=False,
                        env=dict(self.env, HORIZON_HOME=str(self.game / 'wrong')))
        self.run_script(ROOT / 'uninstall.sh')
        self.run_script(ROOT / 'uninstall.sh')
        self.assertEqual(json.loads(self.settings.read_text()),
                         dict(selected='other', instance='new', dev_offline=False, unrelated=17))
        self.assertEqual(json.loads(self.instances.read_text()),
                         {'instances': {'horizon': {'version': 'previous'}, 'private': {'version': 'keep'}}})
        self.assertEqual(options.read_text(), 'resourcePacks:["file/new.zip"]\n')
        self.assertEqual(graphics.read_text(), 'pickedShaderPack:\n')
        self.assertFalse((self.game / 'horizon-native-mods/horizon_better_visuals.hnmod').exists())

    def test_missing_preferences_and_invalid_input(self):
        options = self.game / 'options.txt'
        options.write_text('resourcePacks:invalid\n')
        self.run_script(self.installer, success=False)
        self.assertFalse((self.launcher / '.better-horizon-install.json').exists())
        self.assertFalse((self.game / 'horizon-native-mods').exists())
        options.unlink()
        self.run_script(self.installer)
        self.run_script(ROOT / 'uninstall.sh')
        self.assertFalse(self.settings.exists())
        self.assertFalse(self.instances.exists())

    def test_legacy_uninstall_does_not_guess_preferences(self):
        (self.game / '.better-visuals-bundle.hnmod').touch()
        self.settings.write_text('{"selected":"native-better-visuals-0.1.3","install_new_versions":false}')
        self.run_script(ROOT / 'uninstall.sh')
        self.assertEqual(json.loads(self.settings.read_text()),
                         dict(selected='v0.2.97', install_new_versions=False))

    def test_retry_after_interrupted_install_keeps_original_preferences(self):
        download = Path(self.env['HOME']) / '.local/bin/Better-Horizon.download'
        download.mkdir(parents=True)
        self.settings.write_text('{"install_new_versions":true}')
        self.run_script(self.installer, success=False)
        self.assertTrue((self.launcher / '.better-horizon-install.json').is_file())
        self.assertEqual(json.loads(self.settings.read_text()), dict(install_new_versions=True))
        download.rmdir()
        self.run_script(self.installer)
        self.assertFalse(json.loads(self.settings.read_text())['install_new_versions'])
        self.run_script(ROOT / 'uninstall.sh')
        self.assertEqual(json.loads(self.settings.read_text()), dict(install_new_versions=True))

    def test_reinstall_after_old_uninstaller_selects_client(self):
        # The old uninstaller left the bundle copy and the client behind.
        (self.game / '.better-visuals-bundle.hnmod').touch()
        client = self.launcher / 'versions/native-better-visuals-0.1.3/horizon-client'
        client.parent.mkdir()
        client.touch()
        self.settings.write_text('{"selected":"v0.2.97"}')
        self.run_script(self.installer)
        self.assertEqual(json.loads(self.settings.read_text())['selected'], 'native-better-visuals-0.1.3')
        self.run_script(ROOT / 'uninstall.sh')
        self.assertEqual(json.loads(self.settings.read_text()), dict(selected='v0.2.97'))

    def test_oldest_install_without_bundle_copy_or_client(self):
        mod = self.game / 'horizon-native-mods/horizon_better_visuals.hnmod'
        mod.parent.mkdir()
        mod.touch()
        self.run_script(ROOT / 'uninstall.sh')
        self.assertFalse(mod.exists())
        mod.touch()
        self.settings.write_text('{"selected":"v0.2.97"}')
        self.run_script(self.installer)
        self.assertEqual(json.loads(self.settings.read_text())['selected'], 'native-better-visuals-0.1.3')
        self.run_script(ROOT / 'uninstall.sh')
        self.assertEqual(json.loads(self.settings.read_text()), dict(selected='v0.2.97'))


if __name__ == '__main__':
    unittest.main()
