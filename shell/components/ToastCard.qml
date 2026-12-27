// One notification toast: the card body, and under it the bar's ruler as the clock: its
// ticks burn down while the toast waits (held while the pointer is over it), and it goes
// by itself when they are gone. One with no time (`ms` 0, a critical one) stays until it is
// clicked or closed, and carries a red wash and needle. The card slides in from the right.
// The close button always shows on one that stays, and on the others under the pointer.
import QtQuick
import QtQuick.Layouts
import qs.core

Rectangle {
    id: root

    // Inside the bar's outline: no box, a hairline between neighbours
    property bool flat: false
    property bool divided: false
    property string icon: ""
    property string letter: ""
    property string app: ""
    property string age: "now"
    property string summary: ""
    property string body: ""
    property bool critical: false
    // How long it stays, in ms; 0 = until it is clicked
    property int ms: 0

    // The buttons (see NoteActions)
    property var actions: []
    property string code: ""
    property string link: ""
    // Changes when the content is replaced: the countdown starts again
    property double stamp: 0
    // How much of the time was left when this card was built
    property real initial: 1

    // 0..1: the entrance, and the share of the time that is left
    property real appear: 0
    property real remain: 1

    signal expired
    signal clicked
    signal closed

    readonly property bool closable: ms <= 0 || hover.hovered
    signal invoked(string id)
    signal copyCode
    signal openLink

    implicitHeight: col.implicitHeight + 24
    radius: Tokens.barR
    color: flat ? "transparent" : Tokens.surface
    border.width: flat ? 0 : 1
    border.color: critical ? Tokens.critical : Tokens.outline
    opacity: appear
    transform: Translate {
        x: root.flat ? 0 : (1 - root.appear) * 28
    }

    NumberAnimation on appear {
        from: 0
        to: 1
        duration: Tokens.moveMs
        easing.type: Tokens.easeMove
    }
    // Run down from `from` of the whole time (a card can be built part way through)
    function run(from: real): void {
        countdown.stop();
        remain = from;
        if (ms <= 0)
            return;
        countdown.from = from;
        countdown.duration = Math.max(1, ms * from);
        countdown.start();
    }

    property bool built: false
    Component.onCompleted: {
        built = true;
        run(initial);
    }
    onStampChanged: if (built)
        run(1)
    onMsChanged: if (built)
        run(ms > 0 ? remain : 1)

    NumberAnimation {
        id: countdown

        target: root
        property: "remain"

        paused: hover.hovered
        to: 0
        onFinished: root.expired()
    }

    // Over the whole card, buttons included, so the clock holds on them too
    HoverHandler {
        id: hover
    }

    // Under the content: the buttons take their own clicks, the rest comes here
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Rectangle {
        visible: root.divided
        x: 12
        width: parent.width - 24
        height: 1
        color: Tokens.outline
    }

    WashHighlight {
        anchors.fill: parent
        anchors.margins: 1
        visible: root.critical
        tint: Tokens.critical
    }

    ColumnLayout {
        id: col

        anchors.fill: parent
        anchors.margins: 12
        spacing: Tokens.spaceMd

        NoteBody {
            Layout.fillWidth: true
            // Room for the close button, held even while it is hidden so the text does not move
            Layout.rightMargin: 26
            icon: root.icon
            letter: root.letter
            app: root.app
            age: root.age
            summary: root.summary
            body: root.body
            critical: root.critical
            roundIcon: true
        }
        // Under the whole card, not beside the icon: four buttons need the room
        NoteActions {
            id: buttons

            Layout.fillWidth: true
            Layout.leftMargin: 38 + Tokens.spaceXl
            Layout.topMargin: Tokens.spaceXs
            visible: count > 0
            actions: root.actions
            code: root.code
            link: root.link
            onInvoked: id => root.invoked(id)
            onCopyCode: root.copyCode()
            onOpenLink: root.openLink()
        }
        // The time left: the shell's ruler, its needle riding the end of the lit ticks
        RowLayout {
            Layout.fillWidth: true
            visible: root.ms > 0
            spacing: Tokens.spaceMd

            BarRuler {
                Layout.fillWidth: true
                flat: true
                inset: 1
                glide: false
                fillX: root.remain * width
                markX: fillX
            }
            Label {
                Layout.preferredWidth: 36
                horizontalAlignment: Text.AlignRight
                text: hover.hovered ? "held" : Math.ceil(root.remain * root.ms / 1000) + "s"
                color: hover.hovered ? Tokens.accent : Tokens.dim
                font.pixelSize: Tokens.fsChip
            }
        }
    }

    // Last, so it sits over the card's own click area
    Chip {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Tokens.spaceMd
        size: 22
        opacity: root.closable ? 1 : 0
        enabled: root.closable
        onClicked: root.closed()

        glyph: Component {
            CloseGlyph {}
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Tokens.fadeMs
            }
        }
    }
}
