// One window per screen: the bar and the open surface as a single outline.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.core
import qs.components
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
        property bool tab: false
        // The focus grab below only starts once the surface has settled (see grabDelay)
        property bool grabReady: false
        readonly property real panelH: curH * reveal

        function sourceFor(name: string): url {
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
            // A tab is small: quicker, and hardly any bounce
            anim.duration = t > 0 ? (tab ? Tokens.tabEnterMs : Tokens.enterMs) : (tab ? Tokens.tabExitMs : Tokens.exitMs);
            anim.easing.type = t > 0 ? Easing.OutBack : Easing.InCubic;
            anim.easing.overshoot = tab ? Tokens.tabOvershoot : Tokens.enterOvershoot;
            anim.start();
        }

        onHostingChanged: {
            if (!hosting)
                grabReady = false;
            sync();
            animateTo(hosting ? 1 : 0);
        }

        screen: modelData
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: Tokens.barH + Tokens.barMarginTop
        // A modal stage is usually opened from a key bind, while another window has the
        // keyboard: take it at once, or the focus grab below sees "no focus" and closes
        // the stage the moment it opens. Tabs open from a click on the bar and do not need it.
        WlrLayershell.keyboardFocus: !hosting ? WlrKeyboardFocus.None : (loader.item && loader.item.modal && !tab ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand)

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

            // Once fully closed the surface is unloaded, so every open starts fresh
            onStopped: {
                if (!win.hosting && win.reveal <= 0.001)
                    win.shownSource = "";
            }
        }

        // The window follows the size the open surface asks for
        Binding {
            target: win
            property: "curW"
            value: loader.item ? loader.item.preferredWidth : Tokens.stageW
        }
        Binding {
            target: win
            property: "curH"
            value: loader.item ? loader.item.preferredHeight : Tokens.stageH
        }

        // The open surface knows how far it has grown, for the entrance
        Binding {
            target: loader.item
            property: "reveal"
            value: win.reveal
            when: loader.item !== null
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

        // Starting the grab in the same instant the surface loads and asks for the
        // keyboard races the compositor: it can still see the old window (the
        // terminal that ran `qs ipc call`) as focused, and clears the grab at once,
        // which closes the stage. So the grab waits a moment. The old shell did the
        // same by waiting for `panel.visible`.
        Timer {
            id: grabDelay

            interval: 150
            running: win.hosting && !!(loader.item && loader.item.modal)
            onTriggered: win.grabReady = true
        }

        HyprlandFocusGrab {
            windows: [win]
            active: win.hosting && win.grabReady && !!(loader.item && loader.item.modal)
            onActiveChanged: console.log("Host: focus grab active = " + active)
            onCleared: {
                console.log("Host: focus grab cleared while showing '" + SurfaceState.current + "', closing it");
                SurfaceState.close();
            }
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
                // A tab hangs under the item that opened it; a stage is centred
                centerX: win.tab && SurfaceState.anchorX >= 0 ? SurfaceState.anchorX : width / 2
                neckRadius: win.tab ? Tokens.tabNeckR : Tokens.neckR
                cornerRadius: win.tab ? Tokens.tabR : Tokens.stageR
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
                // Whole pixels: a stage centred on the window, or a tab under a bar item, falls
                // on a half pixel as often as not, and everything inside is then resampled
                // (soft text, blurry icons)
                x: Math.round(neck.x0)
                y: Tokens.barH
                width: Math.round(win.curW)
                height: Math.max(0, Math.round(win.panelH))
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
                    // The content settles down into place as it fades in
                    y: (opacity - 1) * 8

                    onLoaded: {
                        win.tab = item.kind === "tab";
                        item.closeRequested.connect(SurfaceState.close);
                        if (item.focusItem)
                            item.focusItem.forceActiveFocus();
                        else
                            item.forceActiveFocus();
                    }
                }

                // A surface that cannot load says so, instead of an empty stage.
                // The reason is in the log:  qs log
                Label {
                    visible: loader.status === Loader.Error
                    anchors.centerIn: parent
                    width: parent.width - 48
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    color: Tokens.critical
                    text: "This surface could not load: " + SurfaceState.current + "\nSee  qs log  for the error."
                }
            }
        }
    }
}
