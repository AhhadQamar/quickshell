// The tray tab: the apps that do not fit in the bar, as discs in rows (six to a
// row at most). The name of the disc under the pointer is read out underneath;
// the discs do not open into labels here. A plain click on one closes the tab.
import QtQuick
import qs.core
import qs.components
import qs.services
import qs.host

Surface {
    id: root

    readonly property int perRow: 6
    readonly property int cell: Tokens.chip + Tokens.spaceMd
    readonly property int cols: Math.max(1, Math.min(TrayState.extra, perRow))
    readonly property int rows: Math.max(1, Math.ceil(TrayState.extra / perRow))
    property string hoverName: ""

    kind: "tab"
    modal: true
    preferredWidth: Math.max(160, cols * cell + 2 * Tokens.spaceXl)
    preferredHeight: rows * Tokens.barH + Tokens.chip + Tokens.spaceXl

    // Nothing left to list: the tab has no reason to stay
    Connections {
        target: TrayState

        function onExtraChanged(): void {
            if (TrayState.extra === 0)
                root.closeRequested();
        }
    }

    Grid {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Tokens.spaceMd
        columns: root.cols
        spacing: Tokens.spaceMd

        Repeater {
            model: TrayState.rest

            delegate: TrayIcon {
                id: icon

                required property var modelData

                app: modelData
                showLabel: false
                onTriggered: root.closeRequested()
                onSelectedChanged: {
                    if (selected)
                        root.hoverName = name;
                    else if (root.hoverName === name)
                        root.hoverName = "";
                }
            }
        }
    }

    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Tokens.spaceMd
        text: root.hoverName !== "" ? root.hoverName : TrayState.extra + (TrayState.extra === 1 ? " app" : " apps")
        color: Tokens.dim
        font.pixelSize: Tokens.fsMeta
    }
}
