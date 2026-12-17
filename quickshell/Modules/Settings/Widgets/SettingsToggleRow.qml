pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Services
import qs.Widgets
import "../../../Common/QmlUtils.js" as QmlUtils

DankToggle {
    id: root

    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    property string tab: ""
    property var tags: []
    property string settingKey: ""

    // Settings Interface toggle customization: bind DankToggle override properties
    // to SettingsData values. Sentinels ("default" / -1) in DankToggle.qml preserve
    // Style/Theme defaults when not customized, keeping other subsystems unaffected.
    toggleTrackColorOn: SettingsData.settingsToggleTrackColorOn
    toggleTrackColorOff: SettingsData.settingsToggleTrackColorOff
    toggleThumbColorOn: SettingsData.settingsToggleThumbColorOn
    toggleThumbColorOff: SettingsData.settingsToggleThumbColorOff
    toggleTextColor: SettingsData.settingsToggleTextColor
    toggleBorderColor: SettingsData.settingsToggleBorderColor
    toggleRadius: SettingsData.settingsToggleRadius
    toggleWidth: SettingsData.settingsToggleWidth
    toggleHeight: SettingsData.settingsToggleHeight
    toggleOpacity: SettingsData.settingsToggleOpacity

    readonly property bool isHighlighted: settingKey !== "" && SettingsSearchService.highlightSection === settingKey

    width: parent?.width ?? 0

    Component.onCompleted: {
        if (!settingKey)
            return;
        var key = settingKey;
        Qt.callLater(() => {
            if (!root.parent)
                return;
            var flickable = QmlUtils.findParentFlickable(root.parent);
            if (flickable)
                SettingsSearchService.registerCard(key, root, flickable);
        });
    }

    Component.onDestruction: {
        if (settingKey)
            SettingsSearchService.unregisterCard(settingKey);
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.cornerRadius
        color: Theme.withAlpha(Theme.primary, root.isHighlighted ? 0.2 : 0)
        visible: root.isHighlighted

        Behavior on color {
            ColorAnimation {
                duration: Theme.shortDuration
                easing.type: Theme.standardEasing
            }
        }
    }
}
