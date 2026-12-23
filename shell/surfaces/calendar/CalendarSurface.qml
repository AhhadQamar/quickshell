// The calendar: a month that hangs under the clock. Click the date to open it.
//   - Arrows (or the wheel) change month, sliding the way you are going; click the month name,
//     or the "Today" chip that appears when you are away from the current month, to come back.
//   - Always six rows, so the card never changes height between months. The days either side of
//     the month are dim; click one to go there.
//   - Hover a day: one highlight glides between days, and the footer says which week it is in and
//     how far away it is ("in 4 days", "Yesterday"). With the pointer elsewhere it shows today.
//   - Under the days a short curved ruler has one tick per day of the month. The accent marker
//     stands on the day the footer talks about and glides as you hover; the ticks beside it rise.
//     It arrives with the ruler unfurling from a tight dome into the calm arc, washed in the
//     wallpaper's palette, and the days rising in one after another.
//
// Keys: arrows move a day or a week, PgUp and PgDn a month, T or Home go back to today.
import QtQuick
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
    // Which way the month last moved, for the slide: 1 = forward, -1 = back
    property int slideDir: 1
    // The day under the pointer, and the one the keys are on (0..41, -1 for none). lastShown
    // remembers the last one, so the highlight can fade out where it was.
    property int hoverIndex: -1
    property int keyIndex: -1
    property int lastShown: 0
    // 0 -> 1 each time it opens: the days rise in one after another
    property real intro: 0
    // A slow pulse (0..1) for the ring round today
    property real breath: 0

    readonly property int shownIndex: hoverIndex >= 0 ? hoverIndex : keyIndex
    readonly property date first: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    // Blank cells before the 1st, with the week starting on Monday
    readonly property int lead: (first.getDay() + 6) % 7
    // The day the footer talks about
    readonly property date shownDate: shownIndex >= 0 ? cellDate(shownIndex) : today
    readonly property int daysInMonth: new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
    // Which tick the marker stands on (-1 when the shown day is in another month)
    readonly property int markDay: shownDate.getMonth() === first.getMonth() && shownDate.getFullYear() === first.getFullYear() ? shownDate.getDate() - 1 : -1

    onShownIndexChanged: if (shownIndex >= 0)
        lastShown = shownIndex

    function clamp(v: real, a: real, b: real): real {
        return Math.max(a, Math.min(b, v));
    }

    function isoWeek(d: date): int {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7));
        const y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1));
        return Math.ceil(((t - y0) / 86400000 + 1) / 7);
    }

    // The date in cell i. Days before the 1st and after the end of the month come out right
    // on their own: Date rolls them into the neighbouring month.
    function cellDate(i: int): date {
        return new Date(first.getFullYear(), first.getMonth(), i - lead + 1);
    }

    function sameDay(a: date, b: date): bool {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    // "Today", "Tomorrow", "in 4 days", "3 days ago"
    function relative(d: date): string {
        const t0 = new Date(today.getFullYear(), today.getMonth(), today.getDate());
        const n = Math.round((d - t0) / 86400000);
        if (n === 0)
            return "Today";
        if (n === 1)
            return "Tomorrow";
        if (n === -1)
            return "Yesterday";
        return n > 0 ? "in " + n + " days" : (-n) + " days ago";
    }

    function setOffset(o: int): void {
        if (o === offset)
            return;
        slideDir = o > offset ? 1 : -1;
        offset = o;
        slide.restart();
    }

    function go(delta: int): void {
        keyIndex = -1;
        setOffset(offset + delta);
    }

    function goToday(): void {
        keyIndex = -1;
        setOffset(0);
    }

    // Move the keys' day by n days, into whatever month that falls
    function moveDays(n: int): void {
        const d = shownDate;
        const to = new Date(d.getFullYear(), d.getMonth(), d.getDate() + n);
        setOffset((to.getFullYear() - today.getFullYear()) * 12 + to.getMonth() - today.getMonth());
        const start = cellDate(0);
        const a = new Date(start.getFullYear(), start.getMonth(), start.getDate());
        keyIndex = clamp(Math.round((to - a) / 86400000), 0, 41);
    }

    function shiftMonth(delta: int): void {
        const d = shownDate;
        const last = new Date(d.getFullYear(), d.getMonth() + delta + 1, 0).getDate();
        moveDays(Math.round((new Date(d.getFullYear(), d.getMonth() + delta, Math.min(d.getDate(), last)) - d) / 86400000));
    }

    title: "Calendar"
    kind: "tab"
    modal: true
    preferredWidth: 276
    preferredHeight: col.implicitHeight + 28

    Component.onCompleted: intro = 1

    Behavior on intro {
        NumberAnimation {
            duration: Tokens.enterMs + Tokens.baseMs
            easing.type: Tokens.easeMove
        }
    }

    // Slow breath for the ring round today
    SequentialAnimation {
        running: !Tokens.reduceMotion
        loops: Animation.Infinite

        NumberAnimation {
            target: root
            property: "breath"
            from: 0
            to: 1
            duration: Tokens.ambientMs * 2
            easing.type: Tokens.easeAmbient
        }
        NumberAnimation {
            target: root
            property: "breath"
            from: 1
            to: 0
            duration: Tokens.ambientMs * 2
            easing.type: Tokens.easeAmbient
        }
    }

    // The month changed: the title and the days slide in from the side you are going towards
    ParallelAnimation {
        id: slide

        NumberAnimation {
            target: gridShift
            property: "x"
            from: 18 * root.slideDir
            to: 0
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
        NumberAnimation {
            target: gridArea
            property: "opacity"
            from: 0.2
            to: 1
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
        NumberAnimation {
            target: titleShift
            property: "x"
            from: 10 * root.slideDir
            to: 0
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
        NumberAnimation {
            target: monthTitle
            property: "opacity"
            from: 0.2
            to: 1
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }

    // The wheel turns the month, a notch at a time (a touchpad sends many small steps, so they
    // add up to a notch first)
    WheelHandler {
        property real acc: 0

        onWheel: event => {
            acc += event.angleDelta.y;
            if (Math.abs(acc) >= 120) {
                root.go(acc < 0 ? 1 : -1);
                acc = 0;
            }
        }
    }

    Keys.onPressed: event => {
        const k = event.key;
        if (k === Qt.Key_Left)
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

    Column {
        id: col

        x: Tokens.spaceXl
        y: 14
        width: parent.width - 32
        spacing: Tokens.spaceMd

        // ---- Month and arrows ------------------------------------------------
        Item {
            width: parent.width
            height: 28

            Label {
                id: monthTitle

                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDate(root.first, "MMMM yyyy")
                color: root.offset !== 0 && titleHover.hovered ? Tokens.accent : Tokens.text
                font.pixelSize: Tokens.fsLg
                font.bold: true

                transform: Translate {
                    id: titleShift
                }

                Behavior on color {
                    ColorAnimation {
                        duration: Tokens.fadeMs
                    }
                }

                TapHandler {
                    onTapped: root.goToday()
                }
                HoverHandler {
                    id: titleHover

                    cursorShape: root.offset !== 0 ? Qt.PointingHandCursor : Qt.ArrowCursor
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                // "Today": grows in while you are away from this month
                PresenceChip {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Today"
                    shown: root.offset !== 0
                    onClicked: root.goToday()
                }

                IconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 26
                    glyph: Icons.chevronLeft
                    onClicked: root.go(-1)
                }
                IconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 26
                    glyph: Icons.chevronRight
                    onClicked: root.go(1)
                }
            }
        }

        // ---- Weekdays --------------------------------------------------------
        Row {
            Repeater {
                model: ["M", "T", "W", "T", "F", "S", "S"]

                delegate: Label {
                    required property string modelData
                    required property int index

                    width: 34
                    height: 22
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: modelData
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsChip
                    // The weekend sits a little further back
                    opacity: index >= 5 ? 0.6 : 1
                }
            }
        }

        // ---- The days --------------------------------------------------------
        Item {
            id: gridArea

            width: 34 * 7
            height: 32 * 6

            transform: Translate {
                id: gridShift
            }

            // One highlight for the whole grid, gliding between days
            Rectangle {
                id: hoverDot

                x: (root.lastShown % 7) * 34 + 2
                y: Math.floor(root.lastShown / 7) * 32 + 1
                width: 30
                height: 30
                radius: 15
                antialiasing: true
                color: Tokens.hoverFill
                opacity: root.shownIndex >= 0 ? 1 : 0

                // Fading in from nothing, it appears in place instead of sliding over from
                // wherever it last was
                Behavior on x {
                    enabled: hoverDot.opacity > 0.05

                    NumberAnimation {
                        duration: Tokens.fadeMs
                        easing.type: Tokens.easeMove
                    }
                }
                Behavior on y {
                    enabled: hoverDot.opacity > 0.05

                    NumberAnimation {
                        duration: Tokens.fadeMs
                        easing.type: Tokens.easeMove
                    }
                }
                Behavior on opacity {
                    NumberAnimation {
                        duration: Tokens.fadeMs
                    }
                }
            }

            Grid {
                columns: 7

                Repeater {
                    model: 42

                    delegate: Item {
                        id: cell

                        required property int index

                        readonly property date day: root.cellDate(index)
                        readonly property bool inMonth: day.getMonth() === root.first.getMonth()
                        readonly property bool isToday: root.sameDay(day, root.today)
                        readonly property bool weekend: index % 7 >= 5
                        // The days rise in one after another when it opens
                        readonly property real inP: root.clamp(root.intro * 1.8 - 0.15 - Math.floor(index / 7) * 0.1 - (index % 7) * 0.012, 0, 1)

                        width: 34
                        height: 32
                        opacity: inP
                        transform: Translate {
                            y: (1 - cell.inP) * 8
                        }

                        // Today: a glass disc ringed in the accent, which breathes
                        Rectangle {
                            anchors.centerIn: parent
                            width: 36
                            height: 36
                            radius: 18
                            color: "transparent"
                            antialiasing: true
                            visible: cell.isToday
                            border.width: 1
                            border.color: Qt.alpha(Tokens.accent, 0.12 + 0.18 * root.breath)
                        }
                        Rectangle {
                            anchors.centerIn: parent
                            width: 30
                            height: 30
                            radius: 15
                            antialiasing: true
                            visible: cell.isToday
                            color: Qt.alpha(Tokens.accent, Tokens.tintAlpha)
                            border.width: 1
                            border.color: Qt.alpha(Tokens.accent, 0.9)
                        }

                        Label {
                            anchors.centerIn: parent
                            text: cell.day.getDate()
                            color: cell.isToday ? Tokens.accent : (cell.inMonth ? (cell.weekend ? Qt.alpha(Tokens.text, 0.7) : Tokens.text) : Qt.alpha(Tokens.dim, 0.45))
                            font.pixelSize: Tokens.fsMeta
                            font.bold: cell.isToday
                        }

                        // A day from the next or previous month takes you there
                        TapHandler {
                            enabled: !cell.inMonth
                            onTapped: root.go(cell.day < root.first ? -1 : 1)
                        }
                        HoverHandler {
                            cursorShape: cell.inMonth ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onHoveredChanged: {
                                if (hovered) {
                                    root.keyIndex = -1;
                                    root.hoverIndex = cell.index;
                                } else if (root.hoverIndex === cell.index) {
                                    root.hoverIndex = -1;
                                }
                            }
                        }
                    }
                }
            }
        }

        // ---- The ruler: one tick per day of the month -------------------------
        ArcRuler {
            width: parent.width
            height: 38
            count: root.daysInMonth
            lit: false
            weekly: true
            mark: root.markDay >= 0 && root.daysInMonth > 1 ? root.markDay / (root.daysInMonth - 1) : -1
        }

        // ---- Footer: the day under the pointer, read out -----------------------
        // The way the dial reads out its middle: the day in full, and under it the week and how
        // far away it is. It is today's accent while it shows today.
        Column {
            width: parent.width
            spacing: Tokens.spaceXs
            opacity: root.clamp(root.intro * 2 - 0.4, 0, 1)

            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: Qt.formatDate(root.shownDate, "dddd d MMMM")
                elide: Text.ElideRight
                color: root.sameDay(root.shownDate, root.today) ? Tokens.accent : Tokens.text
                font.pixelSize: Tokens.fsLg
                font.bold: true

                Behavior on color {
                    ColorAnimation {
                        duration: Tokens.fadeMs
                    }
                }
            }

            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: "Week " + root.isoWeek(root.shownDate) + "  ·  " + root.relative(root.shownDate)
                elide: Text.ElideRight
                color: root.shownIndex >= 0 ? Qt.alpha(Tokens.text, 0.78) : Tokens.dim
                font.pixelSize: Tokens.fsChip
                font.letterSpacing: 1.4
                font.capitalization: Font.AllUppercase

                Behavior on color {
                    ColorAnimation {
                        duration: Tokens.fadeMs
                    }
                }
            }
        }
    }
}
