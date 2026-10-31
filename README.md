# Better Horizon

## Install

Install:

```sh
curl -fsSL https://raw.githubusercontent.com/ESHAYAT102/better-horizon/main/install.sh | sh
```

Options:
- `HORIZON_HOME` / `XDG_DATA_HOME` controls gamehome (default ~/.local/share/horizon)
- `HORIZON_LAUNCHER_HOME` controls launcher home
- `HORIZON_API_SELECT=0` keeps current selection untouched
- `HORIZON_API_SOURCE=` uses a local checkout at the pinned commit

## Uninstall

From your preferred install location, run:

```sh
curl -fsSL https://raw.githubusercontent.com/ESHAYAT102/better-horizon/main/uninstall.sh | sh
```

`uninstall.sh` removes the local `Better Horizon` assets without destroying the base Horizon install or unrelated instances.

