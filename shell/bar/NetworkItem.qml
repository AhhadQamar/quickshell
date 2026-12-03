// Network: hover for the speeds, double tap to keep them showing. It is also the
// downloads' place in the bar: while they run the label says how many and a ring
// fills with how far they have got. Drop links, text with links or a .torrent
// file on it to download them. Left click opens the Wi-Fi tab, right click turns the
// radio on or off, middle click opens the downloads.
import QtQuick
import qs.core
import qs.components
import qs.services

StatItem {
    id: stat

    // Locked open by a double tap
    property bool locked: false
    readonly property bool online: Network.online
    // A drag held over the disc, and what the last drop did ("" | ok | none)
    readonly property bool dragging: drop.containsDrag
    property string flash: ""

    function showFlash(kind: string): void {
        flash = kind;
        flashTimer.restart();
    }

    function dlSuffix(): string {
        const n = DownloadStatus.active;
        return n > 0 ? "  ·  " + n + (n === 1 ? " download" : " downloads") : "";
    }

    // Offline there is nothing to measure, so it still says "Offline". A drag or
    // a drop says what is happening instead of the speeds.
    label: dragging ? "Drop to download" : (flash === "ok" ? "Added" : (flash === "none" ? "Nothing to add" : (online ? speed.text + dlSuffix() : Network.label)))
    labelSizer: dragging || flash !== "" ? "" : (online ? speed.sizer + (DownloadStatus.active > 0 ? "  ·  88 downloads" : "") : "")
    alwaysShowLabel: locked || dragging || flash !== ""
    highlight: dragging || flash !== ""
    // How far the running downloads have got (none when idle)
    ring: DownloadStatus.active > 0 ? Math.max(0, DownloadStatus.progress) : -1
    iconColor: Network.kind === "none" ? Tokens.dim : Tokens.text
    glyphKey: Network.kind + ":" + flash + ":" + dragging

    glyph: Component {
        NetGlyph {
            color: stat.iconColor
            kind: Network.kind
            strength: Network.strength
            dropping: stat.dragging
            flash: stat.flash
        }
    }

    // Download and upload speed. It only reads while the disc is open.
    NetSpeed {
        id: speed

        active: stat.open && stat.online
    }

    DropArea {
        id: drop

        anchors.fill: parent
        onEntered: drag => {
            drag.accepted = drag.hasUrls || drag.hasText;
        }
        onDropped: drop => {
            const text = LinkDrop.fromDrop(drop);
            drop.acceptProposedAction();
            if (text === "")
                stat.showFlash("none");
            else
                DownloadStatus.addRequested(text);
        }
    }

    Timer {
        id: flashTimer

        interval: 1600
        onTriggered: stat.flash = ""
    }

    // The downloads' answer to a drop: how many they made
    Connections {
        target: DownloadStatus

        function onAdded(count: int): void {
            stat.showFlash(count > 0 ? "ok" : "none");
        }
    }

    onClicked: SurfaceState.toggleAt("network", stat.centerX())
    onRightClicked: {
        if (!WifiState.working)
            WifiState.toggleRadio();
    }
    onMiddleClicked: SurfaceState.toggle("downloads")
    onDoubleClicked: {
        locked = !locked;
        if (SurfaceState.current === "network")
            SurfaceState.close();
    }
}
