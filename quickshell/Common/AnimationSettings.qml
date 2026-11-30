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
    readonly property var log: Log.scoped("AnimationSettings")

    readonly property string _configDir: Paths.strip(StandardPaths.writableLocation(StandardPaths.ConfigLocation))
    readonly property string settingsFilePath: _configDir + "/dms/animation_settings.json"

    enum AnimationSpeed {
        None,
        Short,
        Medium,
        Long,
        Custom
    }

    enum AnimationVariant {
        Material,
        Fluent,
        Dynamic
    }

    enum AnimationEffect {
        Standard,
        Directional,
        Depth
    }

    property int animationSpeed: 1
    property int customAnimationDuration: 500
    property bool syncComponentAnimationSpeeds: true
    property int popoutAnimationSpeed: 1
    property int popoutCustomAnimationDuration: 150
    property int modalAnimationSpeed: 1
    property int modalCustomAnimationDuration: 150
    property bool reduceMotion: false
    property int springBounce: 1
    property bool enableRippleEffects: true
    property int animationVariant: 0
    property int motionEffect: 0

    // Notification animation
    property int notificationAnimationSpeed: 1
    property int notificationCustomAnimationDuration: 400

    // M3 Elevation
    property bool m3ElevationEnabled: true
    property int m3ElevationIntensity: 12
    property int m3ElevationOpacity: 30
    property string m3ElevationColorMode: "default"
    property string m3ElevationLightDirection: "top"
    property string m3ElevationCustomColor: "#000000"
    property bool modalElevationEnabled: true
    property bool popoutElevationEnabled: true
    property bool barElevationEnabled: true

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
            log.error("Failed to load animation settings:", e.message);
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