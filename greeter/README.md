# greeter/

The files the login screen (greetd + cage + Quickshell) is built on: the tokens (`Style`, `Colors`, `Txt`) and the
design of the lock (`LockModel`, `LockStage`). The NixOS repo (`hosts/licht/system/greeter`) links them next to
its own `Greeter.qml` and `shell.qml`; the flake exposes this folder as `lib.greeterDir`.

They are a frozen copy: nothing in `shell/` reads this folder and the arch lint skips it, so changes to the
shell never reach the login screen. Edit them only when the login screen itself changes, and keep them
self-contained (QML only finds a component that sits in the same folder, and a missing one stops the whole
greeter from loading).

`MatugenColors` is the other file the greeter loads: the launcher links it from your matugen palette, or from
`MatugenColors.fallback.qml` at the repo root when the palette can't be read.
