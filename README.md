# quickshell

My [Quickshell](https://quickshell.org) desktop shell (bar, launcher, panels, lock screen and more) in QML,
packaged as a **flake** with a **Home Manager module**. Hyprland, matugen colours, one laptop: it is tuned to
my setup.

- `shell/`: the shell. Structure rules and the folder layout are in `docs/ARCHITECTURE.md`, the look in
  `docs/DESIGN.md`, the IPC targets in `docs/IPC.md`. `tools/arch-lint.py` checks the rules
  (`nix flake check` runs it).
- `greeter/`: the few files the NixOS login screen (greetd + cage) builds on, frozen so the shell's changes never reach the login (see its README). The NixOS repo reads them through `lib.greeterDir`.
- `MatugenColors.fallback.qml`: a palette seeded to `~/.cache/matugen/` so the shell starts before the
  first `matugen image` run.

## Install

```nix
inputs.quickshell = {
  url = "path:/home/licht/Projects/personal/quickshell"; # or github:<you>/quickshell
  inputs.nixpkgs.follows = "nixpkgs";
};

# in the Home Manager config
imports = [inputs.quickshell.homeManagerModules.default];
programs.licht-quickshell.enable = true;
```

| Option | Default | |
| --- | --- | --- |
| `programs.licht-quickshell.enable` | `false` | Install the shell and link it to `~/.config/quickshell` |
| `programs.licht-quickshell.liveReload` | `false` | Link to a working copy so QML edits reload with no rebuild |
| `programs.licht-quickshell.liveReloadPath` | `null` | Absolute path to this repo's `shell/` folder; required with `liveReload` |

Other tools it expects from the host: `mpv`, `aria2`, `yt-dlp`, `nh` and the root helper (`hosts/licht/system/updater.nix`),
`hyprsunset`, `wl-clipboard`, `matugen`, a PAM service `qs-lock`, and in Hyprland
`misc { allow_session_lock_restore = true }`.

## Develop

```sh
nix develop            # or direnv, with `use flake` in .envrc
qs -p shell            # run from this folder
python3 tools/arch-lint.py shell
sh tools/test-music-scripts.sh   # the scripts behind the music player (fake yt-dlp and mpv)
```
