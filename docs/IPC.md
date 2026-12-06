# IPC contract

Your Hyprland binds call `qs ipc call <target> <function>`. The new shell keeps
the same targets so the binds do not change. Status in the new shell:

| Target | Functions (old shell) | New shell |
|---|---|---|
| `downloads` | toggle open close add addx grab schedule whendone cancelaction usage pause resume | toggle, open, close (the rest in phase 2) |
| `launcher` | toggle open close | done |
| `powermenu` | toggle open close | done (surface `power`) |
| `clipboard` | toggle open close clear pin incognito | pending |
| `notifications` | toggle open close clear dnd dndfor unread | done (toasts are `standalone/Toasts.qml`) |
| `wallpaper` | toggle open close rescan | done |
| `nightlight` | toggle open close power reapply | pending |
| `screentime` | toggle open close show | pending |
| `capture` | toggle | pending (standalone) |
| `pkgsearch` | toggle open close search | done: the launcher, started on `pkg ` (package search is part of the launcher; see `services/Pkgs.qml` and `shell/nixsearch/`) |
| `sysupd` | toggle open close check preview apply test boot cancel | pending |
| `music` | toggle open close media playpause next prev stop rescan download resume like shuffleall sleep lyrics | toggle open close media playpause next prev stop rescan resume shuffleall sleep like download are done (surface `music`: albums, tracks, queue, online, playlists). `lyrics` is pending (phase 3) |
| `focus` | toggle | pending (the state is in `services/Clocks.qml`; the bar's countdown chip already shows it) |
| `screenshot` | toggle open show showTo close | pending (standalone) |

Extra in the new shell: `shell open <name>`, `shell close`, `shell status`.
Locking goes through `loginctl lock-session`, not through the shell.

## Development helper (`dev`)

Only in the new shell, and only when started with `QS_DEV=1 quickshell -p shell`.
Fakes the states the bar shows so colours and animations
can be checked without real data:

`dev osd <volume|brightness|mic|caps|num|dnd>` (show the on-screen display), `dev unread <n>`, `dev dnd <true|false>`, `dev update <none|available|busy|failed|reboot>`,
`dev downloads <count> <progress 0..1>`, `dev status` (what every service reports).
Run them with `qs -p shell ipc call dev ...`.
