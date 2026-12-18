pragma Singleton
pragma ComponentBehavior: Bound

import QtCore
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Common
import qs.Common.settings
import qs.Services
import "GSettings.js" as GSettings
import "settings/SettingsSpec.js" as Spec
import "settings/SettingsStore.js" as Store
import "settings/SpecUtil.js" as SpecUtil
import "settings/Processes.js" as Processes
import "settings/SettingsTransaction.js" as Transaction

Singleton {
    id: root
    readonly property var log: Log.scoped("SettingsData")

    readonly property int settingsConfigVersion: 20

    readonly property bool isGreeterMode: Quickshell.env("DMS_RUN_GREETER") === "1" || Quickshell.env("DMS_RUN_GREETER") === "true"

    // Transaction API object (initialized in Component.onCompleted)
    property var transactionAPI: null

    // Aggregated TopBar state - canonical source of truth for Frame/Bar/Island config
    property var _appliedTopBarState: null

    // Public read-only access to the aggregated TopBar state (defensive clone to prevent external mutation)
    readonly property var appliedTopBarState: {
        if (!_appliedTopBarState) return null;
        return deepClone(_appliedTopBarState);
    }

    // ========================================================================
    // Derived Facade Properties (read-only, source from _appliedTopBarState)
    // ========================================================================
    readonly property bool frameEnabled: _appliedTopBarState?.frame?.enabled ?? false
    readonly property string frameMode: _appliedTopBarState?.frame?.mode ?? "connected"
    readonly property real frameRounding: _appliedTopBarState?.frame?.rounding ?? 23
    readonly property real frameThickness: _appliedTopBarState?.frame?.thickness ?? 16
    readonly property real frameBarSize: _appliedTopBarState?.frame?.barSize ?? 40
    readonly property real frameOpacity: _appliedTopBarState?.frame?.opacity ?? 1.0
    readonly property string frameColor: _appliedTopBarState?.frame?.color ?? ""
    readonly property int frameBarInsetPadding: _appliedTopBarState?.frame?.barInsetPadding ?? -1
    readonly property bool frameBlurEnabled: _appliedTopBarState?.frame?.blurEnabled ?? true
    readonly property bool frameCloseGaps: _appliedTopBarState?.frame?.closeGaps ?? true
    readonly property string frameLauncherEmergeSide: _appliedTopBarState?.frame?.launcherEmergeSide ?? "bottom"
    readonly property bool frameLauncherArcExtender: _appliedTopBarState?.frame?.launcherArcExtender ?? false
    readonly property bool frameLauncherEdgeHover: _appliedTopBarState?.frame?.launcherEdgeHover ?? false
    readonly property bool frameShowOnOverview: _appliedTopBarState?.frame?.showOnOverview ?? false
    readonly property var frameScreenPreferences: {
        return deepClone(_appliedTopBarState?.frame?.screenPreferences ?? ["all"]);
    }
    readonly property int barInsetPaddingShared: _appliedTopBarState?.frame?.barInsetPaddingShared ?? -1
    readonly property bool barInsetPaddingSyncAll: _appliedTopBarState?.frame?.barInsetPaddingSyncAll ?? false
    readonly property var barConfigs: {
        return deepClone(_appliedTopBarState?.bars ?? []);
    }
    readonly property var connectedFrameBarStyleBackups: {
        return deepClone(_appliedTopBarState?.frameStyleBackups ?? ({}));
    }

    readonly property string frameModalEmergeSide: frameLauncherEmergeSide === "top" ? "bottom" : "top"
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

    // Frame/content gap computation
    readonly property real frameBarContentGap: frameBarInsetPadding < 0 ? frameThickness : frameBarInsetPadding
    readonly property real frameBarContentGapExtra: Math.max(0, frameBarContentGap - frameThickness)

    Component.onCompleted: {
        transactionAPI = {
            applyTransaction: applyTransaction,
            rollbackTransaction: rollbackTransaction,
            deepClone: Transaction.deepClone,
            deepEqual: Transaction.deepEqual,
            configsDiffer: Transaction.configsDiffer
        }
        if (isGreeterMode)
            return;
        Processes.init(undefined, Quickshell);
        Processes.setProcRunner(Proc.runCommand);
        Processes.setSettingsRoot(root);
        loadSettings();
        initializeListModels();
        refreshAuthAvailability();
        Processes.checkPluginSettings();
        // Migrate plugin settings to PluginStateService (A5)
        if (typeof PluginStateService !== "undefined") {
            PluginStateService.migrateFromSettingsData(pluginSettings, builtInPluginSettings);
        }
    }

    enum Position {
        Top,
        Bottom,
        Left,
        Right,
        TopCenter,
        BottomCenter,
        LeftCenter,
        RightCenter
    }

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
        Standard,     // 0 — M3: scale-in, rises from below
        Directional,  // 1 — pure large slide, no scale
        Depth         // 2 — medium slide with deep depth scale pop
    }

    enum SuspendBehavior {
        Suspend,
        Hibernate,
        SuspendThenHibernate
    }

    enum WidgetColorMode {
        Default,
        Colorful
    }

    enum TextRenderType {
        Qt,
        Native,
        Curve
    }

    enum TextRenderQuality {
        Default,
        Low,
        Normal,
        High,
        VeryHigh
    }

    readonly property string _homeUrl: StandardPaths.writableLocation(StandardPaths.HomeLocation)
    readonly property string _configUrl: StandardPaths.writableLocation(StandardPaths.ConfigLocation)
    readonly property string _configDir: Paths.strip(_configUrl)
    readonly property string pluginSettingsPath: _configDir + "/DankMaterialShell/plugin_settings.json"
    readonly property bool qtengineActive: Quickshell.env("QT_QPA_PLATFORMTHEME") === "qtengine" || Quickshell.env("QT_QPA_PLATFORMTHEME_QT6") === "qtengine"

    property bool _loading: false
    property bool _applyHooksDuringLoad: true
    property bool _pluginSettingsLoading: false
    property bool _parseError: false
    property bool _settingsFileMissing: false
    property var _legacyBarSettings: ({})
    property bool _pluginParseError: false
    property bool _hasLoaded: false
    property bool _isReadOnly: false
    property bool _hasUnsavedChanges: false
    property bool _selfWrite: false
    property var _loadedSettingsSnapshot: null
    property bool _themeApplied: false
    property var pluginSettings: ({})
    property var builtInPluginSettings: ({})

    function getBuiltInPluginSetting(pluginId, key, defaultValue) {
        if (!builtInPluginSettings[pluginId])
            return defaultValue;
        return builtInPluginSettings[pluginId][key] !== undefined ? builtInPluginSettings[pluginId][key] : defaultValue;
    }

    function setBuiltInPluginSetting(pluginId, key, value) {
        const updated = JSON.parse(JSON.stringify(builtInPluginSettings));
        if (!updated[pluginId])
            updated[pluginId] = {};
        updated[pluginId][key] = value;
        builtInPluginSettings = updated;
        if (Store.SESSION_BACKED_PLUGIN_IDS.includes(pluginId)) {
            SessionData.setBuiltInPluginState(pluginId, updated[pluginId]);
            return;
        }
        saveSettings();
    }

    property bool clipboardClickToPaste: false
    property bool clipboardEnterToPaste: false
    property bool clipboardRememberTypeFilter: false
    property bool clipboardUseOverlayLayer: false
    property string clipboardTypeFilter: "all"
    property var clipboardVisibleEntryActions: ["pin", "edit", "delete"]

    property var launcherPluginVisibility: ({})

    function getPluginAllowWithoutTrigger(pluginId) {
        if (!launcherPluginVisibility[pluginId])
            return true;
        return launcherPluginVisibility[pluginId].allowWithoutTrigger !== false;
    }

    function setPluginAllowWithoutTrigger(pluginId, allow) {
        const updated = JSON.parse(JSON.stringify(launcherPluginVisibility));
        if (!updated[pluginId])
            updated[pluginId] = {};
        updated[pluginId].allowWithoutTrigger = allow;
        launcherPluginVisibility = updated;
        saveSettings();
    }

    property var launcherPluginOrder: []
    onLauncherPluginOrderChanged: saveSettings()

    function setLauncherPluginOrder(order) {
        launcherPluginOrder = order;
    }

    function getOrderedLauncherPlugins(allPlugins) {
        if (!launcherPluginOrder || launcherPluginOrder.length === 0)
            return allPlugins;
        const orderMap = {};
        for (let i = 0; i < launcherPluginOrder.length; i++)
            orderMap[launcherPluginOrder[i]] = i;
        return allPlugins.slice().sort((a, b) => {
            const aOrder = orderMap[a.id] ?? 9999;
            const bOrder = orderMap[b.id] ?? 9999;
            if (aOrder !== bOrder)
                return aOrder - bOrder;
            return a.name.localeCompare(b.name);
        });
    }

    property alias topBarLeftWidgetsModel: leftWidgetsModel
    property alias topBarCenterWidgetsModel: centerWidgetsModel
    property alias topBarRightWidgetsModel: rightWidgetsModel

    property string currentThemeName: "purple"
    property string currentThemeCategory: "generic"
    property string customThemeFile: ""
    property var registryThemeVariants: ({})
    property string matugenScheme: "scheme-tonal-spot"
    property bool matugenSmartMode: false
    property string matugenSourceMode: "dominant"
    property real matugenContrast: 0
    property bool runUserMatugenTemplates: true
    property string matugenTargetMonitor: ""
    property real popupTransparency: 1.0
    property real dockTransparency: 1
    property bool floatingWindowSyncGlobal: true
    property real floatingWindowTransparency: 1.0
    property bool floatingWindowForegroundLayers: true
    property real floatingWindowForegroundTransparency: 1.0
    property bool dmsWindowsFloating: true
    readonly property var _legacyInterfaceSettings: interfaceStore.legacy

    Connections {
        target: BarSettings
        function onStorageError(message) {
            root.log.error(message);
            Qt.callLater(() => ToastService.showError(I18n.tr("TopBar storage error"), message));
        }
    }

    SettingsInterfaceStore {
        id: interfaceStore
        path: root.isGreeterMode ? "" : root._configDir + "/MorriganShell/settings-interface.json"
        onStorageError: message => {
            root.log.error(message);
            Qt.callLater(() => ToastService.showError(I18n.tr("Settings Interface changes will not be saved"), message));
        }
    }

    function interfaceValue(key) {
        return interfaceStore.get(key);
    }

    // Existing widgets consume a resolved color string or the "default" sentinel.
    function _interfaceColor(key) {
        const value = interfaceStore.get(key);
        if (value === "primary")
            return Theme.primary.toString();
        if (value === "secondary")
            return Theme.secondary.toString();
        return value;
    }

    readonly property bool settingsShowScrollbar: interfaceStore.get("settingsShowScrollbar")
    readonly property bool settingsShowSidebarScrollbar: interfaceStore.get("settingsShowSidebarScrollbar")
    readonly property bool settingsShowMaximizeButton: interfaceStore.get("settingsShowMaximizeButton")

    // Settings Interface customization — Cards
    readonly property string settingsCardBgColor: _interfaceColor("settingsCardBgColor")
    readonly property string settingsCardBorderColor: _interfaceColor("settingsCardBorderColor")
    readonly property real settingsCardBorderWidth: interfaceStore.get("settingsCardBorderWidth")
    readonly property real settingsCardRadius: interfaceStore.get("settingsCardRadius")
    readonly property real settingsCardPadding: interfaceStore.get("settingsCardPadding")
    readonly property string settingsCardTitleColor: _interfaceColor("settingsCardTitleColor")
    readonly property string settingsCardTextColor: _interfaceColor("settingsCardTextColor")
    readonly property string settingsCardIconColor: _interfaceColor("settingsCardIconColor")
    readonly property int settingsCardIconSize: interfaceStore.get("settingsCardIconSize")
    readonly property real settingsCardOpacity: interfaceStore.get("settingsCardOpacity")
    readonly property real settingsCardSpacing: interfaceStore.get("settingsCardSpacing")
    readonly property real settingsCardTitleFontSize: interfaceStore.get("settingsCardTitleFontSize")
    readonly property real settingsCardTextFontSize: interfaceStore.get("settingsCardTextFontSize")
    readonly property real settingsCardIconTextSpacing: interfaceStore.get("settingsCardIconTextSpacing")

    // Settings Interface customization — Cards nav states (SettingsNavCard)
    readonly property string settingsNavCardHoverBg: _interfaceColor("settingsNavCardHoverBg")
    readonly property string settingsNavCardPressedBg: _interfaceColor("settingsNavCardPressedBg")
    readonly property string settingsNavCardSelectedBg: _interfaceColor("settingsNavCardSelectedBg")
    readonly property real settingsNavCardDisabledOpacity: interfaceStore.get("settingsNavCardDisabledOpacity")

    // Settings Interface customization — Buttons (Settings-scoped)
    readonly property string settingsButtonBgColor: _interfaceColor("settingsButtonBgColor")
    readonly property string settingsButtonTextColor: _interfaceColor("settingsButtonTextColor")
    readonly property string settingsButtonIconColor: _interfaceColor("settingsButtonIconColor")
    readonly property string settingsButtonBorderColor: _interfaceColor("settingsButtonBorderColor")
    readonly property real settingsButtonRadius: interfaceStore.get("settingsButtonRadius")
    readonly property int settingsButtonHeight: interfaceStore.get("settingsButtonHeight")
    readonly property int settingsButtonPaddingH: interfaceStore.get("settingsButtonPaddingH")
    readonly property int settingsButtonIconSpacing: interfaceStore.get("settingsButtonIconSpacing")
    readonly property real settingsButtonFontSize: interfaceStore.get("settingsButtonFontSize")
    readonly property int settingsButtonIconSize: interfaceStore.get("settingsButtonIconSize")
    readonly property real settingsButtonOpacity: interfaceStore.get("settingsButtonOpacity")

    // Settings Interface customization — Sidebar
    readonly property bool settingsSidebarShowAvatar: interfaceStore.get("settingsSidebarShowAvatar")
    readonly property string settingsSidebarAvatarPath: interfaceStore.get("settingsSidebarAvatarPath")
    readonly property int settingsSidebarAvatarSize: interfaceStore.get("settingsSidebarAvatarSize")
    readonly property bool settingsSidebarShowName: interfaceStore.get("settingsSidebarShowName")
    readonly property string settingsSidebarDisplayName: interfaceStore.get("settingsSidebarDisplayName")
    readonly property bool settingsSidebarShowUsername: interfaceStore.get("settingsSidebarShowUsername")
    readonly property bool settingsSidebarShowHostname: interfaceStore.get("settingsSidebarShowHostname")
    readonly property string settingsSidebarBgColor: _interfaceColor("settingsSidebarBgColor")
    readonly property real settingsSidebarRadius: interfaceStore.get("settingsSidebarRadius")
    readonly property int settingsSidebarWidth: interfaceStore.get("settingsSidebarWidth")
    readonly property real settingsSidebarPaddingH: interfaceStore.get("settingsSidebarPaddingH")
    readonly property real settingsSidebarPaddingV: interfaceStore.get("settingsSidebarPaddingV")
    readonly property real settingsSidebarItemHeightCat: interfaceStore.get("settingsSidebarItemHeightCat")
    readonly property real settingsSidebarItemHeightChild: interfaceStore.get("settingsSidebarItemHeightChild")
    readonly property real settingsSidebarSpacing: interfaceStore.get("settingsSidebarSpacing")
    readonly property int settingsSidebarIconSizeCat: interfaceStore.get("settingsSidebarIconSizeCat")
    readonly property int settingsSidebarIconSizeChild: interfaceStore.get("settingsSidebarIconSizeChild")
    readonly property string settingsSidebarFontFamily: interfaceStore.get("settingsSidebarFontFamily")
    readonly property int settingsSidebarFontWeight: interfaceStore.get("settingsSidebarFontWeight")
    readonly property real settingsSidebarFontSize: interfaceStore.get("settingsSidebarFontSize")
    property real settingsSidebarFontScale: -1.0
    readonly property string settingsSidebarFontColor: _interfaceColor("settingsSidebarFontColor")
    readonly property string settingsSidebarBorderColor: _interfaceColor("settingsSidebarBorderColor")
    readonly property real settingsSidebarBorderWidth: interfaceStore.get("settingsSidebarBorderWidth")

    // Settings Interface customization — Buttons (expanded)
    readonly property int settingsButtonPaddingV: interfaceStore.get("settingsButtonPaddingV")
    readonly property int settingsButtonFontWeight: interfaceStore.get("settingsButtonFontWeight")

    // Settings Interface customization — Toggles (Settings-scoped)
    readonly property string settingsToggleTrackColorOn: _interfaceColor("settingsToggleTrackColorOn")
    readonly property string settingsToggleTrackColorOff: _interfaceColor("settingsToggleTrackColorOff")
    readonly property string settingsToggleThumbColorOn: _interfaceColor("settingsToggleThumbColorOn")
    readonly property string settingsToggleThumbColorOff: _interfaceColor("settingsToggleThumbColorOff")
    readonly property string settingsToggleTextColor: _interfaceColor("settingsToggleTextColor")
    readonly property string settingsToggleBorderColor: _interfaceColor("settingsToggleBorderColor")
    readonly property int settingsToggleRadius: interfaceStore.get("settingsToggleRadius")
    readonly property int settingsToggleWidth: interfaceStore.get("settingsToggleWidth")
    readonly property int settingsToggleHeight: interfaceStore.get("settingsToggleHeight")
    readonly property real settingsToggleOpacity: interfaceStore.get("settingsToggleOpacity")

    property string widgetBackgroundColor: "sch"
    property string widgetBackgroundCustomColor: "#6750A4"
    property real widgetBackgroundCustomStrength: 0.50
    property string widgetColorMode: "default"
    readonly property string controlCenterTileColorMode: controlCenterStore.get("controlCenterTileColorMode")
    property string buttonColorMode: "primary"
    property real cornerRadius: 12
    property int niriLayoutGapsOverride: -1
    property int niriLayoutRadiusOverride: -1
    property int niriLayoutBorderSize: -1
    property int hyprlandLayoutGapsOverride: -1
    property int hyprlandLayoutGapsOutOverride: -1
    property int hyprlandLayoutRadiusOverride: -1
    property int hyprlandLayoutBorderSize: -1
    property bool hyprlandResizeOnBorder: false
    property int mangoLayoutGapsOverride: -1
    property int mangoLayoutGapsOutOverride: -1
    property int mangoLayoutRadiusOverride: -1
    property int mangoLayoutBorderSize: -1
    property bool mangoTrackpadNaturalScrolling: true
    property string mouseAccelProfile: "default"
    property real mouseAccelSpeed: 0.0
    property bool mouseLeftHanded: false
    property bool mouseMiddleEmulation: false
    property bool mouseNaturalScroll: false
    property real mouseScrollFactor: 1.0
    property string mouseScrollMethod: "default"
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

    property string keyboardLayouts: ""
    property string keyboardVariants: ""
    property string keyboardModel: ""
    property string keyboardOptions: ""
    property string keyboardKeymapFile: ""
    property string keyboardTrackLayout: ""
    property int keyboardRepeatDelay: 0
    property int keyboardRepeatRate: 0
    property bool keyboardNumlock: false

    property int firstDayOfWeek: -1
    property bool showWeekNumber: false
    property string calendarBackend: "auto"
    property string defaultTaskCalendarId: ""
    property bool audioShowStreamDevices: false
    property string clockFormat: "auto"
    readonly property bool localeUses24Hour: {
        const fmt = Qt.locale().timeFormat(Locale.ShortFormat).replace(/'[^']*'/g, "");
        return !/[aA]/.test(fmt);
    }
    readonly property bool use24HourClock: clockFormat === "24h" ? true : (clockFormat === "12h" ? false : localeUses24Hour)
    property bool showSeconds: false
    property bool padHours12Hour: false
    property bool useFahrenheit: false
    property string windSpeedUnit: "kmh"
    property int animationSpeed: SettingsData.AnimationSpeed.Short
    property int customAnimationDuration: 500
    property bool syncComponentAnimationSpeeds: true
    onSyncComponentAnimationSpeedsChanged: saveSettings()
    property int popoutAnimationSpeed: SettingsData.AnimationSpeed.Short
    property int popoutCustomAnimationDuration: 150
    property int modalAnimationSpeed: SettingsData.AnimationSpeed.Short
    property int modalCustomAnimationDuration: 150
    property bool reduceMotion: false
    onReduceMotionChanged: saveSettings()
    property int springBounce: 1
    onSpringBounceChanged: saveSettings()
    property bool enableRippleEffects: true
    onEnableRippleEffectsChanged: saveSettings()
    property int animationVariant: SettingsData.AnimationVariant.Material
    onAnimationVariantChanged: saveSettings()
    property int motionEffect: SettingsData.AnimationEffect.Standard
    onMotionEffectChanged: saveSettings()
    property bool m3ElevationEnabled: true
    onM3ElevationEnabledChanged: saveSettings()
    property int m3ElevationIntensity: 12
    onM3ElevationIntensityChanged: saveSettings()
    property int m3ElevationOpacity: 30
    onM3ElevationOpacityChanged: saveSettings()
    property string m3ElevationColorMode: "default"
    onM3ElevationColorModeChanged: saveSettings()
    property string m3ElevationLightDirection: "top"
    onM3ElevationLightDirectionChanged: saveSettings()
    property string m3ElevationCustomColor: "#000000"
    onM3ElevationCustomColorChanged: saveSettings()
    property bool modalElevationEnabled: true
    onModalElevationEnabledChanged: saveSettings()
    property bool popoutElevationEnabled: true
    onPopoutElevationEnabledChanged: saveSettings()
    property bool barElevationEnabled: true
    onBarElevationEnabledChanged: saveSettings()

    property bool blurEnabled: true
    onBlurEnabledChanged: saveSettings()
    property bool blurForegroundLayers: true
    onBlurForegroundLayersChanged: saveSettings()
    property real foregroundLayerTransparency: 1.0
    property real blurLayerOutlineOpacity: 0.12
    onBlurLayerOutlineOpacityChanged: saveSettings()
    property bool blurBorderEnabled: true
    onBlurBorderEnabledChanged: saveSettings()
    property string blurBorderColor: "outline"
    onBlurBorderColorChanged: saveSettings()
    property string blurBorderCustomColor: "#ffffff"
    onBlurBorderCustomColorChanged: saveSettings()
    property real blurBorderOpacity: 0.35
    onBlurBorderOpacityChanged: saveSettings()
    property string wallpaperFillMode: "Fill"
    property bool blurredWallpaperLayer: false
    property bool blurWallpaperOnOverview: false
    property string wallpaperBackgroundColorMode: "black"
    property string wallpaperBackgroundCustomColor: "#000000"
    readonly property color effectiveWallpaperBackgroundColor: {
        switch (wallpaperBackgroundColorMode) {
        case "black":
            return "#000000";
        case "white":
            return "#ffffff";
        case "primary":
            return Theme.primary;
        case "surface":
            return Theme.surfaceContainer;
        case "custom":
            return wallpaperBackgroundCustomColor;
        default:
            return "#000000";
        }
    }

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
    readonly property bool showControlCenterButton: controlCenterStore.get("showControlCenterButton")
    property bool showCapsLockIndicator: true

    readonly property bool controlCenterShowNetworkIcon: controlCenterStore.get("controlCenterShowNetworkIcon")
    readonly property bool controlCenterShowBluetoothIcon: controlCenterStore.get("controlCenterShowBluetoothIcon")
    readonly property bool controlCenterShowAudioIcon: controlCenterStore.get("controlCenterShowAudioIcon")
    readonly property bool controlCenterShowAudioPercent: controlCenterStore.get("controlCenterShowAudioPercent")
    readonly property bool controlCenterShowVpnIcon: controlCenterStore.get("controlCenterShowVpnIcon")
    readonly property bool controlCenterShowBrightnessIcon: controlCenterStore.get("controlCenterShowBrightnessIcon")
    readonly property bool controlCenterShowBrightnessPercent: controlCenterStore.get("controlCenterShowBrightnessPercent")
    readonly property bool controlCenterShowMicIcon: controlCenterStore.get("controlCenterShowMicIcon")
    readonly property bool controlCenterShowMicPercent: controlCenterStore.get("controlCenterShowMicPercent")
    readonly property bool controlCenterShowBatteryIcon: controlCenterStore.get("controlCenterShowBatteryIcon")
    readonly property bool controlCenterShowPrinterIcon: controlCenterStore.get("controlCenterShowPrinterIcon")
    readonly property bool controlCenterShowScreenSharingIcon: controlCenterStore.get("controlCenterShowScreenSharingIcon")
    readonly property bool controlCenterShowIdleInhibitorIcon: controlCenterStore.get("controlCenterShowIdleInhibitorIcon")
    readonly property bool controlCenterShowDoNotDisturbIcon: controlCenterStore.get("controlCenterShowDoNotDisturbIcon")
    property bool showPrivacyButton: true
    property bool privacyShowMicIcon: false
    property bool privacyShowCameraIcon: false
    property bool privacyShowScreenShareIcon: false

    readonly property alias centerProfiles: controlCenterStore
    readonly property var controlCenterWidgets: controlCenterStore.get("controlCenterWidgets")
    readonly property real controlCenterColumns: controlCenterStore.get("controlCenterColumns")
    readonly property var _legacyControlCenterSettings: controlCenterStore.legacy
    readonly property bool controlCenterWritable: controlCenterStore.writable

    ControlCenterStore {
        id: controlCenterStore
        path: root.isGreeterMode ? "" : root._configDir + "/MorriganShell/control-center.json"
        onStorageError: message => {
            root.log.error(message);
            Qt.callLater(() => ToastService.showError(I18n.tr("Control Center changes will not be saved"), message));
        }
    }

    function setControlCenterLayout(widgets, columns) {
        return controlCenterStore.update({ controlCenterWidgets: widgets, controlCenterColumns: columns });
    }

    property bool showWorkspaceIndex: false
    property bool showWorkspaceName: false
    property bool showWorkspacePadding: false
    onShowWorkspacePaddingChanged: saveSettings()
    property int workspacePaddingCount: 3
    onWorkspacePaddingCountChanged: {
        if (workspacePaddingCount < 2)
            workspacePaddingCount = 2;
        else if (workspacePaddingCount > 10)
            workspacePaddingCount = 10;
        saveSettings();
    }
    property string workspaceSwitcherStyle: "pills"
    onWorkspaceSwitcherStyleChanged: saveSettings()
    property bool workspaceUniformSize: false
    onWorkspaceUniformSizeChanged: saveSettings()
    property bool workspacePreservePositions: true
    onWorkspacePreservePositionsChanged: saveSettings()
    property bool workspaceScrolling: false
    property bool showWorkspaceApps: false
    property bool workspaceDragReorder: true
    property int maxWorkspaceIcons: 3
    property int workspaceAppIconSizeOffset: 0
    property bool groupWorkspaceApps: true
    onGroupWorkspaceAppsChanged: saveSettings()
    property bool groupActiveWorkspaceApps: false
    onGroupActiveWorkspaceAppsChanged: saveSettings()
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
    property bool greeterRememberLastSession: true
    property bool greeterRememberLastUser: true
    property bool greeterAutoLogin: false
    property bool greeterEnableFprint: false
    property bool greeterEnableU2f: false
    property bool greeterShowWeather: true
    property string greeterWallpaperPath: ""
    property string greeterLockDateFormat: ""
    property string greeterFontFamily: ""
    property string greeterWallpaperFillMode: ""
    property int mediaSize: 1

    property string appLauncherViewMode: "list"
    property string spotlightModalViewMode: "list"
    property string browserPickerViewMode: "grid"
    property string appPickerViewMode: "grid"
    property bool sortAppsAlphabetically: false
    property int appLauncherGridColumns: 4
    property bool closeNiriOverviewOnWindowFocus: true
    property bool rememberLastQuery: false
    property bool rememberLastMode: true
    property var spotlightSectionViewModes: ({})
    onSpotlightSectionViewModesChanged: saveSettings()
    property var appDrawerSectionViewModes: ({})
    onAppDrawerSectionViewModesChanged: saveSettings()
    property bool niriOverviewOverlayEnabled: true
    property string niriOverviewLauncherStyle: "full"
    property string dankLauncherV2Size: "compact"
    property bool dankLauncherV2ShowSourceBadges: true
    property bool dankLauncherV2BorderEnabled: false
    property int dankLauncherV2BorderThickness: 2
    property string dankLauncherV2BorderColor: "primary"
    property bool dankLauncherV2ShowFooter: true
    property bool dankLauncherV2UnloadOnClose: false
    property bool dankLauncherV2IncludeFilesInAll: false
    property bool dankLauncherV2IncludeFoldersInAll: false
    property bool launcherUseOverlayLayer: false
    property string launcherStyle: "full"
    property bool spotlightBarShowModeChips: false
    property bool keybindsFloatingWindow: false
    onKeybindsFloatingWindowChanged: saveSettings()

    property string _legacyWeatherLocation: "New York, NY"
    property string _legacyWeatherCoordinates: "40.7128,-74.0060"
    property string _legacyVpnLastConnected: ""
    readonly property string weatherLocation: SessionData.weatherLocation
    readonly property string weatherCoordinates: SessionData.weatherCoordinates
    property bool useAutoLocation: false
    property bool weatherEnabled: true

    readonly property var _dashTabIds: ["overview", "media", "wallpaper", "weather", "settings"]
    readonly property var _dashTabsDefault: [
        {
            "id": "overview",
            "enabled": true
        },
        {
            "id": "media",
            "enabled": true
        },
        {
            "id": "wallpaper",
            "enabled": true
        },
        {
            "id": "weather",
            "enabled": true
        },
        {
            "id": "settings",
            "enabled": true
        }
    ]
    property var dashTabs: _dashTabsDefault
    onDashTabsChanged: saveSettings()

    function getDashTabs() {
        const stored = Array.isArray(dashTabs) ? dashTabs : [];
        const result = [];
        const seen = {};
        for (var i = 0; i < stored.length; i++) {
            const id = stored[i] && stored[i].id;
            if (_dashTabIds.indexOf(id) < 0 || seen[id])
                continue;
            seen[id] = true;
            result.push({
                "id": id,
                "enabled": stored[i].enabled !== false
            });
        }
        for (var j = 0; j < _dashTabIds.length; j++) {
            if (!seen[_dashTabIds[j]])
                result.push({
                    "id": _dashTabIds[j],
                    "enabled": true
                });
        }
        return result;
    }

    function visibleDashTabIds() {
        return getDashTabs().filter(t => t.enabled && (t.id !== "weather" || weatherEnabled)).map(t => t.id);
    }

    function dashTabIndexForId(id) {
        const idx = visibleDashTabIds().indexOf(id);
        return idx < 0 ? 0 : idx;
    }

    function setDashTabOrder(ids) {
        const current = getDashTabs();
        const ordered = [];
        for (var i = 0; i < ids.length; i++) {
            const existing = current.find(t => t.id === ids[i]);
            if (existing)
                ordered.push(existing);
        }
        for (var j = 0; j < current.length; j++) {
            if (ids.indexOf(current[j].id) < 0)
                ordered.push(current[j]);
        }
        dashTabs = ordered;
    }

    function setDashTabEnabled(id, on) {
        dashTabs = getDashTabs().map(t => t.id === id ? {
                "id": t.id,
                "enabled": on
            } : t);
    }

    function resetDashTabs() {
        dashTabs = _dashTabsDefault.map(t => ({
                    "id": t.id,
                    "enabled": t.enabled
                }));
    }

    property string networkPreference: "auto"

    property string iconThemeDark: "System Default"
    property string iconThemeLight: "System Default"
    property bool iconThemePerMode: false
    readonly property string iconTheme: resolveIconTheme()
    property var availableIconThemes: ["System Default"]
    property string systemDefaultIconTheme: ""

    property var cursorSettings: ({
            "theme": "System Default",
            "size": 24,
            "niri": {
                "hideWhenTyping": false,
                "hideAfterInactiveMs": 0
            },
            "hyprland": {
                "hideOnKeyPress": false,
                "hideOnTouch": false,
                "inactiveTimeout": 0
            },
            "mango": {
                "cursorHideTimeout": 0
            }
        })
    property var availableCursorThemes: ["System Default"]
    property string systemDefaultCursorTheme: ""

    property string launcherLogoMode: "apps"
    property string launcherLogoCustomPath: ""
    property string launcherLogoColorOverride: ""
    property bool launcherLogoColorInvertOnMode: false
    property real launcherLogoBrightness: 0.5
    property real launcherLogoContrast: 1
    property int launcherLogoSizeOffset: 0

    property string fontFamily: "Inter Variable"
    property string monoFontFamily: "Fira Code"
    property int fontWeight: Font.Normal
    property real fontScale: 1.0
    property real topBarFontScale: 1.0
    property int textRenderType: SettingsData.TextRenderType.Qt
    property int textRenderQuality: SettingsData.TextRenderQuality.Default

    property bool notepadUseMonospace: true
    property string notepadFontFamily: ""
    property real notepadFontSize: 14
    property real notificationSummaryFontSize: Spec.SPEC.notificationSummaryFontSize.def
    property real notificationBodyFontSize: Spec.SPEC.notificationBodyFontSize.def
    property bool notepadShowLineNumbers: false
    property bool notepadAutoSave: false
    property string notepadSlideoutSide: "right"
    property string notepadDefaultMode: "slideout"
    property real notepadTransparencyOverride: -1
    property real notepadLastCustomTransparency: 0.7
    property bool notepadUseCompositorGap: false
    property int notepadEdgeGap: 0

    property string activeCompositor: ""

    // Compositor layout gap when enabled and available, else the manual value.
    readonly property int notepadEffectiveEdgeGap: {
        if (notepadUseCompositorGap) {
            var g = -1;
            switch (activeCompositor) {
            case "niri":
                g = niriLayoutGapsOverride;
                break;
            case "hyprland":
                g = hyprlandLayoutGapsOverride;
                break;
            case "mango":
                g = mangoLayoutGapsOverride;
                break;
            }
            if (g >= 0)
                return g;
        }
        return Math.max(0, notepadEdgeGap);
    }

    onNotepadUseMonospaceChanged: saveSettings()
    onNotepadFontFamilyChanged: saveSettings()
    onNotepadFontSizeChanged: saveSettings()
    onNotepadShowLineNumbersChanged: saveSettings()
    onNotepadAutoSaveChanged: saveSettings()
    onNotepadSlideoutSideChanged: saveSettings()
    onNotepadDefaultModeChanged: saveSettings()
    onNotepadUseCompositorGapChanged: saveSettings()
    onNotepadEdgeGapChanged: saveSettings()
    // onCenteringModeChanged: saveSettings()
    onNotepadTransparencyOverrideChanged: {
        if (notepadTransparencyOverride > 0) {
            notepadLastCustomTransparency = notepadTransparencyOverride;
        }
        saveSettings();
    }
    onNotepadLastCustomTransparencyChanged: saveSettings()

    property bool soundsEnabled: true
    property bool useSystemSoundTheme: false
    property bool soundNewNotification: true
    property bool soundVolumeChanged: true
    property bool soundPluggedIn: true
    property bool soundLogin: false
    property bool muteSoundsWhenMediaPlaying: true

    property int acMonitorTimeout: 0
    property int acLockTimeout: 0
    property int acSuspendTimeout: 0
    property int acSuspendBehavior: SettingsData.SuspendBehavior.Suspend
    property string acProfileName: ""
    property int acPostLockMonitorTimeout: 0
    property int batteryMonitorTimeout: 0
    property int batteryLockTimeout: 0
    property int batterySuspendTimeout: 0
    property int batterySuspendBehavior: SettingsData.SuspendBehavior.Suspend
    property string batteryProfileName: ""
    property int batteryPostLockMonitorTimeout: 0
    property int batteryChargeLimit: 100
    property bool batteryNotifyChargeLimit: false
    property int batteryCriticalThreshold: 10
    property bool batteryNotifyCritical: true
    property int batteryLowThreshold: 20
    property bool batteryNotifyLow: false
    property int batteryChargeLimitNotificationType: 0
    property int batteryLowNotificationType: 0
    property int batteryCriticalNotificationType: 1
    property bool batteryAutoPowerSaver: false
    property bool lowerDisplayRefreshRateOnBattery: false
    property bool showBatteryPercent: true
    property bool showBatteryPercentOnlyOnBattery: false
    property bool showBatteryTime: false
    property bool showBatteryTimeOnlyOnBattery: false
    property bool showBatteryPowerCharging: false
    property bool showBatteryPowerDischarging: false
    property string batteryStyle: "icon"
    property bool lockBeforeSuspend: false
    property bool loginctlLockIntegration: true
    property bool fadeToLockEnabled: true
    property int fadeToLockGracePeriod: 5
    property bool fadeToDpmsEnabled: true
    property int fadeToDpmsGracePeriod: 5
    property string launchPrefix: ""

    property bool syncModeWithPortal: true
    property bool terminalsAlwaysDark: false

    property string muxType: "tmux"
    property bool muxUseCustomCommand: false
    property string muxCustomCommand: ""
    property string muxSessionFilter: ""

    property bool runDmsMatugenTemplates: true
    property bool matugenTemplateGtk: true
    property bool matugenTemplateNiri: true
    property bool matugenTemplateHyprland: true
    property bool matugenTemplateMangowc: true
    property bool matugenTemplateQt5ct: true
    property bool matugenTemplateQt6ct: true
    property bool matugenTemplateFcitx5: true
    property bool matugenTemplateQtengine: true
    property bool matugenTemplateFirefox: true
    property bool matugenTemplatePywalfox: true
    property bool matugenTemplateZenBrowser: true
    property bool matugenTemplateVesktop: true
    property bool matugenTemplateVencord: true
    property bool matugenTemplateEquibop: true
    property bool matugenTemplateGhostty: true
    property bool matugenTemplateKitty: true
    property bool matugenTemplateFoot: true
    property bool matugenTemplateNeovim: false
    property bool matugenTemplateAlacritty: true
    property bool matugenTemplateWezterm: true
    property bool matugenTemplateDgop: true
    property bool matugenTemplateKcolorscheme: true
    property bool matugenTemplateVscode: true
    property bool matugenTemplateEmacs: true
    property bool matugenTemplateZed: true

    property var matugenTemplateNeovimSettings: ({
            "dark": {
                "baseTheme": "github_dark",
                "harmony": 0.5
            },
            "light": {
                "baseTheme": "github_light",
                "harmony": 0.5
            }
        })
    property bool matugenTemplateNeovimSetBackground: true

    property bool showDock: false
    property bool dockAutoHide: false
    property bool dockSmartAutoHide: false
    property bool dockUseOverlayLayer: false
    property bool dockShowOnFullscreen: false
    property bool dockGroupByApp: false
    property bool dockSeparatePinnedAndRunningApps: false
    property bool dockRestoreSpecialWorkspaceOnClick: false
    property bool dockOpenOnOverview: false
    property int dockPosition: SettingsData.Position.Bottom
    property real dockSpacing: 4
    property real dockBottomGap: 0
    property real dockMargin: 0
    property real dockIconSize: 40
    property string dockIndicatorStyle: "circle"
    property bool dockBorderEnabled: false
    property string dockBorderColor: "surfaceText"
    property real dockBorderOpacity: 1.0
    property int dockBorderThickness: 1
    property bool dockIsolateDisplays: false
    property bool dockLauncherEnabled: false
    property string dockLauncherLogoMode: "apps"
    property string dockLauncherLogoCustomPath: ""
    property string dockLauncherLogoColorOverride: ""
    property int dockLauncherLogoSizeOffset: 0
    property real dockLauncherLogoBrightness: 0.5
    property real dockLauncherLogoContrast: 1
    property int dockMaxVisibleApps: 0
    property int dockMaxVisibleRunningApps: 0
    property bool dockShowOverflowBadge: true
    property bool dockShowTrash: false
    property string dockTrashFileManager: "default"
    property string dockTrashCustomCommand: ""

    property bool notificationOverlayEnabled: false
    property bool notificationPopupShadowEnabled: true
    property bool notificationPopupPrivacyMode: false
    property bool notificationPopupBodyInvokesAction: false
    property bool notificationForegroundLayers: true
    property int overviewRows: 2
    property int overviewColumns: 5
    property real overviewScale: 0.16

    property bool modalDarkenBackground: true

    property bool lockScreenShowPowerActions: true
    property bool lockScreenShowSystemIcons: true
    property bool lockScreenShowTime: true
    property string lockScreenClockStyle: "horizontal"
    property bool lockScreenShowDate: true
    property bool lockScreenShowProfileImage: true
    property bool lockScreenShowPasswordField: true
    property bool lockScreenShowMediaPlayer: true
    property bool lockScreenShowWeather: true
    property bool lockScreenPowerOffMonitorsOnLock: false
    property bool lockAtStartup: false

    property bool enableFprint: false
    property int maxFprintTries: 15
    readonly property bool fprintdAvailable: Processes.fprintdAvailable()
    readonly property bool lockFingerprintCanEnable: Processes.lockFingerprintCanEnable()
    readonly property bool lockFingerprintReady: Processes.lockFingerprintReady()
    readonly property string lockFingerprintReason: Processes.lockFingerprintReason()
    readonly property bool greeterFingerprintCanEnable: Processes.greeterFingerprintCanEnable()
    readonly property bool greeterFingerprintReady: Processes.greeterFingerprintReady()
    readonly property string greeterFingerprintReason: Processes.greeterFingerprintReason()
    readonly property string greeterFingerprintSource: Processes.greeterFingerprintSource()
    property bool enableU2f: false
    property string u2fMode: "or"
    readonly property bool u2fAvailable: Processes.u2fAvailable()
    readonly property bool lockU2fCanEnable: Processes.lockU2fCanEnable()
    readonly property bool lockU2fReady: Processes.lockU2fReady()
    readonly property string lockU2fReason: Processes.lockU2fReason()
    readonly property bool greeterU2fCanEnable: Processes.greeterU2fCanEnable()
    readonly property bool greeterU2fReady: Processes.greeterU2fReady()
    readonly property string greeterU2fReason: Processes.greeterU2fReason()
    readonly property string greeterU2fSource: Processes.greeterU2fSource()
    property string lockPamPath: ""
    property bool lockPamInlineFprint: false
    property bool lockPamInlineU2f: false
    property bool lockPamExternallyManaged: false
    property string lockU2fPamPath: ""
    property string lockScreenSecurityKeyShortcut: "Ctrl+Q"
    property bool lockScreenSecurityKeyShortcutEnabled: false
    property bool greeterPamExternallyManaged: false
    property string lockScreenInactiveColor: "#000000"
    property int lockScreenNotificationMode: 0
    property bool lockScreenVideoEnabled: false
    property string lockScreenVideoPath: ""
    property bool lockScreenVideoCycling: false
    property string lockScreenWallpaperPath: ""
    property string lockScreenWallpaperFillMode: ""
    property string lockScreenFontFamily: ""
    property bool hideBrightnessSlider: false

    property int notificationTimeoutLow: 5000
    property int notificationTimeoutNormal: 5000
    property int notificationTimeoutCritical: 0
    property bool notificationIgnoreAppTimeout: false
    property bool notificationCompactMode: false
    property bool notificationShowTimeoutBar: false
    property bool notificationDedupeEnabled: true
    property int notificationPopupPosition: SettingsData.Position.Top
    property int notificationAnimationSpeed: SettingsData.AnimationSpeed.Short
    property int notificationCustomAnimationDuration: 400
    property bool notificationCenterScrollEnabled: true
    property bool notificationHistoryEnabled: true
    property int notificationHistoryMaxCount: 50
    property int notificationHistoryMaxAgeDays: 7
    property bool notificationHistorySaveLow: true
    property bool notificationHistorySaveNormal: true
    property bool notificationHistorySaveCritical: true
    property var notificationRules: []
    property bool notificationDndAllowCritical: true
    property bool notificationFocusedMonitor: false
    // Island is a per-instance render mode: any bar config with island:true draws as an island
    // instead of a TopBar, and carries its own island* look settings.
    readonly property var islandBarConfigs: {
        barConfigs;
        return (barConfigs || []).filter(cfg => cfg && SettingsData.getBarLayout(cfg) === "island");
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

    function islandLevelDisplay(bc, key) {
        const value = islandSetting(bc, key);
        return value === "icon" || value === "percentage" || value === "both" ? value : "both";
    }

    function islandClockDisplay(bc) {
        const value = islandSetting(bc, "islandHomeClockDisplay");
        return value === "time" || value === "date" || value === "both" ? value : "both";
    }

    function islandEdge(bc) {
        return positionToSide(bc?.position ?? SettingsData.Position.Top) || "top";
    }

    function islandVertical(bc) {
        const edge = islandEdge(bc);
        return edge === "left" || edge === "right";
    }

    function islandStripThickness(bc) {
        const reserve = Math.max(24, Math.min(128, islandSetting(bc, "islandReserveThickness")));
        const compact = Math.max(24, Math.min(72, islandSetting(bc, "islandCompactThickness")));
        const gap = Math.max(0, Math.min(48, islandSetting(bc, "islandOuterGap")));
        return Math.max(reserve, gap + compact);
    }
    readonly property var _islandHomeGroupIds: ["media", "clock", "weather", "status", "volume", "brightness", "notifications"]
    readonly property var _islandHomeLayoutDefault: [
        {
            "id": "media",
            "enabled": true
        },
        {
            "id": "clock",
            "enabled": true
        },
        {
            "id": "weather",
            "enabled": false
        },
        {
            "id": "status",
            "enabled": false
        },
        {
            "id": "volume",
            "enabled": false
        },
        {
            "id": "brightness",
            "enabled": false
        },
        {
            "id": "notifications",
            "enabled": true
        }
    ]
    function getIslandHomeLayout(bc) {
        const stored = Array.isArray(bc?.islandHomeLayout) ? bc.islandHomeLayout : [];
        const result = [];
        const seen = {};
        for (const entry of stored) {
            const id = entry && entry.id;
            if (_islandHomeGroupIds.indexOf(id) < 0 || seen[id])
                continue;
            seen[id] = true;
            result.push({
                "id": id,
                "enabled": id === "clock" || entry.enabled !== false
            });
        }
        for (const fallback of _islandHomeLayoutDefault) {
            if (!seen[fallback.id])
                result.push({
                    "id": fallback.id,
                    "enabled": fallback.enabled
                });
        }
        return result;
    }

    function islandHomeGroupEnabled(bc, id) {
        const entry = getIslandHomeLayout(bc).find(g => g.id === id);
        return entry ? entry.enabled : false;
    }

    function setIslandHomeLayoutOrder(barId, ids) {
        const current = getIslandHomeLayout(getBarConfig(barId));
        const ordered = ids.map(id => current.find(g => g.id === id)).filter(g => g);
        for (const entry of current) {
            if (ids.indexOf(entry.id) < 0)
                ordered.push(entry);
        }
        updateBarConfig(barId, {
            islandHomeLayout: ordered
        });
    }

    function setIslandHomeGroupEnabled(barId, id, on) {
        if (id === "clock")
            return;
        updateBarConfig(barId, {
            islandHomeLayout: getIslandHomeLayout(getBarConfig(barId)).map(g => g.id === id ? {
                    "id": g.id,
                    "enabled": on
                } : g)
        });
    }

    property bool osdAlwaysShowValue: false
    property int osdPosition: SettingsData.Position.BottomCenter
    property bool osdVolumeEnabled: true
    property bool osdMediaVolumeEnabled: true
    property bool osdMediaPlaybackEnabled: false
    property bool osdBrightnessEnabled: true
    property bool osdIdleInhibitorEnabled: true
    property bool osdMicMuteEnabled: true
    property bool osdMicVolumeEnabled: true
    property bool osdCapsLockEnabled: true
    property bool osdPowerProfileEnabled: true
    property bool osdAudioOutputEnabled: true

    property bool powerActionConfirm: true
    property real powerActionHoldDuration: 0.5
    property var powerMenuActions: ["reboot", "logout", "poweroff", "lock", "suspend", "restart"]
    property string powerMenuDefaultAction: "logout"
    property bool powerMenuGridLayout: false
    property string customPowerActionLock: ""
    property string customPowerActionLogout: ""
    property string customPowerActionSuspend: ""
    property string customPowerActionHibernate: ""
    property string customPowerActionReboot: ""
    property string customPowerActionPowerOff: ""
    property var customPowerButtons: []

    property bool updaterHideWidget: false
    property bool updaterCheckOnStart: false
    property bool updaterUseCustomCommand: false
    property string updaterCustomCommand: ""
    property string updaterTerminalAdditionalParams: ""
    property int updaterIntervalSeconds: 1800
    property bool updaterIncludeFlatpak: true
    property bool updaterAllowAUR: true
    property var updaterIgnoredPackages: []

    property string displayNameMode: "system"
    property var screenPreferences: ({})
    property var showOnLastDisplay: ({})
    property var displayProfiles: ({})
    property var displayPreviousRefreshModes: ({})
    property bool displayProfileAutoSelect: false
    property bool displayShowDisconnected: false
    property bool displaySnapToEdge: true
    property var barIpcRevealStates: ({})

    property bool desktopClockEnabled: false
    property string desktopClockStyle: "analog"
    property real desktopClockTransparency: 0.8
    property string desktopClockColorMode: "primary"
    property color desktopClockCustomColor: "#ffffff"
    property bool desktopClockShowDate: true
    property bool desktopClockShowAnalogNumbers: false
    property bool desktopClockShowAnalogSeconds: true
    property real desktopClockX: -1
    property real desktopClockY: -1
    property real desktopClockWidth: 280
    property real desktopClockHeight: 180
    property var desktopClockDisplayPreferences: ["all"]

    property bool systemMonitorEnabled: false
    property bool systemMonitorShowHeader: true
    property real systemMonitorTransparency: 0.8
    property string systemMonitorColorMode: "primary"
    property color systemMonitorCustomColor: "#ffffff"
    property bool systemMonitorShowCpu: true
    property bool systemMonitorShowCpuGraph: true
    property bool systemMonitorShowCpuTemp: true
    property bool systemMonitorShowGpuTemp: false
    property string systemMonitorGpuPciId: ""
    property bool systemMonitorShowMemory: true
    property bool systemMonitorShowMemoryGraph: true
    property bool systemMonitorShowNetwork: true
    property bool systemMonitorShowNetworkGraph: true
    property bool systemMonitorShowDisk: true
    property bool systemMonitorShowTopProcesses: false
    property int systemMonitorTopProcessCount: 3
    property string systemMonitorTopProcessSortBy: "cpu"
    property string systemMonitorLayoutMode: "auto"
    property int systemMonitorGraphInterval: 60
    property real systemMonitorX: -1
    property real systemMonitorY: -1
    property real systemMonitorWidth: 320
    property real systemMonitorHeight: 480
    property var systemMonitorDisplayPreferences: ["all"]
    property var systemMonitorVariants: []
    property var desktopWidgetPositions: ({})
    property var desktopWidgetInstances: []
    property var desktopWidgetGroups: []

    function getDesktopWidgetPosition(pluginId, screenKey, property, defaultValue) {
        const pos = desktopWidgetPositions?.[pluginId]?.[screenKey]?.[property];
        return pos !== undefined ? pos : defaultValue;
    }

    function updateDesktopWidgetPosition(pluginId, screenKey, updates) {
        const allPositions = JSON.parse(JSON.stringify(desktopWidgetPositions || {}));
        if (!allPositions[pluginId])
            allPositions[pluginId] = {};
        allPositions[pluginId][screenKey] = Object.assign({}, allPositions[pluginId][screenKey] || {}, updates);
        desktopWidgetPositions = allPositions;
        saveSettings();
    }

    function getDefaultSystemMonitorConfig() {
        return {
            showHeader: true,
            transparency: 0.8,
            colorMode: "primary",
            customColor: "#ffffff",
            showCpu: true,
            showCpuGraph: true,
            showCpuTemp: true,
            showGpuTemp: false,
            gpuPciId: "",
            showMemory: true,
            showMemoryGraph: true,
            showNetwork: true,
            showNetworkGraph: true,
            showDisk: true,
            showTopProcesses: false,
            topProcessCount: 3,
            topProcessSortBy: "cpu",
            layoutMode: "auto",
            graphInterval: 60,
            x: -1,
            y: -1,
            width: 320,
            height: 480,
            displayPreferences: ["all"]
        };
    }

    function createDesktopWidgetInstance(widgetType, name, config) {
        const id = "dw_" + Date.now() + "_" + Math.random().toString(36).substr(2, 9);
        const instance = {
            id: id,
            widgetType: widgetType,
            name: name || widgetType,
            enabled: true,
            config: config || {}
        };
        const instances = JSON.parse(JSON.stringify(desktopWidgetInstances || []));
        instances.push(instance);
        desktopWidgetInstances = instances;
        saveSettings();
        return instance;
    }

    function updateDesktopWidgetInstance(instanceId, updates) {
        const instances = JSON.parse(JSON.stringify(desktopWidgetInstances || []));
        const idx = instances.findIndex(inst => inst.id === instanceId);
        if (idx === -1)
            return;
        Object.assign(instances[idx], updates);
        desktopWidgetInstances = instances;
        saveSettings();
    }

    function updateDesktopWidgetInstanceConfig(instanceId, configUpdates) {
        const instances = JSON.parse(JSON.stringify(desktopWidgetInstances || []));
        const idx = instances.findIndex(inst => inst.id === instanceId);
        if (idx === -1)
            return;
        instances[idx].config = Object.assign({}, instances[idx].config || {}, configUpdates);
        desktopWidgetInstances = instances;
        saveSettings();
    }

    function removeDesktopWidgetInstance(instanceId) {
        const instances = (desktopWidgetInstances || []).filter(inst => inst.id !== instanceId);
        desktopWidgetInstances = instances;
        SessionData.removeDesktopWidgetInstancePositions(instanceId);
        saveSettings();
    }

    function duplicateDesktopWidgetInstance(instanceId) {
        const source = getDesktopWidgetInstance(instanceId);
        if (!source)
            return null;
        const newId = "dw_" + Date.now() + "_" + Math.random().toString(36).substr(2, 9);
        const instance = {
            id: newId,
            widgetType: source.widgetType,
            name: source.name + " (Copy)",
            enabled: source.enabled,
            config: JSON.parse(JSON.stringify(source.config || {}))
        };
        const instances = JSON.parse(JSON.stringify(desktopWidgetInstances || []));
        instances.push(instance);
        desktopWidgetInstances = instances;
        saveSettings();
        return instance;
    }

    function getDesktopWidgetInstance(instanceId) {
        return (desktopWidgetInstances || []).find(inst => inst.id === instanceId) || null;
    }

    function moveDesktopWidgetInstanceToGroup(instanceId, groupId, newIndexInGroup) {
        const instances = JSON.parse(JSON.stringify(desktopWidgetInstances || []));
        const groups = desktopWidgetGroups || [];
        const idx = instances.findIndex(inst => inst.id === instanceId);
        if (idx === -1)
            return false;
        const [item] = instances.splice(idx, 1);
        item.group = groupId || null;
        const groupMatches = inst => {
            if (!groupId)
                return !inst.group || !groups.some(g => g.id === inst.group);
            return inst.group === groupId;
        };
        const groupInstances = instances.filter(groupMatches);
        const clamped = Math.max(0, Math.min(newIndexInGroup, groupInstances.length));
        let targetGlobalIdx;
        if (clamped >= groupInstances.length) {
            const last = groupInstances[groupInstances.length - 1];
            targetGlobalIdx = last ? instances.findIndex(inst => inst.id === last.id) + 1 : instances.length;
        } else {
            const targetInstance = groupInstances[clamped];
            targetGlobalIdx = instances.findIndex(inst => inst.id === targetInstance.id);
        }
        instances.splice(targetGlobalIdx, 0, item);
        desktopWidgetInstances = instances;
        saveSettings();
        return true;
    }

    function createDesktopWidgetGroup(name) {
        const id = "dwg_" + Date.now() + "_" + Math.random().toString(36).substr(2, 9);
        const group = {
            id: id,
            name: name,
            collapsed: false
        };
        const groups = JSON.parse(JSON.stringify(desktopWidgetGroups || []));
        groups.push(group);
        desktopWidgetGroups = groups;
        saveSettings();
        return group;
    }

    function updateDesktopWidgetGroup(groupId, updates) {
        const groups = JSON.parse(JSON.stringify(desktopWidgetGroups || []));
        const idx = groups.findIndex(g => g.id === groupId);
        if (idx === -1)
            return;
        Object.assign(groups[idx], updates);
        desktopWidgetGroups = groups;
        saveSettings();
    }

    function removeDesktopWidgetGroup(groupId) {
        const instances = JSON.parse(JSON.stringify(desktopWidgetInstances || []));
        for (let i = 0; i < instances.length; i++) {
            if (instances[i].group === groupId)
                instances[i].group = null;
        }
        desktopWidgetInstances = instances;
        const groups = (desktopWidgetGroups || []).filter(g => g.id !== groupId);
        desktopWidgetGroups = groups;
        saveSettings();
    }

    signal forceTopBarLayoutRefresh
    signal forceDockLayoutRefresh
    signal widgetDataChanged
    signal workspaceIconsUpdated
    signal compositorLayoutRefreshNeeded(bool frame)
    signal compositorInputRefreshNeeded
    signal compositorCursorRefreshNeeded
    signal notificationPopupsInvalidated

    function refreshAuthAvailability() {
        if (isGreeterMode)
            return;
        Processes.detectAuthCapabilities();
    }

    function applyStoredTheme() {
        // If Theme is ready, apply immediately
        if (typeof Theme !== "undefined" && Theme.isThemeReady) {
            Theme.currentThemeCategory = currentThemeCategory;
            Theme.switchTheme(currentThemeName, false, false);
            pushThemeConfig();
            return;
        }
        // Theme not ready yet - retry via Qt.callLater until it is
        // This handles the case where Theme loads after SettingsData
        // Max 10 retries (approx 2 seconds total) to avoid infinite loop if Theme fails
        let retryCount = 0;
        const maxRetries = 10;
        Qt.callLater(function retryApplyTheme() {
            retryCount++;
            if (typeof Theme !== "undefined" && Theme.isThemeReady) {
                Theme.currentThemeCategory = currentThemeCategory;
                Theme.switchTheme(currentThemeName, false, false);
                pushThemeConfig();
            } else if (retryCount < maxRetries) {
                // Theme still not ready, retry later
                Qt.callLater(retryApplyTheme);
            } else {
                log.error("Theme failed to become ready after", maxRetries, "retries, giving up");
            }
        });
    }

    // Push theme-relevant settings to Theme module (A4 decoupling)
    function pushThemeConfig() {
        if (typeof Theme === "undefined") return;
        Theme.setThemeConfig({
            currentThemeName: currentThemeName,
            currentThemeCategory: currentThemeCategory,
            customThemeFile: customThemeFile,
            registryThemeVariants: registryThemeVariants,
            matugenScheme: matugenScheme,
            matugenSmartMode: matugenSmartMode,
            matugenSourceMode: matugenSourceMode,
            matugenContrast: matugenContrast,
            runUserMatugenTemplates: runUserMatugenTemplates,
            matugenTargetMonitor: matugenTargetMonitor,
            syncModeWithPortal: syncModeWithPortal,
            terminalsAlwaysDark: terminalsAlwaysDark,
            popupTransparency: popupTransparency,
            dockTransparency: dockTransparency,
            floatingWindowSyncGlobal: floatingWindowSyncGlobal,
            floatingWindowTransparency: floatingWindowTransparency,
            floatingWindowForegroundLayers: floatingWindowForegroundLayers,
            floatingWindowForegroundTransparency: floatingWindowForegroundTransparency,
            dmsWindowsFloating: dmsWindowsFloating,
            widgetBackgroundColor: widgetBackgroundColor,
            widgetBackgroundCustomColor: widgetBackgroundCustomColor,
            widgetBackgroundCustomStrength: widgetBackgroundCustomStrength,
            widgetColorMode: widgetColorMode,
            controlCenterTileColorMode: controlCenterTileColorMode,
            buttonColorMode: buttonColorMode,
            cornerRadius: cornerRadius,
            blurEnabled: blurEnabled,
            blurForegroundLayers: blurForegroundLayers,
            foregroundLayerTransparency: foregroundLayerTransparency,
            blurLayerOutlineOpacity: blurLayerOutlineOpacity,
            blurBorderEnabled: blurBorderEnabled,
            blurBorderColor: blurBorderColor,
            blurBorderCustomColor: blurBorderCustomColor,
            blurBorderOpacity: blurBorderOpacity,
            wallpaperFillMode: wallpaperFillMode,
            blurredWallpaperLayer: blurredWallpaperLayer,
            blurWallpaperOnOverview: blurWallpaperOnOverview,
            wallpaperBackgroundColorMode: wallpaperBackgroundColorMode,
            wallpaperBackgroundCustomColor: wallpaperBackgroundCustomColor,
            notepadTransparencyOverride: notepadTransparencyOverride,
            notificationForegroundLayers: notificationForegroundLayers,
            notificationAnimationSpeed: notificationAnimationSpeed,
            notificationCustomAnimationDuration: notificationCustomAnimationDuration,
            fontFamily: fontFamily,
            monoFontFamily: monoFontFamily,
            fontWeight: fontWeight,
            fontScale: fontScale,
            // Frame settings (consumed via themeConfig)
            frameEnabled: frameEnabled,
            frameMode: frameMode,
            frameRounding: frameRounding,
            frameColor: frameColor,
            frameOpacity: frameOpacity,
            frameBlurEnabled: frameBlurEnabled,
            // Animation settings
            animationSpeed: animationSpeed,
            customAnimationDuration: customAnimationDuration,
            syncComponentAnimationSpeeds: syncComponentAnimationSpeeds,
            popoutAnimationSpeed: popoutAnimationSpeed,
            popoutCustomAnimationDuration: popoutCustomAnimationDuration,
            modalAnimationSpeed: modalAnimationSpeed,
            modalCustomAnimationDuration: modalCustomAnimationDuration,
            reduceMotion: reduceMotion,
            springBounce: springBounce,
            enableRippleEffects: enableRippleEffects,
            animationVariant: animationVariant,
            motionEffect: motionEffect,
            // M3 Elevation settings
            m3ElevationEnabled: m3ElevationEnabled,
            m3ElevationIntensity: m3ElevationIntensity,
            m3ElevationOpacity: m3ElevationOpacity,
            m3ElevationColorMode: m3ElevationColorMode,
            m3ElevationLightDirection: m3ElevationLightDirection,
            m3ElevationCustomColor: m3ElevationCustomColor,
            modalElevationEnabled: modalElevationEnabled,
            popoutElevationEnabled: popoutElevationEnabled,
            barElevationEnabled: barElevationEnabled,
        });
    }

    function regenSystemThemes() {
        if (typeof Theme !== "undefined") {
            Theme.generateSystemThemesFromCurrentTheme();
            pushThemeConfig();
        }
    }

    function updateCompositorLayout() {
        compositorLayoutRefreshNeeded(false);
    }

    function updateCompositorInput() {
        compositorInputRefreshNeeded();
    }

    function updateFrameCompositorLayout() {
        compositorLayoutRefreshNeeded(true);
        FrameTransitionState.begin();
    }

    // ========================================================================
    // Transaction System
    // ========================================================================

    function deepClone(obj) {
        if (obj === null || obj === undefined)
            return obj;
        if (Array.isArray(obj))
            return obj.map(v => deepClone(v));
        if (typeof obj === "object") {
            const out = {};
            for (const k in obj)
                out[k] = deepClone(obj[k]);
            return out;
        }
        return obj;
    }

    function deepEqual(a, b) {
        if (a === b)
            return true;
        if (!a || !b)
            return false;
        if (Array.isArray(a) && Array.isArray(b)) {
            if (a.length !== b.length)
                return false;
            for (let i = 0; i < a.length; i++)
                if (!deepEqual(a[i], b[i]))
                    return false;
            return true;
        }
        if (typeof a === "object" && typeof b === "object") {
            const keysA = Object.keys(a);
            const keysB = Object.keys(b);
            if (keysA.length !== keysB.length)
                return false;
            for (const k of keysA)
                if (!deepEqual(a[k], b[k]))
                    return false;
            return true;
        }
        return a === b;
    }

    function configsDiffer(a, b) {
        if (a === b)
            return false;
        if (!a || !b)
            return a !== b;
        if (Array.isArray(a) && Array.isArray(b)) {
            if (a.length !== b.length)
                return true;
            for (let i = 0; i < a.length; i++)
                if (!deepEqual(a[i], b[i]))
                    return true;
            return false;
        }
        if (typeof a === "object" && typeof b === "object") {
            const keysA = Object.keys(a);
            const keysB = Object.keys(b);
            if (keysA.length !== keysB.length)
                return true;
            for (const k of keysA)
                if (!deepEqual(a[k], b[k]))
                    return true;
            return false;
        }
        return a !== b;
    }

    function getFrameConfigSnapshot() {
        const frame = _appliedTopBarState?.frame;
        if (!frame) return {};
        return {
            "frameEnabled": frame.enabled,
            "frameMode": frame.mode,
            "frameRounding": frame.rounding,
            "frameThickness": frame.thickness,
            "frameBarSize": frame.barSize,
            "frameOpacity": frame.opacity,
            "frameColor": frame.color,
            "frameBarInsetPadding": frame.barInsetPadding,
            "frameBlurEnabled": frame.blurEnabled,
            "frameCloseGaps": frame.closeGaps,
            "frameLauncherEmergeSide": frame.launcherEmergeSide,
            "frameLauncherArcExtender": frame.launcherArcExtender,
            "frameLauncherEdgeHover": frame.launcherEdgeHover,
            "frameShowOnOverview": frame.showOnOverview,
            "frameScreenPreferences": deepClone(frame.screenPreferences),
            "barInsetPaddingShared": frame.barInsetPaddingShared,
            "barInsetPaddingSyncAll": frame.barInsetPaddingSyncAll,
        };
    }

    function getBarConfigsSnapshot() {
        return deepClone(_appliedTopBarState?.bars ?? []);
    }

    function getFrameStyleBackupsSnapshot() {
        return deepClone(_appliedTopBarState?.frameStyleBackups ?? ({}));
    }

    // Legacy compatibility functions - updated to work with aggregate state
    function applyFrameConfig(frameConfig) {
        if (!_appliedTopBarState) return;
        const candidate = deepClone(_appliedTopBarState);
        candidate.revision = (candidate.revision ?? 0) + 1;

        const frameProps = [
            "frameEnabled", "frameMode", "frameRounding", "frameThickness",
            "frameBarSize", "frameOpacity", "frameColor", "frameBarInsetPadding",
            "frameBlurEnabled", "frameCloseGaps", "frameLauncherEmergeSide",
            "frameLauncherArcExtender", "frameLauncherEdgeHover", "frameShowOnOverview"
        ];

        const frameKeyMap = {
            "frameEnabled": "enabled",
            "frameMode": "mode",
            "frameRounding": "rounding",
            "frameThickness": "thickness",
            "frameBarSize": "barSize",
            "frameOpacity": "opacity",
            "frameColor": "color",
            "frameBarInsetPadding": "barInsetPadding",
            "frameBlurEnabled": "blurEnabled",
            "frameCloseGaps": "closeGaps",
            "frameLauncherEmergeSide": "launcherEmergeSide",
            "frameLauncherArcExtender": "launcherArcExtender",
            "frameLauncherEdgeHover": "launcherEdgeHover",
            "frameShowOnOverview": "showOnOverview"
        };

        for (const prop of frameProps) {
            if (frameConfig[prop] !== undefined) {
                const aggregateProp = frameKeyMap[prop];
                if (aggregateProp) {
                    candidate.frame[aggregateProp] = frameConfig[prop];
                }
            }
        }

        if (frameConfig.frameScreenPreferences !== undefined) {
            candidate.frame.screenPreferences = frameConfig.frameScreenPreferences;
        }
        if (frameConfig.frameBarInsetPadding !== undefined) {
            candidate.frame.barInsetPadding = frameConfig.frameBarInsetPadding;
        }
        if (frameConfig.barInsetPaddingShared !== undefined) {
            candidate.frame.barInsetPaddingShared = frameConfig.barInsetPaddingShared;
        }
        if (frameConfig.barInsetPaddingSyncAll !== undefined) {
            candidate.frame.barInsetPaddingSyncAll = frameConfig.barInsetPaddingSyncAll;
        }
        if (frameConfig.frameLauncherArcExtender !== undefined) {
            candidate.frame.launcherArcExtender = frameConfig.frameLauncherArcExtender;
        }
        if (frameConfig.frameLauncherEdgeHover !== undefined) {
            candidate.frame.launcherEdgeHover = frameConfig.frameLauncherEdgeHover;
        }
        if (frameConfig.frameShowOnOverview !== undefined) {
            candidate.frame.showOnOverview = frameConfig.frameShowOnOverview;
        }

        _publishTopBarState(candidate);
    }

    function applyBarConfigs(newBarConfigs) {
        if (!_appliedTopBarState) return;
        const candidate = deepClone(_appliedTopBarState);
        candidate.revision = (candidate.revision ?? 0) + 1;
        candidate.bars = deepClone(newBarConfigs);
        _publishTopBarState(candidate);
    }

    function applyFrameStyleBackups(backups) {
        if (!_appliedTopBarState) return;
        const candidate = deepClone(_appliedTopBarState);
        candidate.revision = (candidate.revision ?? 0) + 1;
        candidate.frameStyleBackups = deepClone(backups);
        _publishTopBarState(candidate);
    }

    function reconcileFrameStyles() {
        // Delegate to the new aggregate-state-based implementation
        _reconcileConnectedFrameBarStyles();
    }

    // Internal function to publish the new aggregated state (atomic swap with defensive clone)
    function _publishTopBarState(candidate) {
        // Defensive deep clone to ensure no aliasing with caller's reference
        _appliedTopBarState = deepClone(candidate);
        // The readonly derived properties (frameEnabled, barConfigs, etc.) will automatically
        // reflect the new state because they are derived from _appliedTopBarState
    }

    function applyTransaction(transaction) {
        const result = {
            success: false,
            error: null,
            changedKeys: [],
            consequences: []
        };

        try {
            // 1. Capture current state for rollback (deep clones)
            const originalState = deepClone(_appliedTopBarState);
            const originalRevision = _appliedTopBarState?.revision ?? 0;

            // 2. Prepare the candidate state (deep clone current)
            const candidate = deepClone(_appliedTopBarState);
            candidate.revision = originalRevision + 1;

            // 3. Apply frame configuration if provided
            let frameChanged = false;
            if (transaction.frameConfig) {
                const willEnableFrame = transaction.frameConfig.frameEnabled === true;
                const wasFrameEnabled = candidate.frame.enabled;

                if (willEnableFrame && !wasFrameEnabled) {
                    // Enabling frame requires clearing islands
                    candidate.bars = candidate.bars.map(cfg => {
                        if (cfg && cfg.island === true) {
                            const c = Object.assign({}, cfg);
                            delete c.island;
                            return c;
                        }
                        return cfg;
                    });
                }

                // Apply frame config to candidate
                Object.assign(candidate.frame, transaction.frameConfig);

                // transaction.frameConfig.frameEnabled é aceito por compatibilidade, mas não é
                // interpretado como uma preferência persistente. O campo keepEnabledWithoutDemand
                // é a representação explícita da preferência do usuário.
                if (transaction.frameConfig.frameEnabled !== undefined) {
                    candidate.frame.keepEnabledWithoutDemand = transaction.frameConfig.frameEnabled;
                }

                frameChanged = true;
            }

            // 4. Apply bar configs if provided
            // transaction.barConfigs may arrive either as an array (full collection
            // replacement) or as an object map keyed by stable bar id (per-bar
            // updates from TopBarEditingModel). In the map case, merge into the
            // existing bars array by id so no bar is ever dropped, replaced, or
            // structurally invalidated; only the matching bars are updated.
            let barsChanged = false;
            let backupsChanged = false;
            if (transaction.barConfigs) {
                if (Array.isArray(transaction.barConfigs)) {
                    const incomingBars = deepClone(transaction.barConfigs);
                    const incomingIds = {};
                    for (const cfg of incomingBars) {
                        if (cfg && cfg.id) incomingIds[cfg.id] = true;
                    }
                    // Remover backups órfãos de barras que não existem mais no array
                    if (candidate.frameStyleBackups && Object.keys(candidate.frameStyleBackups).length > 0) {
                        const nextBackups = {};
                        for (const barId in candidate.frameStyleBackups) {
                            if (incomingIds[barId]) {
                                nextBackups[barId] = candidate.frameStyleBackups[barId];
                            }
                        }
                        candidate.frameStyleBackups = nextBackups;
                    }
                    candidate.bars = incomingBars;

                    // Reconciliar mudanças de elegibilidade de barras mantidas no array
                    if (candidate.frame.enabled && candidate.frame.mode === "connected") {
                        for (const cfg of incomingBars) {
                            if (!cfg || !cfg.id) continue;
                            const prevCfg = originalState.bars.find(c => c && c.id === cfg.id);
                            if (!prevCfg) {
                                // Barra nova: se é Frame-hospedada, capturar backup antes da sanitização
                                if (_isFrameHostedBarEligible(cfg)) {
                                    if (!candidate.frameStyleBackups) candidate.frameStyleBackups = {};
                                    if (candidate.frameStyleBackups[cfg.id] === undefined) {
                                        candidate.frameStyleBackups[cfg.id] = _connectedFrameBarStyleSnapshot(cfg);
                                        backupsChanged = true;
                                    }
                                }
                                continue;
                            }
                            const prevWasEligible = _isFrameHostedBarEligible(prevCfg);
                            const nextIsEligible = _isFrameHostedBarEligible(cfg);
                            if (!prevWasEligible && nextIsEligible) {
                                // Tornou-se Frame-hospedada: capturar backup sem sobrescrever existente
                                if (!candidate.frameStyleBackups) candidate.frameStyleBackups = {};
                                if (candidate.frameStyleBackups[cfg.id] === undefined) {
                                    candidate.frameStyleBackups[cfg.id] = _connectedFrameBarStyleSnapshot(cfg);
                                    backupsChanged = true;
                                }
                            } else if (prevWasEligible && !nextIsEligible) {
                                // Deixou de ser Frame-hospedada: restaurar backup, respeitando metadados explícitos
                                const backup = candidate.frameStyleBackups?.[cfg.id];
                                if (backup) {
                                    const changedKeys = transaction.barConfigChangedKeys?.[cfg.id] || [];
                                    const updates = {};
                                    for (const k of changedKeys) {
                                        if (cfg[k] !== undefined) updates[k] = cfg[k];
                                    }
                                    const restored = _restoreBarStyleBackup(cfg, backup, updates);
                                    candidate.bars = candidate.bars.map(c => (c && c.id === cfg.id ? restored : c));
                                }
                                const nextBackups = JSON.parse(JSON.stringify(candidate.frameStyleBackups || {}));
                                delete nextBackups[cfg.id];
                                candidate.frameStyleBackups = nextBackups;
                                backupsChanged = true;
                            }
                        }
                    }
                    barsChanged = true;
                } else if (transaction.barConfigs && typeof transaction.barConfigs === "object") {
                    const incoming = transaction.barConfigs;
                    let merged = false;
                    candidate.bars = candidate.bars.map(cfg => {
                        if (!cfg || !cfg.id) return cfg;
                        const update = incoming[cfg.id];
                        if (!update) return cfg;
                        merged = true;
                        const updateClone = deepClone(update);
                        delete updateClone.id; // never allow a partial update to change the stable bar ID
                        return Object.assign({}, cfg, updateClone);
                    });
                    barsChanged = merged;

                    // Capturar backup para barras que se tornaram Frame-hospedadas
                    // durante connected mode já ativo, sem sobrescrever backups existentes.
                    if (candidate.frame.enabled && candidate.frame.mode === "connected") {
                        const backups = candidate.frameStyleBackups || {};
                        let newBackups = false;
                        for (const barId in incoming) {
                            const cfg = candidate.bars.find(c => c && c.id === barId);
                            if (!cfg || !_isFrameHostedBarEligible(cfg)) continue;
                            if (backups[barId] !== undefined) continue;
                            backups[barId] = {
                                shadowIntensity: cfg.shadowIntensity ?? 0,
                                squareCorners: cfg.squareCorners ?? false,
                                attachToScreenEdge: cfg.attachToScreenEdge ?? false,
                                gothCornersEnabled: cfg.gothCornersEnabled ?? false,
                                borderEnabled: cfg.borderEnabled ?? false
                            };
                            newBackups = true;
                        }
                        if (newBackups) {
                            candidate.frameStyleBackups = backups;
                            backupsChanged = true;
                        }
                    }

                    // Restaurar backup para barras que deixaram de ser Frame-hospedadas
                    // durante connected mode já ativo.
                    if (candidate.frame.enabled && candidate.frame.mode === "connected") {
                        for (const barId in incoming) {
                            const prevCfg = originalState.bars.find(c => c && c.id === barId);
                            const nextCfg = candidate.bars.find(c => c && c.id === barId);
                            if (!prevCfg || !nextCfg) continue;
                            const prevWasEligible = _isFrameHostedBarEligible(prevCfg);
                            const nextIsEligible = _isFrameHostedBarEligible(nextCfg);
                            if (!prevWasEligible || nextIsEligible) continue;
                            // Deixou de ser Frame-hospedada: restaurar valores originais,
                            // respeitando alterações explícitas da transação, e remover backup.
                            const backup = candidate.frameStyleBackups?.[barId];
                            if (backup) {
                                // Construir updates apenas com as chaves realmente modificadas
                                // conforme contrato transacional (barConfigChangedKeys).
                                const changedKeys = transaction.barConfigChangedKeys?.[barId] || [];
                                const updates = {};
                                for (const k of changedKeys) {
                                    if (incoming[barId]?.[k] !== undefined)
                                        updates[k] = incoming[barId][k];
                                }
                                const restored = _restoreBarStyleBackup(nextCfg, backup, updates);
                                candidate.bars = candidate.bars.map(c => (c && c.id === barId ? restored : c));
                            }
                            const nextBackups = JSON.parse(JSON.stringify(candidate.frameStyleBackups || {}));
                            delete nextBackups[barId];
                            candidate.frameStyleBackups = nextBackups;
                            backupsChanged = true;
                        }
                    }
                }
            }

            // 5. Apply frame style backups if provided
            if (transaction.frameStyleBackups) {
                candidate.frameStyleBackups = deepClone(transaction.frameStyleBackups);
                backupsChanged = true;
            }

            // 6. Reconcile frame styles on candidate (connected mode sanitization/backups)
            const wasConnectedMode = originalState.frame.enabled && originalState.frame.mode === "connected";
            const willBeConnectedMode = candidate.frame.enabled && candidate.frame.mode === "connected";

            if (!willBeConnectedMode) {
                // Frame disabled or separate mode - restore backups for Frame-hosted bars
                if (candidate.frameStyleBackups && Object.keys(candidate.frameStyleBackups).length > 0) {
                    candidate.bars = candidate.bars.map(cfg => {
                        if (!cfg || !cfg.id) return cfg;
                        const backup = candidate.frameStyleBackups[cfg.id];
                        if (!backup) return cfg;
                        const restored = Object.assign({}, cfg);
                        for (const key in backup) {
                            restored[key] = backup[key];
                        }
                        return restored;
                    });
                    candidate.frameStyleBackups = ({});
                    backupsChanged = true;
                    barsChanged = true;
                }
            } else if (willBeConnectedMode && !wasConnectedMode) {
                // Transitioning INTO connected mode - capture backups only for Frame-hosted bars
                const backups = ({});
                for (const cfg of candidate.bars) {
                    if (_isFrameHostedBarEligible(cfg) && cfg.id) {
                        backups[cfg.id] = {
                            shadowIntensity: cfg.shadowIntensity ?? 0,
                            squareCorners: cfg.squareCorners ?? false,
                            attachToScreenEdge: cfg.attachToScreenEdge ?? false,
                            gothCornersEnabled: cfg.gothCornersEnabled ?? false,
                            borderEnabled: cfg.borderEnabled ?? false
                        };
                    }
                }
                candidate.frameStyleBackups = backups;
                backupsChanged = true;
            }

            // Sanitize bar configs for connected frame (if in connected mode)
            if (willBeConnectedMode) {
                const sanitized = _sanitizeBarConfigsForConnectedFrameStatic({ frame: candidate.frame, bars: candidate.bars });
                if (sanitized.changed) {
                    candidate.bars = sanitized.configs;
                    barsChanged = true;
                }
            }

            // Reconcilia o estado efetivo de frame.enabled com base na preferência do
            // usuário (keepEnabledWithoutDemand) e na demanda estrutural. Isso garante
            // que uma transação não deixe a infraestrutura ligada indevidamente nem a
            // desligue enquanto houver demanda estrutural.
            _reconcileFrameEnabled(candidate);

            // 7. COMPARE BEFORE PUBLISHING - detect what actually changed
            const changedKeys = [];
            if (frameChanged || !deepEqual(candidate.frame, originalState.frame))
                changedKeys.push("frameConfig");
            if (barsChanged || !deepEqual(candidate.bars, originalState.bars))
                changedKeys.push("barConfigs");
            if (backupsChanged || !deepEqual(candidate.frameStyleBackups, originalState.frameStyleBackups))
                changedKeys.push("frameStyleBackups");

            // Reject bad identities before writing any file or publishing a transaction.
            const names = candidate.bars.map(bar => bar.name?.trim());
            if (!candidate.bars.some(bar => bar.id === "default") || names.some(name => !name)
                || new Set(names).size !== names.length)
                throw new Error("Invalid bar names or missing default bar");
            candidate.bars.forEach((bar, index) => bar.name = names[index]);
            if (!BarSettings.save(candidate))
                throw new Error("Cannot persist TopBar transaction");
            _publishTopBarState(candidate);

            // 9. Update compositor layout if frame config actually changed
            if (candidate.frame.enabled !== originalState.frame.enabled || 
                candidate.frame.mode !== originalState.frame.mode) {
                updateFrameCompositorLayout();
            }

            // 10. Force save settings (atomic write)
            saveSettings();

            return {
                success: true,
                changedKeys: changedKeys,
                consequences: []
            };
        } catch (e) {
            return {
                success: false,
                error: e.message,
                rolledBack: false
            };
        }
    }

    function rollbackTransaction(originalState) {
        try {
            // Restore the entire aggregated state from snapshot
            if (originalState) {
                _publishTopBarState(deepClone(originalState));
            }
            saveSettings();
            return { success: true };
        } catch (e) {
            return {
                success: false,
                error: e.message
            };
        }
    }

    function resolveIconTheme() {
        if (iconThemePerMode && typeof SessionData !== "undefined" && SessionData.isLightMode)
            return iconThemeLight;
        return iconThemeDark;
    }

    function applyStoredIconTheme() {
        updateGtkIconTheme();
        updateQtIconTheme();
        updateCosmicIconTheme();
    }

    function setIconThemeUnmanaged() {
        iconThemePerMode = false;
        iconThemeDark = "System Default";
        iconThemeLight = "System Default";
        SessionData.lastAppliedIconTheme = "";
        SessionData.saveSettings();
        saveSettings();
    }

    function checkIconThemeDrift() {
        if (isGreeterMode)
            return;
        if (resolveIconTheme() === "System Default")
            return;
        if (!SessionData.lastAppliedIconTheme)
            return;
        const script = GSettings.getCmd("org.gnome.desktop.interface", "icon-theme");

        Proc.runCommand("iconThemeDriftCheck", ["sh", "-c", script], (output, exitCode) => {
            const platform = (output || "").trim();
            if (!platform)
                return;
            if (platform === SessionData.lastAppliedIconTheme || platform === root.iconThemeDark || platform === root.iconThemeLight)
                return;
            root.setIconThemeUnmanaged();
            ToastService.showWarning(I18n.tr("Icon theme changed outside DMS; switched to System Default", "shown when an external tool overrides the icon theme DMS applied"));
        });
    }

    Connections {
        target: typeof SessionData !== "undefined" ? SessionData : null
        function onIsLightModeChanged() {
            if (!SessionData.isSwitchingMode)
                return;
            if (!root.iconThemePerMode)
                return;
            if (root.iconThemeLight === root.iconThemeDark)
                return;
            root.applyStoredIconTheme();
            root.saveSettings();
        }
    }

    function cosmicIntegrationAvailable() {
        const desktop = (Quickshell.env("XDG_CURRENT_DESKTOP") || "").toUpperCase();
        return desktop.includes("COSMIC");
    }

    function updateCosmicIconTheme() {
        if (!cosmicIntegrationAvailable())
            return;
        const resolved = resolveIconTheme();
        let cosmicThemeName = (resolved === "System Default") ? systemDefaultIconTheme : resolved;
        if (!cosmicThemeName || cosmicThemeName === "System Default") {
            const detectScript = GSettings.getCmd("org.gnome.desktop.interface", "icon-theme");

            Proc.runCommand("detectCosmicIconTheme", ["sh", "-c", detectScript], (output, exitCode) => {
                if (exitCode !== 0)
                    return;
                const detected = (output || "").trim();
                if (!detected || detected === "System Default")
                    return;
                const detectedEscaped = detected.replace(/'/g, "'\\''");
                const writeScript = `mkdir -p ${_configDir}/cosmic/com.system76.CosmicTk/v1
                printf '"%s"\\n' '${detectedEscaped}' > ${_configDir}/cosmic/com.system76.CosmicTk/v1/icon_theme 2>/dev/null || true`;
                Quickshell.execDetached(["sh", "-lc", writeScript]);
            });
            return;
        }

        const cosmicThemeNameEscaped = cosmicThemeName.replace(/'/g, "'\\''");
        const script = `mkdir -p ${_configDir}/cosmic/com.system76.CosmicTk/v1
        printf '"%s"\\n' '${cosmicThemeNameEscaped}' > ${_configDir}/cosmic/com.system76.CosmicTk/v1/icon_theme 2>/dev/null || true`;
        Quickshell.execDetached(["sh", "-lc", script]);
    }

    function updateCosmicThemeMode(isLightMode) {
        if (!cosmicIntegrationAvailable())
            return;
        const isDark = isLightMode ? "false" : "true";
        const script = `mkdir -p ${_configDir}/cosmic/com.system76.CosmicTheme.Mode/v1
        printf '%s\\n' ${isDark} > ${_configDir}/cosmic/com.system76.CosmicTheme.Mode/v1/is_dark 2>/dev/null || true`;
        Quickshell.execDetached(["sh", "-lc", script]);
    }

    function updateGtkIconTheme() {
        const resolved = resolveIconTheme();
        const gtkThemeName = (resolved === "System Default") ? systemDefaultIconTheme : resolved;
        if (gtkThemeName === "System Default" || gtkThemeName === "")
            return;
        SessionData.lastAppliedIconTheme = gtkThemeName;
        SessionData.saveSettings();
        if (typeof DMSService !== "undefined" && DMSService.apiVersion >= 3 && typeof PortalService !== "undefined") {
            PortalService.setSystemIconTheme(gtkThemeName);
        }

        const configScript = `mkdir -p ${_configDir}/gtk-3.0 ${_configDir}/gtk-4.0

        for config_dir in ${_configDir}/gtk-3.0 ${_configDir}/gtk-4.0; do
        settings_file="$config_dir/settings.ini"
        [ -f "$settings_file" ] && [ ! -w "$settings_file" ] && continue
        if [ -f "$settings_file" ]; then
        if grep -q "^gtk-icon-theme-name=" "$settings_file"; then
        sed -i 's/^gtk-icon-theme-name=.*/gtk-icon-theme-name=${gtkThemeName}/' "$settings_file"
        else
        if grep -q "\\[Settings\\]" "$settings_file"; then
        sed -i '/\\[Settings\\]/a gtk-icon-theme-name=${gtkThemeName}' "$settings_file"
        else
        echo -e '\\n[Settings]\\ngtk-icon-theme-name=${gtkThemeName}' >> "$settings_file"
        fi
        fi
        else
        echo -e '[Settings]\\ngtk-icon-theme-name=${gtkThemeName}' > "$settings_file"
        fi
        done

        ${GSettings.setCmd("org.gnome.desktop.interface", "icon-theme", gtkThemeName)} || true

        pkill -HUP -f 'gtk' 2>/dev/null || true`;

        Quickshell.execDetached(["sh", "-lc", configScript]);
    }

    function updateQtIconTheme() {
        const resolved = resolveIconTheme();
        const qtThemeName = (resolved === "System Default") ? "" : resolved;
        if (!qtThemeName)
            return;
        const home = _homeUrl.replace("file://", "").replace(/'/g, "'\\''");
        const qtThemeNameEscaped = qtThemeName.replace(/'/g, "'\\''");

        const script = `mkdir -p ${_configDir}/qt5ct ${_configDir}/qt6ct ${_configDir}/environment.d 2>/dev/null || true
        update_qt_icon_theme() {
        local config_file="$1"
        local theme_name="$2"
        if [ -f "$config_file" ]; then
        if grep -q "^\\[Appearance\\]" "$config_file"; then
        if grep -q "^icon_theme=" "$config_file"; then
        sed -i "s/^icon_theme=.*/icon_theme=$theme_name/" "$config_file"
        else
        sed -i "/^\\[Appearance\\]/a icon_theme=$theme_name" "$config_file"
        fi
        else
        printf "\\n[Appearance]\\nicon_theme=%s\\n" "$theme_name" >> "$config_file"
        fi
        else
        printf "[Appearance]\\nicon_theme=%s\\n" "$theme_name" > "$config_file"
        fi
        }
        update_qt_icon_theme ${_configDir}/qt5ct/qt5ct.conf '${qtThemeNameEscaped}'
        update_qt_icon_theme ${_configDir}/qt6ct/qt6ct.conf '${qtThemeNameEscaped}'`;

        Quickshell.execDetached(["sh", "-lc", script]);

        if (!qtengineActive || !runDmsMatugenTemplates || !matugenTemplateQtengine)
            return;
        Proc.runCommand("updateQtengineIconTheme", [Proc.dmsBin, "matugen", "qtengine", "--icon-theme", qtThemeName], () => {});
    }

    function scheduleAuthApply() {
        if (isGreeterMode)
            return;
        Qt.callLater(() => {
            Processes.setSettingsRoot(root);
            Processes.scheduleAuthApply();
        });
    }

    function scheduleGreeterAutoLoginSync() {
        if (isGreeterMode)
            return;
        Qt.callLater(() => {
            Processes.setSettingsRoot(root);
            Processes.scheduleGreeterAutoLoginSync();
        });
    }

    function markGreeterSyncPending(who, key, oldValue) {
        if (isGreeterMode)
            return;
        if (!(key in SessionData.greeterSyncBaseline)) {
            var baseline = Object.assign({}, SessionData.greeterSyncBaseline);
            baseline[key] = oldValue;
            SessionData.greeterSyncBaseline = baseline;
        }
        SessionData.greeterSyncPending = true;
        SessionData.saveSettings();
    }

    function clearGreeterSyncPending() {
        SessionData.greeterSyncBaseline = {};
        SessionData.greeterSyncPending = false;
        SessionData.saveSettings();
    }

    function revertGreeterSyncPending() {
        for (var key in SessionData.greeterSyncBaseline) {
            root[key] = SessionData.greeterSyncBaseline[key];
        }
        SessionData.greeterSyncBaseline = {};
        SessionData.greeterSyncPending = false;
        SessionData.saveSettings();
        saveSettings();
    }

    readonly property var _hooks: ({
            "applyStoredTheme": applyStoredTheme,
            "regenSystemThemes": regenSystemThemes,
            "updateCompositorLayout": updateCompositorLayout,
            "updateCompositorInput": updateCompositorInput,
            "applyStoredIconTheme": applyStoredIconTheme,
            "updateBarConfigs": updateBarConfigs,
            "updateCompositorCursor": updateCompositorCursor,
            "scheduleAuthApply": scheduleAuthApply,
            "scheduleGreeterAutoLoginSync": scheduleGreeterAutoLoginSync,
            "markGreeterSyncPending": markGreeterSyncPending,
            "pushThemeConfig": pushThemeConfig,
            "updateCompositorLayoutAndTheme": function(root, key, oldValue) {
                updateCompositorLayout(root, key, oldValue);
                pushThemeConfig(root, key, oldValue);
            }
        })

    // Frame-related keys that should mutate the aggregate state
    readonly property var _frameKeys: [
        "frameEnabled", "frameMode", "frameRounding", "frameThickness",
        "frameBarSize", "frameOpacity", "frameColor", "frameBarInsetPadding",
        "frameBlurEnabled", "frameCloseGaps", "frameLauncherEmergeSide",
        "frameLauncherArcExtender", "frameLauncherEdgeHover", "frameShowOnOverview",
        "frameScreenPreferences", "barInsetPaddingShared",
        "barInsetPaddingSyncAll"
    ]

    function set(key, value) {
        if (Spec.isControlCenterKey(key)) {
            const saved = controlCenterStore.update({ [key]: value });
            if (key === "controlCenterTileColorMode")
                pushThemeConfig();
            return saved;
        }
        if (Spec.isInterfaceKey(key))
            return interfaceStore.set(key, value);

        // Handle frame-related keys by mutating the aggregate state
        if (_frameKeys.indexOf(key) >= 0) {
            const candidate = deepClone(_appliedTopBarState);
            candidate.revision = (candidate.revision ?? 0) + 1;

            // Map legacy key to aggregate frame property
            const frameKeyMap = {
                "frameEnabled": "enabled",
                "frameMode": "mode",
                "frameRounding": "rounding",
                "frameThickness": "thickness",
                "frameBarSize": "barSize",
                "frameOpacity": "opacity",
                "frameColor": "color",
                "frameBarInsetPadding": "barInsetPadding",
                "frameBlurEnabled": "blurEnabled",
                "frameCloseGaps": "closeGaps",
                "frameLauncherEmergeSide": "launcherEmergeSide",
                "frameLauncherArcExtender": "launcherArcExtender",
                "frameLauncherEdgeHover": "launcherEdgeHover",
                "frameShowOnOverview": "showOnOverview",
                "frameScreenPreferences": "screenPreferences",
                "barInsetPaddingShared": "barInsetPaddingShared",
                "barInsetPaddingSyncAll": "barInsetPaddingSyncAll"
            };

            const frameProp = frameKeyMap[key];
            if (frameProp) {
                if (key === "frameEnabled") {
                    // frame.enabled é um estado efetivo derivado. A preferência
                    // explícita do usuário é armazenada em keepEnabledWithoutDemand.
                    // O estado efetivo é reconciliado abaixo, após aplicar todas as
                    // alterações ao candidato.
                    candidate.frame.keepEnabledWithoutDemand = value;
                } else {
                    candidate.frame[frameProp] = value;
                }

                // If enabling frame, clear islands
                if (key === "frameEnabled" && value === true) {
                    candidate.bars = candidate.bars.map(cfg => {
                        if (cfg && cfg.island === true) {
                            const c = Object.assign({}, cfg);
                            delete c.island;
                            return c;
                        }
                        return cfg;
                    });
                }

                _reconcileFrameEnabled(candidate);
                _publishTopBarState(candidate);

                // Reconcile frame style backups when frame enabling/mode changes
                // affect connected-mode state (capture or restore as needed).
                if (key === "frameEnabled" || key === "frameMode") {
                    _reconcileConnectedFrameBarStyles();
                }

                // Run hooks for compat (theme, compositor, etc.)
                if (_applyHooksDuringLoad) {
                    const hookName = Spec.SPEC[key]?.onChange;
                    if (hookName && _hooks[hookName]) {
                        _hooks[hookName](root, key, _appliedTopBarState.frame[frameProp]);
                    }
                }
                saveSettings();
                return;
            }
        }

        // Non-frame keys: use original Spec.set mechanism (writes to legacy props for compat)
        // Skip hooks during initial load
        if (!_applyHooksDuringLoad) {
            if (!(key in Spec.SPEC)) return;
            if (value === undefined || value === null) value = SpecUtil.cloneDef(Spec.SPEC[key].def);
            root[key] = value;
            saveSettings();
        } else {
            Spec.set(root, key, value, saveSettings, _hooks);
        }
    }

    // Frame mode hosts bars inside the frame surface, which has nowhere to put an island.
    function clearIslandBars() {
        if (!_appliedTopBarState) return;
        const candidate = deepClone(_appliedTopBarState);
        candidate.revision = (candidate.revision ?? 0) + 1;
        let changed = false;
        candidate.bars = candidate.bars.map(cfg => {
            if (cfg && cfg.island === true) {
                const c = Object.assign({}, cfg);
                delete c.island;
                changed = true;
                return c;
            }
            return cfg;
        });
        if (changed) {
            _publishTopBarState(candidate);
            saveSettings();
        }
    }

    readonly property string _frameSettingsPath: _configDir + "/dms/frame_settings.json"

    // Migrate legacy frame_settings.json to settings.json (FrameSettings singleton removed)
    function _migrateFrameSettings() {
        try {
            const fv = _frameSettingsFile;
            const txt = fv.text();
            if (!txt || !txt.trim())
                return;
            const frameObj = JSON.parse(txt);
            if (!frameObj || typeof frameObj !== "object")
                return;

            // Check if settings.json already has frame settings
            const settingsTxt = settingsFile.text();
            let settingsObj = {};
            if (settingsTxt && settingsTxt.trim()) {
                settingsObj = JSON.parse(settingsTxt);
            }

            // Migrate frame settings to main settings object, merging with existing values
            const frameKeys = [
                "frameEnabled", "frameThickness", "barInsetPaddingShared", "barInsetPaddingSyncAll",
                "frameBarInsetPadding", "frameRounding", "frameColor", "frameOpacity",
                "frameScreenPreferences", "frameBarSize", "frameShowOnOverview",
                "frameBlurEnabled", "frameCloseGaps", "frameLauncherEmergeSide",
                "frameLauncherArcExtender", "frameLauncherEdgeHover", "frameMode",
                "connectedFrameBarStyleBackups"
            ];

            let migrated = false;
            for (const key of frameKeys) {
                if (frameObj[key] !== undefined && settingsObj[key] === undefined) {
                    settingsObj[key] = frameObj[key];
                    migrated = true;
                }
            }

            if (migrated) {
                log.info("Migrated frame settings from frame_settings.json to settings.json");
                // Update settingsFile with merged settings
                settingsFile.setText(JSON.stringify(settingsObj, null, 2));
                // Preserve the legacy file as a fallback.
            }
        } catch (e) {
            // File not found or other error - not a critical failure
            if (e.message && e.message.includes("ENOENT")) {
                return; // File doesn't exist, nothing to migrate
            }
            log.warn("Failed to migrate frame_settings.json:", e.message);
        }
    }

    FileView {
        id: _frameSettingsFile
        path: root._frameSettingsPath
        printErrors: false
        preload: false
        blockLoading: true
        blockWrites: true
        atomicWrites: true
    }

    function loadSettings() {
        _loading = true;
        _parseError = false;
        _hasUnsavedChanges = false;
        _pendingMigration = null;
        _themeApplied = false;

        // Migrate legacy frame_settings.json to settings.json (FrameSettings singleton removed)
        _migrateFrameSettings();

        try {
            const txt = settingsFile.text();
            let obj = (txt && txt.trim()) ? JSON.parse(txt) : null;

            if (!settingsFile.loaded && !_settingsFileMissing)
                throw new Error("Cannot read settings.json");
            if (obj !== null && (typeof obj !== "object" || Array.isArray(obj)))
                throw new Error("Invalid settings object");
            const oldVersion = obj?.configVersion ?? 0;
            const legacyPins = oldVersion < 13 ? Store.extractPins(obj) : null;
            const sessionPayload = oldVersion < 15 ? Store.extractSessionPayload(obj) : null;
            const cachePayload = oldVersion < 15 ? Store.extractCachePayload(obj) : null;
            if (oldVersion < settingsConfigVersion) {
                const migrated = Store.migrateToVersion(obj, settingsConfigVersion);
                if (migrated) {
                    _pendingMigration = migrated;
                    obj = migrated;
                }
            }
            if (legacyPins)
                Qt.callLater(() => CacheData.migratePins(legacyPins));
            if (cachePayload)
                Qt.callLater(() => CacheData.migrateUsageHistories(cachePayload));
            if (sessionPayload) {
                Qt.callLater(() => {
                    SessionData.importFromSettings(sessionPayload);
                    _mergeSessionState();
                });
            }

            if (obj?.lockScreenActiveMonitor !== undefined) {
                var oldVal = obj.lockScreenActiveMonitor;
                if (oldVal && oldVal !== "all") {
                    if (!obj.screenPreferences)
                        obj.screenPreferences = {};
                    if (obj.screenPreferences.lockScreen === undefined) {
                        obj.screenPreferences.lockScreen = [oldVal];
                    }
                }
                delete obj.lockScreenActiveMonitor;
            }

            if (obj?.use24HourClock !== undefined && obj?.clockFormat === undefined) {
                obj.clockFormat = obj.use24HourClock ? "24h" : "12h";
                delete obj.use24HourClock;
            }

            // Parse with hooks disabled during initial load
            _applyHooksDuringLoad = false;
            controlCenterStore.load(obj, settingsFile.loaded || _settingsFileMissing);
            interfaceStore.load(obj, settingsFile.loaded || _settingsFileMissing);
            _legacyBarSettings = { barConfigs: obj?.barConfigs, connectedFrameBarStyleBackups: obj?.connectedFrameBarStyleBackups };
            const settings = BarSettings.load(obj ?? {}, true);
            Store.parse(root, Object.assign({ barConfigs: [] }, settings));

            // Normalize special properties after parse
            _ensureMainBar();
            _normalizeBarConfigs();
            _normalizeColors();
            if (BarSettings.save(_appliedTopBarState) && _pendingMigration) {
                delete _pendingMigration.barConfigs;
                delete _pendingMigration.connectedFrameBarStyleBackups;
            }

            // Apply all post-load hooks in correct order
            _applyPostLoadHooks();

            _checkSettingsWritable();
            _hasLoaded = true;
        } catch (e) {
            _parseError = true;
            controlCenterStore.load(null, false);
            interfaceStore.load(null, false);
            // A broken general file must not hide previously migrated bars.
            if (!_appliedTopBarState) {
                const saved = BarSettings.load({}, false);
                Store.parse(root, Object.assign({ barConfigs: [] }, saved));
                _ensureMainBar();
                _normalizeBarConfigs();
            }
            const msg = e.message;
            log.error("Failed to parse settings.json - file will not be overwritten. Error:", msg);
            Qt.callLater(() => ToastService.showError(I18n.tr("Failed to parse %1").arg("settings.json"), msg));
            applyStoredTheme();
        } finally {
            _loading = false;
            _applyHooksDuringLoad = true;
        }
        loadPluginSettings();
        Qt.callLater(() => _reconcileConnectedFrameBarStyles());
    }

    function workspaceSettingsFor(config) {
        const values = {};
        for (const key of Spec.WORKSPACE_KEYS) {
            const spec = Spec.SPEC[key];
            const raw = config?.workspaces?.[key] ?? root[key] ?? spec.def;
            const value = spec.coerce ? spec.coerce(raw) : raw;
            values[key] = typeof value === typeof spec.def ? value : spec.def;
        }
        return values;
    }

    function availableBarName(preferred, bars = barConfigs) {
        const base = typeof preferred === "string" && preferred.trim() ? preferred.trim() : "Bar";
        let name = base;
        for (let suffix = 2; bars.some(bar => bar.name === name); suffix++)
            name = base + " " + suffix;
        return name;
    }

    function validBarName(id, name) {
        return typeof name === "string" && name.trim().length > 0
            && !barConfigs.some(bar => bar.id !== id && bar.name === name.trim());
    }

    function setBarEnabled(id, enabled) {
        return updateBarConfig(id, enabled ? { enabled: true, visible: true } : { enabled: false });
    }

    // Normalize barConfigs widget arrays - ensure they have valid structure
    // Lists.update() handles both string and object formats, so we preserve objects
    // but ensure they have at least an 'id' property
    function _normalizeBarConfigs() {
        if (!_appliedTopBarState || !Array.isArray(_appliedTopBarState.bars))
            return;
        const candidate = deepClone(_appliedTopBarState);
        const bars = candidate.bars;
        for (let i = 0; i < bars.length; i++) {
            const cfg = bars[i];
            if (!BarSettings.validId(cfg.id) || bars.slice(0, i).some(b => b.id === cfg.id)) {
                let suffix = i + 1;
                while (bars.some(b => b.id === "bar" + suffix))
                    suffix++;
                cfg.id = "bar" + suffix;
            }
            cfg.name = availableBarName(cfg.name, bars.slice(0, i));
            cfg.workspaces = workspaceSettingsFor(cfg);
            cfg.enabled = cfg.enabled ?? true;
            cfg.visible = cfg.visible ?? true;
            // Normalize leftWidgets, centerWidgets, rightWidgets
            ["leftWidgets", "centerWidgets", "rightWidgets"].forEach(key => {
                if (!Array.isArray(cfg[key])) {
                    cfg[key] = [];
                } else {
                    cfg[key] = cfg[key].map(w => {
                        if (typeof w === "string")
                            return w; // Keep string format
                        if (w && typeof w === "object" && w.id)
                            return w; // Keep object format with all properties
                        return null; // Invalid entry
                    }).filter(w => w !== null);
                }
            });
        }
        _publishTopBarState(candidate);
    }

    // Ensure the canonical Main Bar (id: "default") always exists in barConfigs.
    // Idempotent: safe to call repeatedly; never duplicates, overwrites, or removes bars.
    // Case A: Main Bar already exists -> preserve exactly, no changes, no save.
    // Case B: Main Bar missing, no/additional bars -> add canonical Main Bar, persist.
    // Case D: Main Bar exists but disabled -> preserve enabled: false, no reactivation.
    function _ensureMainBar() {
        if (!_appliedTopBarState || !Array.isArray(_appliedTopBarState.bars))
            return;

        // If the Main Bar already exists, preserve it exactly and do nothing
        const hasMainBar = _appliedTopBarState.bars.some(
            cfg => cfg && typeof cfg === "object" && cfg.id === "default"
        );
        if (hasMainBar)
            return;

        const candidate = deepClone(_appliedTopBarState);
        candidate.bars.push(deepClone(Spec.SPEC.barConfigs.def[0]));
        _publishTopBarState(candidate);
    }

    // Normalize color properties from Qt color objects to hex strings
    function _normalizeColors() {
        const colorProps = [
            "desktopClockCustomColor",
            "systemMonitorCustomColor",
            "widgetBackgroundCustomColor",
            "m3ElevationCustomColor",
            "blurBorderCustomColor",
            "frameColor",
            "shadowCustomColor",
            "workspaceFocusedCustomColor",
            "workspaceOccupiedCustomColor",
            "workspaceUnfocusedCustomColor",
            "workspaceUrgentCustomColor",
            "workspaceFocusedBorderCustomColor",
            "workspaceUnfocusedMonitorFocusedCustomColor",
            "workspaceUnfocusedMonitorOccupiedCustomColor",
            "workspaceUnfocusedMonitorUnfocusedCustomColor",
            "workspaceUnfocusedMonitorUrgentCustomColor",
            "workspaceUnfocusedMonitorBorderCustomColor",
            "dockBorderColor",
            "widgetOutlineColor",
            "borderColor",
            "launcherLogoColorOverride",
            "dockLauncherLogoColorOverride"
        ];
        for (const prop of colorProps) {
            const val = root[prop];
            if (val && typeof val === "object" && val.r !== undefined && val.g !== undefined && val.b !== undefined) {
                // Qt color object -> hex string
                const r = Math.round((val.r || 0) * 255);
                const g = Math.round((val.g || 0) * 255);
                const b = Math.round((val.b || 0) * 255);
                const a = val.a !== undefined ? Math.round((val.a || 1) * 255) : 255;
                const hex = a === 255
                    ? "#" + [r, g, b].map(v => v.toString(16).padStart(2, "0")).join("")
                    : "#" + [r, g, b, a].map(v => v.toString(16).padStart(2, "0")).join("");
                
                // Special handling for frameColor - update aggregate state
                if (prop === "frameColor" && _appliedTopBarState) {
                    const candidate = deepClone(_appliedTopBarState);
                    candidate.revision = (candidate.revision ?? 0) + 1;
                    candidate.frame.color = hex;
                    _publishTopBarState(candidate);
                } else {
                    root[prop] = hex;
                }
            }
        }

        // Also normalize nested colors in barConfigs
        if (_appliedTopBarState && Array.isArray(_appliedTopBarState.bars)) {
            const nestedColorProps = [
                "shadowCustomColor",
                "borderColor",
                "widgetOutlineColor",
                "dockBorderColor",
                "launcherLogoColorOverride",
                "dockLauncherLogoColorOverride"
            ];
            let changed = false;
            const bars = _appliedTopBarState.bars;
            for (const cfg of bars) {
                if (!cfg) continue;
                for (const prop of nestedColorProps) {
                    const val = cfg[prop];
                    if (val && typeof val === "object" && val.r !== undefined && val.g !== undefined && val.b !== undefined) {
                        const r = Math.round((val.r || 0) * 255);
                        const g = Math.round((val.g || 0) * 255);
                        const b = Math.round((val.b || 0) * 255);
                        const a = val.a !== undefined ? Math.round((val.a || 1) * 255) : 255;
                        cfg[prop] = a === 255
                            ? "#" + [r, g, b].map(v => v.toString(16).padStart(2, "0")).join("")
                            : "#" + [r, g, b, a].map(v => v.toString(16).padStart(2, "0")).join("");
                        changed = true;
                    }
                }
            }
            if (changed) {
                // Bars were mutated in place (they're from aggregate), so just publish
                const candidate = deepClone(_appliedTopBarState);
                candidate.revision = (candidate.revision ?? 0) + 1;
                _publishTopBarState(candidate);
            }
        }
    }

    // Apply all hooks that should run after settings are loaded
    function _applyPostLoadHooks() {
        // Theme-related hooks (applyStoredTheme internally calls pushThemeConfig)
        applyStoredTheme();

        // Frame/layout hooks
        updateCompositorLayout();

        // Cursor hooks
        updateCompositorCursor();

        // Icon theme hooks
        applyStoredIconTheme();

        // Bar configs hook
        updateBarConfigs();

        // Auth hooks
        scheduleAuthApply();
        scheduleGreeterAutoLoginSync();

        // Check icon theme drift after theme is applied
        Qt.callLater(checkIconThemeDrift);
    }

    property var _pendingMigration: null

    function _mergeSessionState() {
        if (!_hasLoaded || !SessionData._hasLoaded)
            return;

        const pluginState = SessionData.builtInPluginState || {};
        if (Object.keys(pluginState).length > 0) {
            const updated = JSON.parse(JSON.stringify(builtInPluginSettings));
            for (const id in pluginState) {
                updated[id] = pluginState[id];
            }
            builtInPluginSettings = updated;
        }
    }

    Connections {
        target: SessionData

        function onLoaded() {
            root._mergeSessionState();
        }
    }

    function _checkSettingsWritable() {
        settingsWritableCheckProcess.running = true;
    }

    function _onWritableCheckComplete(writable) {
        const wasReadOnly = _isReadOnly;
        _isReadOnly = !writable;
        if (_isReadOnly) {
            _hasUnsavedChanges = _checkForUnsavedChanges();
            if (!wasReadOnly)
                log.info("settings.json is now read-only");
        } else {
            _loadedSettingsSnapshot = JSON.stringify(Store.toJson(root));
            _hasUnsavedChanges = false;
            if (wasReadOnly)
                log.info("settings.json is now writable");
            if (_pendingMigration)
                settingsFile.setText(JSON.stringify(_pendingMigration, null, 2));
        }
        _pendingMigration = null;
    }

    function _checkForUnsavedChanges() {
        if (!_hasLoaded || !_loadedSettingsSnapshot)
            return false;
        const current = JSON.stringify(Store.toJson(root));
        return current !== _loadedSettingsSnapshot;
    }

    function getCurrentSettingsJson() {
        return JSON.stringify(Store.toJson(root, interfaceStore.values), null, 2);
    }

    function _resetPluginSettings() {
        _pluginParseError = false;
        pluginSettings = {};
    }

    function _pluginSettingsErrorCode(error) {
        if (typeof error === "number")
            return error;
        if (error && typeof error === "object") {
            if (typeof error.code === "number")
                return error.code;
            if (typeof error.errno === "number")
                return error.errno;
        }

        const msg = String(error || "").trim();
        if (/^\d+$/.test(msg))
            return Number(msg);

        return -1;
    }

    function _isMissingPluginSettingsError(error) {
        if (_pluginSettingsErrorCode(error) === 2)
            return true;

        const msg = String(error || "").toLowerCase();
        return msg.indexOf("file does not exist") !== -1 || msg.indexOf("no such file") !== -1 || msg.indexOf("enoent") !== -1;
    }

    function loadPluginSettings() {
        try {
            parsePluginSettings(pluginSettingsFile.text());
        } catch (e) {
            const msg = e.message || String(e);
            if (!_isMissingPluginSettingsError(e))
                log.warn("Failed to load plugin_settings.json. Error:", msg);
            _resetPluginSettings();
        }
    }

    function parsePluginSettings(content) {
        _pluginSettingsLoading = true;
        _pluginParseError = false;
        try {
            if (content && content.trim()) {
                pluginSettings = JSON.parse(content);
            } else {
                pluginSettings = {};
            }
        } catch (e) {
            _pluginParseError = true;
            const msg = e.message;
            log.error("Failed to parse plugin_settings.json - file will not be overwritten. Error:", msg);
            Qt.callLater(() => ToastService.showError(I18n.tr("Failed to parse %1").arg("plugin_settings.json"), msg));
            pluginSettings = {};
        } finally {
            _pluginSettingsLoading = false;
        }
    }

    function saveSettings() {
        if (_loading || _parseError || !_hasLoaded)
            return;
        const saved = BarSettings.save(_appliedTopBarState);
        const general = Store.toJson(root);
        if (!saved && !BarSettings.initialized)
            Object.assign(general, _legacyBarSettings);
        const json = JSON.stringify(general, null, 2);
        if (json === settingsFile.text())
            return;
        _selfWrite = true;
        settingsFile.setText(json);
        if (_isReadOnly)
            _checkSettingsWritable();
    }

    function savePluginSettings() {
        if (_pluginSettingsLoading || _pluginParseError)
            return;
        pluginSettingsFile.setText(JSON.stringify(pluginSettings, null, 2));
    }

    function _connectedFrameBarStyleSnapshot(config) {
        return {
            "shadowIntensity": config?.shadowIntensity ?? 0,
            "squareCorners": config?.squareCorners ?? false,
            "attachToScreenEdge": config?.attachToScreenEdge ?? false,
            "gothCornersEnabled": config?.gothCornersEnabled ?? false,
            "borderEnabled": config?.borderEnabled ?? false
        };
    }

    // Restaura as propriedades de estilo do backup na configuração candidata.
    // Propriedades explicitamente informadas em `updates` prevalecem sobre o backup.
    // Uma propriedade ausente no candidato É restaurada do backup (não é ignorada),
    // pois consumidores usam `??` com padrão; ausência não é um valor válido.
    function _restoreBarStyleBackup(barConfig, backup, updates) {
        if (!backup) return barConfig;
        const restored = Object.assign({}, barConfig);
        for (const key in backup) {
            if (restored[key] === backup[key])
                continue;
            // Um valor explicitamente informado na mesma operação prevalece sobre o backup antigo.
            if (updates && updates[key] !== undefined)
                continue;
            restored[key] = backup[key];
        }
        return restored;
    }

    function _hasConnectedFrameBarStyleBackups() {
        return _appliedTopBarState?.frameStyleBackups && Object.keys(_appliedTopBarState.frameStyleBackups).length > 0;
    }

    function _captureConnectedFrameBarStyleBackups(configs, overwriteExisting) {
        if (!Array.isArray(configs) || !_appliedTopBarState)
            return;

        const nextBackups = JSON.parse(JSON.stringify(_appliedTopBarState.frameStyleBackups || {}));
        const validIds = {};
        let changed = false;

        for (let i = 0; i < configs.length; i++) {
            const config = configs[i];
            if (!config?.id)
                continue;
            validIds[config.id] = true;

            if (!overwriteExisting && nextBackups[config.id] !== undefined)
                continue;

            const snapshot = _connectedFrameBarStyleSnapshot(config);
            if (JSON.stringify(nextBackups[config.id]) !== JSON.stringify(snapshot)) {
                nextBackups[config.id] = snapshot;
                changed = true;
            }
        }

        if (overwriteExisting) {
            for (const barId in nextBackups) {
                if (validIds[barId])
                    continue;
                delete nextBackups[barId];
                changed = true;
            }
        }

        if (changed) {
            const candidate = deepClone(_appliedTopBarState);
            candidate.revision = (candidate.revision ?? 0) + 1;
            candidate.frameStyleBackups = nextBackups;
            _publishTopBarState(candidate);
        }
    }

    function _restoreConnectedFrameBarStyleBackups() {
        if (!_hasConnectedFrameBarStyleBackups() || !_appliedTopBarState)
            return;

        const backups = _appliedTopBarState.frameStyleBackups || {};
        const configs = JSON.parse(JSON.stringify(_appliedTopBarState.bars));
        let changed = false;

        for (let i = 0; i < configs.length; i++) {
            const backup = backups[configs[i].id];
            if (!backup)
                continue;
            for (const key in backup) {
                if (configs[i][key] === backup[key])
                    continue;
                configs[i][key] = backup[key];
                changed = true;
            }
        }

        if (changed) {
            const candidate = deepClone(_appliedTopBarState);
            candidate.revision = (candidate.revision ?? 0) + 1;
            candidate.bars = configs;
            candidate.frameStyleBackups = ({});
            _publishTopBarState(candidate);
        }
    }

    // Indica se uma barra é efetivamente hospedada pelo Frame em connected mode.
    // Condições: layout === "frame", habilitada e sem useOverlayLayer (que a mantém standalone).
    // Esse predicado espelha frameHostsBarForConfig() (CompositorService) e
    // getFrameHostedBarConfigsForEdge() (SettingsData), sem depender de tela específica.
    function _isFrameHostedBarEligible(bc) {
        return bc && bc.enabled && isFrameBarConfig(bc) && !(bc.useOverlayLayer ?? false);
    }

    // Indica se há alguma demanda legítima pela infraestrutura Frame, independente
    // de qualquer barra específica. Consumidores válidos:
    // 1. Pelo menos uma barra efetivamente hospedada pelo Frame (enabled + layout "frame" + !useOverlayLayer).
    // 2. Dock configurado para ser hospedado pelo Frame (connected mode + showDock + !dockUseOverlayLayer).
    // 3. Zona de hover do launcher (connected mode + frameLauncherEdgeHover + connected effect ativo).
    // 4. Modo separate (FrameBorder/FrameExclusions existem como infraestrutura visual independente de barras).
    //
    // Esta função NÃO depende de frame.enabled — ela avalia apenas a demanda estrutural
    // (configuração de barras, dock, hover zone e modo separate). O estado efetivo
    // frame.enabled é determinado por _reconcileFrameEnabled(), que combina
    // keepEnabledWithoutDemand com o resultado desta função.
    //
    // `candidate` é obrigatório e deve ser um estado completo (com frame e bars),
    // como produzido por deepClone(_appliedTopBarState) em todos os caminhos de mutação.
    function _hasActiveFrameDemand(candidate) {
        const frame = candidate.frame;
        const bars = candidate.bars;

        // 1. Barras Frame-hosted ativas (no estado resultante da operação)
        const hasFrameBars = bars.some(_isFrameHostedBarEligible);
        if (hasFrameBars) return true;

        // 4. Modo separate: infraestrutura visual independente de barras Frame.
        // Modo separate é demanda estrutural independentemente de frame.enabled.
        if (frame.mode !== "connected") {
            return true;
        }

        // Apenas no modo connected existem consumidores independentes adicionais.
        // (Se mode === "connected", seguimos para verificar dock e hover zone.)
        // Se mode === "separate", já retornamos true acima.

        // 2. Dock hospedado no Frame (consumidor independente de barras Frame).
        // showDock e dockUseOverlayLayer são propriedades diretas de SettingsData,
        // não alteradas por updateBarConfig/deleteBarConfig, então são lidas diretamente.
        if (showDock && !dockUseOverlayLayer) {
            return true;
        }

        // 3. Zona de hover do launcher no estado candidato.
        if (frame.launcherEdgeHover && typeof Theme !== "undefined" && Theme.isConnectedEffect) {
            return true;
        }

        return false;
    }

    // Reconcilia o estado efetivo de frame.enabled com base na preferência do usuário
    // (keepEnabledWithoutDemand) e na demanda estrutural (_hasActiveFrameDemand).
    //
    // frame.enabled = frame.keepEnabledWithoutDemand || _hasActiveFrameDemand(candidate)
    //
    // Esta função deve ser chamada antes de publicar o candidato em todos os caminhos
    // de mutação que podem afetar frame.enabled. É idempotente: não altera
    // keepEnabledWithoutDemand durante ativações ou desativações automáticas.
    function _reconcileFrameEnabled(candidate) {
        const frame = candidate.frame;
        if (!frame) return;
        const structuralDemand = _hasActiveFrameDemand(candidate);
        frame.enabled = frame.keepEnabledWithoutDemand || structuralDemand;
    }

    // Zeroes out connected-mode-hostile fields (shadow, square/goth corners, edge attach, border).
    // Returns { configs, changed } — `configs` is the same ref when no change.
    function _sanitizeBarConfigsForConnectedFrame(configs) {
        const frame = _appliedTopBarState?.frame;
        if (!frame?.enabled || frame.mode !== "connected" || !Array.isArray(configs))
            return {
                "configs": configs,
                "changed": false
            };

        let anyChanged = false;
        const out = configs.map(cfg => {
            if (!cfg || !_isFrameHostedBarEligible(cfg))
                return cfg;
            let dirty = false;
            const s = Object.assign({}, cfg);
            if ((s.shadowIntensity ?? 0) !== 0) {
                s.shadowIntensity = 0;
                dirty = true;
            }
            if (s.squareCorners ?? false) {
                s.squareCorners = false;
                dirty = true;
            }
            if (s.attachToScreenEdge ?? false) {
                s.attachToScreenEdge = false;
                dirty = true;
            }
            if (s.gothCornersEnabled ?? false) {
                s.gothCornersEnabled = false;
                dirty = true;
            }
            if (s.borderEnabled ?? false) {
                s.borderEnabled = false;
                dirty = true;
            }
            if (dirty)
                anyChanged = true;
            return dirty ? s : cfg;
        });
        return {
            "configs": anyChanged ? out : configs,
            "changed": anyChanged
        };
    }

    // Static version for use with candidate states (doesn't modify root)
    function _sanitizeBarConfigsForConnectedFrameStatic(candidate) {
        if (!candidate.frame.enabled || candidate.frame.mode !== "connected" || !Array.isArray(candidate.bars))
            return {
                "configs": candidate.bars,
                "changed": false
            };

        let anyChanged = false;
        const out = candidate.bars.map(cfg => {
            if (!cfg || !_isFrameHostedBarEligible(cfg))
                return cfg;
            let dirty = false;
            const s = Object.assign({}, cfg);
            if ((s.shadowIntensity ?? 0) !== 0) {
                s.shadowIntensity = 0;
                dirty = true;
            }
            if (s.squareCorners ?? false) {
                s.squareCorners = false;
                dirty = true;
            }
            if (s.attachToScreenEdge ?? false) {
                s.attachToScreenEdge = false;
                dirty = true;
            }
            if (s.gothCornersEnabled ?? false) {
                s.gothCornersEnabled = false;
                dirty = true;
            }
            if (s.borderEnabled ?? false) {
                s.borderEnabled = false;
                dirty = true;
            }
            if (dirty)
                anyChanged = true;
            return dirty ? s : cfg;
        });
        return {
            "configs": anyChanged ? out : candidate.bars,
            "changed": anyChanged
        };
    }

    function effectiveBarConfigForRender(config, usesFrameBarChrome) {
        if (!config || !connectedFrameModeActive || usesFrameBarChrome)
            return config;
        if (config.layout !== "frame")
            return config;
        const backup = _appliedTopBarState?.frameStyleBackups?.[config.id];
        if (!backup)
            return config;
        return Object.assign({}, config, backup);
    }

    // Single entry point for connected-mode settings state.
    //   !active → restore backups
    function _reconcileConnectedFrameBarStyles() {
        if (!_appliedTopBarState) return;
        
        if (!connectedFrameModeActive) {
            _restoreConnectedFrameBarStyleBackups();
            return;
        }
        // Capture backups individually for Frame-hosted bars that lack one,
        // even when the map already has entries for other bars.
        const backups = JSON.parse(JSON.stringify(_appliedTopBarState.frameStyleBackups || {}));
        let captureChanged = false;
        const frameHostedBars = _appliedTopBarState.bars.filter(_isFrameHostedBarEligible);
        for (const cfg of frameHostedBars) {
            if (!cfg || !cfg.id) continue;
            if (backups[cfg.id] !== undefined) continue;
            backups[cfg.id] = _connectedFrameBarStyleSnapshot(cfg);
            captureChanged = true;
        }
        if (captureChanged) {
            const candidate = deepClone(_appliedTopBarState);
            candidate.revision = (candidate.revision ?? 0) + 1;
            candidate.frameStyleBackups = backups;
            _publishTopBarState(candidate);
        }
        const result = _sanitizeBarConfigsForConnectedFrame(_appliedTopBarState.bars);
        if (result.changed) {
            const candidate = deepClone(_appliedTopBarState);
            candidate.revision = (candidate.revision ?? 0) + 1;
            candidate.bars = result.configs;
            _publishTopBarState(candidate);
            saveSettings();
        }
    }

    function detectAvailableIconThemes() {
        const xdgDataDirs = Quickshell.env("XDG_DATA_DIRS") || "";
        const localData = Paths.strip(StandardPaths.writableLocation(StandardPaths.GenericDataLocation));
        const homeDir = Paths.strip(StandardPaths.writableLocation(StandardPaths.HomeLocation));

        const dataDirs = xdgDataDirs.trim() !== "" ? xdgDataDirs.split(":").concat([localData]) : ["/usr/share", "/usr/local/share", localData];

        const iconPaths = dataDirs.map(d => d + "/icons").concat([homeDir + "/.icons"]);
        const pathsArg = iconPaths.join(" ");

        const script = `
            echo "SYSDEFAULT:$(${GSettings.getCmd("org.gnome.desktop.interface", "icon-theme")})"
            for dir in ${pathsArg}; do
                [ -d "$dir" ] || continue
                for theme in "$dir"/*/; do
                    [ -d "$theme" ] || continue
                    basename "$theme"
                done
            done | grep -v '^icons$' | grep -v '^default$' | grep -v '^hicolor$' | grep -v '^locolor$' | sort -u
        `;

        Proc.runCommand("detectIconThemes", ["sh", "-c", script], (output, exitCode) => {
            const themes = ["System Default"];
            if (output && output.trim()) {
                const lines = output.trim().split('\n');
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim();
                    if (line.startsWith("SYSDEFAULT:")) {
                        systemDefaultIconTheme = line.substring(11).trim();
                        continue;
                    }
                    if (line)
                        themes.push(line);
                }
            }
            availableIconThemes = themes;
        });
    }

    function detectAvailableCursorThemes() {
        const xdgDataDirs = Quickshell.env("XDG_DATA_DIRS") || "";
        const localData = Paths.strip(StandardPaths.writableLocation(StandardPaths.GenericDataLocation));
        const homeDir = Paths.strip(StandardPaths.writableLocation(StandardPaths.HomeLocation));

        const dataDirs = xdgDataDirs.trim() !== "" ? xdgDataDirs.split(":").concat([localData]) : ["/usr/share", "/usr/local/share", localData];

        const cursorPaths = dataDirs.map(d => d + "/icons").concat([homeDir + "/.icons", homeDir + "/.local/share/icons"]);
        const pathsArg = cursorPaths.join(" ");

        const script = `
            echo "SYSDEFAULT:$(${GSettings.getCmd("org.gnome.desktop.interface", "cursor-theme")})"
            for dir in ${pathsArg}; do
                [ -d "$dir" ] || continue
                for theme in "$dir"/*/; do
                    [ -d "$theme" ] || continue
                    [ -d "$theme/cursors" ] || continue
                    basename "$theme"
                done
            done | grep -v '^icons$' | grep -v '^default$' | sort -u
        `;

        Proc.runCommand("detectCursorThemes", ["sh", "-c", script], (output, exitCode) => {
            const themes = ["System Default"];
            if (output && output.trim()) {
                const lines = output.trim().split('\n');
                for (let i = 0; i < lines.length; i++) {
                    const line = lines[i].trim();
                    if (line.startsWith("SYSDEFAULT:")) {
                        systemDefaultCursorTheme = line.substring(11).trim();
                        continue;
                    }
                    if (line)
                        themes.push(line);
                }
            }
            availableCursorThemes = themes;
        });
    }

    function getEffectiveTimeFormat() {
        if (use24HourClock)
            return showSeconds ? "hh:mm:ss" : "hh:mm";
        if (padHours12Hour)
            return showSeconds ? "hh:mm:ss AP" : "hh:mm AP";
        return showSeconds ? "h:mm:ss AP" : "h:mm AP";
    }

    function getEffectiveDateFormat(fallback) {
        if (clockDateFormat && clockDateFormat.length > 0)
            return clockDateFormat;
        return fallback || "ddd d";
    }

    function initializeListModels() {
        const defaultBar = getPrimaryBarConfig();
        if (defaultBar) {
            Lists.init(leftWidgetsModel, centerWidgetsModel, rightWidgetsModel, defaultBar.leftWidgets, defaultBar.centerWidgets, defaultBar.rightWidgets);
        }
    }

    function updateListModel(listModel, order) {
        Lists.update(listModel, order);
        widgetDataChanged();
    }

    function getPopupTriggerPosition(pos, screen, barThickness, widgetWidth, barSpacing, barPosition, barConfig) {
        const relativeX = pos.x;
        const relativeY = pos.y;
        const defaultBar = getPrimaryBarConfig();
        const spacing = barSpacing !== undefined ? barSpacing : (defaultBar?.spacing ?? 4);
        const position = barPosition !== undefined ? barPosition : (defaultBar?.position ?? SettingsData.Position.Top);
        const rawBottomGap = barConfig ? (barConfig.bottomGap !== undefined ? barConfig.bottomGap : (defaultBar?.bottomGap ?? 0)) : (defaultBar?.bottomGap ?? 0);
        const isConnected = connectedFrameModeActive;
        const bottomGap = isConnected ? 0 : Math.max(0, rawBottomGap);

        const useAutoGaps = (barConfig && barConfig.popupGapsAuto !== undefined) ? barConfig.popupGapsAuto : (defaultBar?.popupGapsAuto ?? true);
        const manualGapValue = (barConfig && barConfig.popupGapsManual !== undefined) ? barConfig.popupGapsManual : (defaultBar?.popupGapsManual ?? 4);
        const popupGap = isConnected ? 0 : (useAutoGaps ? Math.max(4, spacing) : manualGapValue);
        const edgeSpacing = isConnected ? 0 : spacing;

        switch (position) {
        case SettingsData.Position.Left:
            return {
                "x": barThickness + edgeSpacing + popupGap,
                "y": relativeY,
                "width": widgetWidth
            };
        case SettingsData.Position.Right:
            return {
                "x": (screen?.width || 0) - (barThickness + edgeSpacing + popupGap),
                "y": relativeY,
                "width": widgetWidth
            };
        case SettingsData.Position.Bottom:
            return {
                "x": relativeX,
                "y": (screen?.height || 0) - (barThickness + edgeSpacing + bottomGap + popupGap),
                "width": widgetWidth
            };
        default:
            return {
                "x": relativeX,
                "y": barThickness + edgeSpacing + bottomGap + popupGap,
                "width": widgetWidth
            };
        }
    }

    function getAdjacentBarInfo(screen, barPosition, barConfig) {
        if (!screen || !barConfig) {
            return {
                "topBar": 0,
                "bottomBar": 0,
                "leftBar": 0,
                "rightBar": 0
            };
        }

        if (barConfig.autoHide) {
            return {
                "topBar": 0,
                "bottomBar": 0,
                "leftBar": 0,
                "rightBar": 0
            };
        }

        const enabledBars = getEnabledBarConfigs();
        const defaultBar = getPrimaryBarConfig();
        const position = barPosition !== undefined ? barPosition : (defaultBar?.position ?? SettingsData.Position.Top);
        let topBar = 0;
        let bottomBar = 0;
        let leftBar = 0;
        let rightBar = 0;

        for (var i = 0; i < enabledBars.length; i++) {
            const other = enabledBars[i];
            if (other.id === barConfig.id)
                continue;
            if (other.autoHide)
                continue;
            if (!barConfigCoversScreen(other, screen))
                continue;
            const otherSpacing = other.spacing !== undefined ? other.spacing : (defaultBar?.spacing ?? 4);
            const otherPadding = other.innerPadding !== undefined ? other.innerPadding : (defaultBar?.innerPadding ?? 4);
            const otherThickness = Theme.barThickness(otherPadding, CompositorService.getScreenScale(screen)) + otherSpacing;

            const useAutoGaps = other.popupGapsAuto !== undefined ? other.popupGapsAuto : (defaultBar?.popupGapsAuto ?? true);
            const manualGap = other.popupGapsManual !== undefined ? other.popupGapsManual : (defaultBar?.popupGapsManual ?? 4);
            const popupGap = useAutoGaps ? Math.max(4, otherSpacing) : manualGap;

            switch (other.position) {
            case SettingsData.Position.Top:
                topBar = Math.max(topBar, otherThickness + popupGap);
                break;
            case SettingsData.Position.Bottom:
                bottomBar = Math.max(bottomBar, otherThickness + popupGap);
                break;
            case SettingsData.Position.Left:
                leftBar = Math.max(leftBar, otherThickness + popupGap);
                break;
            case SettingsData.Position.Right:
                rightBar = Math.max(rightBar, otherThickness + popupGap);
                break;
            }
        }

        // The island is not a bar, but it is chrome: popouts still have to clear its strip.
        if (!isIslandBarConfig(barConfig)) {
            topBar = Math.max(topBar, dankIslandEdgeOffset(screen, "top"));
            bottomBar = Math.max(bottomBar, dankIslandEdgeOffset(screen, "bottom"));
            leftBar = Math.max(leftBar, dankIslandEdgeOffset(screen, "left"));
            rightBar = Math.max(rightBar, dankIslandEdgeOffset(screen, "right"));
        }

        return {
            "topBar": topBar,
            "bottomBar": bottomBar,
            "leftBar": leftBar,
            "rightBar": rightBar
        };
    }

    function getBarBounds(screen, barThickness, barPosition, barConfig) {
        if (!screen) {
            return {
                "x": 0,
                "y": 0,
                "width": 0,
                "height": 0,
                "wingSize": 0
            };
        }

        const defaultBar = getPrimaryBarConfig();
        const wingRadius = (defaultBar?.gothCornerRadiusOverride ?? false) ? (defaultBar?.gothCornerRadiusValue ?? 12) : Theme.cornerRadius;
        const wingSize = (defaultBar?.gothCornersEnabled ?? false) ? Math.max(0, wingRadius) : 0;
        const screenWidth = screen.width;
        const screenHeight = screen.height;
        const position = barPosition !== undefined ? barPosition : (defaultBar?.position ?? SettingsData.Position.Top);
        const isConnected = connectedFrameModeActive;
        const rawBottomGap = barConfig ? (barConfig.bottomGap !== undefined ? barConfig.bottomGap : (defaultBar?.bottomGap ?? 0)) : (defaultBar?.bottomGap ?? 0);
        const bottomGap = isConnected ? 0 : rawBottomGap;

        let topOffset = 0;
        let bottomOffset = 0;
        let leftOffset = 0;
        let rightOffset = 0;

        if (barConfig) {
            const enabledBars = getEnabledBarConfigs();
            for (var i = 0; i < enabledBars.length; i++) {
                const other = enabledBars[i];
                if (other.id === barConfig.id)
                    continue;
                if (!barConfigCoversScreen(other, screen))
                    continue;
                const otherSpacing = other.spacing !== undefined ? other.spacing : (defaultBar?.spacing ?? 4);
                const otherPadding = other.innerPadding !== undefined ? other.innerPadding : (defaultBar?.innerPadding ?? 4);
                const otherThickness = Theme.barThickness(otherPadding, CompositorService.getScreenScale(screen)) + otherSpacing + wingSize;
                const otherBottomGap = isConnected ? 0 : (other.bottomGap !== undefined ? other.bottomGap : (defaultBar?.bottomGap ?? 0));

                switch (other.position) {
                case SettingsData.Position.Top:
                    if (position === SettingsData.Position.Top && other.id < barConfig.id) {
                        topOffset += otherThickness; // Simple stacking for same pos
                    } else if (position === SettingsData.Position.Left || position === SettingsData.Position.Right) {
                        topOffset = Math.max(topOffset, otherThickness);
                    }
                    break;
                case SettingsData.Position.Bottom:
                    if (position === SettingsData.Position.Bottom && other.id < barConfig.id) {
                        bottomOffset += (otherThickness + otherBottomGap);
                    } else if (position === SettingsData.Position.Left || position === SettingsData.Position.Right) {
                        bottomOffset = Math.max(bottomOffset, otherThickness + otherBottomGap);
                    }
                    break;
                case SettingsData.Position.Left:
                    if (position === SettingsData.Position.Top || position === SettingsData.Position.Bottom) {
                        leftOffset = Math.max(leftOffset, otherThickness);
                    } else if (position === SettingsData.Position.Left && other.id < barConfig.id) {
                        leftOffset += otherThickness;
                    }
                    break;
                case SettingsData.Position.Right:
                    if (position === SettingsData.Position.Top || position === SettingsData.Position.Bottom) {
                        rightOffset = Math.max(rightOffset, otherThickness);
                    } else if (position === SettingsData.Position.Right && other.id < barConfig.id) {
                        rightOffset += otherThickness;
                    }
                    break;
                }
            }
        }

        switch (position) {
        case SettingsData.Position.Top:
            return {
                "x": leftOffset,
                "y": topOffset + bottomGap,
                "width": screenWidth - leftOffset - rightOffset,
                "height": barThickness + wingSize,
                "wingSize": wingSize
            };
        case SettingsData.Position.Bottom:
            return {
                "x": leftOffset,
                "y": screenHeight - barThickness - wingSize - bottomGap - bottomOffset,
                "width": screenWidth - leftOffset - rightOffset,
                "height": barThickness + wingSize,
                "wingSize": wingSize
            };
        case SettingsData.Position.Left:
            return {
                "x": 0,
                "y": topOffset,
                "width": barThickness + wingSize,
                "height": screenHeight - topOffset - bottomOffset,
                "wingSize": wingSize
            };
        case SettingsData.Position.Right:
            return {
                "x": screenWidth - barThickness - wingSize,
                "y": topOffset,
                "width": barThickness + wingSize,
                "height": screenHeight - topOffset - bottomOffset,
                "wingSize": wingSize
            };
        }

        return {
            "x": 0,
            "y": 0,
            "width": 0,
            "height": 0,
            "wingSize": 0
        };
    }

    function updateBarConfigs() {
        // Notify QML bindings that derived barConfigs property has changed
        // (triggered automatically when _appliedTopBarState changes)
        barConfigsChanged();
        saveSettings();
    }

    function getBarConfig(barId) {
        const cfg = _appliedTopBarState?.bars?.find(cfg => cfg.id === barId);
        return cfg ? deepClone(cfg) : null;
    }

    function setBarIsland(barId, on) {
        const config = getBarConfig(barId);
        if (!config || getBarLayout(config) === "island" === (on === true))
            return;
        const updates = { layout: on ? "island" : "standard", island: on };
        if (on) {
            updates.enabled = true;
            if (!(config.screenPreferences ?? []).length)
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

    function _commitBars(candidate) {
        if (_loading || (!_hasLoaded && !BarSettings.initialized) || !BarSettings.save(candidate))
            return false;
        const frameChanged = frameEnabled !== candidate.frame.enabled;
        _publishTopBarState(candidate);
        if (frameChanged)
            saveSettings();
        return true;
    }

    function addBarConfig(config) {
        // Reject malformed input: only complete bar configuration objects are allowed.
        // String IDs or other primitives must never be persisted as bar configs.
        if (config === null || config === undefined
            || typeof config !== "object"
            || Array.isArray(config)
            || !BarSettings.validId(config.id) || getBarConfig(config.id)) {
            log.warn("addBarConfig: rejecting malformed bar configuration, expected an object with a string id");
            return;
        }
        const candidate = deepClone(_appliedTopBarState);
        candidate.revision = (candidate.revision ?? 0) + 1;
        candidate.bars.push(Object.assign({}, config, { name: availableBarName(config.name), workspaces: workspaceSettingsFor(config) }));
        _reconcileFrameEnabled(candidate);
        
        // Reconcile connected frame styles
        if (candidate.frame.enabled && candidate.frame.mode === "connected") {
            // Capture backups only for Frame-hosted eligible bars that lack one.
            // Preserve existing backups; never overwrite a valid backup with a sanitized snapshot.
            const backups = candidate.frameStyleBackups ? JSON.parse(JSON.stringify(candidate.frameStyleBackups)) : {};
            let newBackups = false;
            const frameHostedBars = candidate.bars.filter(_isFrameHostedBarEligible);
            for (const cfg of frameHostedBars) {
                if (!cfg || !cfg.id) continue;
                if (backups[cfg.id] !== undefined) continue;
                backups[cfg.id] = _connectedFrameBarStyleSnapshot(cfg);
                newBackups = true;
            }
            if (newBackups) {
                candidate.frameStyleBackups = backups;
            }
            const sanitized = _sanitizeBarConfigsForConnectedFrameStatic({ frame: candidate.frame, bars: candidate.bars });
            candidate.bars = sanitized.configs;
        }
        
        return _commitBars(candidate);
    }

    function updateBarConfig(barId, updates) {
        if (BarSettings.snapshots[barId] === null)
            return false;
        if (updates.id !== undefined && updates.id !== barId)
            return;
        if (updates.name !== undefined) {
            if (!validBarName(barId, updates.name))
                return;
            updates = Object.assign({}, updates, { name: updates.name.trim() });
        }
        const candidate = deepClone(_appliedTopBarState);
        candidate.revision = (candidate.revision ?? 0) + 1;
        const index = candidate.bars.findIndex(cfg => cfg.id === barId);
        if (index === -1)
            return;
        const positionChanged = updates.position !== undefined && candidate.bars[index].position !== updates.position;
        if (updates.enabled === false || updates.autoHide === false || updates.visible === false)
            setBarIpcReveal(barId, false);

        const prevConfig = candidate.bars[index];
        const prevWasFrameHosted = _isFrameHostedBarEligible(prevConfig);
        Object.assign(candidate.bars[index], updates);
        const nextConfig = candidate.bars[index];
        const nextIsFrameHosted = _isFrameHostedBarEligible(nextConfig);

        // Quando uma barra deixa de ser hospedada pelo Frame, restaure suas propriedades originais
        // e remova o backup individual. Quando se torna Frame-hospedada, capture o backup antes da sanitização.
        if (prevWasFrameHosted && !nextIsFrameHosted) {
            const backup = candidate.frameStyleBackups?.[barId];
            if (backup) {
                candidate.bars[index] = _restoreBarStyleBackup(nextConfig, backup, updates);
            }
            const nextBackups = JSON.parse(JSON.stringify(candidate.frameStyleBackups || {}));
            delete nextBackups[barId];
            candidate.frameStyleBackups = nextBackups;
        } else if (!prevWasFrameHosted && nextIsFrameHosted) {
            // Capture backup after applying the updates (so explicitly set values are preserved)
            if (!candidate.frameStyleBackups)
                candidate.frameStyleBackups = {};
            candidate.frameStyleBackups[barId] = _connectedFrameBarStyleSnapshot(nextConfig);
        }

        // Reconcilia o estado efetivo de frame.enabled com base na preferência do
        // usuário (keepEnabledWithoutDemand) e na demanda estrutural (_hasActiveFrameDemand).
        // Isso centraliza a decisão de ligar/desligar a infraestrutura Frame em um único
        // ponto, evitando que caminhos de mutação escrevam frame.enabled diretamente.
        _reconcileFrameEnabled(candidate);

        // Reconcile connected frame styles — sanitize apenas barras efetivamente hospedadas pelo Frame
        if (candidate.frame.enabled && candidate.frame.mode === "connected") {
            const sanitized = _sanitizeBarConfigsForConnectedFrameStatic({ frame: candidate.frame, bars: candidate.bars });
            candidate.bars = sanitized.configs;
        }
        
        if (!_commitBars(candidate))
            return false;
        if (positionChanged)
            notificationPopupsInvalidated();
        return true;
    }

    function deleteBarConfig(barId) {
        if (barId === "default")
            return;
        const candidate = deepClone(_appliedTopBarState);
        candidate.revision = (candidate.revision ?? 0) + 1;
        candidate.bars = candidate.bars.filter(cfg => cfg.id !== barId);
        
        // Remove from frame style backups
        if (candidate.frameStyleBackups?.[barId] !== undefined) {
            const nextBackups = JSON.parse(JSON.stringify(candidate.frameStyleBackups || {}));
            delete nextBackups[barId];
            candidate.frameStyleBackups = nextBackups;
        }
        setBarIpcReveal(barId, false);
        _reconcileFrameEnabled(candidate);
        return _commitBars(candidate);
    }

    // Bar-kind instances only. Islands reserve their own edges via dankIslandOwnsEdge.
    // Frame-layout bars are hosted by FrameBarHost in connected mode and are not
    // standalone bar-kind instances.
    function getEnabledBarConfigs() {
        return barConfigs.filter(cfg => cfg.enabled && !isIslandBarConfig(cfg) && !isFrameBarConfig(cfg));
    }

    function getBarKindConfigs() {
        return barConfigs.filter(cfg => !isIslandBarConfig(cfg) && !isFrameBarConfig(cfg));
    }

    // Style and popup fallbacks never treat the island as "the bar".
    function getPrimaryBarConfig() {
        const bars = getBarKindConfigs();
        if (bars.length > 0)
            return bars[0];
        const fallback = getBarConfig("default");
        return isIslandBarConfig(fallback) ? null : fallback;
    }

    function _sideToPosition(side) {
        switch (side) {
        case "top":
            return SettingsData.Position.Top;
        case "bottom":
            return SettingsData.Position.Bottom;
        case "left":
            return SettingsData.Position.Left;
        case "right":
            return SettingsData.Position.Right;
        }
        return -1;
    }

    function positionToSide(pos) {
        switch (pos) {
        case SettingsData.Position.Top:
            return "top";
        case SettingsData.Position.Bottom:
            return "bottom";
        case SettingsData.Position.Left:
            return "left";
        case SettingsData.Position.Right:
            return "right";
        }
        return "";
    }

    // Check if a bar occupies the specified screen edge
    function barOccupiesSide(screen, side) {
        if (!screen)
            return false;
        const sidePos = _sideToPosition(side);
        if (sidePos < 0)
            return false;
        const bars = getEnabledBarConfigs();
        for (var i = 0; i < bars.length; i++) {
            const bc = bars[i];
            if (bc.position !== sidePos)
                continue;
            if (barConfigCoversScreen(bc, screen))
                return true;
        }
        return false;
    }

    // Check if the dock occupies the specified screen edge.
    function dockOccupiesSide(side) {
        if (!showDock)
            return false;
        return dockPosition === _sideToPosition(side);
    }

    function getScreensSortedByPosition() {
        const screens = [];
        for (var i = 0; i < Quickshell.screens.length; i++) {
            screens.push(Quickshell.screens[i]);
        }
        screens.sort((a, b) => {
            if (a.x !== b.x)
                return a.x - b.x;
            return a.y - b.y;
        });
        return screens;
    }

    function getScreenModelIndex(screen) {
        if (!screen || !screen.model)
            return -1;
        const sorted = getScreensSortedByPosition();
        let modelCount = 0;
        let screenIndex = -1;
        for (var i = 0; i < sorted.length; i++) {
            if (sorted[i].model === screen.model) {
                if (sorted[i].name === screen.name) {
                    screenIndex = modelCount;
                }
                modelCount++;
            }
        }
        if (modelCount <= 1)
            return -1;
        return screenIndex;
    }

    function getScreenDisplayName(screen) {
        if (!screen)
            return "";
        if (displayNameMode === "model" && screen.model) {
            const modelIndex = getScreenModelIndex(screen);
            if (modelIndex >= 0) {
                return screen.model + "-" + modelIndex;
            }
            return screen.model;
        }
        return screen.name;
    }

    function isScreenInPreferences(screen, prefs) {
        if (!screen)
            return false;

        const screenDisplayName = getScreenDisplayName(screen);

        return prefs.some(pref => {
            if (typeof pref === "string") {
                if (pref === "all" || pref === screen.name)
                    return true;
                if (displayNameMode === "model") {
                    return pref === screenDisplayName;
                }
                return pref === screen.model;
            }

            if (displayNameMode === "model") {
                if (pref.model && screen.model) {
                    if (pref.modelIndex !== undefined) {
                        const screenModelIndex = getScreenModelIndex(screen);
                        return pref.model === screen.model && pref.modelIndex === screenModelIndex;
                    }
                    return pref.model === screen.model;
                }
                return false;
            }
            return pref.name === screen.name;
        });
    }

    function getFilteredScreens(componentId) {
        var prefs = screenPreferences && screenPreferences[componentId] || ["all"];
        if (componentId === "wallpaper" && Array.isArray(prefs) && prefs.length === 0) {
            return [];
        }
        if (!prefs || prefs.length === 0 || prefs.includes("all") || (typeof prefs[0] === "string" && prefs[0] === "all")) {
            return Quickshell.screens;
        }
        var filtered = Quickshell.screens.filter(screen => isScreenInPreferences(screen, prefs));
        if (filtered.length === 0 && showOnLastDisplay && showOnLastDisplay[componentId] && Quickshell.screens.length === 1) {
            return Quickshell.screens;
        }
        return filtered;
    }

    function barConfigCoversScreen(bc, screen) {
        var prefs = bc?.screenPreferences || ["all"];
        if (prefs.includes("all") || isScreenInPreferences(screen, prefs))
            return true;
        return (bc?.showOnLastDisplay ?? false) && Quickshell.screens.length === 1;
    }

    function isIslandBarConfig(bc) {
        return !!bc && getBarLayout(bc) === "island";
    }

    function isFrameBarConfig(bc) {
        return !!bc && bc.layout === "frame";
    }

    function isStandardBarConfig(bc) {
        return !!bc && (bc.layout === "standard" || bc.layout === undefined);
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

    function activeIslandConfigsForScreen(screen) {
        if (!screen)
            return [];
        return islandBarConfigs.filter(cfg => (cfg.enabled ?? false) && barConfigCoversScreen(cfg, screen));
    }

    // Only the first island claiming an edge renders there; the rest would stack on top of it.
    function islandConfigForEdge(screen, edge) {
        return activeIslandConfigsForScreen(screen).find(cfg => islandEdge(cfg) === edge) ?? null;
    }

    function dankIslandCoversScreen(screen) {
        return activeIslandConfigsForScreen(screen).length > 0;
    }

    function dankIslandOwnsEdge(screen, edge) {
        return islandConfigForEdge(screen, edge) !== null;
    }

    // Painted strip thickness on `edge`, including when floating drops the exclusive zone.
    function dankIslandEdgeOffset(screen, edge) {
        const cfg = islandConfigForEdge(screen, edge);
        return cfg ? islandStripThickness(cfg) : 0;
    }

    function dankIslandIsSoleBarForScreen(screen) {
        return dankIslandCoversScreen(screen) && getActiveBarEdgesForScreen(screen).length === 0;
    }

    // Edges an island already holds on every screen this config covers, so a second island
    // instance cannot be dropped on top of it.
    function islandEdgeTakenFor(bc, screen, edge) {
        const owner = islandConfigForEdge(screen, edge);
        return !!owner && owner.id !== bc?.id;
    }

    function getActiveBarEdgesForScreen(screen) {
        return ["top", "bottom", "left", "right"].filter(edge => getActiveBarConfigsForEdge(screen, edge).length > 0);
    }

    function getOverlayBarEdgesForScreen(screen) {
        return ["top", "bottom", "left", "right"].filter(edge => getActiveBarConfigsForEdge(screen, edge).some(bc => bc.useOverlayLayer ?? false));
    }

    function getActiveBarConfigsForEdge(screen, edge) {
        if (!screen)
            return [];
        const sidePos = _sideToPosition(edge);
        if (sidePos < 0 || dankIslandOwnsEdge(screen, edge))
            return [];
        return barConfigs.filter(bc => bc.enabled && (bc.position ?? SettingsData.Position.Top) === sidePos && !isIslandBarConfig(bc) && !isFrameBarConfig(bc) && barConfigCoversScreen(bc, screen));
    }

    function getFrameHostedBarConfigsForEdge(screen, edge) {
        if (!screen)
            return [];
        const sidePos = _sideToPosition(edge);
        if (sidePos < 0 || dankIslandOwnsEdge(screen, edge))
            return [];
        return barConfigs.filter(bc => bc.enabled && isFrameBarConfig(bc) && (bc.position ?? SettingsData.Position.Top) === sidePos && !(bc.useOverlayLayer ?? false) && barConfigCoversScreen(bc, screen));
    }

    // Connected mode hosts one row per non-overlay bar; an edge holding only overlay bars keeps one band.
    // Both standalone (Standard/Island) bars and Frame-hosted bars contribute to the cutout reservation.
    // This is the total edge reservation used by external consumers (dock, modals, popouts, notifications)
    // that need to avoid overlapping any bar on the edge, whether hosted by the Frame or standalone.
    function frameEdgeReservation(screen, edge) {
        if (!screen)
            return 0;
        const active = getActiveBarConfigsForEdge(screen, edge);
        const frameHosted = getFrameHostedBarConfigsForEdge(screen, edge);
        const total = active.length + frameHosted.length;
        if (total === 0)
            return frameThickness;
        const all = active.concat(frameHosted);
        const rows = FrameTransitionState.effectiveConnectedFrameModeActive
            ? all.filter(bc => !(bc.useOverlayLayer ?? false))
            : all;
        return frameBarSize * Math.max(1, rows.length);
    }

    // Reservation of the Frame's internal cutout band. Only bars effectively hosted inside the
    // Frame surface (layout === "frame", enabled, not overlay) contribute here. Standalone Standard
    // bars are rendered in their own TopBarWindow outside the Frame and must not reserve space
    // inside the Frame's geometry.
    function frameHostedEdgeReservation(screen, edge) {
        if (!screen)
            return 0;
        const frameHosted = getFrameHostedBarConfigsForEdge(screen, edge);
        if (frameHosted.length === 0)
            return frameThickness;
        const rows = FrameTransitionState.effectiveConnectedFrameModeActive
            ? frameHosted.filter(bc => !(bc.useOverlayLayer ?? false))
            : frameHosted;
        return frameBarSize * Math.max(1, rows.length);
    }

    function frameEdgeInsetForSide(screen, side) {
        if (!frameEnabled)
            return 0;
        return frameEdgeReservation(screen, side);
    }

    function setMatugenScheme(scheme) {
        var normalized = scheme || "scheme-tonal-spot";
        if (matugenScheme === normalized)
            return;
        set("matugenScheme", normalized);
        if (typeof Theme !== "undefined") {
            Theme.generateSystemThemesFromCurrentTheme();
        }
    }

    function setMatugenSmartMode(enabled) {
        if (matugenSmartMode === enabled)
            return;
        set("matugenSmartMode", enabled);
    }

    function setMatugenSourceMode(mode) {
        var normalized = mode || "dominant";
        if (matugenSourceMode === normalized)
            return;
        // Regeneration comes from the regenSystemThemes onChange hook in
        // SettingsSpec.js, which set() dispatches. matugenScheme above also
        // calls Theme.generateSystemThemesFromCurrentTheme() directly, which is
        // redundant with its own hook.
        set("matugenSourceMode", normalized);
    }

    function setMatugenContrast(value) {
        if (matugenContrast === value)
            return;
        set("matugenContrast", value);
    }

    function setMatugenTargetMonitor(monitorName) {
        if (matugenTargetMonitor === monitorName)
            return;
        set("matugenTargetMonitor", monitorName);
        if (typeof Theme !== "undefined") {
            Theme.generateSystemThemesFromCurrentTheme();
        }
    }

    function setCornerRadius(radius) {
        set("cornerRadius", radius);
        updateCompositorLayout();
    }

    function setWeatherLocation(displayName, coordinates) {
        SessionData.setWeatherLocation(displayName, coordinates);
    }

    function setIconThemeForMode(themeName, light) {
        if (light)
            iconThemeLight = themeName;
        else
            iconThemeDark = themeName;
        applyStoredIconTheme();
        saveSettings();
        if (typeof Theme !== "undefined" && Theme.currentTheme === Theme.dynamic)
            Theme.generateSystemThemesFromCurrentTheme();
    }

    function setIconThemePerMode(enabled) {
        iconThemePerMode = enabled;
        applyStoredIconTheme();
        saveSettings();
        if (typeof Theme !== "undefined" && Theme.currentTheme === Theme.dynamic)
            Theme.generateSystemThemesFromCurrentTheme();
    }

    function setCursorTheme(themeName) {
        const updated = JSON.parse(JSON.stringify(cursorSettings));
        if (updated.theme === themeName)
            return;
        updated.theme = themeName;
        cursorSettings = updated;
        saveSettings();
        updateXResources();
        updateCompositorCursor();
    }

    function setCursorSize(size) {
        const updated = JSON.parse(JSON.stringify(cursorSettings));
        if (updated.size === size)
            return;
        updated.size = size;
        cursorSettings = updated;
        saveSettings();
        updateXResources();
        updateCompositorCursor();
    }

    // This solution for xwayland cursor themes is from the xwls discussion:
    // https://github.com/Supreeeme/xwayland-satellite/issues/104
    // no idea if this matters on other compositors but we also set XCURSOR stuff in the launcher
    function updateCompositorCursor() {
        compositorCursorRefreshNeeded();
    }

    function updateXResources() {
        const homeDir = Paths.strip(StandardPaths.writableLocation(StandardPaths.HomeLocation));
        const xresourcesPath = homeDir + "/.Xresources";
        const themeName = cursorSettings.theme === "System Default" ? systemDefaultCursorTheme : cursorSettings.theme;
        const size = cursorSettings.size || 24;

        if (!themeName)
            return;

        const script = `
            xresources_file="${xresourcesPath}"
            [ -f "$xresources_file" ] && [ ! -w "$xresources_file" ] && exit 0
            theme_name="${themeName}"
            cursor_size="${size}"

            current_theme=""
            current_size=""
            if [ -f "$xresources_file" ]; then
                current_theme=$(grep -E '^[[:space:]]*Xcursor\\.theme:' "$xresources_file" 2>/dev/null | sed 's/.*:[[:space:]]*//' | head -1)
                current_size=$(grep -E '^[[:space:]]*Xcursor\\.size:' "$xresources_file" 2>/dev/null | sed 's/.*:[[:space:]]*//' | head -1)
            fi

            [ "$current_theme" = "$theme_name" ] && [ "$current_size" = "$cursor_size" ] && exit 0

            if [ -f "$xresources_file" ]; then
                cp "$xresources_file" "\${xresources_file}.backup$(date +%s)"
            fi

            temp_file="\${xresources_file}.tmp.$$"
            if [ -f "$xresources_file" ]; then
                grep -v '^[[:space:]]*Xcursor\\.theme:' "$xresources_file" | grep -v '^[[:space:]]*Xcursor\\.size:' > "$temp_file" 2>/dev/null || true
            else
                touch "$temp_file"
            fi

            echo "Xcursor.theme: $theme_name" >> "$temp_file"
            echo "Xcursor.size: $cursor_size" >> "$temp_file"
            mv "$temp_file" "$xresources_file"
            xrdb -merge "$xresources_file" 2>/dev/null || true
        `;

        Quickshell.execDetached(["sh", "-c", script]);
    }

    function getCursorEnvironment() {
        const isSystemDefault = cursorSettings.theme === "System Default";
        const isDefaultSize = !cursorSettings.size || cursorSettings.size === 24;
        const themeName = isSystemDefault ? "" : cursorSettings.theme;
        const size = String(cursorSettings.size || 24);
        const env = {};

        // Started from systemd the shell inherits no XCURSOR_SIZE from the compositor
        // XWayland children would size their cursor from the display instead
        if (!isDefaultSize || !Quickshell.env("XCURSOR_SIZE")) {
            env["XCURSOR_SIZE"] = size;
            env["HYPRCURSOR_SIZE"] = size;
        }
        if (themeName) {
            env["XCURSOR_THEME"] = themeName;
            env["HYPRCURSOR_THEME"] = themeName;
        }
        return env;
    }

    function setShowDock(enabled) {
        showDock = enabled;
        const defaultBar = getPrimaryBarConfig();
        // -1 matches no Position, so island-only setups have no dock conflict.
        const barPos = defaultBar ? (defaultBar.position ?? SettingsData.Position.Top) : -1;
        if (enabled && dockPosition === barPos) {
            if (barPos === SettingsData.Position.Top) {
                setDockPosition(SettingsData.Position.Bottom);
                return;
            }
            if (barPos === SettingsData.Position.Bottom) {
                setDockPosition(SettingsData.Position.Top);
                return;
            }
            if (barPos === SettingsData.Position.Left) {
                setDockPosition(SettingsData.Position.Right);
                return;
            }
            if (barPos === SettingsData.Position.Right) {
                setDockPosition(SettingsData.Position.Left);
                return;
            }
        }
        saveSettings();
    }

    function setDockPosition(position) {
        dockPosition = position;
        const defaultBar = getPrimaryBarConfig();
        // -1 matches no Position, so island-only setups have no dock conflict.
        const barPos = defaultBar ? (defaultBar.position ?? SettingsData.Position.Top) : -1;
        if (position === SettingsData.Position.Bottom && barPos === SettingsData.Position.Bottom && showDock) {
            setTopBarPosition(SettingsData.Position.Top);
        }
        if (position === SettingsData.Position.Top && barPos === SettingsData.Position.Top && showDock) {
            setTopBarPosition(SettingsData.Position.Bottom);
        }
        if (position === SettingsData.Position.Left && barPos === SettingsData.Position.Left && showDock) {
            setTopBarPosition(SettingsData.Position.Right);
        }
        if (position === SettingsData.Position.Right && barPos === SettingsData.Position.Right && showDock) {
            setTopBarPosition(SettingsData.Position.Left);
        }
        saveSettings();
        Qt.callLater(() => forceDockLayoutRefresh());
    }

    function setTopBarPosition(position) {
        const defaultBar = getPrimaryBarConfig();
        if (!defaultBar)
            return;
        if (position === SettingsData.Position.Bottom && dockPosition === SettingsData.Position.Bottom && showDock) {
            setDockPosition(SettingsData.Position.Top);
            return;
        }
        if (position === SettingsData.Position.Top && dockPosition === SettingsData.Position.Top && showDock) {
            setDockPosition(SettingsData.Position.Bottom);
            return;
        }
        if (position === SettingsData.Position.Left && dockPosition === SettingsData.Position.Left && showDock) {
            setDockPosition(SettingsData.Position.Right);
            return;
        }
        if (position === SettingsData.Position.Right && dockPosition === SettingsData.Position.Right && showDock) {
            setDockPosition(SettingsData.Position.Left);
            return;
        }
        updateBarConfig(defaultBar.id, {
            "position": position
        });
    }

    function setTopBarLeftWidgets(order) {
        const defaultBar = getPrimaryBarConfig();
        if (defaultBar) {
            updateBarConfig(defaultBar.id, {
                "leftWidgets": order
            });
            updateListModel(leftWidgetsModel, order);
        }
    }

    function setTopBarCenterWidgets(order) {
        const defaultBar = getPrimaryBarConfig();
        if (defaultBar) {
            updateBarConfig(defaultBar.id, {
                "centerWidgets": order
            });
            updateListModel(centerWidgetsModel, order);
        }
    }

    function setTopBarRightWidgets(order) {
        const defaultBar = getPrimaryBarConfig();
        if (defaultBar) {
            updateBarConfig(defaultBar.id, {
                "rightWidgets": order
            });
            updateListModel(rightWidgetsModel, order);
        }
    }

    function setWorkspaceNameIcon(workspaceName, iconData) {
        var iconMap = JSON.parse(JSON.stringify(workspaceNameIcons));
        iconMap[workspaceName] = iconData;
        workspaceNameIcons = iconMap;
        saveSettings();
        workspaceIconsUpdated();
    }

    function removeWorkspaceNameIcon(workspaceName) {
        var iconMap = JSON.parse(JSON.stringify(workspaceNameIcons));
        delete iconMap[workspaceName];
        workspaceNameIcons = iconMap;
        saveSettings();
        workspaceIconsUpdated();
    }

    function getWorkspaceNameIcon(workspaceName) {
        return workspaceNameIcons[workspaceName] || null;
    }

    function addAppIdSubstitution(pattern, replacement, type) {
        var subs = JSON.parse(JSON.stringify(appIdSubstitutions));
        subs.push({
            pattern: pattern,
            replacement: replacement,
            type: type
        });
        appIdSubstitutions = subs;
        saveSettings();
    }

    function updateAppIdSubstitution(index, pattern, replacement, type) {
        var subs = JSON.parse(JSON.stringify(appIdSubstitutions));
        if (index < 0 || index >= subs.length)
            return;
        subs[index] = {
            pattern: pattern,
            replacement: replacement,
            type: type
        };
        appIdSubstitutions = subs;
        saveSettings();
    }

    function removeAppIdSubstitution(index) {
        var subs = JSON.parse(JSON.stringify(appIdSubstitutions));
        if (index < 0 || index >= subs.length)
            return;
        subs.splice(index, 1);
        appIdSubstitutions = subs;
        saveSettings();
    }

    function addMediaExcludePlayer(identity) {
        if (identity === undefined || identity === null)
            return;
        var normalizedIdentity = identity.toString().trim().toLowerCase();
        if (!normalizedIdentity)
            return;
        var list = mediaExcludePlayers ? mediaExcludePlayers.slice() : [];
        var normalizedList = list.map(function (id) {
            return id ? id.toString().trim().toLowerCase() : "";
        });
        if (normalizedList.indexOf(normalizedIdentity) >= 0)
            return;
        list.push(normalizedIdentity);
        mediaExcludePlayers = list;
        saveSettings();
    }

    function removeMediaExcludePlayer(index) {
        var list = mediaExcludePlayers ? mediaExcludePlayers.slice() : [];
        if (index < 0 || index >= list.length)
            return;
        list.splice(index, 1);
        mediaExcludePlayers = list;
        saveSettings();
    }

    property bool _pendingExpandNotificationRules: false
    property int _pendingNotificationRuleIndex: -1

    function _newNotificationRule(overrides) {
        return Object.assign({
            enabled: true,
            field: "appName",
            pattern: "",
            matchType: "contains",
            action: "default",
            urgency: "default",
            bypassDnd: false
        }, overrides || {});
    }

    function addNotificationRule() {
        var rules = JSON.parse(JSON.stringify(notificationRules || []));
        rules.push(_newNotificationRule());
        notificationRules = rules;
        saveSettings();
    }

    function addNotificationRuleForNotification(appName, desktopEntry) {
        var rules = JSON.parse(JSON.stringify(notificationRules || []));
        var pattern = desktopEntry || appName || "";
        rules.push(_newNotificationRule(pattern ? {
            field: desktopEntry ? "desktopEntry" : "appName",
            pattern: pattern,
            matchType: "exact"
        } : {}));
        notificationRules = rules;
        saveSettings();
        var index = rules.length - 1;
        _pendingExpandNotificationRules = true;
        _pendingNotificationRuleIndex = index;
        return index;
    }

    function _isMuteRule(rule) {
        return (rule.action || "").toString().toLowerCase() === "mute";
    }

    function _isDndBypassRule(rule) {
        return rule.bypassDnd === true;
    }

    function _appRuleIndex(rules, appName, desktopEntry, predicate) {
        const app = (appName || "").toString().toLowerCase();
        const desktop = (desktopEntry || "").toString().toLowerCase();
        if (!app && !desktop)
            return -1;
        return rules.findIndex(rule => {
            if (!predicate(rule) || (rule.matchType || "contains").toString().toLowerCase() !== "exact")
                return false;
            const pattern = (rule.pattern || "").toString().toLowerCase();
            const value = !rule.field || rule.field === "appName" ? app : rule.field === "desktopEntry" ? desktop : "";
            return pattern !== "" && pattern === value;
        });
    }

    function _addAppRule(appName, desktopEntry, overrides) {
        const pattern = desktopEntry || appName || "";
        if (!pattern)
            return;
        var rules = JSON.parse(JSON.stringify(notificationRules || []));
        rules.push(_newNotificationRule(Object.assign({
            field: desktopEntry ? "desktopEntry" : "appName",
            pattern: pattern,
            matchType: "exact"
        }, overrides)));
        notificationRules = rules;
        saveSettings();
    }

    function _hasNoAction(rule) {
        return (rule.action || "default").toString().toLowerCase() === "default";
    }

    // Edits the first enabled matching rule and drops it once it no longer does anything.
    function _updateAppRule(appName, desktopEntry, predicate, changes) {
        var rules = JSON.parse(JSON.stringify(notificationRules || []));
        const index = _appRuleIndex(rules, appName, desktopEntry, rule => rule.enabled !== false && predicate(rule));
        if (index === -1)
            return false;
        const rule = Object.assign(rules[index], changes);
        if (_hasNoAction(rule) && (rule.urgency || "default").toString().toLowerCase() === "default" && !_isDndBypassRule(rule))
            rules.splice(index, 1);
        notificationRules = rules;
        saveSettings();
        return true;
    }

    function addMuteRuleForApp(appName, desktopEntry) {
        if (!_updateAppRule(appName, desktopEntry, _hasNoAction, {
                action: "mute"
            }))
            _addAppRule(appName, desktopEntry, {
                action: "mute"
            });
    }

    function isAppMuted(appName, desktopEntry) {
        return _appRuleIndex(notificationRules || [], appName, desktopEntry, rule => rule.enabled !== false && _isMuteRule(rule)) !== -1;
    }

    function removeMuteRuleForApp(appName, desktopEntry) {
        _updateAppRule(appName, desktopEntry, _isMuteRule, {
            action: "default"
        });
    }

    function isAppDndBypassed(appName, desktopEntry) {
        return _appRuleIndex(notificationRules || [], appName, desktopEntry, rule => rule.enabled !== false && _isDndBypassRule(rule)) !== -1;
    }

    function setAppDndBypass(appName, desktopEntry, enabled) {
        if (!enabled) {
            _updateAppRule(appName, desktopEntry, _isDndBypassRule, {
                bypassDnd: false
            });
            return;
        }
        if (isAppDndBypassed(appName, desktopEntry))
            return;
        if (!_updateAppRule(appName, desktopEntry, () => true, {
                bypassDnd: true
            }))
            _addAppRule(appName, desktopEntry, {
                bypassDnd: true
            });
    }

    function updateNotificationRule(index, ruleData) {
        var rules = JSON.parse(JSON.stringify(notificationRules || []));
        if (index < 0 || index >= rules.length)
            return;
        var existing = rules[index] || {};
        rules[index] = Object.assign({}, existing, ruleData || {});
        notificationRules = rules;
        saveSettings();
    }

    function updateNotificationRuleField(index, key, value) {
        if (key === undefined || key === null || key === "")
            return;
        var patch = {};
        patch[key] = value;
        updateNotificationRule(index, patch);
    }

    function removeNotificationRule(index) {
        var rules = JSON.parse(JSON.stringify(notificationRules || []));
        if (index < 0 || index >= rules.length)
            return;
        rules.splice(index, 1);
        notificationRules = rules;
        saveSettings();
    }

    function getDefaultNotificationRules() {
        return Spec.SPEC.notificationRules.def;
    }

    function resetNotificationRules() {
        notificationRules = JSON.parse(JSON.stringify(Spec.SPEC.notificationRules.def));
        saveSettings();
    }

    function getDefaultAppIdSubstitutions() {
        return Spec.SPEC.appIdSubstitutions.def;
    }

    function resetAppIdSubstitutions() {
        appIdSubstitutions = JSON.parse(JSON.stringify(Spec.SPEC.appIdSubstitutions.def));
        saveSettings();
    }

    function getRegistryThemeVariant(themeId, defaultVariant) {
        var stored = registryThemeVariants[themeId];
        if (typeof stored === "string")
            return stored || defaultVariant || "";
        return defaultVariant || "";
    }

    function setRegistryThemeVariant(themeId, variantId) {
        var variants = JSON.parse(JSON.stringify(registryThemeVariants));
        variants[themeId] = variantId;
        registryThemeVariants = variants;
        saveSettings();
        if (typeof Theme !== "undefined")
            Theme.reloadCustomThemeVariant();
    }

    function getRegistryThemeMultiVariant(themeId, defaults, mode) {
        var stored = registryThemeVariants[themeId];
        if (!stored || typeof stored !== "object")
            return defaults || {};
        if ((stored.dark && typeof stored.dark === "object") || (stored.light && typeof stored.light === "object")) {
            if (!mode)
                return stored.dark || stored.light || defaults || {};
            var modeData = stored[mode];
            if (modeData && typeof modeData === "object")
                return modeData;
            return defaults || {};
        }
        return stored;
    }

    function setRegistryThemeMultiVariant(themeId, flavor, accent, mode) {
        var variants = JSON.parse(JSON.stringify(registryThemeVariants));
        var existing = variants[themeId];
        var perMode = {};
        if (existing && typeof existing === "object") {
            if ((existing.dark && typeof existing.dark === "object") || (existing.light && typeof existing.light === "object")) {
                perMode = existing;
            } else if (typeof existing.flavor === "string") {
                perMode.dark = {
                    flavor: existing.flavor,
                    accent: existing.accent || ""
                };
            }
        }
        perMode[mode || "dark"] = {
            flavor: flavor,
            accent: accent
        };
        variants[themeId] = perMode;
        registryThemeVariants = variants;
        saveSettings();
        if (typeof Theme !== "undefined")
            Theme.reloadCustomThemeVariant();
    }

    function toggleShowDock() {
        setShowDock(!showDock);
    }

    function getPluginSetting(pluginId, key, defaultValue) {
        if (!pluginSettings[pluginId]) {
            return defaultValue;
        }
        return pluginSettings[pluginId][key] !== undefined ? pluginSettings[pluginId][key] : defaultValue;
    }

    function setPluginSetting(pluginId, key, value) {
        const updated = JSON.parse(JSON.stringify(pluginSettings));
        if (!updated[pluginId]) {
            updated[pluginId] = {};
        }
        updated[pluginId][key] = value;
        pluginSettings = updated;
        savePluginSettings();
    }

    function getPluginSettingsForPlugin(pluginId) {
        const settings = pluginSettings[pluginId];
        return settings ? JSON.parse(JSON.stringify(settings)) : {};
    }

    function removeDisplayProfile(compositor, profileId) {
        if (!displayProfiles[compositor] || !displayProfiles[compositor][profileId])
            return;
        const updated = JSON.parse(JSON.stringify(displayProfiles));
        delete updated[compositor][profileId];
        displayProfiles = updated;
        saveSettings();
    }

    function setDisplayPreviousRefreshModes(compositor, modes) {
        if (JSON.stringify(displayPreviousRefreshModes[compositor] || {}) === JSON.stringify(modes || {}))
            return;
        const updated = JSON.parse(JSON.stringify(displayPreviousRefreshModes));
        if (Object.keys(modes || {}).length > 0)
            updated[compositor] = modes;
        else
            delete updated[compositor];
        displayPreviousRefreshModes = updated;
        saveSettings();
    }

    ListModel {
        id: leftWidgetsModel
    }

    ListModel {
        id: centerWidgetsModel
    }

    ListModel {
        id: rightWidgetsModel
    }

    property alias settingsFile: settingsFile

    Timer {
        id: settingsFileReloadDebounce
        interval: 50
        onTriggered: settingsFile.reload()
        repeat: false
    }

    FileView {
        id: settingsFile

        path: isGreeterMode ? "" : StandardPaths.writableLocation(StandardPaths.ConfigLocation) + "/DankMaterialShell/settings.json"
        blockLoading: true
        blockWrites: true
        atomicWrites: true
        watchChanges: !isGreeterMode
        onFileChanged: {
            if (_selfWrite) {
                _selfWrite = false;
                return;
            }
            // External file changes: reload via loadSettings() to ensure consistent processing
            if (!_loading && _hasLoaded && !isGreeterMode) {
                settingsFileReloadDebounce.restart();
            }
        }
        onLoaded: {
            root._settingsFileMissing = false;
            // Initial load is handled by loadSettings() in Component.onCompleted
            // This handler only processes external file changes (reloads)
            if (isGreeterMode)
                return;
            if (!_loading && _hasLoaded) {
                // External edit detected - reload with full processing
                loadSettings();
            }
        }
        onLoadFailed: error => {
            if (isGreeterMode)
                return;
            root._settingsFileMissing = error === FileViewError.FileNotFound;
            applyStoredTheme();
        }
        onSaveFailed: error => {
            root._isReadOnly = true;
            root._hasUnsavedChanges = root._checkForUnsavedChanges();
        }
    }

    FileView {
        id: pluginSettingsFile

        path: isGreeterMode ? "" : pluginSettingsPath
        blockLoading: true
        blockWrites: true
        atomicWrites: true
        printErrors: false
        watchChanges: !isGreeterMode
        onLoaded: {
            if (isGreeterMode)
                return;
            parsePluginSettings(pluginSettingsFile.text());
        }
        onLoadFailed: error => {
            if (isGreeterMode)
                return;
            const msg = String(error || "");
            if (!_isMissingPluginSettingsError(error))
                log.warn("Failed to load plugin_settings.json. Error:", msg);
            _resetPluginSettings();
        }
    }

    property bool pluginSettingsFileExists: false

    Process {
        id: settingsWritableCheckProcess

        property string settingsPath: Paths.strip(settingsFile.path)

        command: ["sh", "-c", "[ ! -f \"" + settingsPath + "\" ] || [ -w \"" + settingsPath + "\" ] && echo 'writable' || echo 'readonly'"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const result = text.trim();
                root._onWritableCheckComplete(result === "writable");
            }
        }
    }
}
