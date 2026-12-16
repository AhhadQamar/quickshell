// What a notification says, the same in the toasts and in the centre: the app's icon on
// its plate, then a quiet line (the app, and how long ago), the summary and the body.
// Whatever is put inside it (the buttons) goes under the text; set `hasExtra` then.
//
// It is given plain strings, so it does not need to know where a notification came from.
import QtQuick
import QtQuick.Layouts
import qs.core

RowLayout {
    id: root

    property string icon: ""
    // What the plate shows when there is no picture
    property string letter: ""
    // Empty: the line shows only the age (a group header already names the app)
    property string app: ""
    property string age: ""
    property string summary: ""
    property string body: ""
    property bool critical: false
    property int bodyLines: 3
    property bool hasExtra: false
    property bool roundIcon: false
    default property alias extra: extraCol.data

    spacing: Tokens.spaceXl

    IconPlate {
        Layout.alignment: Qt.AlignTop
        plate: 38
        round: root.roundIcon
        glowReach: 8
        source: root.icon
        letter: root.letter
        tint: root.critical ? Tokens.critical : Tokens.accent
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: Tokens.spaceXs

        // The app and the age; with no app (a group names it) the age moves up beside the summary
        RowLayout {
            Layout.fillWidth: true
            visible: root.app !== ""

            Caption {
                Layout.fillWidth: true
                text: root.app
                elide: Text.ElideRight
            }
            Label {
                text: root.age
                color: Tokens.dim
                font.pixelSize: Tokens.fsChip
            }
        }
        RowLayout {
            Layout.fillWidth: true

            Label {
                Layout.fillWidth: true
                text: root.summary
                elide: Text.ElideRight
                font.weight: Font.DemiBold
            }
            Label {
                visible: root.app === ""
                text: root.age
                color: Tokens.dim
                font.pixelSize: Tokens.fsChip
            }
        }
        Label {
            Layout.fillWidth: true
            visible: root.body !== ""
            text: root.body
            wrapMode: Text.Wrap
            maximumLineCount: root.bodyLines
            elide: Text.ElideRight
            color: Tokens.dim
            font.pixelSize: Tokens.fsMeta
        }
        ColumnLayout {
            id: extraCol

            Layout.fillWidth: true
            Layout.topMargin: Tokens.spaceXs
            visible: root.hasExtra
        }
    }
}
