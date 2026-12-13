// The panel's background: the highlighted wallpaper, blurred, under a wash of the shell's own
// background so text stays readable. It crossfades when the picture changes, so the whole panel
// takes on the colours of what you are looking at. The picture is small and blurred anyway, so it is
// drawn at a quarter of the size and scaled up (the same trick as the lock screen).
import QtQuick
import QtQuick.Effects
import qs.core

Item {
    id: root

    // A thumbnail path, or ""
    property string source: ""
    property string a: source
    property string b: ""
    property bool showB: false

    onSourceChanged: {
        if (showB)
            a = source;
        else
            b = source;
        showB = !showB;
    }

    clip: true

    Item {
        width: Math.round(root.width / 4)
        height: Math.round(root.height / 4)
        scale: 4
        transformOrigin: Item.TopLeft
        layer.enabled: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: 1
            blurMax: 12
            saturation: 0.25
        }

        Image {
            anchors.fill: parent
            source: root.a !== "" ? "file://" + root.a : ""
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            opacity: root.showB ? 0 : 1

            Behavior on opacity {
                NumberAnimation {
                    duration: Tokens.moveMs
                }
            }
        }
        Image {
            anchors.fill: parent
            source: root.b !== "" ? "file://" + root.b : ""
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            opacity: root.showB ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: Tokens.moveMs
                }
            }
        }
    }

    // The shell's background over it: lighter at the top, deeper at the foot
    Rectangle {
        anchors.fill: parent

        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.alpha(Matugen.background, 0.62)
            }
            GradientStop {
                position: 1
                color: Qt.alpha(Matugen.background, 0.84)
            }
        }
    }
}
