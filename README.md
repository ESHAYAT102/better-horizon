# Better Horizon

## Install

Close the game and launcher before installing. Requires Linux x86_64 and an
official Horizon **v0.2.97** install with its Minecraft 26.3 resources prepared.

```sh
curl -fsSL https://raw.githubusercontent.com/ESHAYAT102/better-horizon/main/install.sh | sh
```

Options:
- `HORIZON_HOME` / `XDG_DATA_HOME` controls gamehome (default ~/.local/share/horizon)
- `HORIZON_LAUNCHER_HOME` controls launcher home

The installer downloads the Better Horizon launcher and a **precompiled Better
Visuals game client**, verifies SHA-256 checksums, installs the ore masks and
shader, and selects `native-better-visuals-0.1.3` in the default instance.
No compilation runs on your machine. Stock Horizon stays unchanged; the new
client reuses your prepared resources and existing worlds. Reopen **Better
Horizon** after installing. Installing the launcher or `.hnmod` alone does not
enable native ore glow.

## Uninstall

```sh
curl -fsSL https://raw.githubusercontent.com/ESHAYAT102/better-horizon/main/uninstall.sh | sh
```

`uninstall.sh` removes the local `Better Horizon` assets without destroying the base Horizon install or unrelated instances.
It switches instances using the bundled client back to stock v0.2.97 and leaves
the downloaded client files in place.
