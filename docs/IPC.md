# IPC

Hyprland binds call `qs ipc call <target> <function>`. The targets and what answers them:

| Target | Functions | Where |
|---|---|---|
| `downloads` | toggle open close add addx grab schedule whendone cancelaction usage pause resume | `host/DownloadsIpc.qml` |
| `launcher` | toggle open close | surface `launcher` |
| `quick` | toggle open close | surface `quick`: quick settings, also a middle click on the battery |
| `powermenu` | toggle open close | surface `power` |
| `clipboard` | toggle open close clear pin incognito | `host/ClipboardIpc.qml` |
| `notifications` | toggle open close clear dnd dndfor unread | toasts are `standalone/Toasts.qml` |
| `wallpaper` | toggle open close rescan | surface `wallpaper` |
| `nightlight` | toggle open close power reapply | `host/NightLightIpc.qml` |
| `osd` | volume (up down mute) brightness (up down) mic (mute) | `host/OsdIpc.qml`: for the media keys; answers a press even at the limit |
| `screentime` | toggle open close show | `host/ScreenTimeIpc.qml` |
| `lock` | lock | `standalone/Lock.qml`; there is no unlock command, the password is the only way out |
| `capture` | toggle open close show add daily task | `surfaces/inbox`: quick capture into the Obsidian vault, `Config.vaultDir` |
| `pkgsearch` | toggle open close search | the launcher, started on `pkg ` (see `services/Pkgs.qml` and `nixsearch/`) |
| `sysupd` | toggle open close check preview apply test boot cancel | `host/UpdaterIpc.qml` |
| `music` | toggle open close media playpause next prev stop rescan download resume like shuffleall sleep lyrics | surface `music`: albums, tracks, queue, online, playlists, lyrics |
| `clock` | toggle open close show timer pomodoro stopwatch alarm | `host/ClockIpc.qml` |
| `focus` | toggle start stop status | `host/ClockIpc.qml` |
| `screenshot` | toggle open show showTo close | `standalone/Screenshot.qml` |

`shell open <name>`, `shell close`, `shell status`.
Locking is `qs ipc call lock lock` (hypridle's `lock_cmd`). The polkit prompt and the updater's schedule have no IPC: polkit and a timer start them.

## Development helper (`dev`)

Only when started with `QS_DEV=1 quickshell -p shell`.
Fakes the states the bar shows so colours and animations
can be checked without real data:

`dev osd <volume|brightness|mic|caps|num|dnd>` (show the on-screen display), `dev unread <n>`, `dev dnd <true|false>`, `dev update <none|available|busy|failed|reboot>`,
`dev downloads <count> <progress 0..1>`, `dev status` (what every service reports).
Run them with `qs -p shell ipc call dev ...`.

## Details

- `clock show <timer|pomodoro|stopwatch|alarms>`, `clock timer <minutes>`, `clock alarm <HH:MM>`
- `screentime show <day|week|month>`
- `nightlight reapply` is for hypridle, after the screen wakes
- `lock lock` is hypridle's `lock_cmd`; there is no unlock command

Click the clock for the calendar, right click it (or click the time-left chip) for the clock tab.
