pragma Singleton
pragma ComponentBehavior: Bound

import QtCore
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Services
import "settings/SettingsSpec.js" as Spec
import "settings/SettingsStore.js" as Store

Singleton {
    id: root
    readonly property var log: Log.scoped("InputSettings")

    readonly property string _configDir: Paths.strip(StandardPaths.writableLocation(StandardPaths.ConfigLocation))
    readonly property string settingsFilePath: _configDir + "/dms/input_settings.json"

    // Mouse
    property string mouseAccelProfile: "default"
    property real mouseAccelSpeed: 0.0
    property bool mouseLeftHanded: false
    property bool mouseMiddleEmulation: false
    property bool mouseNaturalScroll: false
    property real mouseScrollFactor: 1.0
    property string mouseScrollMethod: "default"

    // Touchpad
    property string touchpadAccelProfile: "default"
    property real touchpadAccelSpeed: 0.0
    property bool touchpadDisableOnExternalMouse: false
    property bool touchpadDisableWhileTyping: true
    property bool touchpadDragLock: false
    property bool touchpadMiddleEmulation: false
    property bool touchpadNaturalScroll: true
    property real touchpadScrollFactor: 1.0
    property string touchpadScrollMethod: "default"
    property bool touchpadTapAndDrag: true
    property bool touchpadTapToClick: true

    // Keyboard
    property string keyboardLayouts: ""
    property string keyboardVariants: ""
    property string keyboardModel: ""
    property string keyboardOptions: ""
    property string keyboardKeymapFile: ""
    property string keyboardTrackLayout: ""
    property int keyboardRepeatDelay: 0
    property int keyboardRepeatRate: 0
    property bool keyboardNumlock: false

    // Compositor-specific
    property int niriLayoutGapsOverride: -1
    property int niriLayoutRadiusOverride: -1
    property int niriLayoutBorderSize: -1
    property bool mangoTrackpadNaturalScrolling: true
    property int hyprlandLayoutGapsOverride: -1
    property int hyprlandLayoutGapsOutOverride: -1
    property int hyprlandLayoutRadiusOverride: -1
    property int hyprlandLayoutBorderSize: -1
    property bool hyprlandResizeOnBorder: false
    property int mangoLayoutGapsOverride: -1
    property int mangoLayoutGapsOutOverride: -1
    property int mangoLayoutRadiusOverride: -1
    property int mangoLayoutBorderSize: -1

    property bool _loading: false
    property bool _hasLoaded: false

    function loadSettings() {
        _loading = true;
        try {
            const fv = settingsFile;
            const txt = fv.text();
            let obj = (txt && txt.trim()) ? JSON.parse(txt) : null;
            if (obj) {
                Store.parse(root, obj);
            }
            _hasLoaded = true;
        } catch (e) {
            log.error("Failed to load input settings:", e.message);
        } finally {
            _loading = false;
        }
    }

    function saveSettings() {
        if (_loading || !_hasLoaded)
            return;
        const json = JSON.stringify(Store.toJson(root), null, 2);
        settingsFile.setText(json);
    }

    FileView {
        id: settingsFile
        path: root.settingsFilePath
        preload: false
        blockLoading: true
        blockWrites: true
        atomicWrites: true
    }
}