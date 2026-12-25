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

    // [{ path, thumb, palette: ["#rrggbb", ...] }], sorted by path; the palette is the picture's
    // main colours (a few, most used first), worked out once from the thumbnail and kept next to it
    property var list: []
    property string currentPath: ""
    // The switcher shows a grid instead of the deck; kept while the shell runs
    property bool gridView: false
    property bool scanned: false

    readonly property string thumbDir: Config.cacheDir + "/wall-thumbs"

    function rescan(): void {
        if (!scanner.running)
            scanner.running = true;
    }

    // A file name as a title: no folder or extension, spaces for dashes and underscores
    function nameOf(path: string): string {
        const name = path.split("/").pop().replace(/\.[^.]+$/, "").replace(/[_-]+/g, " ").trim();
        return name.charAt(0).toUpperCase() + name.slice(1);
    }

    function apply(entry): void {
        if (!entry)
            return;
        // Paths go in as arguments, never pasted into the script, so odd file names are safe
        Quickshell.execDetached(["bash", "-c", "matugen image \"$1\" -m dark --source-color-index 0; ln -sf \"$1\" \"$2/.current_wallpaper\"; awww img \"$1\" --transition-type simple --transition-fps 30; hyprctl reload", "_", entry.path, Config.wallpaperDir]);
        currentPath = entry.path;
    }

    Process {
        id: scanner

        // Prints "full|thumb|colours" for each image; the last line without a bar is the target of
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
                pal="$2/$hash.pal"
                if [ ! -f "$pal" ]; then
                    convert "$thumb" -resize 64x40! -colors 6 -format %c histogram:info:- 2>/dev/null | sort -rn | grep -oE '#[0-9A-Fa-f]{6}' | head -5 | paste -sd, > "$pal"
                fi
                echo "$full|$thumb|$(cat "$pal" 2>/dev/null)"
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
                            "thumb": parts[1],
                            "palette": (parts[2] || "").split(",").filter(c => c !== "")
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
