# greeter/

The files of the login screen (greetd + cage + Quickshell) that are shared with the old shell, copied
unchanged from `config/` of the old `quickshell-configs` repo (commit `88d2e4b`). The NixOS repo
(`hosts/licht/system/greeter`) links them next to its own `Greeter.qml` and `shell.qml`; the flake exposes
this folder as `lib.greeterDir`.

They are a frozen copy: nothing in `shell/` reads this folder and the arch lint skips it, so changes to the
shell never reach the login screen. Edit them only when the login screen itself changes, and keep them
self-contained (QML only finds a component that sits in the same folder, and a missing one stops the whole
greeter from loading).

Only `Style`, `Colors`, `LockModel` and `LockStage` are loaded today (plus `MatugenColors`, which the
launcher links from your matugen palette, or from `MatugenColors.fallback.qml` at the repo root when the
palette can't be read). The rest (`Icons`, `Txt`, the buttons, `SearchField`, `KeyCap`, `EdgeLight`,
`StageShade`) are kept because the NixOS side links them; they can go once that list is trimmed.
