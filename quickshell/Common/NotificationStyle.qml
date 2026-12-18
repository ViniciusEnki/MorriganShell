pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Services

QtObject {
    id: root

    readonly property var limits: ({
        popupWidth: [280, 640], minimumHeight: [0, 300], padding: [4, 36],
        radius: [0, 48], borderWidth: [0, 8], buttonHeight: [20, 52],
        buttonRadius: [0, 26], buttonPadding: [0, 32], buttonSpacing: [0, 24],
        iconSize: [24, 80], iconRadius: [0, 40], iconBorderWidth: [0, 6],
        closeSize: [18, 44], closeIconSize: [10, 32], closeBorderWidth: [0, 5], closeRadius: [0, 22],
        progressHeight: [1, 12], progressRadius: [0, 6], progressMargin: [0, 64], progressOffset: [0, 16],
        hoverBorderWidth: [0, 8], hoverScale: [100, 103], accentWidth: [0, 16],
        summarySize: [10, 24], bodySize: [10, 22]
    })
    readonly property var colors: ["background", "text", "borderColor", "buttonBackground", "buttonText", "buttonHover",
        "iconBackground", "iconBorder", "accentColor", "progressColor", "progressTrack",
        "hoverBackground", "hoverText", "hoverBorder", "closeColor", "closeBackground", "closeBorder",
        "closeHoverColor", "closeHoverBackground", "closeHoverBorder"]
    readonly property var flags: ["showActions", "showApp", "showTime", "showProgress", "progressTop", "iconBackgroundEnabled"]
    readonly property var alignments: ["left", "center", "right"]
    property var values: ({})
    property bool writable: false

    property var criticalValues: ({})
    readonly property NotificationPopupStyle normal: NotificationPopupStyle {
        store: root
        critical: false
    }
    readonly property NotificationPopupStyle critical: NotificationPopupStyle {
        store: root
        critical: true
    }

    function valid(key, value) {
        if (flags.includes(key))
            return typeof value === "boolean";
        if (key === "alignment")
            return alignments.includes(value);
        if (colors.includes(key))
            return typeof value === "string" && /^(primary|secondary|#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?)$/.test(value);
        if (!Object.prototype.hasOwnProperty.call(limits, key))
            return false;
        return Number.isInteger(value) && value >= limits[key][0] && value <= limits[key][1];
    }

    function set(key, value, isCritical) {
        const current = isCritical ? criticalValues : values;
        if (!writable || current[key] === value || (value !== undefined && !valid(key, value)))
            return;
        const next = Object.assign({}, current);
        if (value === undefined)
            delete next[key];
        else
            next[key] = value;
        if (isCritical)
            criticalValues = next;
        else
            values = next;
        saveTimer.restart();
    }

    function fail(message) {
        writable = false;
        Qt.callLater(() => ToastService.showError(I18n.tr("Notification appearance changes will not be saved"), message));
    }

    property Timer saveTimer: Timer {
        interval: 150
        onTriggered: root.save()
    }

    function save() {
        if (!writable)
            return;
        const data = Object.assign({ configVersion: 1 }, values);
        if (Object.keys(criticalValues).length)
            data.critical = criticalValues;
        file.setText(JSON.stringify(data, null, 2));
    }

    property FileView file: FileView {
        path: SettingsData.isGreeterMode ? "" : SettingsData._configDir + "/MorriganShell/notifications.json"
        blockLoading: true
        blockWrites: true
        atomicWrites: true
        printErrors: false
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                root.writable = true;
            else if (path)
                root.fail(path + " (" + error + ")");
        }
        onSaveFailed: error => root.fail(path + " (" + error + ")")
        onLoaded: {
            try {
                const data = JSON.parse(text());
                if (data?.configVersion !== 1)
                    throw new Error("Unsupported configVersion");
                delete data.configVersion;
                const overrides = data.critical === undefined ? {} : data.critical;
                delete data.critical;
                if (!overrides || typeof overrides !== "object" || Array.isArray(overrides))
                    throw new Error("Invalid critical profile");
                for (const group of [data, overrides]) {
                    for (const key of Object.keys(group)) {
                        if (!root.valid(key, group[key]))
                            throw new Error("Invalid setting: " + key);
                    }
                }
                root.criticalValues = overrides;
                root.values = data;
                root.writable = true;
            } catch (error) {
                root.fail(path + ": " + error.message);
            }
        }
        Component.onCompleted: if (path) text()
    }
}
