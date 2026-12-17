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
    readonly property var log: Log.scoped("BarSettings")

    readonly property string _configDir: Paths.strip(StandardPaths.writableLocation(StandardPaths.ConfigLocation))
    readonly property string settingsFilePath: _configDir + "/dms/bar_settings.json"

    // Bar configuration
    property var barConfigs: [
        {
            "id": "default",
            "name": "Main Bar",
            "enabled": true,
            "position": 0,
            "screenPreferences": ["all"],
            "showOnLastDisplay": true,
            "leftWidgets": ["launcherButton", "workspaceSwitcher", "focusedWindow"],
            "centerWidgets": ["music", "clock", "weather"],
            "rightWidgets": ["systemTray", "clipboard", "cpuUsage", "memUsage", "notificationButton", "battery", "controlCenterButton"],
            "spacing": 4,
            "innerPadding": 4,
            "barLengthPadding": 0,
            "bottomGap": 0,
            "attachToScreenEdge": false,
            "transparency": 1.0,
            "widgetTransparency": 1.0,
            "squareCorners": false,
            "noBackground": false,
            "maximizeWidgetIcons": false,
            "maximizeWidgetText": false,
            "removeWidgetPadding": false,
            "widgetPadding": 8,
            "batteryColorMode": "theme",
            "gothCornersEnabled": false,
            "gothCornerRadiusOverride": false,
            "gothCornerRadiusValue": 12,
            "borderEnabled": false,
            "borderColor": "surfaceText",
            "borderOpacity": 1.0,
            "borderThickness": 1,
            "widgetOutlineEnabled": false,
            "widgetOutlineColor": "primary",
            "widgetOutlineOpacity": 1.0,
            "widgetOutlineThickness": 1,
            "fontScale": 1.0,
            "iconScale": 1.0,
            "autoHide": false,
            "autoHideStrict": false,
            "autoHideDelay": 250,
            "showOnWindowsOpen": false,
            "openOnOverview": false,
            "visible": true,
            "popupGapsAuto": true,
            "popupGapsManual": 4,
            "maximizeDetection": true,
            "useOverlayLayer": false,
            "scrollEnabled": true,
            "scrollXBehavior": "column",
            "scrollYBehavior": "workspace",
            "shadowIntensity": 0,
            "shadowOpacity": 60,
            "shadowColorMode": "default",
            "shadowCustomColor": "#000000",
            "clickThrough": false,
            "hoverPopouts": false,
            "hoverPopoutDelay": 150
        }
    ]

    property var connectedFrameBarStyleBackups: ({})

    // Bar widget visibility
    property bool showLauncherButton: true
    property bool showWorkspaceSwitcher: true
    property bool showFocusedWindow: true
    property bool showWeather: true
    property bool showMusic: true
    property bool showClipboard: true
    property bool showCpuUsage: true
    property bool showMemUsage: true
    property bool showCpuTemp: true
    property bool showGpuTemp: true
    property int selectedGpuIndex: 0
    property var enabledGpuPciIds: []
    property bool showSystemTray: true
    property string systemTrayIconTintMode: "none"
    property int systemTrayIconTintSaturation: 50
    property int systemTrayIconTintStrength: 135
    property bool showClock: true
    property bool showNotificationButton: true
    property bool showBattery: true
    property bool showControlCenterButton: true
    property bool showCapsLockIndicator: true

    // Control Center widgets
    property bool controlCenterShowNetworkIcon: true
    property bool controlCenterShowBluetoothIcon: true
    property bool controlCenterShowAudioIcon: true
    property bool controlCenterShowAudioPercent: false
    property bool controlCenterShowVpnIcon: true
    property bool controlCenterShowBrightnessIcon: false
    property bool controlCenterShowBrightnessPercent: false
    property bool controlCenterShowMicIcon: false
    property bool controlCenterShowMicPercent: true
    property bool controlCenterShowBatteryIcon: false
    property bool controlCenterShowPrinterIcon: false
    property bool controlCenterShowScreenSharingIcon: true
    property bool controlCenterShowIdleInhibitorIcon: false
    property bool controlCenterShowDoNotDisturbIcon: false

    property bool showPrivacyButton: true
    property bool privacyShowMicIcon: false
    property bool privacyShowCameraIcon: false
    property bool privacyShowScreenShareIcon: false

    property var controlCenterWidgets: [
        { "id": "volumeSlider", "enabled": true, "width": 50 },
        { "id": "brightnessSlider", "enabled": true, "width": 50 },
        { "id": "wifi", "enabled": true, "width": 50 },
        { "id": "bluetooth", "enabled": true, "width": 50 },
        { "id": "audioOutput", "enabled": true, "width": 50 },
        { "id": "audioInput", "enabled": true, "width": 50 },
        { "id": "nightMode", "enabled": true, "width": 50 },
        { "id": "darkMode", "enabled": true, "width": 50 }
    ]

    // Workspace switcher
    property bool showWorkspaceIndex: false
    property bool showWorkspaceName: false
    property bool showWorkspacePadding: false
    property int workspacePaddingCount: 3
    property string workspaceSwitcherStyle: "pills"
    property bool workspaceUniformSize: false
    property bool workspacePreservePositions: true
    property bool workspaceScrolling: false
    property bool showWorkspaceApps: false
    property bool workspaceDragReorder: true
    property int maxWorkspaceIcons: 3
    property int workspaceAppIconSizeOffset: 0
    property bool groupWorkspaceApps: true
    property bool groupActiveWorkspaceApps: false
    property bool workspaceFollowFocus: false
    property bool showOccupiedWorkspacesOnly: false
    property bool reverseScrolling: false
    property bool dwlShowAllTags: false
    property bool workspaceActiveAppHighlightEnabled: false
    property string workspaceColorMode: "default"
    property string workspaceFocusedCustomColor: "#6750A4"
    property string workspaceOccupiedColorMode: "none"
    property string workspaceOccupiedCustomColor: "#625B71"
    property string workspaceUnfocusedColorMode: "default"
    property string workspaceUnfocusedCustomColor: "#49454E"
    property string workspaceUrgentColorMode: "default"
    property string workspaceUrgentCustomColor: "#B3261E"
    property bool workspaceFocusedBorderEnabled: false
    property string workspaceFocusedBorderColor: "primary"
    property string workspaceFocusedBorderCustomColor: "#6750A4"
    property int workspaceFocusedBorderThickness: 2
    property bool workspaceUnfocusedMonitorSeparateAppearance: false
    property string workspaceUnfocusedMonitorColorMode: "default"
    property string workspaceUnfocusedMonitorFocusedCustomColor: "#6750A4"
    property string workspaceUnfocusedMonitorOccupiedColorMode: "none"
    property string workspaceUnfocusedMonitorOccupiedCustomColor: "#625B71"
    property string workspaceUnfocusedMonitorUnfocusedColorMode: "default"
    property string workspaceUnfocusedMonitorUnfocusedCustomColor: "#49454E"
    property string workspaceUnfocusedMonitorUrgentColorMode: "default"
    property string workspaceUnfocusedMonitorUrgentCustomColor: "#B3261E"
    property bool workspaceUnfocusedMonitorBorderEnabled: false
    property string workspaceUnfocusedMonitorBorderColor: "primary"
    property string workspaceUnfocusedMonitorBorderCustomColor: "#6750A4"
    property int workspaceUnfocusedMonitorBorderThickness: 2
    property var workspaceNameIcons: ({})

    // Media
    property bool waveProgressEnabled: true
    property bool scrollTitleEnabled: true
    property bool mediaAdaptiveWidthEnabled: true
    property bool audioVisualizerEnabled: true
    property bool mediaUseAlbumArtAccent: false
    property bool mediaWallpaperEnabled: true
    property bool appleMusicAnimatedArtEnabled: false
    property string audioScrollMode: "volume"
    property int audioWheelScrollAmount: 5
    property bool audioDeviceScrollVolumeEnabled: false
    property var mediaExcludePlayers: []
    property int mediaSize: 1

    // Widget appearance
    property bool clockCompactMode: false
    property int focusedWindowSize: 1
    property bool focusedWindowCompactMode: false
    property bool focusedWindowShowIcon: true
    property bool runningAppsCompactMode: true
    property int barMaxVisibleApps: 0
    property int barMaxVisibleRunningApps: 0
    property bool barShowOverflowBadge: true
    property bool trayAutoOverflow: true
    property bool trayPopupSingleLine: true
    property int trayMaxVisibleItems: 0
    property real trayIconSpacing: 0
    property bool appsDockHideIndicators: false
    property bool appsDockColorizeActive: false
    property string appsDockActiveColorMode: "primary"
    property bool appsDockEnlargeOnHover: false
    property int appsDockEnlargePercentage: 125
    property int appsDockIconSizePercentage: 100
    property bool keyboardLayoutNameCompactMode: false
    property bool keyboardLayoutNameShowIcon: false
    property bool runningAppsCurrentWorkspace: true
    property bool runningAppsGroupByApp: false
    property bool runningAppsCurrentMonitor: false
    property var appIdSubstitutions: []
    property string centeringMode: "index"
    property string clockDateFormat: ""
    property string lockDateFormat: ""

    // Screen preferences
    property var screenPreferences: ({})
    property var showOnLastDisplay: ({})
    property var barIpcRevealStates: ({})

    // Island settings (per-bar)
    readonly property var islandBarConfigs: {
        return (barConfigs || []).filter(cfg => cfg && cfg.island === true);
    }
    readonly property bool dankIslandEnabled: islandBarConfigs.some(cfg => cfg.enabled ?? false)
    readonly property var islandDefaults: ({
            "islandFloating": false,
            "islandUseOverlayLayer": false,
            "islandReserveThickness": 40,
            "islandCompactThickness": 38,
            "islandOuterGap": 4,
            "islandAlongOffset": 0,
            "islandInteractionMode": "hybrid",
            "islandHoverOpenDelay": 150,
            "islandHoverCloseDelay": 150,
            "islandPalette": "default",
            "islandTransparency": 1,
            "islandCornerRadius": 34,
            "islandHighContrast": false,
            "islandMediaClockVisible": true,
            "islandNotificationBadgeClearOnOpen": false,
            "islandNotificationExpand": false,
            "islandHomeCompactTight": false,
            "islandHomeClockDisplay": "both",
            "islandHomeVolumeDisplay": "both",
            "islandHomeBrightnessDisplay": "both",
            "islandBatteryStyle": "solid",
            "islandSatellitesEnabled": true,
            "islandSatellitePosition": "edges",
            "islandSatelliteGap": 12,
            "islandSatelliteBackground": false,
            "islandSatelliteGothCorners": true,
            "islandSatelliteTransparency": 1,
            "islandSatelliteSwoopRadius": 24,
            "islandReducedMotion": false,
            "islandSpringStiffness": 560,
            "islandSpringDamping": 37,
            "islandSpringMass": 1
        })

    function islandSetting(bc, key) {
        const value = bc?.[key];
        return value === undefined || value === null ? islandDefaults[key] : value;
    }

    // Signals
    signal forceTopBarLayoutRefresh
    signal widgetDataChanged
    signal workspaceIconsUpdated

    // Persistence
    property bool _loading: false
    property bool _hasLoaded: false
    property bool _loadFailed: false

    function loadSettings() {
        _loading = true;
        _loadFailed = false;
        try {
            const fv = settingsFile;
            const txt = fv.text();
            let obj = (txt && txt.trim()) ? JSON.parse(txt) : null;
            if (obj) {
                Store.parse(root, obj);
            } else {
                // File missing or empty - first run, save defaults
                saveSettings();
            }
            _hasLoaded = true;
        } catch (e) {
            _loadFailed = true;
            log.error("Failed to load bar settings:", e.message);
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

    Connections {
        target: settingsFile
        function onLoadFailed(error) {
            if (!_loading)
                return;
            _loadFailed = true;
            log.error("BarSettings load failed:", FileViewError.toString(error));
        }
        function onSaveFailed(error) {
            log.error("BarSettings save failed:", FileViewError.toString(error));
        }
    }

    FileView {
        id: settingsFile
        path: root.settingsFilePath
        preload: false
        blockLoading: true
        blockWrites: true
        atomicWrites: true
    }
    // Bar management functions
    function getBarConfig(barId) {
        return barConfigs.find(cfg => cfg.id === barId) || null;
    }

    function setBarIsland(barId, on) {
        const config = getBarConfig(barId);
        if (!config || (config.island === true) === (on === true))
            return;
        const updates = { island: on === true };
        if (on === true) {
            if (!config.enabled)
                updates.enabled = true;
            if ((config.screenPreferences ?? []).length === 0)
                updates.screenPreferences = ["all"];
        }
        updateBarConfig(barId, updates);
    }

    function isBarIpcRevealed(barId) {
        if (!barId)
            return false;
        return !!barIpcRevealStates[barId];
    }

    function setBarIpcReveal(barId, revealed) {
        if (!barId || isIslandBarConfig(getBarConfig(barId)))
            return;
        const nextRevealed = !!revealed;
        if (!!barIpcRevealStates[barId] === nextRevealed)
            return;
        const states = Object.assign({}, barIpcRevealStates);
        if (nextRevealed) {
            states[barId] = true;
        } else {
            delete states[barId];
        }
        barIpcRevealStates = states;
    }

    function toggleBarIpcReveal(barId) {
        const revealed = !isBarIpcRevealed(barId);
        setBarIpcReveal(barId, revealed);
        return revealed;
    }

    function addBarConfig(config) {
        const configs = JSON.parse(JSON.stringify(barConfigs));
        configs.push(config);
        barConfigs = configs;
        saveSettings();
    }

    function updateBarConfig(barId, updates) {
        const configs = JSON.parse(JSON.stringify(barConfigs));
        const index = configs.findIndex(cfg => cfg.id === barId);
        if (index === -1)
            return;
        Object.assign(configs[index], updates);
        barConfigs = configs;
        saveSettings();
    }

    function deleteBarConfig(barId) {
        if (barId === "default")
            return;
        const configs = barConfigs.filter(cfg => cfg.id !== barId);
        barConfigs = configs;
        if (connectedFrameBarStyleBackups?.[barId] !== undefined) {
            const nextBackups = JSON.parse(JSON.stringify(connectedFrameBarStyleBackups || {}));
            delete nextBackups[barId];
            connectedFrameBarStyleBackups = nextBackups;
        }
        setBarIpcReveal(barId, false);
        saveSettings();
    }

    function getEnabledBarConfigs() {
        return barConfigs.filter(cfg => cfg.enabled && !isIslandBarConfig(cfg) && !isFrameBarConfig(cfg));
    }

    function getBarKindConfigs() {
        return barConfigs.filter(cfg => !isIslandBarConfig(cfg) && !isFrameBarConfig(cfg));
    }

    function getPrimaryBarConfig() {
        const bars = getBarKindConfigs();
        if (bars.length > 0)
            return bars[0];
        const fallback = getBarConfig("default");
        return isIslandBarConfig(fallback) ? null : fallback;
    }

    function isIslandBarConfig(cfg) {
        return cfg && getBarLayout(cfg) === "island";
    }

    function isFrameBarConfig(cfg) {
        return cfg && cfg.layout === "frame";
    }

    function isStandardBarConfig(cfg) {
        return cfg && (cfg.layout === "standard" || cfg.layout === undefined);
    }

    function getBarLayout(bc) {
        if (!bc)
            return "standard";
        if (bc.layout)
            return bc.layout;
        if (bc.island === true)
            return "island";
        return "standard";
    }
}