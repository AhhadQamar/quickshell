// The updater's status card: a picture of the state, what it means in a line or two, and
// while a build runs a bar with how far it is. Plain values only; the surface decides them.
import QtQuick
import QtQuick.Layouts
import qs.core

Card {
    id: root

    // "ok", or one of UpdateGlyph's: "busy", "available", "failed", "reboot"
    property string mode: "ok"
    property string title: ""
    property string detail: ""
    // 0..1 while the length of the work is known, -1 while it is not
    property real progress: -1

    readonly property color tone: mode === "failed" ? Tokens.critical : (mode === "ok" ? Tokens.ok : (mode === "reboot" ? Tokens.warn : Tokens.accent))

    RowLayout {
        Layout.fillWidth: true
        Layout.margins: Tokens.spaceSm
        spacing: Tokens.spaceLg

        Rectangle {
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40
            radius: width / 2
            color: Qt.alpha(root.tone, Tokens.tintAlpha)

            GlyphSlot {
                anchors.centerIn: parent
                size: 20
                tone: root.tone
                glyph: root.mode === "ok" ? done : state
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Tokens.spaceXs

            Label {
                Layout.fillWidth: true
                text: root.title
                elide: Text.ElideRight
                font.pixelSize: Tokens.fsTitle
                font.weight: Font.DemiBold
            }
            Label {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.detail
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
                color: Tokens.dim
                font.pixelSize: Tokens.fsMeta
            }
        }
        Label {
            visible: root.mode === "busy" && root.progress >= 0
            text: Math.round(root.progress * 100) + "%"
            color: root.tone
            font.pixelSize: Tokens.fsHero
            font.weight: Font.DemiBold
        }
    }
    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: Tokens.spaceSm
        Layout.rightMargin: Tokens.spaceSm
        visible: root.mode === "busy" && root.progress >= 0
        implicitHeight: 6
        radius: 3
        color: Tokens.strongFill

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, root.progress))
            height: parent.height
            radius: parent.radius
            color: root.tone

            Behavior on width {
                NumberAnimation {
                    duration: Tokens.moveMs
                    easing.type: Tokens.easeMove
                }
            }
        }
    }

    Component {
        id: done

        CheckGlyph {}
    }
    Component {
        id: state

        UpdateGlyph {
            mode: root.mode === "ok" ? "reboot" : root.mode
        }
    }
}
