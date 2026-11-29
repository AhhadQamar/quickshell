# Architecture of the new shell (`shell/`)

The old shell stays in `config/` until every surface has moved. Run the new one
beside it with `qs -p shell`, or switch the Home Manager module with
`programs.licht-quickshell.variant = "new"`.

## Folders and who may import whom

| Folder | Holds | May import |
|---|---|---|
| `core/` | tokens, icons, the bar-plus-stage outline shape | core |
| `components/` | small reusable pieces: chip, ruler, meter, rows | core, components |
| `services/` | state and logic with no visuals (singletons) | core, services |
| `bar/` | what is drawn inside the bar | core, components, services, bar |
| `host/` | the window, the Surface contract, IPC glue | core, components, services, bar, host |
| `surfaces/<name>/` | one big surface per folder | core, components, services, host |
| `standalone/` | lock, region screenshot, polkit: own windows | core, components, services, host, standalone |

`tools/arch-lint.py` enforces this, plus:

- no file over 400 lines
- window types (`PanelWindow`, ...) only in `host/` and `standalone/`
- no raw colours outside `core/`, no literal font sizes outside `core/` and `components/`
- `pragma Singleton` before any curly brace in the file
- every `surfaces/<name>/` is listed in `SurfaceState.available`, and the reverse

Run it with `python3 tools/arch-lint.py shell`, or `nix flake check`
(new files must be `git add`ed first for flakes to see them).

## Adding a surface

1. Create `surfaces/<name>/<Name>Surface.qml`, rooted at `Surface`. Set
   `preferredWidth` and `preferredHeight`; set `modal: true` if a click outside
   should close it.
2. Add `"<name>"` to `SurfaceState.available`.
3. Add `SurfaceIpc { target: "<name>" }` to `shell.qml` if a bind uses it.
4. Read data from `services/`; never start processes from a surface.

## Surface kinds

- **Neck stage**: what `Host` draws today (centered, fused to the bar).
- **Drop tab**: small, under the bar item that opened it. Not built yet.
