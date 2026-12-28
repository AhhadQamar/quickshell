// One notification in the centre: a card like the other panels', the same round icon and
// buttons as its toast. The chosen one brightens (nothing moves), an opened one shows all its text; a new one
// carries a dot, a critical one is red. Swipe it sideways (or middle click) to dismiss it.
// It is given plain values and only says what was done.
import QtQuick
import QtQuick.Layouts
import qs.core

Rectangle {
    id: root

    property string icon: ""
    property string letter: ""
    property string age: ""
    property string summary: ""
    property string body: ""
    property bool critical: false
    property bool fresh: false
    property bool chosen: false
    // Showing its whole text
    property bool expanded: false
    // Inside a panel's card: no box of its own until it is chosen (or critical)
    property bool flat: false
    property var actions: []
    property string code: ""
    property string link: ""

    // How far a sideways drag has carried it
    property real swiped: 0
    // On its way out: it slides off, the way it was swiped if it was
    property bool gone: false
    property real offset: gone ? (swiped < 0 ? -width : width) : swiped

    signal pointed
    signal activated
    signal dismissed
    signal invoked(string id)
    signal copyCode
    signal openLink

    opacity: 1 - Math.min(1, Math.abs(offset) / Math.max(1, width))
    transform: Translate {
        x: root.offset
    }

    implicitHeight: col.implicitHeight + 2 * Tokens.spaceMd + 4
    radius: Tokens.rowR
    color: chosen ? Tokens.hoverFill : (flat ? "transparent" : Tokens.well)
    border.width: 1
    border.color: critical ? Tokens.critical : (flat ? "transparent" : (chosen ? Qt.alpha(Tokens.text, 0.3) : Tokens.outline))

    // Handlers, not a MouseArea: the buttons keep their own clicks. Only the pointer
    // really moving chooses, so a list moving under it cannot steal the choice
    HoverHandler {
        onPointChanged: {
            if (hovered)
                root.pointed();
        }
    }
    TapHandler {
        acceptedButtons: Qt.LeftButton
        onTapped: root.activated()
    }
    // Past a third of the way it goes, short of that it springs back
    DragHandler {
        id: swipe

        target: null
        yAxis.enabled: false
        onActiveTranslationChanged: if (active)
            root.swiped = activeTranslation.x
        onActiveChanged: {
            if (active)
                return;
            // Far enough: it keeps going from where it was let go, never back first
            if (Math.abs(root.swiped) > root.width / 3)
                root.dismissed();
            else
                root.swiped = 0;
        }
    }
    Behavior on offset {
        enabled: !swipe.active

        NumberAnimation {
            duration: Tokens.moveMs
            easing.type: Tokens.easeMove
        }
    }
    TapHandler {
        acceptedButtons: Qt.MiddleButton
        onTapped: root.dismissed()
    }

    WashHighlight {
        anchors.fill: parent
        anchors.margins: 1
        visible: root.critical
        tint: Tokens.critical
        strength: 0.14
    }

    ColumnLayout {
        id: col

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Tokens.spaceMd + 2
        spacing: Tokens.spaceSm

        NoteBody {
            Layout.fillWidth: true
            // Room for the close button
            Layout.rightMargin: 26
            icon: root.icon
            letter: root.letter
            age: root.age
            summary: root.summary
            body: root.body
            bodyLines: root.expanded ? 12 : 2
            critical: root.critical
            roundIcon: true
        }
        NoteActions {
            Layout.fillWidth: true
            Layout.leftMargin: 38 + Tokens.spaceXl
            visible: count > 0
            actions: root.actions
            code: root.code
            link: root.link
            onInvoked: id => root.invoked(id)
            onCopyCode: root.copyCode()
            onOpenLink: root.openLink()
        }
    }

    Chip {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Tokens.spaceMd
        size: 22
        // A critical one always shows it
        opacity: root.chosen || root.critical ? 1 : 0
        enabled: root.chosen || root.critical
        onClicked: root.dismissed()

        glyph: Component {
            CloseGlyph {}
        }
    }

    // Arrived since the centre was last open
    Rectangle {
        visible: root.fresh
        x: 4
        y: 4
        width: 6
        height: 6
        radius: 3
        color: Tokens.accent
    }
}
