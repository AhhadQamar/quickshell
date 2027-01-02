pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// The wallpapers in Config.wallpaperDir: a scan that also makes small thumbnails (kept in
// the cache folder), which one is current, which are favourites, and applying one. Applying runs
// `matugen image`, which rewrites the palette, so the whole shell follows the image
// (see core/Matugen.qml), then sets the image with awww and reloads Hyprland.

Singleton {
    id: root

    // [{ path, thumb, palette: ["#rrggbb", ...], dims, bytes }], sorted by path; the palette is the picture's
    // main colours (a few, most used first), worked out once from the thumbnail and kept next to it
    property var list: []
    property string currentPath: ""
    // The switcher shows a grid instead of the deck; kept while the shell runs
    property bool gridView: false
    // Resting on a wallpaper tries it on the desktop and the shell until it is chosen or dropped
    property bool livePreview: true
    // The path asked for, and whether the desktop currently shows something other than currentPath
    property string wanted: ""
    property bool trying: false
    property bool scanned: false

    readonly property string thumbDir: Config.cacheDir + "/wall-thumbs"
    // Paths marked with the heart, kept in the state folder
    property var favourites: []

    function isFavourite(path: string): bool {
        return favourites.indexOf(path) >= 0;
    }

    function toggleFavourite(path: string): void {
        favourites = isFavourite(path) ? favourites.filter(p => p !== path) : favourites.concat([path]);
        favFile.setText(JSON.stringify(favourites));
    }

    function sizeOf(bytes: int): string {
        if (bytes <= 0)
            return "";
        return bytes < 1048576 ? Math.round(bytes / 1024) + " KB" : (bytes / 1048576).toFixed(1) + " MB";
    }

    function copy(text: string): void {
        Quickshell.execDetached(["wl-copy", text]);
    }

    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", Config.stateDir])

    FileView {
        id: favFile

        path: Config.stateDir + "/wallpaper-favourites.json"
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                if (Array.isArray(d))
                    root.favourites = d;
            } catch (e) {}
        }
    }

    function rescan(): void {
        if (!scanner.running)
            scanner.running = true;
    }

    // A file name as a title: no folder or extension, spaces for dashes and underscores
    function nameOf(path: string): string {
        const name = path.split("/").pop().replace(/\.[^.]+$/, "").replace(/[_-]+/g, " ").trim();
        return name.charAt(0).toUpperCase() + name.slice(1);
    }

    function preview(entry): void {
        // Without a known wallpaper to go back to, leave the desktop alone
        if (!livePreview || !entry || currentPath === "")
            return;
        if (entry.path === currentPath) {
            cancelPreview();
            return;
        }
        wanted = entry.path;
        startPreview();
    }

    // One at a time: a newer request starts when the running one ends
    function startPreview(): void {
        if (previewer.running || wanted === "")
            return;
        previewer.path = wanted;
        trying = true;
        previewer.running = true;
    }

    function dropPreview(): void {
        wanted = "";
        previewer.running = false;
    }

    // Puts the wallpaper and colours in use back
    function cancelPreview(): void {
        dropPreview();
        if (!trying)
            return;
        trying = false;
        Matugen.previewRaw = "";
        Quickshell.execDetached(["awww", "img", currentPath, "--transition-type", "fade", "--transition-duration", "0.4"]);
    }

    function apply(entry): void {
        if (!entry)
            return;
        // The preview's colours stay on screen until the real file is written
        dropPreview();
        trying = false;
        // Paths go in as arguments, never pasted into the script, so odd file names are safe
        Quickshell.execDetached(["bash", "-c", "matugen image \"$1\" -m dark --source-color-index 0; ln -sf \"$1\" \"$2/.current_wallpaper\"; awww img \"$1\" --transition-type simple --transition-fps 30; hyprctl reload", "_", entry.path, Config.wallpaperDir]);
        currentPath = entry.path;
    }

    // Closing the panel by any route drops what was being tried
    Connections {
        target: SurfaceState

        function onCurrentChanged(): void {
            if (SurfaceState.current !== "wallpaper")
                root.cancelPreview();
        }
    }

    // Matugen with only the shell's template, written to a temporary file, so trying a picture
    // does not recolour kitty, GTK, Neovim and the rest. The custom colours come from the real
    // config. The picture is set last, so stopping this early leaves the desktop as it was.
    Process {
        id: previewer

        property string path: ""

        command: ["bash", "-c", `
            dir="\${XDG_RUNTIME_DIR:-/tmp}/qs-wall-preview"
            mkdir -p "$dir"
            awk '/^\\[/ { keep = /^\\[config/ } keep' "$HOME/.config/matugen/config.toml" > "$dir/config.toml"
            printf '[templates.quickshell]\\ninput_path = "%s"\\noutput_path = "%s"\\n' "$HOME/.config/matugen/templates/quickshell.qml" "$dir/colors.qml" >> "$dir/config.toml"
            matugen -c "$dir/config.toml" image "$1" -m dark --source-color-index 0 >&2 || exit 1
            awww img "$1" --transition-type fade --transition-duration 0.4 >&2
            cat "$dir/colors.qml"
        `, "_", path]

        stdout: StdioCollector {
            onStreamFinished: {
                if (root.wanted !== "" && root.wanted === previewer.path)
                    Matugen.previewRaw = text;
            }
        }
        onExited: if (root.wanted !== "" && root.wanted !== path)
            root.startPreview()
    }

    Process {
        id: scanner

        // Prints "full|thumb|colours|WxH|bytes" for each image; the last line without a bar is the target of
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
                dim="$2/$hash.dim"
                if [ ! -s "$dim" ]; then
                    identify -ping -format '%wx%h' "$full[0]" > "$dim" 2>/dev/null
                fi
                echo "$full|$thumb|$(cat "$pal" 2>/dev/null)|$(cat "$dim" 2>/dev/null)|$(stat -Lc %s "$full" 2>/dev/null)"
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
                            "palette": (parts[2] || "").split(",").filter(c => c !== ""),
                            "dims": parts[3] || "",
                            "bytes": parseInt(parts[4]) || 0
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
