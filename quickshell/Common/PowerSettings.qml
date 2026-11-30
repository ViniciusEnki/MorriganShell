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
    readonly property var log: Log.scoped("PowerSettings")

    readonly property string _configDir: Paths.strip(StandardPaths.writableLocation(StandardPaths.ConfigLocation))
    readonly property string settingsFilePath: _configDir + "/dms/power_settings.json"

    enum SuspendBehavior {
        Suspend,
        Hibernate,
        SuspendThenHibernate
    }

    // AC power settings
    property int acMonitorTimeout: 0
    property int acLockTimeout: 0
    property int acSuspendTimeout: 0
    property int acSuspendBehavior: 0
    property string acProfileName: ""
    property int acPostLockMonitorTimeout: 0

    // Battery power settings
    property int batteryMonitorTimeout: 0
    property int batteryLockTimeout: 0
    property int batterySuspendTimeout: 0
    property int batterySuspendBehavior: 0
    property string batteryProfileName: ""
    property int batteryPostLockMonitorTimeout: 0

    // Battery thresholds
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

    // Battery display
    property bool showBatteryPercent: true
    property bool showBatteryPercentOnlyOnBattery: false
    property bool showBatteryTime: false
    property bool showBatteryTimeOnlyOnBattery: false
    property bool showBatteryPowerCharging: false
    property bool showBatteryPowerDischarging: false
    property string batteryStyle: "icon"

    // Power actions
    property bool lockBeforeSuspend: false
    property bool loginctlLockIntegration: true
    property bool fadeToLockEnabled: true
    property int fadeToLockGracePeriod: 5
    property bool fadeToDpmsEnabled: true
    property int fadeToDpmsGracePeriod: 5
    property string launchPrefix: ""

    // Power menu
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

    // Sync
    property bool syncModeWithPortal: true
    property bool terminalsAlwaysDark: false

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
            log.error("Failed to load power settings:", e.message);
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