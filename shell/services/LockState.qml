pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pam
import qs.core

// The state behind the screen lock (standalone/Lock), and the password check. One password and
// one PAM context for the whole lock: every screen shows the same field and you can type with
// either screen focused (two contexts would be two attempts running at once for one password).
//
// The lock only ever opens from here, and only one way: PAM says Success, `succeeded` is set,
// "Welcome back" shows for a moment, the screen fades, and then `finished` is emitted. A wrong
// password, a PAM error or anything unexpected leaves the screen locked. There is no unlock
// command. PAM service "qs-lock" (declared in the NixOS config) is the same one the old lock used.
//
// Time is a timer, not the animation's end, so a hiccup in an animation can never leave you
// stuck behind a lock you already opened.

Singleton {
    id: root

    // ---- State ----------------------------------------------------------
    readonly property string user: Quickshell.env("USER") || ""
    // What has been typed, shared by every screen
    property string password: ""
    readonly property bool checking: pam.active
    // The last attempt was refused
    property bool failed: false
    // PAM could not run at all: the screen stays shut and says so
    property bool broken: false
    // PAM said yes: "Welcome back", then the screen fades and `finished` follows
    property bool succeeded: false
    // 0 hidden .. 1 shown, and 0..1 while the screen fades away after an unlock
    property real reveal: 0
    property real leave: 0
    // Sideways offset of the field while it shakes after a refusal
    property real shakeX: 0
    property int attempts: 0
    property real lockedAt: Date.now()
    property int greetPick: 0

    signal finished

    readonly property color tone: failed || broken ? Tokens.critical : Tokens.accent
    readonly property bool statusIsError: failed || broken

    // ---- What the screen says -------------------------------------------
    readonly property string lockKeysText: LockKeys.capsOn && LockKeys.numOn ? "Caps Lock and Num Lock are on" : (LockKeys.capsOn ? "Caps Lock is on" : (LockKeys.numOn ? "Num Lock is on" : ""))
    readonly property string failedText: attempts > 1 ? "Incorrect password. Try again (" + attempts + ")" : "Incorrect password. Try again."
    readonly property string statusText: succeeded ? "Welcome back" : (broken ? "Can't check the password" : (failed ? failedText : (checking ? "Checking…" : (lockKeysText !== "" ? lockKeysText : "Type your password"))))

    readonly property string awayText: {
        const mins = Math.floor(Math.max(0, clock.date.getTime() - lockedAt) / 60000);
        if (mins < 1)
            return "";
        if (mins < 60)
            return mins + " min";
        const h = Math.floor(mins / 60);
        return mins % 60 === 0 ? h + "h" : h + "h " + (mins % 60) + "m";
    }
    readonly property string modeLine: "Session locked" + (awayText !== "" ? "  ·  " + awayText : "")
    readonly property string hourText: {
        const h = clock.date.getHours();
        return Config.clock12h ? String(h % 12 === 0 ? 12 : h % 12) : String(h).padStart(2, "0");
    }
    readonly property string minuteText: Qt.formatDateTime(clock.date, "mm")
    readonly property string periodText: Config.clock12h ? (clock.date.getHours() < 12 ? "AM" : "PM") : ""
    readonly property string dateText: Qt.formatDateTime(clock.date, "dddd d MMMM")
    readonly property string greeting: {
        const h = clock.date.getHours();
        const sets = h < 5 ? ["Good night", "Up late", "Hello"] : (h < 12 ? ["Good morning", "Hello", "Morning"] : (h < 18 ? ["Good afternoon", "Hello", "Nice to see you"] : ["Good evening", "Hello", "Nice to see you"]));
        const word = sets[greetPick % sets.length];
        return user !== "" ? word + ", " + user : word;
    }

    onPasswordChanged: if (password !== "")
        failed = false

    // Only the minute is shown, so the clock wakes once a minute
    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    // ---- Typing ---------------------------------------------------------
    function type(text: string): void {
        if (!succeeded && !checking)
            password += text;
    }

    function backspace(): void {
        if (!succeeded && !checking)
            password = password.slice(0, -1);
    }

    function clear(): void {
        if (!succeeded && !checking)
            password = "";
    }

    // Enter: check the password. Nothing to check, already checking, or already through: nothing.
    function submit(): void {
        if (password === "" || pam.active || succeeded)
            return;
        failed = false;
        broken = false;
        pam.start();
    }

    // ---- The screen coming and going ------------------------------------
    function arrive(): void {
        holdTimer.stop();
        finishTimer.stop();
        closeAnim.stop();
        shake.stop();
        password = "";
        failed = false;
        broken = false;
        succeeded = false;
        attempts = 0;
        reveal = 0;
        leave = 0;
        shakeX = 0;
        lockedAt = Date.now();
        greetPick = Math.floor(Math.random() * 3);
        openAnim.restart();
    }

    function deny(): void {
        attempts += 1;
        failed = true;
        shake.restart();
    }

    function breakDown(): void {
        broken = true;
        shake.restart();
    }

    function accept(): void {
        if (succeeded)
            return;
        password = "";
        succeeded = true;
        holdTimer.restart();
    }

    // ---- PAM ------------------------------------------------------------
    PamContext {
        id: pam

        config: "qs-lock"
        configDirectory: "/etc/pam.d"

        // PAM asks for the password: answer with what was typed, and empty the field so the
        // password does not linger on screen or in memory
        onPamMessage: {
            if (!pam.responseRequired)
                return;
            if (root.password === "") {
                pam.abort();
                return;
            }
            const typed = root.password;
            root.password = "";
            pam.respond(typed);
        }

        // The only place the lock is ever let go: nothing opens yet, the screen says so first
        onCompleted: result => {
            if (result == PamResult.Success)
                root.accept();
            else
                root.deny();
        }

        // Anything other than a clean yes or no: stay locked
        onError: root.breakDown()
    }

    // ---- Timers and motion ----------------------------------------------
    Timer {
        id: holdTimer

        interval: 640
        onTriggered: {
            closeAnim.restart();
            finishTimer.restart();
        }
    }

    Timer {
        id: finishTimer

        interval: Tokens.moveMs + Tokens.fadeMs + Tokens.pressMs
        onTriggered: root.finished()
    }

    NumberAnimation {
        id: openAnim

        target: root
        property: "reveal"
        from: 0
        to: 1
        duration: Tokens.sweepMs
        easing.type: Tokens.easeMove
    }

    NumberAnimation {
        id: closeAnim

        target: root
        property: "leave"
        to: 1
        duration: Tokens.moveMs + Tokens.fadeMs
        easing.type: Tokens.easeMove
    }

    // A small, soft shake after a refusal
    SequentialAnimation {
        id: shake

        NumberAnimation {
            target: root
            property: "shakeX"
            to: -5
            duration: Tokens.ms(90)
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            target: root
            property: "shakeX"
            to: 5
            duration: Tokens.ms(120)
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            target: root
            property: "shakeX"
            to: -3
            duration: Tokens.ms(120)
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            target: root
            property: "shakeX"
            to: 0
            duration: Tokens.ms(140)
            easing.type: Easing.InOutSine
        }
    }
}
