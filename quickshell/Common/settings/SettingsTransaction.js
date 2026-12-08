.pragma library

/**
 * SettingsTransaction - Atomic transaction system for SettingsData
 * 
 * Provides atomic operations for applying complex configuration changes
 * that involve multiple properties, frame/island transitions, and
 * frame-connected mode sanitization.
 */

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

function getFrameConfigSnapshot(root) {
    return {
        "frameEnabled": root.frameEnabled,
        "frameMode": root.frameMode,
        "frameRounding": root.frameRounding,
        "frameThickness": root.frameThickness,
        "frameBarSize": root.frameBarSize,
        "frameOpacity": root.frameOpacity,
        "frameColor": root.frameColor,
        "frameBarInsetPadding": root.frameBarInsetPadding,
        "frameBlurEnabled": root.frameBlurEnabled,
        "frameCloseGaps": root.frameCloseGaps,
        "frameLauncherEmergeSide": root.frameLauncherEmergeSide,
        "frameLauncherArcExtender": root.frameLauncherArcExtender,
        "frameLauncherEdgeHover": root.frameLauncherEdgeHover,
        "frameShowOnOverview": root.frameShowOnOverview,
        "frameScreenPreferences": deepClone(root.frameScreenPreferences),
        "frameBarInsetPadding": root.frameBarInsetPadding,
        "barInsetPaddingShared": root.barInsetPaddingShared,
        "barInsetPaddingSyncAll": root.barInsetPaddingSyncAll,
        "frameLauncherArcExtender": root.frameLauncherArcExtender,
        "frameLauncherEdgeHover": root.frameLauncherEdgeHover,
        "frameShowOnOverview": root.frameShowOnOverview,
    };
}

function getBarConfigsSnapshot(root) {
    return deepClone(root.barConfigs);
}

function getFrameStyleBackupsSnapshot(root) {
    return deepClone(root.connectedFrameBarStyleBackups);
}

function applyFrameConfig(root, frameConfig) {
    const frameProps = [
        "frameEnabled", "frameMode", "frameRounding", "frameThickness",
        "frameBarSize", "frameOpacity", "frameColor", "frameBarInsetPadding",
        "frameBlurEnabled", "frameCloseGaps", "frameLauncherEmergeSide",
        "frameLauncherArcExtender", "frameLauncherEdgeHover", "frameShowOnOverview"
    ];

    for (const prop of frameProps) {
        if (frameConfig[prop] !== undefined) {
            root[prop] = frameConfig[prop];
        }
    }

    if (frameConfig.frameScreenPreferences !== undefined) {
        root.frameScreenPreferences = frameConfig.frameScreenPreferences;
    }
    if (frameConfig.frameBarInsetPadding !== undefined) {
        root.frameBarInsetPadding = frameConfig.frameBarInsetPadding;
    }
    if (frameConfig.barInsetPaddingShared !== undefined) {
        root.barInsetPaddingShared = frameConfig.barInsetPaddingShared;
    }
    if (frameConfig.barInsetPaddingSyncAll !== undefined) {
        root.barInsetPaddingSyncAll = frameConfig.barInsetPaddingSyncAll;
    }
    if (frameConfig.frameLauncherArcExtender !== undefined) {
        root.frameLauncherArcExtender = frameConfig.frameLauncherArcExtender;
    }
    if (frameConfig.frameLauncherEdgeHover !== undefined) {
        root.frameLauncherEdgeHover = frameConfig.frameLauncherEdgeHover;
    }
    if (frameConfig.frameShowOnOverview !== undefined) {
        root.frameShowOnOverview = frameConfig.frameShowOnOverview;
    }
}

function applyBarConfigs(root, barConfigs) {
    root.barConfigs = barConfigs;
}

function applyFrameStyleBackups(root, backups) {
    root.connectedFrameBarStyleBackups = backups;
}

function reconcileFrameStyles(root) {
    if (!root.connectedFrameModeActive) {
        restoreFrameStyleBackups(root);
        return;
    }
    if (!hasFrameStyleBackups(root))
        captureFrameStyleBackups(root.barConfigs, true);
    const result = sanitizeBarConfigsForConnectedFrame(root, root.barConfigs);
    if (result.changed) {
        root.barConfigs = result.configs;
    }
}

function hasFrameStyleBackups(root) {
    return root.connectedFrameBarStyleBackups && Object.keys(root.connectedFrameBarStyleBackups).length > 0;
}

function captureFrameStyleBackups(configs, overwriteExisting) {
    if (!Array.isArray(configs))
        return;

    const nextBackups = JSON.parse(JSON.stringify(root.connectedFrameBarStyleBackups || {}));
    const validIds = {};
    let changed = false;

    for (let i = 0; i < configs.length; i++) {
        const config = configs[i];
        if (!config?.id)
            continue;
        validIds[config.id] = true;

        if (!overwriteExisting && root.connectedFrameBarStyleBackups[config.id] !== undefined)
            continue;

        const snapshot = getFrameStyleSnapshot(config);
        if (JSON.stringify(root.connectedFrameBarStyleBackups[config.id]) !== JSON.stringify(snapshot)) {
            root.connectedFrameBarStyleBackups[config.id] = snapshot;
            changed = true;
        }
    }

    if (overwriteExisting) {
        for (const barId in root.connectedFrameBarStyleBackups) {
            if (validIds[barId])
                continue;
            delete root.connectedFrameBarStyleBackups[barId];
            changed = true;
        }
    }

    if (changed)
        root.connectedFrameBarStyleBackups = nextBackups;
}

function restoreFrameStyleBackups(root) {
    if (!hasFrameStyleBackups(root))
        return;

    const backups = root.connectedFrameBarStyleBackups || {};
    const configs = JSON.parse(JSON.stringify(root.barConfigs));
    let changed = false;

    for (let i = 0; i < configs.length; i++) {
        const backup = root.connectedFrameBarStyleBackups[configs[i].id];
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
        root.barConfigs = configs;
        root.updateBarConfigs();
    }
    root.connectedFrameBarStyleBackups = ({});
    if (changed)
        root.updateBarConfigs();
}

function getFrameStyleSnapshot(config) {
    return {
        "shadowIntensity": config?.shadowIntensity ?? 0,
        "squareCorners": config?.squareCorners ?? false,
        "attachToScreenEdge": config?.attachToScreenEdge ?? false,
        "gothCornersEnabled": config?.gothCornersEnabled ?? false,
        "borderEnabled": config?.borderEnabled ?? false
    };
}

function sanitizeBarConfigsForConnectedFrame(root, configs) {
    if (!root.connectedFrameModeActive || !Array.isArray(configs))
        return {
            "configs": configs,
            "changed": false
        };

    let anyChanged = false;
    const out = configs.map(cfg => {
        if (!cfg)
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

function applyTransaction(root, transaction) {
    const result = {
        success: false,
        error: null,
        changedKeys: [],
        consequences: []
    };

    try {
        // 1. Capture current state for rollback
        const originalFrameConfig = getFrameConfigSnapshot(root);
        const originalBarConfigs = getBarConfigsSnapshot(root);
        const originalFrameStyleBackups = getFrameStyleBackupsSnapshot(root);
        const originalFrameEnabled = root.frameEnabled;
        const originalFrameMode = root.frameMode;

        // 2. Apply frame configuration if provided
        if (transaction.frameConfig) {
            const willEnableFrame = transaction.frameConfig.frameEnabled === true;
            const wasFrameEnabled = root.frameEnabled;

            if (willEnableFrame && !wasFrameEnabled) {
                // Enabling frame: clear islands (handled by SettingsData.set)
                // Will be handled by SettingsData.set("frameEnabled", true)
            }

            applyFrameConfig(root, transaction.frameConfig);
        }

        // 2. Apply bar configs if provided
        if (transaction.barConfigs) {
            applyBarConfigs(root, transaction.barConfigs);
        }

        // 3. Apply frame style backups if provided
        if (transaction.frameStyleBackups) {
            applyFrameStyleBackups(root, transaction.frameStyleBackups);
        }

        // 4. Reconcile frame styles (handles connected mode sanitization/backups)
        reconcileFrameStyles(root);

        // 4. Update compositor layout if frame config changed
        if (root.frameEnabled !== originalFrameEnabled || root.frameMode !== originalFrameMode) {
            root.updateFrameCompositorLayout();
        }

        // 5. Force save settings (atomic write)
        root.saveSettings();

        // Success - capture what changed
        const changedKeys = [];
        if (!deepEqual(getFrameConfigSnapshot(root), originalFrameConfig))
            changedKeys.push("frameConfig");
        if (configsDiffer(root.barConfigs, originalBarConfigs))
            changedKeys.push("barConfigs");
        if (!deepEqual(getFrameStyleBackupsSnapshot(root), originalFrameStyleBackups))
            changedKeys.push("frameStyleBackups");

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

function rollbackTransaction(root, originalFrameConfig, originalBarConfigs, originalFrameStyleBackups) {
    try {
        // Restore frame config
        applyFrameConfig(root, originalFrameConfig);
        
        // Restore bar configs
        root.barConfigs = originalBarConfigs;
        root.updateBarConfigs();
        
        // Restore frame style backups
        root.connectedFrameBarStyleBackups = originalFrameStyleBackups;
        
        // Restore frame style backups
        root.saveSettings();
        
        return { success: true };
    } catch (e) {
        return {
            success: false,
            error: e.message
        };
    }
}