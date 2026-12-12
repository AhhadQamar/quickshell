// The top row of the screen time panel: back and forward through periods, what period it is,
// a way back to today, and the day / week / month tabs.
import QtQuick
import QtQuick.Layouts
import qs.core

RowLayout {
    id: root

    property string title: ""
    property bool canBack: false
    property bool canForward: false
    property bool showToday: false
    property var rangeLabels: ["Day", "Week", "Month"]
    property int rangeIndex: 0

    signal back
    signal forward
    signal today
    signal rangePicked(int index)

    spacing: Tokens.spaceSm

    IconButton {
        glyph: Icons.chevronLeft
        opacity: root.canBack ? 1 : 0.35
        onClicked: if (root.canBack)
            root.back()
    }
    IconButton {
        glyph: Icons.chevronRight
        opacity: root.canForward ? 1 : 0.35
        onClicked: if (root.canForward)
            root.forward()
    }
    Label {
        Layout.fillWidth: true
        text: root.title
        elide: Text.ElideRight
        font.pixelSize: Tokens.fsLg
        font.weight: Font.DemiBold
        leftPadding: Tokens.spaceXs
    }
    TextButton {
        visible: root.showToday
        compact: true
        text: "Today"
        onClicked: root.today()
    }
    GlassTabs {
        labels: root.rangeLabels
        selected: root.rangeIndex
        onPicked: i => root.rangePicked(i)
    }
}
