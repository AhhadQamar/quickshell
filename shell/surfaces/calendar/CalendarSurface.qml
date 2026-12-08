// The calendar: a month that hangs under the clock. Click the clock to open it.
//   - Arrows (or the chevrons) change month; "Today" brings you back.
//   - Always six rows, so the tab never changes height between months. The days either
//     side of the month are dim; click one to go there.
//   - One frame glides from day to day. Under the days a ruler runs the length of the
//     month with its marker on the chosen day, and the footer reads that day out:
//     which week it is in and how far away it is ("In 4 days", "Yesterday").
//
// Shortcuts are not printed here; the "?" chip shows them (see ShortcutSheet).
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    readonly property date today: clock.date
    // Months away from the current one: 0 = this month, -1 = last month
    property int offset: 0
    property bool showHelp: false
    // The chosen day, as a cell of the grid (0..41)
    property int cursor: 0
    readonly property int cellW: 43
    readonly property int cellH: 38
    readonly property date first: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    // Weeks start on Monday: how many days of the month before show ahead of the 1st
    readonly property int lead: (first.getDay() + 6) % 7
    readonly property int daysInMonth: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
    // Always six rows
    readonly property var cells: Array.from({
        "length": 42
    }, (_, i) => ({
                "date": new Date(first.getFullYear(), first.getMonth(), 1 - lead + i)
            }))
    readonly property date picked: cells[cursor].date
    readonly property bool inMonth: picked.getMonth() === first.getMonth()

    readonly property var shortcuts: [
        {
            "k": ["←", "→"],
            "d": "Previous, next day"
        },
        {
            "k": ["↑", "↓"],
            "d": "Previous, next week"
        },
        {
            "k": ["PgUp", "PgDn"],
            "d": "Previous, next month"
        },
        {
            "k": ["T"],
            "d": "Back to today"
        },
        {
            "k": ["Esc"],
            "d": "Close"
        }
    ]

    function sameDay(a: date, b: date): bool {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    function isoWeek(d: date): int {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7));
        const yearStart = new Date(Date.UTC(t.getUTCFullYear(), 0, 1));
        return Math.ceil(((t - yearStart) / 86400000 + 1) / 7);
    }

    function relative(d: date): string {
        const a = new Date(today.getFullYear(), today.getMonth(), today.getDate());
        const b = new Date(d.getFullYear(), d.getMonth(), d.getDate());
        const days = Math.round((b - a) / 86400000);
        if (days === 0)
            return "Today";
        if (days === 1)
            return "Tomorrow";
        if (days === -1)
            return "Yesterday";
        return days > 0 ? "In " + days + " days" : -days + " days ago";
    }

    // Go to a day, in whatever month it falls
    function focusDate(d: date): void {
        offset = (d.getFullYear() - today.getFullYear()) * 12 + d.getMonth() - today.getMonth();
        const start = cells[0].date;
        const a = new Date(start.getFullYear(), start.getMonth(), start.getDate());
        const b = new Date(d.getFullYear(), d.getMonth(), d.getDate());
        cursor = Math.max(0, Math.min(41, Math.round((b - a) / 86400000)));
    }

    function moveDays(n: int): void {
        const d = picked;
        focusDate(new Date(d.getFullYear(), d.getMonth(), d.getDate() + n));
    }

    function shiftMonth(delta: int): void {
        const d = picked;
        const last = new Date(d.getFullYear(), d.getMonth() + delta + 1, 0).getDate();
        focusDate(new Date(d.getFullYear(), d.getMonth() + delta, Math.min(d.getDate(), last)));
    }

    function goToday(): void {
        focusDate(today);
    }

    title: "Calendar"
    kind: "tab"
    modal: true
    preferredWidth: 336
    preferredHeight: col.implicitHeight + 28

    Component.onCompleted: goToday()

    Keys.onPressed: event => {
        const k = event.key;
        if (event.text === "?")
            showHelp = !showHelp;
        else if (k === Qt.Key_Left)
            moveDays(-1);
        else if (k === Qt.Key_Right)
            moveDays(1);
        else if (k === Qt.Key_Up)
            moveDays(-7);
        else if (k === Qt.Key_Down)
            moveDays(7);
        else if (k === Qt.Key_PageUp)
            shiftMonth(-1);
        else if (k === Qt.Key_PageDown)
            shiftMonth(1);
        else if (k === Qt.Key_T || k === Qt.Key_Home)
            goToday();
        else
            return;
        event.accepted = true;
    }

    ColumnLayout {
        id: col

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: Tokens.spaceXl
        anchors.rightMargin: Tokens.spaceXl
        anchors.topMargin: Tokens.spaceLg + 2
        spacing: Tokens.spaceMd

        PanelHeader {
            title: Qt.formatDate(root.first, "MMMM yyyy")
            helpOn: root.showHelp
            onHelpToggled: root.showHelp = !root.showHelp

            Pill {
                visible: !root.sameDay(root.picked, root.today)
                text: "Today"
                onClicked: root.goToday()
            }
            Chip {
                size: 26
                onClicked: root.shiftMonth(-1)

                glyph: Component {
                    ChevronGlyph {
                        dir: -1
                    }
                }
            }
            Chip {
                size: 26
                onClicked: root.shiftMonth(1)

                glyph: Component {
                    ChevronGlyph {
                        dir: 1
                    }
                }
            }
        }

        ShortcutSheet {
            visible: root.showHelp
            shortcuts: root.shortcuts
        }

        ColumnLayout {
            Layout.fillWidth: true
            visible: !root.showHelp
            spacing: Tokens.spaceMd

            // Mo Tu We ...
            Row {
                Layout.alignment: Qt.AlignHCenter

                Repeater {
                    model: 7

                    Caption {
                        required property int modelData

                        width: root.cellW
                        horizontalAlignment: Text.AlignHCenter
                        text: Qt.locale().dayName((modelData + 1) % 7, Locale.ShortFormat).slice(0, 2)
                    }
                }
            }

            SelectGrid {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 7 * root.cellW
                Layout.preferredHeight: 6 * root.cellH
                interactive: false
                cellWidth: root.cellW
                cellHeight: root.cellH
                model: root.cells
                cursor: root.cursor
                reveal: root.reveal
                onHoverIndex: index => root.cursor = index

                delegate: PanelTile {
                    id: tile

                    required property var modelData
                    readonly property bool thisMonth: modelData.date.getMonth() === root.first.getMonth()
                    readonly property bool isToday: root.sameDay(modelData.date, root.today)

                    onClicked: root.focusDate(modelData.date)

                    // Today wears a ring
                    Rectangle {
                        anchors.centerIn: parent
                        width: 30
                        height: 30
                        radius: 15
                        color: "transparent"
                        border.width: tile.isToday ? 1 : 0
                        border.color: Tokens.accent
                    }
                    Label {
                        anchors.centerIn: parent
                        text: tile.modelData.date.getDate()
                        color: tile.isToday ? Tokens.accent : (tile.thisMonth ? Tokens.text : Tokens.dim)
                        opacity: tile.thisMonth ? 1 : 0.55
                        font.weight: tile.isToday ? Font.DemiBold : Font.Normal
                    }
                }
            }

            // The month as a ruler: the marker stands on the chosen day
            Ruler {
                Layout.fillWidth: true
                from: 0
                to: root.inMonth ? (root.picked.getDate() - 1) / Math.max(1, root.daysInMonth - 1) : 0
                marker: root.inMonth ? (root.picked.getDate() - 1) / Math.max(1, root.daysInMonth - 1) : -1
            }

            // The chosen day, read out
            RowLayout {
                Layout.fillWidth: true
                spacing: Tokens.spaceLg

                Label {
                    Layout.fillWidth: true
                    text: Qt.formatDate(root.picked, "dddd d MMMM")
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
                Caption {
                    text: "Week " + root.isoWeek(root.picked) + " · " + root.relative(root.picked)
                }
            }
        }
    }
}
