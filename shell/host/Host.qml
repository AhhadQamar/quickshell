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
        // Nothing is open, but the on-screen display is: it hangs from the bar as a small tab
        readonly property bool osdUp: !hosting && reveal <= 0.001 && osd.reveal > 0.001
        readonly property bool toastUp: !hosting && reveal <= 0.001 && toasts.reveal > 0.001
        // The open (or closing) panel hangs under the bell
        property bool belled: false
        // Kept while the panel closes, so it folds back where it hung
        property string shownName: ""
        readonly property real hang: SurfaceState.insets[shownName] ?? -1
        readonly property bool onThisScreen: SurfaceState.focusedScreen === "" ? modelData === Quickshell.screens[0] : SurfaceState.focusedScreen === modelData.name
        readonly property real shapeW: toastUp ? toasts.wantW : (osdUp ? osd.wantW : curW)
        readonly property real shapeH: toastUp ? toasts.wantH * toasts.reveal : (osdUp ? osd.wantH * osd.reveal : panelH)

        function sourceFor(name: string): url {
            return Qt.resolvedUrl("../surfaces/" + name + "/" + name.charAt(0).toUpperCase() + name.slice(1) + "Surface.qml");
        }

        function sync(): void {
            if (hosting) {
                belled = SurfaceState.current === "notifications";
                shownName = SurfaceState.current;
                shownSource = sourceFor(SurfaceState.current);
            }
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
            if (hosting)
                claim();
            sync();
            animateTo(hosting ? 1 : 0);
        }

        screen: modelData
        color: "transparent"
        exclusionMode: ExclusionMode.Normal
        // The bar's height only: the compositor adds the top margin to the zone itself (the window is
        // taller than the bar, so it is set by hand), which keeps the gap below the bar at 8px as before
        exclusiveZone: Tokens.barH
        // Every panel takes the keyboard as it opens: "on demand" would wait for the pointer to
        // enter it. A modal one (and the password prompt) keeps it; one that stays open beside
        // your work only claims it for a moment, so you can move back to a window.
        property bool claiming: false
        WlrLayershell.keyboardFocus: !hosting ? WlrKeyboardFocus.None : (claiming || (loader.item && loader.item.modal) || SurfaceState.current === "polkit" ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand)

        function claim(): void {
            claiming = true;
            claimTime.restart();
        }

        Timer {
            id: claimTime

            interval: 250
            onTriggered: win.claiming = false
        }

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
                if (win.hosting)
                    win.claim();
                win.sync();
            }
        }

        // Starting the grab in the same instant the surface loads and asks for the
        // keyboard races the compositor: it can still see the old window (the
        // terminal that ran `qs ipc call`) as focused, and clears the grab at once,
        // which closes the stage. So the grab waits a moment. So the grab waits
        // until the panel is visible.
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
            Region { item: stageMask }
            Region { item: filletL }
            Region { item: filletR }
        }

        Item {
            anchors.fill: parent

            NeckShape {
                id: neck
                anchors.fill: parent
                z: -1
                stageW: win.shapeW
                stageH: win.shapeH
                // A tab hangs under the item that opened it; a stage is centred
                centerX: win.toastUp || (win.belled && !win.osdUp) ? width - SurfaceState.bellInset : (win.tab && !win.osdUp && SurfaceState.anchorX >= 0 ? SurfaceState.anchorX : (win.hang >= 0 && !win.osdUp ? width - win.hang : width / 2))
                neckRadius: win.tab || win.osdUp || win.toastUp ? Tokens.tabNeckR : Tokens.neckR
                cornerRadius: win.tab || win.osdUp || win.toastUp ? Tokens.tabR : Tokens.stageR
            }

            Bar {
                id: barHit
                monitorName: win.modelData.name
                // With a panel open the OSD shows here. Not over the screenshot
                // picker, and the volume tab has its own mic control.
                meter: (win.hosting || win.toastUp) && win.onThisScreen && OsdState.shown && SurfaceState.current !== "screenshot" && !(SurfaceState.current === "volume" && OsdState.kind === "mic")
                width: parent.width
                height: Tokens.barH
            }

            // What takes clicks besides the bar: the open panel and its fillets. The on-screen
            // display's tab is left out, so clicks go through it.
            Item {
                id: stageMask
                x: stageHit.x
                y: stageHit.y
                width: win.osdUp ? 0 : stageHit.width
                height: stageHit.height
            }
            Item {
                id: filletL
                x: neck.x0 - neck.f
                y: Tokens.barH
                width: win.osdUp ? 0 : neck.f
                height: neck.f
            }
            Item {
                id: filletR
                x: neck.x1
                y: Tokens.barH
                width: win.osdUp ? 0 : neck.f
                height: neck.f
            }

            ClippingRectangle {
                id: stageHit
                // Whole pixels: a stage centred on the window, or a tab under a bar item, falls
                // on a half pixel as often as not, and everything inside is then resampled
                // (soft text, blurry icons)
                x: Math.round(neck.x0)
                y: Tokens.barH
                width: Math.round(win.shapeW)
                height: Math.max(0, Math.round(win.shapeH))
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

                ToastDrop {
                    id: toasts

                    active: win.onThisScreen && !win.hosting && win.reveal <= 0.001
                    x: (parent.width - width) / 2
                }

                OsdDrop {
                    id: osd

                    active: win.onThisScreen && !win.hosting && win.reveal <= 0.001 && toasts.reveal <= 0.001
                    // Centred in the tab, which is the width of the display itself
                    x: (parent.width - width) / 2
                    y: (opacity - 1) * 8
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
