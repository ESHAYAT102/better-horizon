# Better Horizon

## Install

Close the game and both launchers before installing. Requires Linux x86_64,
curl, Python 3.8 or newer, and an official Horizon **v0.2.97** install with its
Minecraft 26.3 resources already prepared. This installer pins that specific
base release; it does not use a newer stock client in its place.

```sh
curl -fsSL https://raw.githubusercontent.com/ESHAYAT102/better-horizon/main/install.sh | sh
```

Options:
- `HORIZON_HOME` / `XDG_DATA_HOME` controls gamehome (default ~/.local/share/horizon)
- `HORIZON_LAUNCHER_HOME` controls launcher home
- Use the same paths when installing, running, and uninstalling. When using
  custom paths, launch `~/.local/bin/Better-Horizon` from an environment with
  those variables set; a desktop shortcut inherits the desktop environment.

The installer downloads the Better Horizon launcher and a **precompiled Better
Visuals game client**, verifies SHA-256 checksums, installs the ore masks and
shader, and selects `native-better-visuals-0.1.3` in the default instance.
No compilation runs on your machine. The stock executable and worlds are kept.
The first install uses the shared launcher settings to select the bundled
client and turn off automatic version installs. Reinstalling keeps your current
preferences. Reopen **Better Horizon** after installing. Installing the
launcher or `.hnmod` alone does not enable native ore glow.

## Uninstall

Close the game and both launchers first.

```sh
curl -fsSL https://raw.githubusercontent.com/ESHAYAT102/better-horizon/main/uninstall.sh | sh
```

The uninstaller removes the Better Visuals bundle assets and restores recorded
launcher and game preferences that still match the installer's changes. It
keeps later changes and unrelated instances. For installs made by older scripts
that did not record preferences, it switches bundled-version selections to
stock v0.2.97 where the old install is detected; previous preferences cannot
be recovered. The downloaded launcher, desktop shortcut, and client files are
kept.

## Older Horizon mods

[Emissive Ores](https://github.com/ESHAYAT102/horizon-emissive-ores) and
[Particular Moments](https://github.com/ESHAYAT102/horizon-particular-moments)
are archived `.hmod` experiments that depended on the unmerged
[WebAssembly API proposal](https://github.com/horizon-rust/horizon/pull/2888).
Their downloads are for the corresponding test clients. The archived
[Emberlight v0.3.1 release](https://github.com/ESHAYAT102/horizon-shine-embers/releases/tag/v0.3.1)
instead ships a native `.hnmod` for Horizon clients with native visual hook API
8 or later; Emberlight's older `.hmod` and root installer are for the legacy
WebAssembly test client. These are separate from the Better Horizon install.
