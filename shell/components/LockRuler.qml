// One ring of the lock's dial. Only the stretch of it that can be seen is built (the quarter that
// falls on the screen, and a little either side so turning it never shows a gap). The ruler repeats
// every ten ticks, so it is turned by `turn` modulo that repeat, which looks the same as turning the
// whole ring. It is drawn once into a texture and only ever turned.
import QtQuick
import qs.core

Item {
    id: ruler

    // Where the middle of the dial is (in the parent), the radius of the ticks, how many there are in
    // a whole turn (a multiple of ten), how far it is turned (degrees), how strong it is and how far
    // it has opened outwards (0 to 1)
    property real dialX: 0
    property real dialY: 0
    property real r: 100
    property int count: 40
    property real turn: 0
    property real ink: 1
    property real open: 0
    // How tall its ticks are, as a share of the full size
    property real size: 1

    // The middle of the dial within this item, and room on the far sides for the ticks that lie just
    // past the edges of the screen
    readonly property real pad: 4
    readonly property real mid: r + pad
    readonly property real step: 360 / count
    readonly property real period: 3600 / count
    readonly property real ex: Math.ceil(r * Math.sin(Math.min(80, step * 14) * Math.PI / 180)) + 8
    // Which ticks are built: from a repeat before the left edge of the screen to a couple past the top
    readonly property int first: Math.round(count * 0.75) - 12
    readonly property int built: Math.ceil(count / 4) + 14

    x: dialX - mid
    y: dialY - mid
    width: mid + ex
    height: mid + ex
    layer.enabled: true
    layer.smooth: true
    layer.textureSize: Qt.size(width * 1.5, height * 1.5)
    transform: [
        Rotation {
            origin.x: ruler.mid
            origin.y: ruler.mid
            angle: ((ruler.turn % ruler.period) + ruler.period) % ruler.period
        },
        Scale {
            origin.x: ruler.mid
            origin.y: ruler.mid
            xScale: 1 + ruler.open
            yScale: 1 + ruler.open
        }
    ]

    Repeater {
        model: ruler.built

        delegate: Rectangle {
            required property int index

            readonly property int tick: ruler.first + index
            readonly property real a: tick * ruler.step
            readonly property bool major: tick % 10 === 0
            readonly property bool half: tick % 5 === 0

            x: ruler.mid + (ruler.r - 1) * Math.sin(a * Math.PI / 180) - 0.75
            y: ruler.mid - (ruler.r - 1) * Math.cos(a * Math.PI / 180)
            width: 1.5
            height: (major ? 13 : (half ? 9 : 5)) * ruler.size
            radius: 0.75
            antialiasing: true
            transformOrigin: Item.Top
            rotation: a
            color: Qt.alpha(Tokens.text, (major ? 1 : (half ? 0.85 : 0.65)) * ruler.ink)
        }
    }
}
