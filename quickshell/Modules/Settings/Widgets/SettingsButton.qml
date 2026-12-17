pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Services
import qs.Widgets
import "../../../Common/QmlUtils.js" as QmlUtils

DankButton {
    id: root

    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    // Settings Interface button customization: bind all DankButton override
    // properties to SettingsData values. Sentinels ("default" / -1) in
    // DankButton.qml preserve Style/Theme defaults when not customized,
    // keeping buttons outside Settings unaffected.
    buttonBgColor: SettingsData.settingsButtonBgColor
    buttonTextColor: SettingsData.settingsButtonTextColor
    buttonIconColor: SettingsData.settingsButtonIconColor
    buttonBorderColor: SettingsData.settingsButtonBorderColor
    buttonRadiusOverride: SettingsData.settingsButtonRadius
    buttonHeightOverride: SettingsData.settingsButtonHeight
    buttonPaddingHOverride: SettingsData.settingsButtonPaddingH
    buttonPaddingVOverride: SettingsData.settingsButtonPaddingV
    buttonIconSpacingOverride: SettingsData.settingsButtonIconSpacing
    buttonFontSizeOverride: SettingsData.settingsButtonFontSize
    buttonFontWeightOverride: SettingsData.settingsButtonFontWeight
    buttonIconSizeOverride: SettingsData.settingsButtonIconSize
    buttonOpacityOverride: SettingsData.settingsButtonOpacity

    readonly property bool isHighlighted: settingKey !== "" && SettingsSearchService.highlightSection === settingKey

    property string tab: ""
    property var tags: []
    property string settingKey: ""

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
}
