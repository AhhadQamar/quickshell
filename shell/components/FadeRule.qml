// A one-pixel vertical line that fades out at both ends, so it does not look ruled onto
// the panel. Place it with anchors (top and bottom give it its length).
import QtQuick
import qs.core

Rectangle {
    width: 1
    gradient: Gradient {
        GradientStop {
            position: 0
            color: Qt.alpha(Tokens.outline, 0)
        }
        GradientStop {
            position: 0.2
            color: Tokens.outline
        }
        GradientStop {
            position: 0.8
            color: Tokens.outline
        }
        GradientStop {
            position: 1
            color: Qt.alpha(Tokens.outline, 0)
        }
    }
}
