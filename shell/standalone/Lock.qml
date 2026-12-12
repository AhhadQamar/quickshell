// The screen lock. This file is the mechanics; the state, the password check and the motion are
// services/LockState, and the look of one screen is components/LockStage.
//
// WlSessionLock asks the compositor to lock the session. From then on it shows nothing but our
// surfaces (one per screen) and sends no input anywhere else, so no window can be seen or clicked
// until we unlock. The lock opens only when LockState says so, and that is only ever after PAM said
// Success (see LockState). If this shell crashes while locked, Hyprland keeps the session locked;
// start a lock again to recover (needs misc:allow_session_lock_restore in Hyprland).
//
//   qs ipc call lock lock
//
// There is deliberately no unlock command: the only way out is the password. Everything that locks
// goes through logind (Super+Shift+L, the power menu and hypridle run `loginctl lock-session`, and
// hypridle's lock_cmd calls the command above).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.components
import qs.services

Scope {
    id: root

    // The wallpaper switcher keeps this link pointing at the current one
    readonly property string wallpaper: Config.wallpaperDir + "/.current_wallpaper"

    function lock(): void {
        // Already locked: a second request (hypridle can send several) must not wipe what is typed
        if (sessionLock.locked)
            return;
        // Starts hidden and fades in
        LockState.arrive();
        sessionLock.locked = true;
    }

    Connections {
        target: LockState

        // The password was checked and right, and the screen has faded
        function onFinished() {
            sessionLock.locked = false;
        }
    }

    // The surface below is a template: while locked, WlSessionLock makes one for every screen
    WlSessionLock {
        id: sessionLock

        WlSessionLockSurface {
            // Shows until the stage has drawn
            color: Tokens.surface

            LockStage {
                anchors.fill: parent
                wallpaper: root.wallpaper
                modeLine: LockState.modeLine
                hour: LockState.hourText
                minute: LockState.minuteText
                period: LockState.periodText
                date: LockState.dateText
                greeting: LockState.greeting
                status: LockState.statusText
                statusIsError: LockState.statusIsError
                checking: LockState.checking
                failed: LockState.failed
                succeeded: LockState.succeeded
                length: LockState.password.length
                shakeX: LockState.shakeX
                reveal: LockState.reveal
                leave: LockState.leave
                tone: LockState.tone
                onTyped: text => LockState.type(text)
                onBackspace: LockState.backspace()
                onClear: LockState.clear()
                onSubmit: LockState.submit()
            }
        }
    }

    IpcHandler {
        target: "lock"

        function lock(): void {
            root.lock();
        }
    }
}
