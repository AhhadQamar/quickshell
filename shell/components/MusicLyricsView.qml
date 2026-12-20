// The lyrics, lying over the list: the song's time drawn as a ruler of its own down the left side, the line that is
// sung on the marker in the middle, the others fading away above and below. Synced lyrics follow the song and a
// click on a line jumps to it; plain ones stay where the arrows or the wheel put them. All it is given is the
// lines, which one is sung and what to say when there are none; the music panel owns the rest.
import QtQuick
import qs.core

Item {
    id: root

    // [{ t, text }]
    property var lines: []
    property bool synced: false
    // The line being sung (-1 before the first), and for plain lyrics the line the scroll is on
    property int current: -1
    property real scroll: 0
    // What to say when there are no lines
    property string emptyText: ""
    // In a narrow column (beside the list) a line wraps to two and the type is smaller
    readonly property bool narrow: width < 400
    readonly property real lineH: narrow ? 58 : 44
    readonly property real focusIdx: synced ? Math.max(0, current) : scroll

    signal seek(real sec)
    signal scrolled(int delta)

    clip: true

    // Swallow clicks so they do not reach the list beneath
    MouseArea {
        anchors.fill: parent
        onWheel: wheel => root.scrolled(wheel.angleDelta.y < 0 ? 1 : -1)
    }

    // The song's time as a ruler: the line that is sung stands on the marker
    Repeater {
        model: Math.max(0, Math.floor(root.height / 8))

        Rectangle {
            required property int index
            readonly property real y0: (index + 1) * 8
            readonly property real d: Math.abs(y0 - root.height / 2) / 8

            y: y0
            width: 4 + (index % 4 === 3 ? 3 : 0) + (d < 8 ? Math.pow(Math.cos(d / 8 * Math.PI / 2), 2) * 14 : 0)
            height: 1
            color: y0 <= root.height / 2 ? Qt.alpha(Tokens.accent, 0.7) : Tokens.outline
        }
    }

    Rectangle {
        y: root.height / 2 - 1
        width: 30
        height: 2
        radius: 1
        color: Tokens.accent
    }

    Column {
        id: col

        x: root.narrow ? 34 : 56
        width: parent.width - x - Tokens.spaceLg
        y: root.height / 2 - (root.focusIdx + 0.5) * root.lineH

        Behavior on y {
            NumberAnimation {
                duration: Tokens.moveMs + 80
                easing.type: Tokens.easeMove
            }
        }

        Repeater {
            model: root.lines

            Item {
                id: ln

                required property var modelData
                required property int index
                readonly property bool cur: root.synced && index === root.current

                width: col.width
                height: root.lineH
                opacity: Math.max(0.12, 1 - Math.abs(index - root.focusIdx) * 0.28)

                Label {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                    wrapMode: root.narrow ? Text.WordWrap : Text.NoWrap
                    maximumLineCount: root.narrow ? 2 : 1
                    text: ln.modelData.text !== "" ? ln.modelData.text : "♪"
                    color: ln.cur ? Tokens.text : Tokens.dim
                    font.pixelSize: root.narrow ? (ln.cur ? Tokens.fsTitle : Tokens.fsBody) : (ln.cur ? Tokens.fsReadoutSm : Tokens.fsTitle)
                    font.weight: ln.cur ? Font.DemiBold : Font.Light

                    Behavior on color {
                        ColorAnimation {
                            duration: Tokens.baseMs
                        }
                    }
                }
                // Click a line to jump to it
                TapHandler {
                    enabled: root.synced
                    onTapped: root.seek(ln.modelData.t)
                }
            }
        }
    }

    Label {
        anchors.centerIn: parent
        width: parent.width - 2 * Tokens.spaceXl
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        visible: root.lines.length === 0
        text: root.emptyText
        color: Tokens.dim
        font.pixelSize: Tokens.fsMeta
    }

    // The edges fade into the panel
    Rectangle {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 28
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Tokens.surface
            }
            GradientStop {
                position: 1
                color: "transparent"
            }
        }
    }
    Rectangle {
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: 28
        gradient: Gradient {
            GradientStop {
                position: 0
                color: "transparent"
            }
            GradientStop {
                position: 1
                color: Tokens.surface
            }
        }
    }
}
