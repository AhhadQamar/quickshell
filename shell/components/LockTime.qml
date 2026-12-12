// The time on the lock, top left: a small line saying what this is, the time large and light (the
// hour brightest, the colon in the accent, the minutes a step quieter) and the date under it. The
// minute slides up into place when it changes.
import QtQuick
import qs.core

Column {
    id: block

    property string modeLine: ""
    property string hour: ""
    property string minute: ""
    property string period: ""
    property string date: ""
    // The time's size, as large as the screen allows
    property int clockSize: 120
    property color tone: Tokens.accent
    // Secondary text, lifted a little toward the foreground so it holds on any wallpaper
    property color soft: Tokens.dim

    spacing: 0

    Label {
        text: block.modeLine
        color: block.soft
        font.pixelSize: Tokens.fsMeta
        font.letterSpacing: 3
        font.capitalization: Font.AllUppercase
    }

    Item {
        width: 1
        height: Math.round(block.clockSize * 0.1)
    }

    Row {
        Label {
            text: block.hour
            color: Qt.alpha(Tokens.text, 0.96)
            font.pixelSize: block.clockSize
            font.weight: Font.Light
            font.letterSpacing: -Math.round(block.clockSize * 0.04)
        }
        Label {
            text: ":"
            color: block.tone
            font.pixelSize: block.clockSize
            font.weight: Font.Light
            // Lifted to the optical middle of the digits
            transform: Translate {
                y: -Math.round(block.clockSize * 0.05)
            }

            Behavior on color {
                ColorAnimation {
                    duration: Tokens.moveMs
                }
            }
        }
        Label {
            id: minLabel

            text: block.minute
            color: Qt.alpha(Tokens.text, 0.78)
            font.pixelSize: block.clockSize
            font.weight: Font.Light
            font.letterSpacing: -Math.round(block.clockSize * 0.04)
            transform: Translate {
                id: minSlide
            }
            onTextChanged: minAnim.restart()

            ParallelAnimation {
                id: minAnim

                NumberAnimation {
                    target: minSlide
                    property: "y"
                    from: 6
                    to: 0
                    duration: Tokens.moveMs
                    easing.type: Tokens.easeMove
                }
                NumberAnimation {
                    target: minLabel
                    property: "opacity"
                    from: 0.35
                    to: 1
                    duration: Tokens.moveMs
                    easing.type: Tokens.easeMove
                }
            }
        }
        // AM or PM, small, level with the top of the digits
        Item {
            visible: block.period !== ""
            width: periodLabel.implicitWidth + Tokens.spaceLg
            height: 1

            Label {
                id: periodLabel

                x: Tokens.spaceLg
                y: Math.round(block.clockSize * 0.24)
                text: block.period
                color: block.soft
                font.pixelSize: Math.max(Tokens.fsMeta, Math.round(block.clockSize * 0.13))
                font.letterSpacing: 3
            }
        }
    }

    Item {
        width: 1
        height: Math.round(block.clockSize * 0.04)
    }

    Label {
        text: block.date
        color: Qt.alpha(Tokens.text, 0.72)
        font.pixelSize: Math.max(Tokens.fsMeta, Math.round(block.clockSize * 0.095))
        font.letterSpacing: 4
        font.capitalization: Font.AllUppercase
    }
}
