// The tray group of the bar: the first apps as discs, the rest folded into one
// "+N" disc that opens the tray tab. It hides itself when the tray is empty.
//
// Like the status cluster it is the dial in miniature: a short hairline ruler
// over the discs, with the accent marker standing over the disc under the
// pointer (each disc reports in through setLit) and gliding when it moves.
import QtQuick
import qs.core
import qs.components
import qs.services

Item {
    id: root

    readonly property int padding: Tokens.spaceMd

    // The disc under the pointer (null when none is) and the marker, as in StatusCluster
    property Item lit: null
    readonly property real litX: lit ? row.x + lit.x + lit.disc.width / 2 : -1
    property real markX: 0
    property bool placed: false

    function setLit(it: Item, on: bool): void {
        if (on)
            lit = it;
        else if (lit === it)
            lit = null;
    }

    onLitXChanged: {
        if (litX < 0)
            return;
        markX = litX;
        placed = true;
    }

    implicitHeight: Tokens.barH
    implicitWidth: row.implicitWidth + padding * 2
    visible: TrayState.count > 0

    BarRuler {
        anchors.left: parent.left
        anchors.right: parent.right
        y: 2
        inset: root.padding
        markX: root.markX
        markOpacity: root.lit ? 1 : 0
        glide: root.placed
    }

    Row {
        id: row

        x: root.padding
        spacing: Tokens.spaceMd

        Repeater {
            model: TrayState.pinned

            delegate: TrayIcon {
                id: icon

                required property var modelData

                app: modelData
                onSelectedChanged: root.setLit(icon, selected)
            }
        }

        // The "+N" disc: grows in and shrinks away as the count changes
        StatItem {
            id: more

            present: TrayState.extra > 0
            label: TrayState.extra + (TrayState.extra === 1 ? " more app" : " more apps")
            highlight: SurfaceState.current === "tray"
            onSelectedChanged: root.setLit(more, selected)

            glyph: Component {
                Label {
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "+" + TrayState.extra
                    color: more.selected ? Tokens.accent : Tokens.dim
                    font.pixelSize: Tokens.fsChip
                }
            }

            onClicked: SurfaceState.toggleAt("tray", more.centerX())
        }
    }
}
