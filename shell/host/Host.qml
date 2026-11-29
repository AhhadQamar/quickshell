// One window per screen: the bar and the open surface as a single outline.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.core
import qs.services
import qs.bar

Variants {
    model: Quickshell.screens

    delegate: PanelWindow {
        id: win

        required property var modelData

        readonly property bool hosting: SurfaceState.current !== "" && (SurfaceState.screenName === "" || SurfaceState.screenName === modelData.name)
        property url shownSource
        property real reveal: 0
        property real curW: Tokens.stageW
        property real curH: Tokens.stageH
        readonly property real panelH: curH * reveal

        function sourceFor(name: string) {
            return Qt.resolvedUrl("../surfaces/" + name + "/" + name.charAt(0).toUpperCase() + name.slice(1) + "Surface.qml");
        }

        function sync(): void {
            if (hosting)
                shownSource = sourceFor(SurfaceState.current);
        }

        function animateTo(t: real): void {
            anim.stop();
            anim.from = reveal;
            anim.to = t;
            anim.duration = t > 0 ? Tokens.enterMs : Tokens.exitMs;
            anim.easing.type = t > 0 ? Easing.OutBack : Easing.InCubic;
            anim.easing.overshoot = Tokens.enterOvershoot;
            anim.start();
        }

        onHostingChanged: {
            sync();
            animateTo(hosting ? 1 : 0);
        }

        screen: modelData
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: Tokens.barH + Tokens.barMarginTop
        WlrLayershell.keyboardFocus: hosting ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        anchors {
            top: true
            left: true
            right: true
        }
        margins {
            top: Tokens.barMarginTop
            left: Tokens.barMarginSide
            right: Tokens.barMarginSide
        }
        implicitHeight: Tokens.barH + Tokens.maxStageH + Tokens.stageSlack

        NumberAnimation {
            id: anim
            target: win
            property: "reveal"
        }

        Behavior on curW {
            enabled: win.reveal > 0.5
            NumberAnimation {
                duration: Tokens.resizeMs
                easing.type: Easing.OutCubic
            }
        }
        Behavior on curH {
            enabled: win.reveal > 0.5
            NumberAnimation {
                duration: Tokens.resizeMs
                easing.type: Easing.OutCubic
            }
        }

        Connections {
            target: SurfaceState

            function onCurrentChanged(): void {
                win.sync();
            }
        }

        HyprlandFocusGrab {
            windows: [win]
            active: win.hosting && !!(loader.item && loader.item.modal)
            onCleared: SurfaceState.close()
        }

        mask: Region {
            Region { item: barHit }
            Region { item: stageHit }
            Region { item: filletL }
            Region { item: filletR }
        }

        Item {
            anchors.fill: parent

            NeckShape {
                id: neck
                anchors.fill: parent
                z: -1
                stageW: win.curW
                stageH: win.panelH
            }

            Bar {
                id: barHit
                monitorName: win.modelData.name
                width: parent.width
                height: Tokens.barH
            }

            Item {
                id: filletL
                x: neck.x0 - neck.f
                y: Tokens.barH
                width: neck.f
                height: neck.f
            }
            Item {
                id: filletR
                x: neck.x1
                y: Tokens.barH
                width: neck.f
                height: neck.f
            }

            ClippingRectangle {
                id: stageHit
                x: neck.x0
                y: Tokens.barH
                width: win.curW
                height: Math.max(0, win.panelH)
                color: "transparent"
                topLeftRadius: 0
                topRightRadius: 0
                bottomLeftRadius: neck.b
                bottomRightRadius: neck.b

                Loader {
                    id: loader
                    width: win.curW
                    height: win.curH
                    active: win.shownSource.toString() !== ""
                    source: win.shownSource
                    opacity: Math.max(0, Math.min(1, (win.reveal - 0.3) / 0.5))

                    onLoaded: {
                        win.curW = item.preferredWidth;
                        win.curH = item.preferredHeight;
                        item.closeRequested.connect(SurfaceState.close);
                        item.forceActiveFocus();
                    }
                }
            }
        }
    }
}
