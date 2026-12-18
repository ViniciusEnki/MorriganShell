pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import "SettingsSpec.js" as Spec
import "ControlCenterProfiles.js" as Profiles

FileView {
    id: root

    // Keep selection and layout in one binding so a switch cannot mix two profiles.
    property var state: ({activeProfile: 0, profiles: [Profiles.makeProfile("Default")]})
    readonly property int activeIndex: state.activeProfile
    readonly property var current: state.profiles[state.activeProfile]
    readonly property var names: state.profiles.map(p => p.name)
    readonly property var appearance: current.appearance
    readonly property var options: Object.assign({}, Profiles.defaults, current.options)
    signal profileSwitched()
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
        storageError("Cannot save " + path + " (" + error + ")");
    }

    function get(key) {
        return (Profiles.isLayout(key) ? current[key] : state[key]) ?? Spec.SPEC[key].def;
    }

    function load(settings, canImport) {
        const previous = {};
        for (const key of Object.keys(settings ?? {})) {
            if (Spec.isControlCenterKey(key))
                previous[key] = settings[key];
        }
        legacy = previous;
        if (!path || initialized)
            return;
        const source = text();
        if (missing && !canImport)
            return;
        initialized = true;
        try {
            const input = missing ? previous : JSON.parse(source);
            const data = Profiles.decode(input, missing);
            writable = true;
            if (missing || input.configVersion < 3)
                commit(data);
            else
                state = data;
        } catch (error) {
            storageError("Cannot read " + path + ": " + error.message);
        }
    }

    function commit(next, switched = false) {
        state = next;
        if (switched)
            profileSwitched();
        if (writable)
            setText(JSON.stringify(Object.assign({configVersion: 3}, next), null, 2));
        return writable;
    }

    function replaceCurrent(profile, globals = {}) {
        const profiles = state.profiles.slice();
        profiles[activeIndex] = profile;
        return commit(Object.assign({}, state, globals, {profiles}));
    }

    function update(changes) {
        const profile = Object.assign({}, current);
        const globals = {};
        for (const key of Object.keys(changes)) {
            const value = changes[key] ?? Spec.SPEC[key].def;
            if (!Profiles.valid(key, value))
                return false;
            if (Profiles.isLayout(key))
                profile[key] = value;
            else
                globals[key] = value;
        }
        return replaceCurrent(profile, globals);
    }

    function customize(key, value) {
        if (appearance.sync && key !== "sync")
            return;
        const style = Object.assign({}, appearance, {[key]: value});
        if (Profiles.validAppearance(style))
            replaceCurrent(Object.assign({}, current, {appearance: style}));
    }

    function setOption(key, value) {
        const options = Object.assign({}, current.options, {[key]: value});
        if (Profiles.validOptions(options))
            replaceCurrent(Object.assign({}, current, {options}));
    }

    function resetField(key) {
        const group = key in Profiles.defaults ? "options" : "appearance";
        const fields = Object.assign({}, current[group]);
        if (key === "sync")
            fields.sync = true;
        else
            delete fields[key];
        replaceCurrent(Object.assign({}, current, {[group]: fields}));
    }

    function resetPreferences() {
        replaceCurrent(Object.assign({}, current, {options: {}, appearance: {sync: true}}));
    }

    function select(index) {
        if (Number.isInteger(index) && state.profiles[index] && index !== activeIndex)
            commit(Object.assign({}, state, {activeProfile: index}), true);
    }

    function create(name, duplicate) {
        name = name.trim();
        if (!name || names.includes(name))
            return;
        const profile = Profiles.makeProfile(name, duplicate ? JSON.parse(JSON.stringify(current)) : {});
        commit(Object.assign({}, state, {activeProfile: names.length, profiles: state.profiles.concat([profile])}), true);
    }

    function rename(name) {
        name = name.trim();
        if (name && !names.includes(name))
            replaceCurrent(Object.assign({}, current, {name}));
    }

    function removeCurrent() {
        if (names.length < 2)
            return;
        const profiles = state.profiles.slice();
        profiles.splice(activeIndex, 1);
        commit(Object.assign({}, state, {profiles, activeProfile: Math.min(activeIndex, profiles.length - 1)}), true);
    }
}
