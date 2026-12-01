// Notification toasts: a stack of cards in the top right corner, under the bar, on the
// screen that has focus. Each one runs down its own timer (held while the pointer is
// over it); critical ones stay until dismissed. Click a card to dismiss it, or press
// its default action when the app gave one. They are never shown while do not disturb
// is on or the centre is open: the server keeps `active` empty then.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.core
import qs.components
import qs.services

Variants {
    model: Quickshell.screens

    delegate: PanelWindow {
        id: win

        required property var modelData

        readonly property bool onThisScreen: SurfaceState.focusedScreen === "" ? modelData === Quickshell.screens[0] : SurfaceState.focusedScreen === modelData.name

        screen: modelData
        visible: onThisScreen && NotificationServer.active.length > 0
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        implicitWidth: 360 + 2 * Tokens.spaceXl
        implicitHeight: Math.max(1, stack.implicitHeight + 2 * Tokens.spaceXl)

        anchors {
            top: true
            right: true
        }
        margins {
            top: Tokens.barH + Tokens.barMarginTop + Tokens.spaceMd
            right: Tokens.barMarginSide
        }

        // Clicks pass through everywhere except the cards
        mask: Region {
            item: stack
        }

        Column {
            id: stack

            x: Tokens.spaceXl
            y: Tokens.spaceXl
            width: 360
            spacing: Tokens.spaceMd

            Repeater {
                model: NotificationServer.active

                delegate: Rectangle {
                    id: toast

                    required property var modelData
                    readonly property var e: modelData
                    readonly property int ms: NotificationServer.toastMs(e)
                    readonly property bool hasDefault: e.actions.some(a => a.id === "default")

                    width: stack.width
                    height: body.implicitHeight + 24
                    radius: Tokens.barR
                    color: Tokens.surface
                    border.width: 1
                    border.color: e.critical ? Tokens.critical : Tokens.outline

                    RowLayout {
                        id: body

                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 12

                        Rectangle {
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredWidth: 30
                            Layout.preferredHeight: 30
                            radius: 15
                            color: Tokens.fill
                            border.width: 1
                            border.color: Tokens.outline

                            IconImage {
                                id: pic

                                anchors.centerIn: parent
                                implicitSize: 22
                                source: NotificationText.iconSource(toast.e)
                                visible: source !== "" && status !== Image.Error
                            }
                            Label {
                                anchors.centerIn: parent
                                visible: !pic.visible
                                text: NotificationText.initial(toast.e.appName)
                                color: Tokens.dim
                                font.weight: Font.DemiBold
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Label {
                                Layout.fillWidth: true
                                text: toast.e.summary
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                            }
                            Label {
                                visible: toast.e.body !== ""
                                Layout.fillWidth: true
                                text: toast.e.body
                                color: Tokens.dim
                                font.pixelSize: Tokens.fsMeta
                                wrapMode: Text.Wrap
                                maximumLineCount: 3
                                elide: Text.ElideRight
                            }
                            Caption {
                                text: toast.e.appName
                            }
                        }
                    }

                    // Time left
                    Rectangle {
                        visible: toast.ms > 0
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        anchors.bottomMargin: 4
                        height: 2
                        radius: 1
                        color: Tokens.trackThin

                        Rectangle {
                            id: left

                            height: parent.height
                            radius: 1
                            color: Tokens.accent

                            NumberAnimation on width {
                                running: toast.ms > 0
                                paused: area.containsMouse
                                from: left.parent.width
                                to: 0
                                duration: toast.ms
                                onFinished: NotificationServer.dismissEntry(toast.e)
                            }
                        }
                    }

                    MouseArea {
                        id: area

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (toast.hasDefault)
                                NotificationServer.invokeAction(toast.e, "default");
                            else
                                NotificationServer.dismissEntry(toast.e);
                        }
                    }
                }
            }
        }
    }
}
