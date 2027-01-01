# Architecture (`shell/`)

This is the shell the Home Manager module installs (`shell/` is linked to `~/.config/quickshell`).
Try an edit without a rebuild with `qs -p shell` from the repo root, or turn on `liveReload`. There is no audio visualizer on purpose. `greeter/` is the login screen's frozen copy of a few files.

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

- no file over 400 lines of code (comments and blank lines are not counted)
- window types (`PanelWindow`, ...) only in `host/` and `standalone/`
- no raw colours outside `core/`, no literal font sizes outside `core/` and `components/`
- `pragma Singleton` before any curly brace in the file
- every `surfaces/<name>/` is listed in `SurfaceState.available`, and the reverse

Run it with `python3 tools/arch-lint.py shell`, or `nix flake check`
(new files must be `git add`ed first for flakes to see them).

## Names that break QML

The lint refuses these, each of which cost a debugging session:

- A property named like a built-in of every Item (`left`, `top`, `width`, `state`, ...).
- `id: item`: inside a Component that a Loader creates it resolves to the Loader's own `item`.
- Setting `implicitWidth` or `implicitHeight` on a Loader: the file then fails to load.

## Two kinds of icon

- `Icon` is one symbol from `core/Icons`, drawn in the icon font (chips, rows).
- `Glyph` is the base of the hairline pictures (`*Glyph.qml`), drawn on a 16-unit grid with `u`
  pixels per unit. They are the house style: `Chip` and `GlyphSlot` take one as a `glyph`
  Component and colour it themselves, so prefer a Glyph to an `Icon` wherever one exists.

## The panel kit

Every panel is made from the same parts, so they look and move alike:

- `PanelHeader`: title, status, the panel's own buttons, and the "?" chip. Padding is `Tokens.panelPad`.
- `SelectGrid` + `PanelTile`: the same for a grid (one frame glides between cells).
- `SelectList` + `PanelRow`: a list with ONE highlight that glides between rows. Rows enter one after
  another from the surface's `reveal`. The pointer moves the selection only when it really moves.
- `SearchPill` takes `led: true` (an LED that flicks on every key) and `trailing` (a small count at the right end).
- `BarRuler { flat: true; inset: 0 }` is the bar's ruler laid straight, for a wide panel. Use `fillX` for "how much" and
  `markX` for "where" (the launcher: how far the search narrowed the list, and which row you are on).
- `WashHighlight` is the glide for a `SelectList` (`highlight: WashHighlight {}`): a wash of the accent fading to the
  right, with a needle on the left edge. `Tag` is a small quiet pill (an app's category). `AnswerBlock` is a small kicker, the
  question, and a large answer. `IconPlate` is a big icon on a glass plate with a glow of the accent behind it; it can
  show a drawn `glyph` or a `letter` instead, and `tint` recolours the glow (`WashHighlight` has `tint` and `strength` too).
- `NoteBody` is what a notification says (plate, app and age, summary, body, and the buttons put inside it); the centre and
  the toasts share it. `ToastCard` is one toast: `NoteBody` over a ruler that burns down as the clock, a red wash when
  critical. Both take plain strings, so they can be used (and tested) without the notification server. `NoteActions` is the
  row of buttons under a notification, `GroupHeader` the line that opens a group in a list (name, count, a "Clear" button).
  The centre chooses one notification (by its key, so the choice stays put when others go): Delete/X dismisses it, Shift
  its whole app, Enter its main action, Y/O copy its code / open its link, Z snoozes it.
- `SyncedModel` is a `ListModel` that follows a plain array of `{id, ...}` objects in place (`source: root.shown`; the
  delegate reads `entry`). Give a `SelectList` that instead of the array when the list changes while it is open (a
  delete, a search, a new copy), or it rebuilds every row and jumps back to the top.
- `ShortcutSheet` lies over the content and cross-fades, so the panel never changes size when it opens.
- `GlyphSlot` holds a drawn picture and colours it. Prefer a `*Glyph` to a font `Icon`.
- Size: a panel's height follows its content, but stays still while you type (the launcher always
  reserves six rows, the wallpaper three rows of thumbnails).

## Screen time

`services/ScreenTime` runs `screentime panel <range> <offset>` (the logger from the NixOS config), keeps each period it
has seen so going back and forth is instant, and works out what the panel shows (total, goal, comparison, bars,
categories, apps and their windows, facts). `surfaces/screentime` lays it out from small parts that take plain values:
`StHead`, `StHero`, `StChart` (bars, goal line, gliding underline), `StCats`, `StAppRow`, `StStats`. The goal is
`Config.dailyGoalMinutes`. IPC: `host/ScreenTimeIpc`.

## Night light

`services/NightLight` keeps `hyprsunset` running (restarted if it dies, gives up after five quick failures) and sends
it the temperature with `hyprctl hyprsunset`; it cannot read the state back, so it tracks it. It is started from
`host/NightLightIpc` at launch so the filter works with the panel closed. `surfaces/nightlight` is a tab like the
volume one; the scale is `NightScale` (every tick in the colour `core/Kelvin` gives for that temperature, a bead, drag
and wheel).

## System updater

`surfaces/updater` is the panel (Updates, Generations, Log). The backend is split by job:
`services/Updater` (state, actions, the sysupd/*.sh processes), `UpdaterMeta` (reboot, failed units, disk,
generations), `UpdaterProgress` (the build estimate for the bar ring), `UpdaterSchedule` (the first check
after login, then every few hours). `host/UpdaterIpc` has the `sysupd` IPC target and keeps the bar's
`UpdaterStatus` in step. `core/NixParse` holds the parsers. Root work goes through the helper installed by
`hosts/licht/system/updater.nix` (polkit asks for the password in the polkit tab).

## Polkit

The "Authentication required" prompt is a tab hanging from the bar (`surfaces/polkit`, content
`components/PolkitCard`). `services/PolkitState` (a `PolkitAgent`) holds the flow and opens and closes the
tab; if something else takes the slot while a request is pending, the tab comes back. No IPC: polkit
starts it, test with `pkexec true`. Only one polkit agent can serve a session, so polkit-gnome must not
run (the log says "the agent did not register" if it does).

## Screenshot

`standalone/Screenshot` is the mechanics: one overlay window over the whole screen, the `screenshot` IPC door, `hyprctl` for the
windows to point at, and `grim` and `wl-copy` for the picture, which is taken after the window has hidden itself. What it is set
to lives in `components/ShotState` (on `ShotBase`, which holds the numbers); it has no windows or processes, and asks the window
for them with signals (`opened`, `arrived`, `leaving`, `hideRequested`, and four pulses that restart animations). The look is the
`Shot*` parts: `ShotBackdrop` (the frozen picture, dim, scan), `ShotFrame` and `ShotGrips` (the selection), `ShotLoupe`,
`ShotPointer`, `ShotDial` and `ShotReadout` (the stage), `ShotKeys`. They are all given `shot` and read it.

## Inbox

The quick capture into the Obsidian vault (IPC `capture`) is a normal stage surface, `surfaces/inbox`, with a text box, the three
modes as chips in the header and the recent notes under it. What it does lives in `services/Inbox`: the draft (kept when the panel
closes), where a capture will land and what it will say, the writer and the list of recent notes. Its IPC door is `host/InboxIpc`,
which can also save without opening the panel (`capture add`, `daily`, `task`).

## Lock

`standalone/Lock` is the mechanics: `WlSessionLock` (one surface per screen) and the `lock lock` IPC door.
`services/LockState` holds the shared password, the one PAM context (service `qs-lock`, the same one the old lock used)
and the motion. It opens the lock only after PAM says Success: "Welcome back", a short hold, a fade, then `finished`
(by timer, not by the animation's end). A wrong password or a PAM error leaves it locked. `components/LockStage` draws one
screen from plain values and turns typing into signals. Caps and Num Lock come from `LockKeys`. If the shell dies while
locked, Hyprland keeps the session locked; Hyprland's `misc:allow_session_lock_restore` lets a new lock take over.

## Clock

`services/ClockView` is the clock tab's view-model (chosen view, readouts, actions) built from `Clocks` and
`Alarms`; `surfaces/clock` only lays it out. The ring is `ClockRing`, the curved ruler under it `ArcRuler` (the calendar uses it too, one tick per day), and
`GlassTabs`, `PickChip`, `TextButton` and `IconButton` are the small parts. The bar's clock capsule is `bar/ClockPill`:
click the time for the clock, the date for the calendar, right click for the other.

## Entrance

Every panel's contents enter one after another while the panel grows: `PanelRow` and `PanelTile`
do it for lists and grids, and anything else computes its own `appear` from the surface's `reveal`
(see the tray tab).

## Shortcuts

Shortcuts are never printed on a surface. A surface with keys has a "?" chip in its header;
while it is on, the surface shows a `ShortcutSheet` (key caps and what they do) instead of its
content. Pressing `?` toggles it too.

## Nested folders

Quickshell resolves a type in a sibling file only for the top-level folders (`bar/`,
`components/`, ...). Inside `surfaces/<name>/` a surface cannot use a sibling file: define small
helpers as inline components (`component Name: Type { ... }`) in the surface's own file.

## Adding a surface

1. Create `surfaces/<name>/<Name>Surface.qml`, rooted at `Surface`. Set
   `preferredWidth` and `preferredHeight`; set `modal: true` if a click outside
   should close it.
2. Add `"<name>"` to `SurfaceState.available`.
3. Add `SurfaceIpc { target: "<name>" }` to `shell.qml` if a bind uses it.
4. Read data from `services/`; never start processes from a surface.

## Surface kinds

- **Neck stage**: what `Host` draws today (centered, fused to the bar).
- **Drop tab**: small, hangs under the bar item that opened it (`kind: "tab"`), fused into the bar's
  outline like the stage but with smaller curves and a quicker, flatter open. Open it with
  `SurfaceState.toggleAt(name, item.centerX())` from a status item; the host keeps it on the bar.
  `surfaces/volume/` is the first one, `surfaces/tray/` the second (the bar's "+N" disc), then
  `surfaces/bluetooth/` and `surfaces/network/` (their state and actions live in
  `services/BluetoothState` and `services/WifiState`, the surface only draws them).

## The music player

Ported in phases from the old `MusicPlayer` (see `docs/IPC.md` for what is still pending).

- `services/Music` is the link to the one resident mpv (JSON IPC socket, started detached, so music survives a
  shell reload and a running mpv is reused). It mirrors playback and holds the transport commands.
- `services/MusicLibrary` reads `~/Music` through `music/scan.sh` and groups it into albums;
  `services/MusicQueue` hands lists to mpv, edits the queue and resumes the last session;
  `services/MusicSleep` is the fading sleep timer. Services read one way only: Queue and Sleep read Music, never the reverse.
- `components/NowPlaying`, `MusicRow`, `MusicStrip`, `MusicPanes` (list and detail, as the clipboard), `MusicDetail` and `MusicSheet` are plain-value pieces; `surfaces/music/` composes them.
- Online, playlists, downloads: `services/MusicNet` (YouTube Music search through `music/search.py`), `MusicLists` (m3u8 playlists and Liked Songs through `lists.py`) and `MusicDownloads` (yt-dlp through `dl.sh`, one at a time). The surface is split into `MusicBrowser` (the rows) `MusicActions` (what is done with a row) and `MusicKeys` (what a key does), all in `services/` because Quickshell cannot resolve sibling files in a nested folder, and `MusicSurface` (layout). The panel has two views: the player it opens on, and the library. `services/MusicArt` finds covers for the local file in view.

- Online songs start slowly because mpv asks yt-dlp for the stream address only when a song starts (its `--prefetch-playlist` does not work for those). `music/ytdl-cache.sh` stands in for yt-dlp (`ytdl_hook-ytdl_path`) and keeps the answers for two hours; `MusicQueue.warmNext` asks it for the next two online songs while one plays. `music/mpv-start.sh` starts mpv (ending a stuck one first) and logs to `~/.local/state/quickshell/mpv-launch.log` and `mpv.log`.
- Lyrics: `services/MusicLyrics` fetches them with `music/lyrics.py` (a .lrc next to the file, a cache, then LRCLIB), follows the song and keeps a per-song timing offset. The panel shows them over the cover (`components/MusicLyricsView`, Ctrl+Y or the ≡ chip) and the bar chip shows the line being sung (`Config.musicBarLyrics`).

## Downloads

All of it talks to aria2 over JSON-RPC (`services/Downloads`) and is split by job, because a file may not exceed 400 lines:

- `Downloads`: polling, rows, pause, remove, retry. `Aria2`: pure row shaping. `LinkParse`: pure parsing of what is pasted.
- `DownloadAdd` (links, cURL, files, drops, clipboard, new link for a failed one) and `DownloadPreview` (the look before adding, and the question sheet that clean-up and details reuse).
- `DownloadGrabs` (yt-dlp and the page-or-file probe), `DownloadTorrent` (file picker), `DownloadQueue` (queue order, speed limits, parallel count).
- `DownloadSchedule` (schedule, pause for the cap, when-done), `DownloadUsage` (month count and cap), `DownloadSettings` (`downloads.json`), `DownloadCleanup`.
- The panel (`surfaces/downloads/DownloadsSurface`) is one wide card: `DlHead` (speed, hill, limits), `DlTabs` (tabs and tool buttons), `DlRow` (a node on the spine, ruler and actions for the row under the cursor), `DlFold`, `DlEmpty`, `DlToast` (the message that drops in over the list), `AddBar` (the bottom-left field) with `DlExtra` above it (the copied link, the video quality) and `DlSearch` (the search pill beside it), `DropVeil`. They take plain values; `services/DownloadView` shapes the rows, the tab, the search and the choice.
- `DownloadActions` and `DownloadKeys`: what the panel's keys do and the help sheet. Scripts are in `shell/downloads/`. `host/DownloadsIpc.qml` has the IPC.

## The on-screen display

A small tab that hangs from the middle of the bar on the focused screen (drawn with the same outline as a panel, so it reads as part of the bar), shown for a moment when the volume, brightness, microphone mute,
Caps Lock, Num Lock or do not disturb changes. It has no IPC and no bind: it watches the values.

- `services/OsdState` decides what to show and when (`show(kind)`, the hide timers, the quiet rules: nothing for the
  first moments after start, for a change that only follows a new default device, for do not disturb while the centre is
  open, or for volume and brightness while the volume tab is open). `services/LockKeys` reads the keyboard LEDs.
- `components/OsdPill` is the picture (chip, title and device, segmented meter, reading), drawn flat, and takes plain values.
- `host/OsdDrop.qml` sits inside the host's stage clip: it runs the entrance, moves the meter and sizes the tab. The host
  draws the outline and leaves the tab out of its input mask, so clicks go through. A panel that opens takes over.
- Try it without touching the real controls: `QS_DEV=1 qs -p shell`, then `qs -p shell ipc call dev osd caps`.
