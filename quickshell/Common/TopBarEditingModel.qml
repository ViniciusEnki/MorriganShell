pragma Singleton
pragma ComponentBehavior: Bound

import QtCore
import QtQuick
import Quickshell
import qs.Common
import qs.Services

Singleton {
    id: root

    readonly property var log: Log.scoped("TopBarEditingModel")

    // ========================================================================
    // Selection State
    // ========================================================================

    // Current layout being edited: "standard", "frame", or "island"
    property string editingLayout: "standard"

    // Bar instance ID being edited (for standard/island layouts)
    property string editingBarId: ""

    // Whether the model has been initialized from real state
    property bool initialized: false

    // Whether there are uncommitted property changes in the editing buffer
    // (distinct from layout/barId context changes)
    property bool hasDraftChanges: false

    // Whether the editing layout differs from the currently applied layout
    readonly property bool hasLayoutChange: editingLayout !== _originalEditingLayout

    // Whether the editing barId differs from the originally selected barId
    readonly property bool hasBarIdChange: editingBarId !== _originalEditingBarId

    // Aggregate: any pending operation relevant for future application
    readonly property bool hasPendingChanges: hasDraftChanges || hasLayoutChange || hasBarIdChange

    // Whether application is currently available (atomic transaction not yet implemented)
    readonly property bool canApply: initialized && hasPendingChanges

    // ========================================================================
    // Editing Buffers (isolated from real SettingsData)
    // ========================================================================

    // Frame configuration buffer (global)
    property var frameConfig: ({
        "frameEnabled": false,
        "frameMode": "connected",
        "frameRounding": 23,
        "frameThickness": 16,
        "frameBarSize": 40,
        "frameOpacity": 1.0,
        "frameColor": "",
        "frameBarInsetPadding": -1,
        "frameBlurEnabled": true,
        "frameCloseGaps": true,
        "frameLauncherEmergeSide": "bottom",
        "frameLauncherArcExtender": false,
        "frameLauncherEdgeHover": false,
        "frameShowOnOverview": false,
        "frameScreenPreferences": ["all"]
    })

    // Bar configuration buffers (per instance, for standard/island)
    // Map: barId → { config, originalConfig }
    property var barConfigs: ({})

    // Currently active bar config (derived from editingBarId)
    readonly property var barConfig: (isEditingPerInstance && barConfigs[editingBarId]) ? barConfigs[editingBarId].config : null

    // Snapshot of the original frame state for hasChanges comparison and reset
    property var _originalFrameConfig: null

    // Snapshot of original editing context
    property var _originalEditingLayout: "standard"
    property var _originalEditingBarId: ""

    // Visual properties that are sanitized when a bar becomes Frame-hosted in connected mode.
    // Used to report exactly which of these were explicitly modified by the editor,
    // so SettingsData can distinguish "user changed this" from "copied from state".
    readonly property var _visualPropertyKeys: [
        "shadowIntensity",
        "squareCorners",
        "attachToScreenEdge",
        "gothCornersEnabled",
        "borderEnabled"
    ]

    // ========================================================================
    // Computed State
    // ========================================================================

    readonly property bool isEditingFrame: editingLayout === "frame"
    readonly property bool isEditingIsland: editingLayout === "island"
    readonly property bool isEditingStandard: editingLayout === "standard"

    readonly property bool isEditingPerInstance: isEditingStandard || isEditingIsland

    // ========================================================================
    // Internal: Layout defaults (mirror SettingsData defaults)
    // ========================================================================

    readonly property var _frameDefaults: ({
        "frameEnabled": false,
        "frameMode": "connected",
        "frameRounding": 23,
        "frameThickness": 16,
        "frameBarSize": 40,
        "frameOpacity": 1.0,
        "frameColor": "",
        "frameBarInsetPadding": -1,
        "frameBlurEnabled": true,
        "frameCloseGaps": true,
        "frameLauncherEmergeSide": "bottom",
        "frameLauncherArcExtender": false,
        "frameLauncherEdgeHover": false,
        "frameShowOnOverview": false,
        "frameScreenPreferences": ["all"]
    })

    readonly property var _barDefaults: ({
        "id": "default",
        "name": "Main Bar",
        "layout": "standard",
        "enabled": true,
        "position": 0,
        "screenPreferences": ["all"],
        "showOnLastDisplay": true,
        "leftWidgets": ["launcherButton", "workspaceSwitcher", "focusedWindow"],
        "centerWidgets": ["music", "clock", "weather"],
        "rightWidgets": ["systemTray", "clipboard", "cpuUsage", "memUsage", "notificationButton", "battery", "controlCenterButton"],
        "spacing": 4,
        "innerPadding": 4,
        "barInsetPadding": -1,
        "barLengthPadding": 0,
        "bottomGap": 0,
        "attachToScreenEdge": false,
        "transparency": 1.0,
        "widgetTransparency": 1.0,
        "squareCorners": false,
        "noBackground": false,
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
    })

    readonly property var _islandDefaults: ({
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

    // ========================================================================
    // Frame Property Inventory (for reference and validation)
    // ========================================================================
    // Source: SettingsData.qml lines 322-380+
    // Properties with onChanged handlers that call saveSettings():
    //   frameEnabled, frameThickness, barInsetPaddingShared, barInsetPaddingSyncAll,
    //   frameBarInsetPadding, frameRounding, frameColor, frameOpacity,
    //   frameScreenPreferences, frameBarSize, frameShowOnOverview,
    //   frameBlurEnabled, frameCloseGaps, frameLauncherEmergeSide,
    //   frameLauncherArcExtender, frameLauncherEdgeHover, frameMode
    // Derived/computed:
    //   connectedFrameModeActive, effectiveFrameColor
    // Additional frame-related (from SettingsData):
    //   frameBarInsetPadding, frameBarSize, frameBarInsetPadding, frameRounding,
    //   frameColor, frameOpacity, frameBlurEnabled, frameCloseGaps,
    //   frameLauncherEmergeSide, frameLauncherArcExtender, frameLauncherEdgeHover,
    //   frameShowOnOverview, frameScreenPreferences, frameMode,
    //   connectedFrameBarStyleBackups, frameThickness, frameBarInsetPadding,
    //   barInsetPaddingShared, barInsetPaddingSyncAll
    // Total: ~20+ frame-related properties

    // ========================================================================
    // Initialization
    // ========================================================================

    function initializeFromReal() {
        if (initialized && !hasDraftChanges)
            return;

        // Determine the real layout state
        const realFrameEnabled = SettingsData.frameEnabled;
        let realLayout;
        let realBarId = SettingsUiState.selectedBarId;
        let targetConfig = null;

        if (realFrameEnabled) {
            realLayout = "frame";
        } else {
            const configs = SettingsData.barConfigs || [];
            const selectedConfig = SettingsData.getBarConfig(realBarId) ?? configs.find(cfg => cfg.enabled) ?? configs[0] ?? null;
            if (selectedConfig && SettingsData.isIslandBarConfig(selectedConfig)) {
                realLayout = "island";
            } else {
                realLayout = "standard";
            }
            targetConfig = selectedConfig;
        }

        // Initialize editing state to match real state
        editingLayout = realLayout;
        editingBarId = realBarId;
        _originalEditingLayout = realLayout;
        _originalEditingBarId = realBarId;

        // Deep clone frame configuration
        frameConfig = _deepCloneFrameConfig();
        // Store original frame config snapshot
        const originalFrame = _deepCloneFrameConfig();

        // Initialize barConfigs map with the target config
        const newBarConfigs = {};
        if (targetConfig) {
            const cloned = _deepCloneBarConfig(targetConfig);
            newBarConfigs[realBarId] = { config: cloned, originalConfig: _deepClone(cloned) };
        } else if (realLayout === "island" || realLayout === "standard") {
            // No suitable bar config found, create a fresh default
            const tempConfig = _createDefaultBarConfig(realLayout === "island");
            newBarConfigs[realBarId] = { config: tempConfig, originalConfig: _deepClone(tempConfig) };
        } else {
            const tempConfig = _createDefaultBarConfig(false);
            newBarConfigs[realBarId] = { config: tempConfig, originalConfig: _deepClone(tempConfig) };
        }

        barConfigs = newBarConfigs;

        // Store original snapshots
        _originalFrameConfig = originalFrame;
        _originalEditingLayout = realLayout;
        _originalEditingBarId = realBarId;

        // Mark initial state as clean
        hasDraftChanges = false;
        initialized = true;

        log.info("Initialized editing model:", { editingLayout, editingBarId, realLayout, realBarId, barConfigs: Object.keys(barConfigs) });
    }

    // ========================================================================
    // Deep Cloning Utilities
    // ========================================================================

    function _deepClone(obj) {
        if (obj === null || obj === undefined)
            return obj;
        if (Array.isArray(obj))
            return obj.map(v => _deepClone(v));
        if (typeof obj === "object") {
            const out = {};
            for (const k in obj)
                out[k] = _deepClone(obj[k]);
            return out;
        }
        return obj;
    }

    function _deepCloneFrameConfig() {
        return {
            "frameEnabled": SettingsData.frameEnabled,
            "frameMode": SettingsData.frameMode,
            "frameRounding": SettingsData.frameRounding,
            "frameThickness": SettingsData.frameThickness,
            "frameBarSize": SettingsData.frameBarSize,
            "frameOpacity": SettingsData.frameOpacity,
            "frameColor": SettingsData.frameColor,
            "frameBarInsetPadding": SettingsData.frameBarInsetPadding,
            "frameBlurEnabled": SettingsData.frameBlurEnabled,
            "frameCloseGaps": SettingsData.frameCloseGaps,
            "frameLauncherEmergeSide": SettingsData.frameLauncherEmergeSide,
            "frameLauncherArcExtender": SettingsData.frameLauncherArcExtender,
            "frameLauncherEdgeHover": SettingsData.frameLauncherEdgeHover,
            "frameShowOnOverview": SettingsData.frameShowOnOverview,
            "frameScreenPreferences": _deepClone(SettingsData.frameScreenPreferences)
        };
    }

    function _deepCloneBarConfig(config) {
        const out = _deepClone(config);

        // Ensure island properties have defaults
        for (const key in root._islandDefaults) {
            if (out[key] === undefined)
                out[key] = root._islandDefaults[key];
        }
        // Ensure bar defaults
        for (const key in root._barDefaults) {
            if (out[key] === undefined)
                out[key] = root._barDefaults[key];
        }

        return out;
    }

    function _createDefaultBarConfig(makeIsland) {
        const newId = "bar" + Date.now();
        const config = _deepClone(root._barDefaults);
        config.id = newId;
        config.name = "Bar " + (SettingsData.barConfigs.length + 1);
        config.enabled = true;
        config.screenPreferences = ["all"];
        if (makeIsland) {
            config.island = true;
            config.layout = "island";
            for (const key in root._islandDefaults) {
                config[key] = root._islandDefaults[key];
            }
        }
        return config;
    }

    function _getOrCreateBarConfigEntry(barId) {
        if (barConfigs[barId])
            return barConfigs[barId];

        const config = SettingsData.getBarConfig(barId);
        if (config) {
            const cloned = _deepCloneBarConfig(config);
            return { config: cloned, originalConfig: _deepClone(cloned) };
        }

        // Create temporary config for non-existent bar
        const isIsland = (editingLayout === "island");
        const tempConfig = _createDefaultBarConfig(isIsland);
        tempConfig.id = barId;
        return { config: tempConfig, originalConfig: _deepClone(tempConfig) };
    }

    function _ensureBarConfigEntry(barId) {
        if (!barConfigs[barId]) {
            barConfigs[barId] = _getOrCreateBarConfigEntry(barId);
        }
        return barConfigs[barId];
    }

    // ========================================================================
    // Layout Selection
    // ========================================================================

    function setLayout(layout) {
        if (!initialized)
            initializeFromReal();

        if (editingLayout === layout)
            return;

        // Preserve current buffer state - do NOT discard drafts
        // The user can explicitly reset if they want to discard

        const oldLayout = editingLayout;
        editingLayout = layout;
        // Note: _originalEditingLayout is NOT updated here - it represents the
        // originally applied layout, used for hasLayoutChange detection

        // When switching to frame, barId is irrelevant (global)
        // When switching to standard/island, ensure we have a valid barId
        if (layout === "frame") {
            // Frame is global, barId not needed for editing
        } else {
            // Ensure we have a valid barId for standard/island
            if (!editingBarId || !SettingsData.getBarConfig(editingBarId)) {
                // Try to find a suitable bar config for this layout
                const configs = SettingsData.barConfigs || [];
                let target = null;
                if (layout === "island") {
                    target = configs.find(cfg => cfg.island === true && cfg.enabled);
                } else {
                    target = configs.find(cfg => cfg.island !== true && cfg.enabled);
                }
                if (target) {
                    editingBarId = target.id;
                } else if (configs.length > 0) {
                    editingBarId = configs[0].id;
                }
            }

            // Ensure bar config entry exists for this barId
            _ensureBarConfigEntry(editingBarId);
        }

        // hasDraftChanges is NOT reset - drafts are preserved across layout switches
        // _updateHasDraftChanges() will be called automatically via bindings
        log.info("Layout changed:", { from: editingLayout, to: layout, editingBarId, hasDraftChanges });
    }

    // ========================================================================
    // Instance Selection
    // ========================================================================

    function setBarId(barId) {
        if (!initialized)
            initializeFromReal();

        if (!isEditingPerInstance) {
            log.warn("Cannot setBarId when editing frame layout");
            return;
        }

        const config = SettingsData.getBarConfig(barId);
        if (!config) {
            log.warn("Bar config not found:", barId);
            return;
        }

        // Validate compatibility with current layout
        const isIsland = SettingsData.isIslandBarConfig(config);
        if (editingLayout === "island" && !isIsland) {
            log.warn("Selected bar is not an island, but editing island layout");
            // Allow anyway - user might want to convert
        }
        if (editingLayout === "standard" && isIsland) {
            log.warn("Selected bar is an island, but editing standard layout");
            // Allow anyway
        }

        editingBarId = barId;
        // _originalEditingBarId is NOT updated - it represents the originally selected bar

        // Ensure bar config entry exists
        _ensureBarConfigEntry(barId);

        log.info("Bar ID changed:", { barId, editingLayout, isIsland: SettingsData.isIslandBarConfig(config) });
    }

    // ========================================================================
    // Read/Write API
    // ========================================================================

    // Read a value from the editing buffer
    // Path format: "frameConfig.frameRounding" or "barConfig.transparency"
    function read(path) {
        if (!path)
            return undefined;

        const parts = path.split(".");
        if (parts.length < 2)
            return undefined;

        const scope = parts[0];
        const key = parts.slice(1).join(".");

        if (scope === "frameConfig" && isEditingFrame) {
            return _getNested(frameConfig, key);
        }
        if (scope === "barConfig" && isEditingPerInstance && barConfig) {
            return _getNested(barConfig, key);
        }
        if (scope === "editingLayout") {
            return editingLayout;
        }
        if (scope === "editingBarId") {
            return editingBarId;
        }
        if (scope === "hasDraftChanges") {
            return hasDraftChanges;
        }
        if (scope === "hasLayoutChange") {
            return hasLayoutChange;
        }
        if (scope === "hasBarIdChange") {
            return hasBarIdChange;
        }
        if (scope === "hasPendingChanges") {
            return hasPendingChanges;
        }
        if (scope === "canApply") {
            return canApply;
        }
        if (scope === "applyConsequences") {
            return applyConsequences;
        }
        return undefined;
    }

    // Write a value to the editing buffer
    // Path format: "frameConfig.frameRounding" or "barConfig.transparency"
    function write(path, value) {
        if (!initialized)
            initializeFromReal();

        if (!path)
            return false;

        const parts = path.split(".");
        if (parts.length < 2)
            return false;

        const scope = parts[0];
        const key = parts.slice(1).join(".");

        if (scope === "frameConfig" && isEditingFrame) {
            return _setNested(frameConfig, key, value);
        }
        if (scope === "barConfig" && isEditingPerInstance && barConfig) {
            return _setNested(barConfig, key, value);
        }
        return false;
    }

    function _getNested(obj, path) {
        if (!obj)
            return undefined;
        const parts = path.split(".");
        let current = obj;
        for (const part of parts) {
            if (current === null || current === undefined)
                return undefined;
            current = current[part];
        }
        return current;
    }

    function _setNested(obj, path, value) {
        if (!obj)
            return false;

        const parts = path.split(".");
        let current = obj;
        for (let i = 0; i < parts.length - 1; i++) {
            const part = parts[i];
            if (current[part] === null || current[part] === undefined) {
                // Auto-create nested objects
                current[part] = {};
            }
            current = current[part];
        }
        const lastKey = parts[parts.length - 1];
        if (current[lastKey] === value)
            return false; // No change

        current[lastKey] = value;
        _updateHasDraftChanges();
        return true;
    }

    // ========================================================================
    // Draft Change Tracking
    // ========================================================================

    function _updateHasDraftChanges() {
        hasDraftChanges = _configsDiffer(frameConfig, _originalFrameConfig) ||
                          (barConfig && _configsDiffer(barConfig, barConfigs[editingBarId]?.originalConfig));
    }

    function _configsDiffer(a, b) {
        if (a === b)
            return false;
        if (!a || !b)
            return a !== b;
        if (Array.isArray(a) && Array.isArray(b)) {
            if (a.length !== b.length)
                return true;
            for (let i = 0; i < a.length; i++)
                if (!_deepEqual(a[i], b[i]))
                    return true;
            return false;
        }
        if (typeof a === "object" && typeof b === "object") {
            const keysA = Object.keys(a);
            const keysB = Object.keys(b);
            if (keysA.length !== keysB.length)
                return true;
            for (const k of keysA)
                if (!_deepEqual(a[k], b[k]))
                    return true;
            return false;
        }
        return a !== b;
    }

    function _deepEqual(a, b) {
        if (a === b)
            return true;
        if (!a || !b)
            return false;
        if (Array.isArray(a) && Array.isArray(b)) {
            if (a.length !== b.length)
                return false;
            for (let i = 0; i < a.length; i++)
                if (!_deepEqual(a[i], b[i]))
                    return false;
            return true;
        }
        if (typeof a === "object" && typeof b === "object") {
            const keysA = Object.keys(a);
            const keysB = Object.keys(b);
            if (keysA.length !== keysB.length)
                return false;
            for (const k of keysA)
                if (!_deepEqual(a[k], b[k]))
                    return false;
            return true;
        }
        return a === b;
    }

    // ========================================================================
    // Reset / Sync
    // ========================================================================

    function reset() {
        if (!initialized)
            return;

        editingLayout = _originalEditingLayout;
        editingBarId = _originalEditingBarId;
        frameConfig = _deepClone(_getOriginalFrameConfig());
        // Restore all bar configs from their originals
        const restoredBarConfigs = {};
        for (const barId in barConfigs) {
            const entry = barConfigs[barId];
            if (entry?.originalConfig) {
                restoredBarConfigs[barId] = {
                    config: _deepClone(entry.originalConfig),
                    originalConfig: _deepClone(entry.originalConfig)
                };
            }
        }
        barConfigs = restoredBarConfigs;
        hasDraftChanges = false;
        log.info("Editing model reset");
    }

    function _getOriginalFrameConfig() {
        return _originalFrameConfig || _deepCloneFrameConfig();
    }

    // Retorna as chaves das cinco propriedades visuais que foram alteradas no buffer
    // de edição em relação ao estado original (baseline da edição).
    // A comparação é feita contra originalConfig (estado no início da edição),
    // não contra o estado persistido, que pode estar sanitizado.
    function _getChangedVisualKeys(barId) {
        const entry = barConfigs[barId];
        if (!entry || !entry.originalConfig) return [];
        const changed = [];
        for (let i = 0; i < _visualPropertyKeys.length; i++) {
            const key = _visualPropertyKeys[i];
            if (entry.config[key] !== entry.originalConfig[key]) {
                changed.push(key);
            }
        }
        return changed;
    }

    function syncFromReal() {
        if (!initialized)
            return;

        // Check if real state has diverged from our original snapshot
        const realFrameEnabled = SettingsData.frameEnabled;
        let realLayout;
        if (realFrameEnabled) {
            realLayout = "frame";
        } else {
            const configs = SettingsData.barConfigs || [];
            const selectedConfig = SettingsData.getBarConfig(SettingsUiState.selectedBarId);
            realLayout = (selectedConfig && SettingsData.isIslandBarConfig(selectedConfig)) ? "island" : "standard";
        }

        // If real layout changed externally, we have a conflict
        if (realLayout !== _originalEditingLayout) {
            log.warn("External layout change detected:", { real: realLayout, editing: _originalEditingLayout });
            // Don't auto-sync - preserve the user's editing intent
            // The user can explicitly reset if they want to sync
            return false;
        }

        // If editing same layout, check if real config changed
        if (editingLayout === "frame" && realFrameEnabled) {
            const realFrameConfig = _deepCloneFrameConfig();
            if (_configsDiffer(realFrameConfig, _originalFrameConfig)) {
                log.warn("External frame config change detected");
                // Don't auto-sync - preserve editing buffer
                return false;
            }
        }

        return true; // No conflicts
    }

    // ========================================================================
    // Application (Blocked - Atomic Transaction Not Implemented)
    // ========================================================================

    function apply() {
        if (!canApply) {
            log.error("Application blocked: atomic transaction safety checks not passed");
            return { success: false, message: "Application blocked: safety checks not passed" };
        }
        if (!initialized || !hasPendingChanges)
            return { success: true, message: "No changes to apply" };

        log.info("Applying changes:", { editingLayout, hasDraftChanges, hasLayoutChange, hasBarIdChange });

        // Prepare transaction for SettingsData
        const transaction = {
            frameConfig: isEditingFrame ? frameConfig : undefined,
            barConfigs: isEditingPerInstance ? (function() {
                const configs = {};
                for (const barId in barConfigs) {
                    configs[barId] = barConfigs[barId].config;
                }
                return configs;
            })() : undefined,
            barConfigChangedKeys: isEditingPerInstance ? (function() {
                const keys = {};
                for (const barId in barConfigs) {
                    const changed = _getChangedVisualKeys(barId);
                    if (changed.length > 0) keys[barId] = changed;
                }
                return keys;
            })() : undefined,
            frameStyleBackups: isEditingFrame ? undefined : undefined, // Frame style backups managed by SettingsData
        };

        // Delegate to SettingsData transaction
        const result = SettingsData.transactionAPI.applyTransaction({
            frameConfig: transaction.frameConfig,
            barConfigs: transaction.barConfigs,
            barConfigChangedKeys: transaction.barConfigChangedKeys,
            frameStyleBackups: transaction.frameStyleBackups,
        });

        if (result.success) {
            // Update our snapshots to match the applied state
            if (isEditingFrame) {
                _originalFrameConfig = SettingsData.transactionAPI.deepClone(SettingsData.getFrameConfigSnapshot());
                _originalEditingLayout = "frame";
            } else if (isEditingPerInstance) {
                if (barConfigs[editingBarId]) {
                    barConfigs[editingBarId].originalConfig = SettingsData.transactionAPI.deepClone(barConfig);
                }
                _originalEditingLayout = editingLayout;
                _originalEditingBarId = editingBarId;
            }
            hasDraftChanges = false;
            log.info("Transaction applied successfully:", result);
            return { success: true, message: "Layout applied successfully" };
        } else {
            log.error("Transaction failed:", result.error);
            return { success: false, message: result.error };
        }
    }

    function _applyFrame() {
        const wasFrameEnabled = SettingsData.frameEnabled;
        const willEnableFrame = frameConfig.frameEnabled;

        if (willEnableFrame && !wasFrameEnabled) {
            // Enabling frame requires clearing islands
            // This is done automatically by SettingsData.set("frameEnabled", true)
            // which calls clearIslandBars()
        }

        const frameProps = [
            "frameEnabled", "frameMode", "frameRounding", "frameThickness",
            "frameBarSize", "frameOpacity", "frameColor", "frameBarInsetPadding",
            "frameBlurEnabled", "frameCloseGaps", "frameLauncherEmergeSide",
            "frameLauncherArcExtender", "frameLauncherEdgeHover", "frameShowOnOverview"
        ];

        for (const prop of frameProps) {
            if (frameConfig[prop] !== undefined) {
                SettingsData.set(prop, frameConfig[prop]);
            }
        }

        if (frameConfig.frameScreenPreferences !== undefined) {
            SettingsData.set("frameScreenPreferences", frameConfig.frameScreenPreferences);
        }

        if (frameConfig.frameEnabled && frameConfig.frameMode === "connected") {
            // _reconcileConnectedFrameBarStyles() triggered automatically
        }

        // Update snapshots
        _originalFrameConfig = _deepClone(frameConfig);
        _originalEditingLayout = "frame";

        SettingsData.updateFrameCompositorLayout();

        hasDraftChanges = false;

        log.info("Frame layout applied successfully");
        return { success: true, message: "Frame layout applied" };
    }

    function _applyIsland() {
        if (!editingBarId) {
            return { success: false, message: "No bar instance selected for island" };
        }

        // Não desligar frameEnabled diretamente. A reconciliação da infraestrutura
        // Frame é feita por SettingsData.updateBarConfig() via _hasActiveFrameDemand(),
        // que preserva consumidores independentes (dock no Frame, hover zone do
        // launcher, modo separate) quando a barra deixa de ser Frame-hosted.
        const existingConfig = SettingsData.getBarConfig(editingBarId);
        if (!existingConfig) {
            const newConfig = _deepClone(barConfig);
            newConfig.id = editingBarId;
            newConfig.island = true;
            newConfig.enabled = true;
            if ((newConfig.screenPreferences ?? []).length === 0)
                newConfig.screenPreferences = ["all"];

            SettingsData.addBarConfig(newConfig);
        } else {
            SettingsData.updateBarConfig(editingBarId, {
                island: true,
                enabled: true,
                screenPreferences: barConfig.screenPreferences ?? ["all"]
            });
        }

        const islandProps = [];
        for (const key in barConfig) {
            if (key in root._islandDefaults || key in root._barDefaults) {
                islandProps.push(key);
            }
        }

        const updates = {};
        for (const prop of islandProps) {
            if (barConfig[prop] !== undefined) {
                updates[prop] = barConfig[prop];
            }
        }

        if (Object.keys(updates).length > 0) {
            SettingsData.updateBarConfig(editingBarId, updates);
        }

        // Update snapshots
        if (barConfigs[editingBarId]) {
            barConfigs[editingBarId].originalConfig = _deepClone(barConfig);
        }
        _originalEditingLayout = "island";
        _originalEditingBarId = editingBarId;

        // Update frame config snapshot (frame disabled)
        _originalFrameConfig = _deepCloneFrameConfig();
        frameConfig.frameEnabled = false;

        hasDraftChanges = false;

        log.info("Island layout applied:", { barId: editingBarId });
        return { success: true, message: "Island layout applied" };
    }

    function _applyStandard() {
        if (!editingBarId) {
            return { success: false, message: "No bar instance selected for standard layout" };
        }

        // Não desligar frameEnabled diretamente. A reconciliação da infraestrutura
        // Frame é feita por SettingsData.updateBarConfig() via _hasActiveFrameDemand(),
        // que preserva consumidores independentes (dock no Frame, hover zone do
        // launcher, modo separate) quando a barra deixa de ser Frame-hosted.
        SettingsData.updateBarConfig(editingBarId, {
            island: false
        });

        const updates = {};
        for (const key in barConfig) {
            if (key in root._barDefaults && !(key in root._islandDefaults)) {
                if (barConfig[key] !== undefined) {
                    updates[key] = barConfig[key];
                }
            }
        }

        if (Object.keys(updates).length > 0) {
            SettingsData.updateBarConfig(editingBarId, updates);
        }

        if (barConfigs[editingBarId]) {
            barConfigs[editingBarId].originalConfig = _deepClone(barConfig);
        }
        _originalEditingLayout = "standard";
        _originalEditingBarId = editingBarId;

        _originalFrameConfig = _deepCloneFrameConfig();
        frameConfig.frameEnabled = false;

        hasDraftChanges = false;

        log.info("Standard layout applied:", { barId: editingBarId });
        return { success: true, message: "Standard layout applied" };
    }

    // ========================================================================
    // Helper: Check if applying current layout would have consequences
    // ========================================================================

    readonly property var applyConsequences: {
        if (editingLayout === "frame") {
            const willEnable = frameConfig.frameEnabled;
            const wasEnabled = SettingsData.frameEnabled;
            const consequences = [];

            if (willEnable && !wasEnabled) {
                consequences.push({
                    type: "warning",
                    key: "frameEnable",
                    title: I18n.tr("Frame will be enabled globally"),
                    detail: I18n.tr("This affects all bars and surfaces. Connected mode will sanitize bar styles (shadows, corners, borders).")
                });

                if (SettingsData.islandBarConfigs.length > 0) {
                    consequences.push({
                        type: "warning",
                        key: "islandsRemoved",
                        title: I18n.tr("Existing Islands will be removed"),
                        detail: I18n.tr("Frame mode cannot coexist with Islands. %1 Island instance(s) will be converted to standard bars.", "number of islands").arg(SettingsData.islandBarConfigs.length)
                    });
                }
            }

            if (!willEnable && SettingsData.connectedFrameModeActive) {
                consequences.push({
                    type: "info",
                    key: "connectedModeOff",
                    title: I18n.tr("Connected Frame mode will be disabled"),
                    detail: I18n.tr("Bar styles will be restored from backups.")
                });
            }

            return consequences;
        }

        if (editingLayout === "island") {
            const consequences = [];

            if (SettingsData.frameEnabled) {
                consequences.push({
                    type: "warning",
                    key: "frameDisabled",
                    title: I18n.tr("Frame will be disabled"),
                    detail: I18n.tr("Enabling an Island requires Frame to be disabled globally.")
                });
            }

            return consequences;
        }

        if (editingLayout === "standard") {
            const consequences = [];

            if (SettingsData.frameEnabled) {
                consequences.push({
                    type: "warning",
                    key: "frameDisabled",
                    title: I18n.tr("Frame will be disabled"),
                    detail: I18n.tr("Standard layout requires Frame to be disabled globally.")
                });
            }

            return consequences;
        }

        return [];
    }

    // ========================================================================
    // Debug / Introspection
    // ========================================================================

    function dumpState() {
        log.info("=== TopBarEditingModel State ===");
        log.info("initialized:", initialized);
        log.info("editingLayout:", editingLayout);
        log.info("editingBarId:", editingBarId);
        log.info("hasDraftChanges:", hasDraftChanges);
        log.info("hasLayoutChange:", hasLayoutChange);
        log.info("hasBarIdChange:", hasBarIdChange);
        log.info("hasPendingChanges:", hasPendingChanges);
        log.info("canApply:", canApply);
        log.info("isEditingFrame:", isEditingFrame);
        log.info("isEditingIsland:", isEditingIsland);
        log.info("isEditingStandard:", isEditingStandard);
        log.info("frameConfig:", frameConfig);
        log.info("barConfig:", barConfig);
        log.info("barConfigs keys:", Object.keys(barConfigs));
        log.info("applyConsequences:", applyConsequences);
    }

    Component.onCompleted: {
        // Auto-initialize on first access
    }
}
