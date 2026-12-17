pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import "SettingsSpec.js" as Spec

FileView {
    property var values: ({})
    property var legacy: ({})
    property bool initialized: false
    property bool writable: false
    property bool missing: false

    signal storageError(string message)

    blockLoading: true
    blockWrites: true
    atomicWrites: true
    printErrors: false
    onLoadFailed: error => missing = error === FileViewError.FileNotFound
    onSaveFailed: error => {
        writable = false;
        storageError("Failed to write " + path + " (" + error + ")");
    }

    function get(key) {
        return values[key] ?? Spec.SPEC[key].def;
    }

    function valid(key, value) {
        const spec = Spec.SPEC[key];
        if (typeof spec.def === "boolean")
            return typeof value === "boolean";
        if (typeof spec.def === "number")
            return Number.isFinite(value);
        if (typeof value !== "string")
            return false;
        if (!spec.coerce || value === "default" || value === "primary" || value === "secondary")
            return true;
        try {
            return Qt.color(value).valid;
        } catch (error) {
            return false;
        }
    }

    // Keep legacy fields unchanged on unrelated writes to settings.json.
    function load(settings, canImport) {
        const previous = {};
        for (const key of Object.keys(settings ?? {})) {
            if (Spec.isInterfaceKey(key))
                previous[key] = settings[key];
        }
        legacy = previous;
        if (initialized || !path)
            return;

        const source = text();
        const importing = missing;
        if (importing && !canImport) {
            storageError("Cannot import Settings Interface preferences until settings.json is readable");
            return;
        }
        initialized = true;
        try {
            const data = importing ? previous : JSON.parse(source);
            const upgrade = !importing && data?.configVersion === 1;
            if (!importing && !upgrade && data?.configVersion !== 2)
                throw new Error("Unsupported configVersion");

            // v1 already owns all subpage overrides. Only import missing window keys.
            if (upgrade && canImport) {
                for (const key of Spec.WINDOW_KEYS) {
                    if (!(key in data) && key in previous)
                        data[key] = previous[key];
                }
            }
            const next = {};
            for (const key of Object.keys(data)) {
                if (key === "configVersion")
                    continue;
                if (!Spec.isInterfaceKey(key) || !valid(key, data[key]))
                    throw new Error("Invalid setting: " + key);
                if (data[key] !== Spec.SPEC[key].def)
                    next[key] = data[key];
            }
            values = next;
            if (upgrade && !canImport) {
                initialized = false;
                storageError("Cannot upgrade Settings Interface until settings.json is readable");
                return;
            }
            writable = true;
            if (importing || upgrade)
                save();
        } catch (error) {
            storageError("Cannot load " + path + ": " + error.message);
        }
    }

    function set(key, value) {
        const next = value ?? Spec.SPEC[key].def;
        if (!valid(key, next))
            return false;
        if (get(key) === next)
            return writable;
        const updated = Object.assign({}, values);
        if (next === Spec.SPEC[key].def)
            delete updated[key];
        else
            updated[key] = next;
        values = updated;
        save();
        return writable;
    }

    function save() {
        if (writable)
            setText(JSON.stringify(Object.assign({ configVersion: 2 }, values), null, 2));
    }
}
