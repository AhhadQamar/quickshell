// Screen time: where the day (or week, or month) went. Backed by `screentime panel`.
//   - The head steps through periods and switches Day / Week / Month; "Today" brings you back.
//   - The big number is the total, with the goal (red once over), how it compares with the period
//     before, and the window in front right now.
//   - The chart is one bar per hour (a day) or per day; hover one to read it. The line is the goal.
//   - Under it: where the time went by category, the apps (click one for its windows) and facts.
//
// ? shows the keys. Keys: left / right (h / l) change period, up / down (k / j) pick an app, Enter or Space lists
//       its windows, A shows more apps, T goes to today, Tab or 1 2 3 change the range, Esc
//       folds the windows, then closes.
import QtQuick
import QtQuick.Layouts
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property var st: ScreenTime
    readonly property int pad: Tokens.panelPad
    readonly property int gap: Tokens.spaceLg
    property bool showHelp: false

    preferredWidth: 640
    preferredHeight: Math.min(Tokens.maxStageH, Math.max(showHelp ? 330 : 0, 2 * pad + Tokens.headerH + gap + body.implicitHeight))
    focusItem: keys

    Component.onCompleted: st.opened()

    Behavior on preferredHeight {
        NumberAnimation {
            duration: Tokens.resizeMs
            easing.type: Tokens.easeMove
        }
    }

    function handleKey(event): void {
        const k = event.key;
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        const plain = (event.modifiers & ~Qt.ShiftModifier) === 0;
        // Moving about may repeat; changing the period or toggling must not
        if (event.isAutoRepeat && (k === Qt.Key_Left || k === Qt.Key_Right || k === Qt.Key_H || k === Qt.Key_L || k === Qt.Key_Escape || k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space || k === Qt.Key_Tab || k === Qt.Key_Backtab || k === Qt.Key_A || k === Qt.Key_T)) {
            event.accepted = true;
            return;
        }
        event.accepted = true;
        if (k === Qt.Key_Escape) {
            if (showHelp)
                showHelp = false;
            else if (st.expandedApp !== "")
                st.expandedApp = "";
            else
                root.closeRequested();
        } else if (showHelp)
            showHelp = false;
        else if (k === Qt.Key_Question || event.text === "?")
            showHelp = true;
        else if (k === Qt.Key_Left || (plain && k === Qt.Key_H))
            st.step(1);
        else if (k === Qt.Key_Right || (plain && k === Qt.Key_L))
            st.step(-1);
        else if (k === Qt.Key_Down || (plain && k === Qt.Key_J))
            st.move(1);
        else if (k === Qt.Key_Up || (plain && k === Qt.Key_K))
            st.move(-1);
        else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)
            st.toggleWindows(st.sel);
        else if (k === Qt.Key_Tab)
            st.cycleRange(1);
        else if (k === Qt.Key_Backtab)
            st.cycleRange(-1);
        else if (k === Qt.Key_1)
            st.setRange("day");
        else if (k === Qt.Key_2)
            st.setRange("week");
        else if (k === Qt.Key_3)
            st.setRange("month");
        else if (k === Qt.Key_T)
            st.goToday();
        else if (k === Qt.Key_A)
            st.toggleAll();
        else
            event.accepted = false;
    }

    Item {
        id: keys

        anchors.fill: parent
        Keys.onPressed: event => root.handleKey(event)
    }

    StHead {
        id: head

        x: root.pad
        y: root.pad
        width: parent.width - 2 * root.pad
        height: Tokens.headerH
        title: st.view.label !== "" ? st.view.label : "Screen time"
        canBack: st.view.has_older
        canForward: st.offset > 0
        showToday: st.offset > 0
        helpOn: root.showHelp
        onHelpToggled: root.showHelp = !root.showHelp
        rangeIndex: st.ranges.indexOf(st.range)
        onBack: st.step(1)
        onForward: st.step(-1)
        onToday: st.goToday()
        onRangePicked: i => st.setRange(st.ranges[i])
    }

    Flickable {
        x: root.pad
        y: head.y + head.height + root.gap
        width: head.width
        height: parent.height - y - root.pad
        contentWidth: width
        contentHeight: body.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        opacity: root.showHelp ? 0 : 1

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }

        ColumnLayout {
            id: body

            width: parent.width
            spacing: root.gap

            StHero {
                Layout.fillWidth: true
                visible: !st.msgMode
                total: st.fmt(st.view.total)
                sub: st.heroSub
                over: st.overGoal
                goalFrac: st.dayView && st.goalSec > 0 ? st.view.total / st.goalSec : -1
                delta: st.deltaText
                deltaColor: st.deltaColor
                nowName: st.view.now ? st.view.now.name : ""
                nowTitle: st.view.now ? st.view.now.title : ""
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: !st.msgMode
                spacing: Tokens.spaceSm

                StChart {
                    Layout.fillWidth: true
                    values: st.bars
                    maxValue: st.chartMax
                    goal: st.dayView ? -1 : st.goalLine
                    axis: st.axis
                    nowIndex: st.nowIndex
                    mark: st.markIndex
                    dataKey: st.viewKey
                    tipText: st.hovering ? st.hoverShort : ""
                    onHovered: i => st.hoverIndex = i
                }
                Label {
                    Layout.fillWidth: true
                    text: st.chartText
                    horizontalAlignment: Text.AlignHCenter
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                    elide: Text.ElideRight
                }
            }

            StCats {
                Layout.fillWidth: true
                visible: !st.msgMode && st.segments.length > 0
                segments: st.segments
            }

            ColumnLayout {
                Layout.fillWidth: true
                visible: !st.msgMode
                spacing: 2

                Caption {
                    Layout.bottomMargin: Tokens.spaceSm
                    visible: st.appRows.length > 0
                    text: "Apps  \u00b7  " + st.view.app_count
                }
                Repeater {
                    model: st.appRows

                    delegate: StAppRow {
                        required property var modelData
                        required property int index

                        Layout.fillWidth: true
                        opacity: Math.max(0, Math.min(1, root.reveal * 2.2 - 0.6 - index * 0.12))
                        letter: modelData.letter
                        name: modelData.name
                        time: modelData.time
                        share: modelData.share
                        category: modelData.category
                        frac: modelData.frac
                        tint: modelData.color
                        current: st.sel === index
                        open: modelData.expanded
                        titles: modelData.titles
                        hidden: modelData.hidden
                        onClicked: {
                            st.sel = index;
                            st.toggleWindows(index);
                        }
                    }
                }
                TextButton {
                    Layout.alignment: Qt.AlignHCenter
                    visible: st.moreApps > 0
                    compact: true
                    text: st.showAll ? "Fewer apps" : "More apps"
                    onClicked: st.toggleAll()
                }
            }

            StStats {
                Layout.fillWidth: true
                visible: !st.msgMode
                tiles: st.tiles
            }

            // Nothing to show: say why and what to do
            ColumnLayout {
                Layout.fillWidth: true
                Layout.topMargin: 2 * root.gap
                Layout.bottomMargin: 2 * root.gap
                visible: st.msgMode
                spacing: Tokens.spaceSm

                Label {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: st.msgTitle
                    font.pixelSize: Tokens.fsLg
                    font.weight: Font.Medium
                }
                Label {
                    Layout.fillWidth: true
                    visible: st.msgSub !== ""
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: st.msgSub
                    color: Tokens.dim
                    font.pixelSize: Tokens.fsMeta
                }
            }
        }
    }

    DlHelp {
        x: head.x
        y: head.y + head.height + root.gap
        width: head.width
        height: parent.height - y - root.pad
        opacity: root.showHelp ? 1 : 0
        visible: opacity > 0.01
        groups: ScreenTimeKeys.groups

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }
    }
}
