// The chosen row of a list: a wash of the accent that fades out to the right, with a
// needle on its left edge. Give it to a SelectList as `highlight: WashHighlight {}`;
// the list glides it from row to row.
import QtQuick
import qs.core

Item {
    Rectangle {
        anchors.fill: parent
        radius: Tokens.rowR
        gradient: Gradient {
            orientation: Gradient.Horizontal

            GradientStop {
                position: 0
                color: Tokens.wash
            }
            GradientStop {
                position: 1
                color: Qt.alpha(Tokens.accent, 0)
            }
        }
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: parent.height * 0.5
        radius: 1
        color: Tokens.accent
    }
}
