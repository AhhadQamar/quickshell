// The polkit agent: answers "Authentication is required to ..." prompts (pkexec, the updater, GNOME
// Disks, ...) in the shell's own look instead of polkit-gnome's window. Quickshell registers with
// polkit and hands over each request as a flow; this holds the flow's state for standalone/Polkit
// to show. Only one agent can serve a session: remove polkit-gnome (see docs) or this one won't
// register. There are no IPC commands: polkit starts it. Test with:  pkexec true
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Polkit

Singleton {
    id: root

    // How long the green "Authenticated" state stays before the card goes
    readonly property int holdMs: 700
    // Friendlier names for actions we know. Anything else is just "Authentication required";
    // polkit's own message is always shown in full.
    readonly property var titles: ({
            "org.licht.sysupd.run": "Change the system",
            "org.freedesktop.policykit.exec": "Run a program as administrator"
        })

    property bool isOpen: false
    // Password sent, waiting for polkit's answer
    property bool busy: false
    // The last attempt was refused
    property bool errorShown: false
    // Authenticated: green for a moment, then the card goes
    property bool succeeded: false
    // Kept from the request, so the card still reads right while it leaves
    property string message: ""
    property string iconName: ""
    property string actionId: ""
    property string identityName: ""
    property int identityCount: 0
    // Counters the card watches: a new prompt wants an empty field, a refusal shakes the card
    property int promptTick: 0
    property int shakeTick: 0

    readonly property var flow: agent.flow
    readonly property string friendly: titles[actionId] ?? ""
    readonly property string head: succeeded ? "Authenticated" : "Authentication required"
    readonly property string iconPath: iconName !== "" ? Quickshell.iconPath(iconName, "") : ""
    readonly property string prompt: {
        const p = flow && flow.inputPrompt ? String(flow.inputPrompt) : "";
        const clean = p.replace(/:\s*$/, "").trim();
        return clean !== "" ? clean : "Password";
    }
    readonly property string status: errorShown ? "Incorrect password. Try again." : (flow && flow.supplementaryMessage ? String(flow.supplementaryMessage) : "")
    readonly property bool statusIsError: errorShown || (flow !== null && flow.supplementaryIsError === true)
    readonly property bool ready: !busy && !succeeded && flow !== null && flow.isResponseRequired === true
    // Polkit says the answer is not secret (a user name, say)
    readonly property bool plain: flow !== null && flow.responseVisible === true

    // Touching the singleton from shell.qml starts it: it has to listen from the first moment
    function start(): void {
    }

    // The prompt lives in a tab on the bar (surfaces/polkit)
    onIsOpenChanged: {
        if (isOpen)
            SurfaceState.open("polkit");
        else if (SurfaceState.current === "polkit")
            SurfaceState.close();
    }

    // Something else took the slot (a bind opened the launcher): a pending request must not be
    // left without a prompt, so the tab comes back
    Connections {
        target: SurfaceState

        function onCurrentChanged(): void {
            if (root.isOpen && SurfaceState.current !== "polkit")
                Qt.callLater(() => SurfaceState.open("polkit"));
        }
    }

    // "unix-user:licht" -> "licht"
    function identLabel(id): string {
        if (!id)
            return "";
        const raw = id.displayName || id.string || "";
        return String(raw).replace(/^unix-(user|group|netgroup):/, "");
    }

    function refreshIdentity(): void {
        const f = agent.flow;
        if (!f)
            return;
        identityName = identLabel(f.selectedIdentity);
        identityCount = f.identities ? f.identities.length : 0;
    }

    function begin(): void {
        succeeded = false;
        busy = false;
        errorShown = false;
        const f = agent.flow;
        if (f) {
            message = f.message || "";
            iconName = f.iconName || "";
            actionId = f.actionId || "";
            refreshIdentity();
        }
        isOpen = true;
        if (f && f.isResponseRequired)
            promptTick++;
    }

    function submit(text: string): void {
        if (!ready || text === "")
            return;
        busy = true;
        errorShown = false;
        agent.flow.submit(text);
    }

    function cancel(): void {
        if (agent.flow)
            agent.flow.cancelAuthenticationRequest();
        close();
    }

    function close(): void {
        closeTimer.stop();
        isOpen = false;
        busy = false;
    }

    // Polkit may offer several administrators: step to the next one
    function cycleIdentity(): void {
        const f = agent.flow;
        if (!f || !f.identities || f.identities.length < 2 || busy)
            return;
        const cur = identLabel(f.selectedIdentity);
        let at = -1;
        for (let i = 0; i < f.identities.length; i++) {
            if (identLabel(f.identities[i]) === cur)
                at = i;
        }
        f.selectedIdentity = f.identities[(at + 1) % f.identities.length];
        errorShown = false;
        promptTick++;
    }

    PolkitAgent {
        id: agent

        onAuthenticationRequestStarted: root.begin()
        onIsActiveChanged: {
            if (isActive)
                return;
            // The request is over; after a success the card lingers for a moment
            if (root.succeeded)
                closeTimer.restart();
            else
                root.close();
        }
    }

    Connections {
        target: agent.flow

        function onAuthenticationFailed(): void {
            root.busy = false;
            root.errorShown = true;
            root.shakeTick++;
            root.promptTick++;
        }

        function onAuthenticationSucceeded(): void {
            root.busy = false;
            root.succeeded = true;
        }

        // The daemon gave up on it (the program that asked went away)
        function onAuthenticationRequestCancelled(): void {
            root.close();
        }

        function onIsResponseRequiredChanged(): void {
            if (agent.flow && agent.flow.isResponseRequired) {
                root.busy = false;
                root.promptTick++;
            }
        }

        function onSelectedIdentityChanged(): void {
            root.refreshIdentity();
        }
    }

    Timer {
        id: closeTimer

        interval: root.holdMs
        onTriggered: root.close()
    }

    // Tell the log whether anything is actually listening for prompts
    Timer {
        interval: 3000
        running: true
        onTriggered: {
            if (agent.isRegistered)
                console.log("Polkit: authentication agent registered");
            else
                console.warn("Polkit: the agent did not register. Another polkit agent (polkit-gnome?) is probably running.");
        }
    }

    Component.onCompleted: {
        // A reload while a prompt was open
        if (agent.isActive)
            begin();
    }
}
