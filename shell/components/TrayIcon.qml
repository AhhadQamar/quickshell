// One system tray app as a status disc. Left click activates it (or opens its
// menu when it only has a menu), right click opens its menu, middle click is
// the secondary action. Hover opens the disc into the app's name, unless
// `showLabel` is off (the tray tab reads the name out in its footer instead).
// An app that needs attention gets the badge dot.
import QtQuick
import Quickshell
import Quickshell.Widgets

StatItem {
    id: item

    // The SystemTrayItem
    required property var app
    property bool showLabel: true
    readonly property string name: app.tooltipTitle !== "" ? app.tooltipTitle : app.title

    // Fired after a plain activate, so a list holding this disc can close
    signal triggered

    label: showLabel ? name : ""
    glyphKey: app.icon
    // status 2 = NeedsAttention
    badge: app.status === 2

    glyph: Component {
        IconImage {
            source: item.app.icon
            asynchronous: true
        }
    }

    function openMenu(): void {
        const win = item.QsWindow.window;
        if (!win || !app.hasMenu)
            return;
        menu.anchor.window = win;
        menu.anchor.rect = win.contentItem.mapFromItem(item.disc, 0, 0, item.disc.width, item.disc.height + 8);
        menu.open();
    }

    onClicked: {
        if (app.onlyMenu) {
            openMenu();
        } else {
            app.activate();
            triggered();
        }
    }
    onRightClicked: openMenu()

    QsMenuAnchor {
        id: menu

        menu: item.app.menu
    }

    TapHandler {
        acceptedButtons: Qt.MiddleButton
        onTapped: item.app.secondaryActivate()
    }
}
