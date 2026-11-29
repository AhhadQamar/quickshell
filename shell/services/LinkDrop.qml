pragma Singleton
import QtQuick
import Quickshell

// Turns something dropped on the bar (links, text with links, a .torrent file)
// into the text the downloads understand, one item per line.

Singleton {
    function fromDrop(drop): string {
        const parts = [];
        if (drop.hasUrls)
            drop.urls.forEach(function (u) {
                parts.push(u.toString());
            });
        if (parts.length === 0 && drop.hasText) {
            const found = drop.text.match(/(https?:\/\/|ftp:\/\/|sftp:\/\/|magnet:\?)\S+/gi);
            parts.push(found ? found.join("\n") : drop.text);
        }
        return parts.join("\n").trim();
    }
}
