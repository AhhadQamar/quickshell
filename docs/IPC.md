# IPC contract

Your Hyprland binds call `qs ipc call <target> <function>`. The new shell keeps
the same targets so the binds do not change. Status in the new shell:

| Target | Functions (old shell) | New shell |
|---|---|---|
| `downloads` | toggle open close add addx grab schedule whendone cancelaction usage pause resume | done (`host/DownloadsIpc.qml`) |
| `launcher` | toggle open close | done |
| `powermenu` | toggle open close | done (surface `power`) |
| `clipboard` | toggle open close clear pin incognito | done (`host/ClipboardIpc.qml`) |
| `notifications` | toggle open close clear dnd dndfor unread | done (toasts are `standalone/Toasts.qml`) |
| `wallpaper` | toggle open close rescan | done |
| `nightlight` | toggle open close power reapply | done (`host/NightLightIpc.qml`) |
| `screentime` | toggle open close show | done (`host/ScreenTimeIpc.qml`) |
| `lock` | lock | done (`standalone/Lock.qml`; there is no unlock command, the password is the only way out) |
| `capture` | toggle open close show add daily task | done (`surfaces/inbox`: quick capture into the Obsidian vault, `Config.vaultDir`) |
| `pkgsearch` | toggle open close search | done: the launcher, started on `pkg ` (package search is part of the launcher; see `services/Pkgs.qml` and `shell/nixsearch/`) |
| `sysupd` | toggle open close check preview apply test boot cancel | done (`host/UpdaterIpc.qml`) |
| `music` | toggle open close media playpause next prev stop rescan download resume like shuffleall sleep lyrics | toggle open close media playpause next prev stop rescan resume shuffleall sleep like download are done (surface `music`: albums, tracks, queue, online, playlists). `lyrics` is pending (phase 3) |
| `focus` | toggle | done, with start stop status (`host/ClockIpc.qml`) |
| `screenshot` | toggle open show showTo close | done (`standalone/Screenshot.qml`) |

Extra in the new shell: `shell open <name>`, `shell close`, `shell status`.
Locking is `qs ipc call lock lock` (hypridle's `lock_cmd`). The polkit prompt and the updater's schedule have no IPC: polkit and a timer start them.

## Development helper (`dev`)

Only in the new shell, and only when started with `QS_DEV=1 quickshell -p shell`.
Fakes the states the bar shows so colours and animations
can be checked without real data:

`dev osd <volume|brightness|mic|caps|num|dnd>` (show the on-screen display), `dev unread <n>`, `dev dnd <true|false>`, `dev update <none|available|busy|failed|reboot>`,
`dev downloads <count> <progress 0..1>`, `dev status` (what every service reports).
Run them with `qs -p shell ipc call dev ...`.

## Clock and focus

Both live in the new shell (`host/ClockIpc.qml`):

- `clock toggle | open | close | show <timer|pomodoro|stopwatch|alarms>`,
  `clock timer <minutes>`, `clock pomodoro`, `clock stopwatch`, `clock alarm <HH:MM>`
- `screentime toggle | open | close | show <day|week|month>`
- `lock lock` (there is no unlock command: the password is the only way out)
- `nightlight toggle | open | close | power | reapply` (`reapply` is for hypridle, after the screen wakes)
- `focus toggle | start | stop | status`

Click the clock for the calendar, right click it (or click the time-left chip) for the clock tab.
