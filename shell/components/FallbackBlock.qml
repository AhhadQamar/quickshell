// For a search that found no app: a globe, what was typed, and the two things Enter and
// Shift+Enter can do with it. Give it a height and the two lines go to the bottom edge. The surface
// does the work; a click on a line says which one through the signals.
import QtQuick
import QtQuick.Layouts
import qs.core

ColumnLayout {
    id: root

    property string kicker: ""
    property string question: ""
    property string primary: ""
    property string secondary: ""

    signal primaryClicked
    signal secondaryClicked

    // A line of quiet text that lights up under the pointer
    component Line: Label {
        id: line

        signal activated

        Layout.fillWidth: true
        elide: Text.ElideRight
        color: hover.hovered ? Tokens.text : Tokens.dim
        font.pixelSize: Tokens.fsMeta

        HoverHandler {
            id: hover

            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: line.activated()
        }
    }

    spacing: Tokens.spaceSm

    Component {
        id: globe

        GlobeGlyph {}
    }

    GlyphSlot {
        Layout.bottomMargin: Tokens.spaceSm
        glyph: globe
        size: 40
        tone: Tokens.accent
    }
    Caption {
        text: root.kicker
    }
    Label {
        Layout.fillWidth: true
        text: root.question
        elide: Text.ElideRight
        font.pixelSize: Tokens.fsHero
        font.weight: Font.DemiBold
    }
    Item {
        Layout.fillHeight: true
    }
    Line {
        text: root.primary
        onActivated: root.primaryClicked()
    }
    Line {
        text: root.secondary
        onActivated: root.secondaryClicked()
    }
}
