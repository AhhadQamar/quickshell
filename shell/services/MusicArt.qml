pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Cover art for the files on this computer that the music panel looks at (music/cover.sh: a
// cover image beside the file, else the art inside it). One at a time, and only the last one
// asked for, so running down a list does not start a process per row.

Singleton {
    id: root

    // path -> file url, or "" when it has none
    property var found: ({})
    property string wanted: ""

    function of(path: string): string {
        return found[path] || "";
    }

    function want(path: string): void {
        wanted = path;
        if (path !== "" && found[path] === undefined)
            wait.restart();
    }

    function pump(): void {
        if (proc.running || wanted === "" || found[wanted] !== undefined)
            return;
        proc.path = wanted;
        proc.command = ["bash", Quickshell.shellPath("music/cover.sh"), wanted];
        proc.running = true;
    }

    Timer {
        id: wait

        interval: 120
        onTriggered: root.pump()
    }

    Process {
        id: proc

        property string path: ""

        stdout: StdioCollector {
            onStreamFinished: {
                const file = text.trim();
                const map = Object.assign({}, root.found);
                map[proc.path] = file === "" ? "" : "file://" + encodeURI(file).replace(/#/g, "%23").replace(/\?/g, "%3F");
                root.found = map;
            }
        }
        onExited: wait.restart()
    }
}
