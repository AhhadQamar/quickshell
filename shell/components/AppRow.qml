// A row of an app list (give it to a SelectList as the delegate): the icon, the name as
// rich text (so the letters a search matched can be picked out), a dot when the app has
// windows open, and the key that starts it: Enter on the chosen row, Alt+1..9 on the first
// nine. With `web` set it is the "search the web" row: a drawn globe takes the icon's place.
import QtQuick
import QtQuick.Layouts
import qs.core

PanelRow {
    id: root

    property string icon: ""
    property string markup: ""
    property bool running: false
    property bool web: false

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
            visible: !root.web
            size: 26
            source: root.icon
        }
        // 22 and two margins of 2: the same 26 pixels as the icon
        GlyphSlot {
            Layout.leftMargin: 2
            Layout.rightMargin: 2
            visible: root.web
            glyph: globe
            size: 22
            tone: Tokens.accent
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
