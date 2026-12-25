// One network in the Wi-Fi list: its signal drawn and in numbers, its name over what it is,
// a padlock when locked. Right click asks to forget it.
import QtQuick
import QtQuick.Layouts
import qs.core

PanelRow {
    id: root

    // From nmcli: ssid, signal, saved, secure, security, inUse
    required property var net
    property bool joining: false
    property string band: ""
    readonly property bool lit: net.inUse || joining

    signal forgetAsked

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Tokens.spaceLg
        anchors.rightMargin: Tokens.spaceLg
        spacing: Tokens.spaceMd

        // The same drawn wifi as the disc: arcs lit by the signal
        GlyphSlot {
            tone: root.lit ? Tokens.accent : Tokens.dim

            glyph: Component {
                NetGlyph {
                    kind: "wifi"
                    strength: root.net.signal
                }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Label {
                Layout.fillWidth: true
                text: root.net.ssid
                elide: Text.ElideRight
                color: root.lit ? Tokens.accent : Tokens.text
            }
            Label {
                Layout.fillWidth: true
                text: root.joining ? "Connecting…" : [root.net.saved ? "Saved" : "", root.net.security || "Open", root.band].filter(x => x !== "").join("  ·  ")
                elide: Text.ElideRight
                color: root.joining ? Tokens.accent : Tokens.dim
                font.pixelSize: Tokens.fsChip
            }
        }
        // A locked network: the same drawn padlock as the power menu
        LockGlyph {
            Layout.preferredWidth: 14
            Layout.preferredHeight: 14
            visible: root.net.secure && !root.joining
            color: Tokens.dim
        }
        Label {
            Layout.preferredWidth: 34
            horizontalAlignment: Text.AlignRight
            text: root.net.signal + "%"
            color: Tokens.dim
            font.pixelSize: Tokens.fsChip
        }
        CheckGlyph {
            Layout.preferredWidth: 14
            Layout.preferredHeight: 14
            visible: root.net.inUse && !root.joining
            color: Tokens.accent
        }
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: root.forgetAsked()
    }
}
