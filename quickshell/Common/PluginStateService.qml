pragma Singleton
pragma ComponentBehavior: Bound

import QtCore
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Services
import "settings/SessionSpec.js" as SessionSpec
import "settings/SessionStore.js" as SessionStore

Singleton {
    id: root
    readonly property var log: Log.scoped("PluginStateService")

    // State storage
    property var _persistentState: ({})      // plugin_settings.json - persistent settings
    property var _sessionState: ({})         // session.json - session-backed plugin state
    property var _operationalState: ({})     // in-memory - runtime operational state
    property var _dirtyPersistentPlugins: ({})
    property var _dirtySessionPlugins: ({})

    // Timers for debounced writes
    Timer {
        id: _persistentWriteTimer
        interval: 150
        repeat: false
        onTriggered: _flushPersistentState()
    }

    Timer {
        id: _sessionWriteTimer
        interval: 150
        repeat: false
        onTriggered: _flushSessionState()
    }

    // File paths
    readonly property string _persistentStatePath: Paths.strip(StandardPaths.writableLocation(StandardPaths.ConfigLocation)) + "/dms/plugin_state.json"
    readonly property string _sessionStatePath: Paths.strip(StandardPaths.writableLocation(StandardPaths.GenericDataLocation)) + "/dms/session_plugin_state.json"

    // Declarative FileView for persistent state
    FileView {
        id: _persistentStateView
        path: root._persistentStatePath
        blockLoading: false
        blockWrites: true
        atomicWrites: true
        onLoaded: {
            try {
                const content = _persistentStateView.text();
                if (content && content.trim()) {
                    _persistentState = JSON.parse(content);
                } else {
                    _persistentState = {};
                }
            } catch (e) {
                log.warn("Failed to load persistent plugin state:", e.message);
                _persistentState = {};
            }
        }
    }

    // Declarative FileView for session state
    FileView {
        id: _sessionStateView
        path: root._sessionStatePath
        blockLoading: false
        blockWrites: true
        atomicWrites: true
        onLoaded: {
            try {
                const content = _sessionStateView.text();
                if (content && content.trim()) {
                    _sessionState = JSON.parse(content);
                } else {
                    _sessionState = {};
                }
            } catch (e) {
                log.warn("Failed to load session plugin state:", e.message);
                _sessionState = {};
            }
        }
    }

    // Migration FileView for reading raw plugin_state.json (top-level keys)
    FileView {
        id: _migrationView
        blockLoading: false
        blockWrites: true
    }

    // Writers (set after load)
    property var _persistentStateWriter: null
    property var _sessionStateWriter: null

    // Signals
    signal pluginPersistentStateChanged(string pluginId)
    signal pluginSessionStateChanged(string pluginId)
    signal pluginOperationalStateChanged(string pluginId)

    Component.onCompleted: {
        // Wait for declarative FileViews to load
        _persistentStateWriter = _persistentStateView;
        _sessionStateWriter = _sessionStateView;
    }

    // ========================================================================
    // Persistent State (plugin_settings.json) - survives shell restarts
    // ========================================================================

    function _loadPersistentState() {
        // Now loaded declaratively via _persistentStateView.onLoaded
    }

    function _flushPersistentState() {
        const dirty = _dirtyPersistentPlugins;
        _dirtyPersistentPlugins = {};
        for (const pluginId in dirty) {
            _writePersistentState(pluginId);
        }
    }

    function _writePersistentState(pluginId) {
        _ensureStateDir();
        const content = JSON.stringify(_persistentState || {}, null, 2);
        if (_persistentStateWriter) {
            _persistentStateWriter.setText(content);
        } else {
            try {
                _persistentStateWriter = _persistentStateView;
                _persistentStateView.loaded.connect(() => _persistentStateView.setText(content));
            } catch (e) {
                log.warn("Failed to write persistent state for", pluginId, e.message);
            }
        }
    }

    function getPersistentState(pluginId, key, defaultValue) {
        const state = _persistentState[pluginId];
        if (!state)
            return defaultValue;
        return state[key] !== undefined ? state[key] : defaultValue;
    }

    function setPersistentState(pluginId, key, value) {
        if (!_persistentState[pluginId])
            _persistentState[pluginId] = {};
        _persistentState[pluginId][key] = value;
        _dirtyPersistentPlugins[pluginId] = true;
        _persistentWriteTimer.restart();
        pluginPersistentStateChanged(pluginId);
    }

    function removePersistentStateKey(pluginId, key) {
        if (!_persistentState[pluginId])
            return;
        delete _persistentState[pluginId][key];
        if (Object.keys(_persistentState[pluginId]).length === 0)
            delete _persistentState[pluginId];
        _dirtyPersistentPlugins[pluginId] = true;
        _persistentWriteTimer.restart();
        pluginPersistentStateChanged(pluginId);
    }

    function clearPersistentState(pluginId) {
        if (!_persistentState[pluginId])
            return;
        delete _persistentState[pluginId];
        _dirtyPersistentPlugins[pluginId] = true;
        _persistentWriteTimer.restart();
        pluginPersistentStateChanged(pluginId);
    }

    // ========================================================================
    // Session State (session.json) - survives session but not restart
    // ========================================================================

    function _loadSessionState() {
        // Now loaded declaratively via _sessionStateView.onLoaded
    }

    function _flushSessionState() {
        const dirty = _dirtySessionPlugins;
        _dirtySessionPlugins = {};
        for (const pluginId in dirty) {
            _writeSessionState(pluginId);
        }
    }

    function _writeSessionState(pluginId) {
        _ensureStateDir();
        const content = JSON.stringify(_sessionState || {}, null, 2);
        if (_sessionStateWriter) {
            _sessionStateWriter.setText(content);
        } else {
            try {
                _sessionStateWriter = _sessionStateView;
                _sessionStateView.loaded.connect(() => _sessionStateView.setText(content));
            } catch (e) {
                log.warn("Failed to write session state for", pluginId, e.message);
            }
        }
    }

    function getSessionState(pluginId, key, defaultValue) {
        const state = _sessionState[pluginId];
        if (!state)
            return defaultValue;
        return state[key] !== undefined ? state[key] : defaultValue;
    }

    function setSessionState(pluginId, key, value) {
        if (!_sessionState[pluginId])
            _sessionState[pluginId] = {};
        _sessionState[pluginId][key] = value;
        _dirtySessionPlugins[pluginId] = true;
        _sessionWriteTimer.restart();
        pluginSessionStateChanged(pluginId);
    }

    function removeSessionStateKey(pluginId, key) {
        if (!_sessionState[pluginId])
            return;
        delete _sessionState[pluginId][key];
        if (Object.keys(_sessionState[pluginId]).length === 0)
            delete _sessionState[pluginId];
        _dirtySessionPlugins[pluginId] = true;
        _sessionWriteTimer.restart();
        pluginSessionStateChanged(pluginId);
    }

    function clearSessionState(pluginId) {
        if (!_sessionState[pluginId])
            return;
        delete _sessionState[pluginId];
        _dirtySessionPlugins[pluginId] = true;
        _sessionWriteTimer.restart();
        pluginSessionStateChanged(pluginId);
    }

    // ========================================================================
    // Operational State (in-memory) - runtime only
    // ========================================================================

    function getOperationalState(pluginId, key, defaultValue) {
        const state = _operationalState[pluginId];
        if (!state)
            return defaultValue;
        return state[key] !== undefined ? state[key] : defaultValue;
    }

    function setOperationalState(pluginId, key, value) {
        if (!_operationalState[pluginId])
            _operationalState[pluginId] = {};
        _operationalState[pluginId][key] = value;
        pluginOperationalStateChanged(pluginId);
    }

    function removeOperationalStateKey(pluginId, key) {
        if (!_operationalState[pluginId])
            return;
        delete _operationalState[pluginId][key];
        if (Object.keys(_operationalState[pluginId]).length === 0)
            delete _operationalState[pluginId];
        pluginOperationalStateChanged(pluginId);
    }

    function clearOperationalState(pluginId) {
        if (!_operationalState[pluginId])
            return;
        delete _operationalState[pluginId];
        pluginOperationalStateChanged(pluginId);
    }

    // ========================================================================
    // Unified API - automatically routes to correct storage based on plugin config
    // ========================================================================

    // Session-backed plugin IDs (from SettingsStore)
    readonly property var _sessionBackedPluginIds: ["dankNotepadModule"]

    function _isSessionBacked(pluginId) {
        return _sessionBackedPluginIds.includes(pluginId);
    }

    // Main API - gets state from appropriate storage
    function getPluginState(pluginId, key, defaultValue) {
        if (_isSessionBacked(pluginId)) {
            return getSessionState(pluginId, key, defaultValue);
        }
        return getPersistentState(pluginId, key, defaultValue);
    }

    function setPluginState(pluginId, key, value) {
        if (_isSessionBacked(pluginId)) {
            setSessionState(pluginId, key, value);
        } else {
            setPersistentState(pluginId, key, value);
        }
    }

    function removePluginStateKey(pluginId, key) {
        if (_isSessionBacked(pluginId)) {
            removeSessionStateKey(pluginId, key);
        } else {
            removePersistentStateKey(pluginId, key);
        }
    }

    function clearPluginState(pluginId) {
        if (_isSessionBacked(pluginId)) {
            clearSessionState(pluginId);
        } else {
            clearPersistentState(pluginId);
        }
        clearOperationalState(pluginId);
    }

    // Operational state helpers
    function getPluginOperationalState(pluginId, key, defaultValue) {
        return getOperationalState(pluginId, key, defaultValue);
    }

    function setPluginOperationalState(pluginId, key, value) {
        setOperationalState(pluginId, key, value);
    }

    function clearPluginOperationalState(pluginId) {
        clearOperationalState(pluginId);
    }

    // ========================================================================
    // Plugin Variants (stored in persistent state)
    // ========================================================================

    function getPluginVariants(pluginId) {
        return getPersistentState(pluginId, "variants", []);
    }

    function setPluginVariants(pluginId, variants) {
        setPersistentState(pluginId, "variants", variants);
    }

    function createPluginVariant(pluginId, variantName, variantConfig) {
        const variants = getPluginVariants(pluginId);
        const variantId = "variant_" + Date.now();
        const newVariant = Object.assign({}, variantConfig, { id: variantId, name: variantName });
        variants.push(newVariant);
        setPluginVariants(pluginId, variants);
        return variantId;
    }

    function removePluginVariant(pluginId, variantId) {
        const variants = getPluginVariants(pluginId).filter(v => v.id !== variantId);
        setPluginVariants(pluginId, variants);
    }

    function updatePluginVariant(pluginId, variantId, variantConfig) {
        const variants = getPluginVariants(pluginId);
        for (let i = 0; i < variants.length; i++) {
            if (variants[i].id === variantId) {
                variants[i] = Object.assign({}, variants[i], variantConfig);
                break;
            }
        }
        setPluginVariants(pluginId, variants);
    }

    function getPluginVariantData(pluginId, variantId) {
        return getPluginVariants(pluginId).find(v => v.id === variantId) || null;
    }

    function getOrderedLauncherPlugins() {
        const order = getPersistentState("launcher", "pluginOrder", []);
        if (!order || order.length === 0)
            return [];
        return order;
    }

    function setLauncherPluginOrder(order) {
        setPersistentState("launcher", "pluginOrder", order);
    }

    // ========================================================================
    // Plugin Enabled State
    // ========================================================================

    function isPluginEnabled(pluginId) {
        return getPersistentState(pluginId, "enabled", false);
    }

    function setPluginEnabled(pluginId, enabled) {
        setPersistentState(pluginId, "enabled", enabled);
    }

    // ========================================================================
    // Launcher Plugin Settings
    // ========================================================================

    function getPluginTrigger(pluginId) {
        const noTrigger = getPersistentState(pluginId, "noTrigger", false);
        if (noTrigger) return "";
        return getPersistentState(pluginId, "trigger", "!");
    }

    function setPluginTrigger(pluginId, trigger) {
        setPersistentState(pluginId, "trigger", trigger);
    }

    function getPluginAllowWithoutTrigger(pluginId) {
        return getPersistentState(pluginId, "allowWithoutTrigger", true);
    }

    function setPluginAllowWithoutTrigger(pluginId, allow) {
        setPersistentState(pluginId, "allowWithoutTrigger", allow);
    }

    function getPluginViewPreference(pluginId) {
        const plugin = PluginService.availablePlugins[pluginId];
        if (!plugin) return { mode: null, enforced: false };
        return {
            mode: plugin.viewMode || null,
            enforced: plugin.viewModeEnforced === true
        };
    }

    // ========================================================================
    // Global Variables
    // ========================================================================

    property var _globalVars: ({})

    function getGlobalVar(pluginId, varName, defaultValue) {
        if (_globalVars[pluginId] && varName in _globalVars[pluginId]) {
            return _globalVars[pluginId][varName];
        }
        return defaultValue;
    }

    function setGlobalVar(pluginId, varName, value) {
        const newGlobals = Object.assign({}, _globalVars);
        if (!newGlobals[pluginId]) newGlobals[pluginId] = {};
        newGlobals[pluginId] = Object.assign({}, newGlobals[pluginId]);
        newGlobals[pluginId][varName] = value;
        _globalVars = newGlobals;
        PluginService.globalVarChanged(pluginId, varName);
    }

    // ========================================================================
    // Migration from old storage locations
    // ========================================================================

    function migrateFromSettingsData(oldPluginSettings, oldBuiltInPluginSettings) {
        // Migrate from old plugin_settings.json (clipboard settings and any remaining plugin data)
        if (oldPluginSettings) {
            for (const pluginId in oldPluginSettings) {
                const pluginData = oldPluginSettings[pluginId];
                if (pluginData && typeof pluginData === "object") {
                    for (const key in pluginData) {
                        if (_isSessionBacked(pluginId)) {
                            _sessionState[pluginId] = Object.assign({}, _sessionState[pluginId] || {}, pluginData);
                        } else {
                            _persistentState[pluginId] = Object.assign({}, _persistentState[pluginId] || {}, pluginData);
                        }
                    }
                }
            }
        }
        if (oldBuiltInPluginSettings) {
            for (const pluginId in oldBuiltInPluginSettings) {
                _sessionState[pluginId] = Object.assign({}, _sessionState[pluginId] || {}, oldBuiltInPluginSettings[pluginId]);
            }
        }

        // Migrate launcher plugin settings from plugin_state.json (new location)
        _migrateLauncherPluginSettings();

        _dirtyPersistentPlugins = Object.assign({}, _persistentState);
        _dirtySessionPlugins = Object.assign({}, _sessionState);
        _persistentWriteTimer.restart();
        _sessionWriteTimer.restart();
    }

    function _migrateLauncherPluginSettings() {
        try {
            _migrationView.path = _persistentStatePath;
            const txt = _migrationView.text();
            if (txt && txt.trim()) {
                const data = JSON.parse(txt);
                // Migrate launcherPluginVisibility
                if (data.launcherPluginVisibility) {
                    for (const pluginId in data.launcherPluginVisibility) {
                        const visibility = data.launcherPluginVisibility[pluginId];
                        if (visibility && typeof visibility === "object" && visibility.allowWithoutTrigger !== undefined) {
                            _persistentState[pluginId] = Object.assign({}, _persistentState[pluginId] || {}, { allowWithoutTrigger: visibility.allowWithoutTrigger });
                        }
                    }
                }
                // Migrate launcherPluginOrder
                if (data.launcherPluginOrder && Array.isArray(data.launcherPluginOrder)) {
                    _persistentState["launcher"] = Object.assign({}, _persistentState["launcher"] || {}, { pluginOrder: data.launcherPluginOrder });
                }
            }
        } catch (e) {
            log.warn("Failed to migrate launcher plugin settings from plugin_state.json:", e.message);
        }
    }

    function migrateFromSessionData(oldBuiltInPluginState) {
        if (oldBuiltInPluginState) {
            for (const pluginId in oldBuiltInPluginState) {
                _sessionState[pluginId] = Object.assign({}, _sessionState[pluginId] || {}, oldBuiltInPluginState[pluginId]);
            }
        }
        _dirtySessionPlugins = Object.assign({}, _sessionState);
        _sessionWriteTimer.restart();
    }

    function migrateFromPluginService(oldStateCache, oldStateLoaded, oldStateWriters) {
        // Operational state from PluginService._stateCache
        if (oldStateCache) {
            for (const pluginId in oldStateCache) {
                _operationalState[pluginId] = Object.assign({}, _operationalState[pluginId] || {}, oldStateCache[pluginId]);
            }
        }
        // Note: oldStateWriters are FileView objects that we don't migrate
    }

    // ========================================================================
    // Helpers
    // ========================================================================

    function _ensureStateDir() {
        const dir = Paths.strip(StandardPaths.writableLocation(StandardPaths.ConfigLocation)) + "/dms";
        const stateDir = Paths.strip(StandardPaths.writableLocation(StandardPaths.GenericDataLocation)) + "/dms";
        Paths.mkdir(dir);
        Paths.mkdir(stateDir);
    }

    // ========================================================================
    // Backward Compatibility API (for PluginService and SettingsData)
    // ========================================================================

    // These methods provide the same interface as the old PluginService.loadPluginState/savePluginState
    function loadPluginState(pluginId, key, defaultValue) {
        return getPluginState(pluginId, key, defaultValue);
    }

    function savePluginState(pluginId, key, value) {
        setPluginState(pluginId, key, value);
        return true;
    }

    function clearPluginStateCompat(pluginId) {
        clearPluginState(pluginId);
    }

    function removePluginStateKeyCompat(pluginId, key) {
        removePluginStateKey(pluginId, key);
    }
}