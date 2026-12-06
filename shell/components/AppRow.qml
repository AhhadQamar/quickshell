// A row of an app list (give it to a SelectList as the delegate): the icon, the name as
// rich text (so the letters a search matched can be picked out), a dot when the app has
// windows open, and the key that starts it: Enter on the chosen row, Alt+1..9 on the first
// nine. `kind` says what the row is: "app", "web" (a drawn globe takes the icon's place)
// or "pkg" (a package from nixpkgs: a cube, and `detail`, its version, after the name).
import QtQuick
import QtQuick.Layouts
import qs.core

PanelRow {
    id: root

    property string icon: ""
    property string markup: ""
    property string detail: ""
    property string kind: "app"
    property bool running: false

    Component {
        id: globe

        GlobeGlyph {}
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Tokens.spaceLg
        anchors.rightMargin: Tokens.spaceMd
        spacing: Tokens.spaceLg

        AppIcon {
            visible: root.kind === "app"
            size: 26
            source: root.icon
        }
        // The two that are not an app: 22 and two margins of 2 take the icon's 26 pixels
        GlyphSlot {
            Layout.leftMargin: 2
            Layout.rightMargin: 2
            visible: root.kind === "web"
            glyph: globe
            size: 22
            tone: Tokens.accent
        }
        Icon {
            Layout.preferredWidth: 26
            visible: root.kind === "pkg"
            text: Icons.pkg
            tint: root.current ? Tokens.accent : Tokens.dim
            font.pixelSize: 20
        }
        // The names not under the highlight sit a little back
        Label {
            Layout.fillWidth: true
            textFormat: Text.StyledText
            text: root.markup
            elide: Text.ElideRight
            color: root.current ? Tokens.text : Qt.alpha(Tokens.text, 0.8)

            Behavior on color {
                ColorAnimation {
                    duration: Tokens.fadeMs
                }
            }
        }
        Label {
            Layout.maximumWidth: 90
            visible: root.detail !== ""
            text: root.detail
            elide: Text.ElideRight
            color: Tokens.dim
            font.pixelSize: Tokens.fsChip
        }
        // Windows open. The dot keeps its room in every row, so names do not change width.
        Rectangle {
            Layout.preferredWidth: 6
            Layout.preferredHeight: 6
            radius: 3
            color: Tokens.accent
            opacity: root.running ? 0.9 : 0
        }
        // The key that starts this row; Enter on the chosen one
        KeyCap {
            visible: root.index < 9
            label: root.current ? "↵" : "⌥" + (root.index + 1)
            opacity: root.current ? 1 : 0.4

            Behavior on opacity {
                NumberAnimation {
                    duration: Tokens.fadeMs
                }
            }
        }
    }
}
