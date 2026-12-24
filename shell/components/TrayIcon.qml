// One system tray app as a status disc. Left click activates it (or opens its
// menu when it only has a menu), right click opens its menu, middle click is
// the secondary action. Hover opens the disc into the app's name, unless
// `showLabel` is off (the tray tab reads the name out in its footer instead).
// An app that needs attention gets the badge dot.
import QtQuick
import Quickshell
import Quickshell.Widgets

StatItem {
    id: stat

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
            source: stat.app.icon
            asynchronous: true
        }
    }

    // The app's own menu (Quit, Settings, ...), drawn by Quickshell under the disc
    function openMenu(): void {
        const win = stat.QsWindow.window;
        if (!win || !app.hasMenu)
            return;
        const p = stat.disc.mapToItem(null, 0, stat.disc.height + 6);
        app.display(win, p.x, p.y);
    }

    onClicked: {
        // udiskie and Discord have a menu but do nothing on "activate", so a click opens the menu
        if (app.onlyMenu || /udiskie|discord/i.test(app.id + " " + app.title + " " + app.tooltipTitle)) {
            openMenu();
        } else {
            app.activate();
            triggered();
        }
    }
    onRightClicked: openMenu()

    TapHandler {
        acceptedButtons: Qt.MiddleButton
        onTapped: stat.app.secondaryActivate()
    }
}
