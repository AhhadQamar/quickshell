// A ListModel that follows a plain list of objects, each with a unique `id`, by changing only
// what differs: rows that went are removed, new ones inserted, moved ones moved. Handing a
// ListView a new array instead makes it rebuild every row and lose its scroll position.
//
//   SyncedModel { id: rows; source: root.shown }   // the view's delegate reads `entry`
import QtQuick

ListModel {
    id: root

    property var source: []
    // Optional: (list) => one heading per entry, kept in the role `section`
    property var sectionsOf: null

    function put(i: int, entry, section): void {
        root.setProperty(i, "entry", entry);
        root.setProperty(i, "section", section ?? "");
    }

    function sync(list): void {
        const want = list ?? [];
        const heads = sectionsOf ? sectionsOf(want) : [];
        const keep = new Set(want.map(e => e.id));
        for (let i = root.count - 1; i >= 0; i--) {
            if (!keep.has(root.get(i).entry.id))
                root.remove(i);
        }
        for (let i = 0; i < want.length; i++) {
            if (i < root.count && root.get(i).entry.id === want[i].id) {
                root.put(i, want[i], heads[i]);
                continue;
            }
            let at = -1;
            for (let j = i + 1; j < root.count && at < 0; j++) {
                if (root.get(j).entry.id === want[i].id)
                    at = j;
            }
            if (at >= 0) {
                root.move(at, i, 1);
                root.put(i, want[i], heads[i]);
            } else {
                root.insert(i, {
                    "entry": want[i],
                    "section": heads[i] ?? ""
                });
            }
        }
    }

    dynamicRoles: true
    onSourceChanged: sync(source)
    Component.onCompleted: sync(source)
}
