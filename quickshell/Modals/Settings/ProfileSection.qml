pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Modules.Settings.Widgets
import qs.Services
import qs.Widgets

Rectangle {
    id: root

    property bool selected: false
    property bool highlighted: false
    readonly property color foreground: selected ? Theme.buttonText : Theme.surfaceText
    readonly property string displayName: SettingsData.settingsSidebarDisplayName.trim() || UserInfoService.fullName || UserInfoService.username || I18n.tr("User")
    readonly property string username: SettingsData.settingsSidebarShowUsername && UserInfoService.username ? "@" + UserInfoService.username : ""
    readonly property string hostname: SettingsData.settingsSidebarShowHostname ? (DgopService.hostname || UserInfoService.hostname) : ""
    readonly property string details: [username, hostname].filter(Boolean).join(" · ")
    signal clicked

    height: Math.max(Theme.iconSize, avatar.visible ? avatar.height : 0, labels.implicitHeight) + Theme.spacingS * 2
    radius: SettingsData.settingsSidebarRadius
    color: selected ? Theme.buttonBg : highlighted || activeFocus ? Theme.buttonHover : "transparent"
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: SettingsTabs.profile.text
    Accessible.onPressAction: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()

    Row {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.spacingM
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.spacingM

        SettingsProfileAvatar {
            id: avatar
            anchors.verticalCenter: parent.verticalCenter
            visible: SettingsData.settingsSidebarShowAvatar
            width: Math.max(32, Math.min(80, SettingsData.settingsSidebarAvatarSize))
        }

        Column {
            id: labels
            width: Math.max(0, parent.width - arrow.width - parent.spacing - (avatar.visible ? avatar.width + parent.spacing : 0))
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacingXXS

            StyledText {
                width: parent.width
                visible: SettingsData.settingsSidebarShowName || !root.details
                text: SettingsData.settingsSidebarShowName ? root.displayName : SettingsTabs.profile.text
                wrapMode: Text.NoWrap
                font.styleName: ""
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.DemiBold
                color: root.foreground
                elide: Text.ElideRight
            }

            StyledText {
                width: parent.width
                visible: root.details.length > 0
                text: root.details
                wrapMode: Text.NoWrap
                font.pixelSize: SettingsData.settingsSidebarShowName ? Theme.fontSizeSmall : Theme.fontSizeMedium
                color: root.selected ? Theme.withAlpha(root.foreground, 0.8) : Theme.surfaceVariantText
                elide: Text.ElideRight
            }
        }

        DankIcon {
            id: arrow
            anchors.verticalCenter: parent.verticalCenter
            name: I18n.isRtl ? "chevron_left" : "chevron_right"
            size: Theme.iconSizeSmall
            color: Theme.withAlpha(root.foreground, 0.65)
        }
    }

    StateLayer {
        stateColor: root.foreground
        onClicked: root.clicked()
    }
}
