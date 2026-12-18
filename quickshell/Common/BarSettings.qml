pragma Singleton
pragma ComponentBehavior: Bound

import QtCore
import QtQuick
import Quickshell
import Quickshell.Io

// SettingsData owns the applied state. The index only records membership and order.
Singleton {
    id: root

    readonly property string directory: Paths.strip(StandardPaths.writableLocation(StandardPaths.ConfigLocation)) + "/MorriganShell/topbar/"
    property var ids: []
    property var snapshots: ({})
    property bool writable: false
    property bool initialized: false
    signal storageError(string message)

    component JsonFile: FileView {
        preload: false
        blockLoading: true
        blockWrites: true
        atomicWrites: true
        printErrors: false
        property bool missing: false
        property bool failed: false
        onLoadFailed: error => missing = error === FileViewError.FileNotFound
        onSaveFailed: error => {
            failed = true;
            root.storageError("Cannot save " + path + " (" + error + ")");
        }
    }

    property var indexFile: null

    Component {
        id: barFile
        JsonFile {}
    }

    function filePath(id) {
        return directory + "bar-" + encodeURIComponent(id) + ".json";
    }

    function validId(id) {
        return typeof id === "string" && id.trim() !== "" && !(id in Object.prototype);
    }

    function load(settings, canImport) {
        writable = false;
        initialized = false;
        try {
            // A FileView that was missing on first boot can retain its load error
            // after setText(). Use a new read on every settings reload.
            if (indexFile)
                indexFile.destroy();
            indexFile = barFile.createObject(root, { path: directory + "index.json" });
            const source = indexFile.text();
            if (!indexFile.loaded && indexFile.missing) {
                if (!canImport)
                    throw new Error("Legacy settings unavailable");
                ids = [];
                snapshots = {};
                writable = true;
                return settings;
            }
            const index = JSON.parse(source);
            if (index?.configVersion !== 1 || !Array.isArray(index.ids)
                    || !index.ids.every(validId) || new Set(index.ids).size !== index.ids.length)
                throw new Error("Invalid TopBar index");
            const bars = [];
            const backups = {};
            const saved = {};
            for (const id of index.ids) {
                const file = barFile.createObject(root, { path: filePath(id) });
                try {
                    const data = JSON.parse(file.text());
                    if (data?.configVersion !== 1 || data.bar?.id !== id)
                        throw new Error("Invalid bar file");
                    bars.push(data.bar);
                    if (data.frameStyleBackup)
                        backups[id] = data.frameStyleBackup;
                    saved[id] = JSON.stringify(data, null, 2);
                } catch (error) {
                    storageError(file.path + ": " + error.message);
                    // Keep the slot and protect the unreadable file from writes.
                    bars.push({ id, name: id, enabled: false, layout: "standard" });
                    saved[id] = null;
                } finally {
                    file.destroy();
                }
            }
            ids = index.ids;
            snapshots = saved;
            initialized = true;
            writable = true;
            return Object.assign({}, settings, { barConfigs: bars, connectedFrameBarStyleBackups: backups });
        } catch (error) {
            storageError(indexFile.path + ": " + error.message);
            return settings;
        }
    }

    function save(state) {
        if (!writable || !state)
            return false;
        const nextIds = state.bars.map(bar => bar.id);
        if (!nextIds.every(validId) || new Set(nextIds).size !== nextIds.length)
            return false;
        for (const bar of state.bars) {
            const id = bar.id;
            if (snapshots[id] === null)
                continue;
            const json = JSON.stringify({ configVersion: 1, bar, frameStyleBackup: state.frameStyleBackups?.[id] }, null, 2);
            if (snapshots[id] === json)
                continue;
            const file = barFile.createObject(root, { path: filePath(id) });
            try {
                if (snapshots[id] === undefined) {
                    const existing = file.text();
                    if (!file.missing && existing !== json) {
                        storageError("Refusing to overwrite unindexed file " + file.path);
                        return false;
                    }
                }
                file.setText(json);
                if (file.failed)
                    return false;
                snapshots[id] = json;
            } finally {
                file.destroy();
            }
        }
        if (!initialized || JSON.stringify(ids) !== JSON.stringify(nextIds)) {
            indexFile.failed = false;
            indexFile.setText(JSON.stringify({ configVersion: 1, ids: nextIds }, null, 2));
            if (indexFile.failed)
                return false;
            for (const id of ids) {
                if (!nextIds.includes(id) && snapshots[id] !== null) {
                    delete snapshots[id];
                    Quickshell.execDetached(["rm", "-f", "--", filePath(id)]);
                }
            }
            ids = nextIds;
            initialized = true;
        }
        return true;
    }
}
