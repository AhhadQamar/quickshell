// An app's icon, drawn sharp. The icon theme is asked for three times the size it is drawn
// at, so an icon that exists as a vector is rendered with real pixels (a screen scaled to
// 1.5 or 2 needs them), and the result is shrunk smoothly with mipmaps. `IconImage` asks for
// exactly its own size, which looks soft as soon as the screen is scaled.
import QtQuick

Item {
    id: root

    property string source: ""
    // The size it is drawn at, in logical pixels
    property int size: 24
    // True once the picture has loaded (false for no source, or one that failed)
    readonly property bool ready: img.status === Image.Ready

    implicitWidth: size
    implicitHeight: size

    Image {
        id: img

        anchors.fill: parent
        source: root.source
        sourceSize: Qt.size(root.size * 3, root.size * 3)
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
    }
}
