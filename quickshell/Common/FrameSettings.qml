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
    readonly property var log: Log.scoped("FrameSettings")

    readonly property string _configDir: Paths.strip(StandardPaths.writableLocation(StandardPaths.ConfigLocation))
    readonly property string settingsFilePath: _configDir + "/dms/frame_settings.json"

    property bool frameEnabled: false
    property real frameThickness: 16
    property int barInsetPaddingShared: -1
    property bool barInsetPaddingSyncAll: false
    property int frameBarInsetPadding: -1
    property real frameRounding: 23
    property string frameColor: ""
    property real frameOpacity: 1.0
    property var frameScreenPreferences: ["all"]
    property real frameBarSize: 40
    property bool frameShowOnOverview: false
    property bool frameBlurEnabled: true
    property bool frameCloseGaps: true
    property string frameLauncherEmergeSide: "bottom"
    property bool frameLauncherArcExtender: false
    property bool frameLauncherEdgeHover: false
    readonly property string frameModalEmergeSide: frameLauncherEmergeSide === "top" ? "bottom" : "top"
    property string frameMode: "connected"
    property var connectedFrameBarStyleBackups: ({})
    readonly property bool connectedFrameModeActive: frameEnabled && frameMode === "connected"

    readonly property color effectiveFrameColor: {
        const fc = frameColor;
        if (!fc || fc === "default")
            return Theme.surfaceContainer;
        if (fc === "primary")
            return Theme.primary;
        if (fc === "surface")
            return Theme.surface;
        return fc;
    }

    // Signals
    signal compositorLayoutRefreshNeeded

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
            log.error("Failed to load frame settings:", e.message);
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

    function updateCompositorLayout() {
        compositorLayoutRefreshNeeded();
        FrameTransitionState.begin();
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