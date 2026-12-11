pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The wallpapers in Config.wallpaperDir: a scan that also makes small thumbnails (kept in
// the cache folder), which one is current, and applying one. Applying runs
// `matugen image`, which rewrites the palette, so the whole shell follows the image
// (see core/Matugen.qml), then sets the image with awww and reloads Hyprland.

Singleton {
    id: root

    // [{ path, thumb }], sorted by path
    property var list: []
    property string currentPath: ""
    property bool scanned: false

    readonly property string thumbDir: Config.cacheDir + "/wall-thumbs"

    function rescan(): void {
        if (!scanner.running)
            scanner.running = true;
    }

    function apply(entry): void {
        if (!entry)
            return;
        // Paths go in as arguments, never pasted into the script, so odd file names are safe
        Quickshell.execDetached(["bash", "-c", "matugen image \"$1\" -m dark --source-color-index 0; luciole-palette; ln -sf \"$1\" \"$2/.current_wallpaper\"; awww img \"$1\" --transition-type simple --transition-fps 30; hyprctl reload", "_", entry.path, Config.wallpaperDir]);
        currentPath = entry.path;
    }

    Process {
        id: scanner

        // Prints "full|thumb" for each image; the last line without a bar is the target of
        // the .current_wallpaper link, that is, the current wallpaper, so "current" survives a restart.
        command: ["bash", "-c", `
            mkdir -p "$2"
            shopt -s nullglob
            cd "$1" 2>/dev/null || exit 0
            for f in *.jpg *.jpeg *.png *.webp *.JPG *.JPEG *.PNG *.WEBP; do
                full="$1/$f"
                hash=$(printf '%s' "$full" | md5sum | cut -d' ' -f1)
                thumb="$2/$hash.png"
                if [ ! -f "$thumb" ]; then
                    convert "$full" -thumbnail 320x200^ -gravity center -extent 320x200 "$thumb" 2>/dev/null
                fi
                if [ ! -s "$thumb" ]; then thumb="$full"; fi
                echo "$full|$thumb"
            done | sort
            readlink "$1/.current_wallpaper" 2>/dev/null || true
        `, "bash", Config.wallpaperDir, root.thumbDir]

        stdout: StdioCollector {
            onStreamFinished: {
                const entries = [];
                let current = "";
                for (const line of text.split("\n")) {
                    if (line.trim() === "")
                        continue;
                    if (line.includes("|")) {
                        const parts = line.split("|");
                        entries.push({
                            "path": parts[0],
                            "thumb": parts[1]
                        });
                    } else {
                        current = line.trim();
                    }
                }
                root.list = entries;
                root.currentPath = current;
                root.scanned = true;
            }
        }
    }
}
