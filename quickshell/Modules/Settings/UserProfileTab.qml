pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Modules.Settings.Widgets
import qs.Services
import qs.Widgets

DankFlickable {
    id: root

    required property var parentModal
    readonly property bool localPhoto: !!SettingsData.settingsSidebarAvatarPath || !PortalService.accountsServiceAvailable

    clip: true
    contentWidth: width
    contentHeight: column.height + Theme.spacingXL
    scrollbarEnabled: SettingsData.settingsShowScrollbar

    Column {
        id: column
        width: parent.width
        spacing: Theme.spacingL

        StyledText {
            text: SettingsTabs.profile.text
            font.pixelSize: Theme.fontSizeXLarge
            font.styleName: ""
            font.weight: Font.DemiBold
            color: Theme.surfaceText
        }

        SettingsCard {
            title: I18n.tr("Avatar")
            iconName: "account_circle"
            settingKey: "profileAvatar"
            tags: ["photo", "picture", "image", "account", "foto", "imagem"]

            SettingsProfileAvatar {
                id: avatar
                width: 88
                anchors.horizontalCenter: parent.horizontalCenter
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.spacingS

                SettingsButton {
                    text: I18n.tr("Choose image")
                    iconName: "image"
                    onClicked: root.parentModal.openProfileBrowser(true, root.localPhoto)
                }

                DankActionButton {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.localPhoto ? !!SettingsData.settingsSidebarAvatarPath : avatar.hasImage
                    iconName: "delete"
                    tooltipText: I18n.tr("Remove")
                    onClicked: {
                        if (root.localPhoto)
                            SettingsData.set("settingsSidebarAvatarPath", "");
                        else
                            PortalService.setProfileImage("");
                    }
                }
            }

            StyledText {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
                text: root.localPhoto ? I18n.tr("This photo is only used in the sidebar.") : I18n.tr("This changes your account photo.")
            }

            SettingsToggleRow {
                text: I18n.tr("Show avatar in sidebar")
                checked: SettingsData.settingsSidebarShowAvatar
                onToggled: checked => SettingsData.set("settingsSidebarShowAvatar", checked)
            }

            SettingsSliderRow {
                visible: SettingsData.settingsSidebarShowAvatar
                text: I18n.tr("Avatar size")
                minimum: 32
                maximum: 80
                step: 2
                unit: " px"
                defaultValue: 48
                showInlineValue: true
                Binding on value {
                    value: SettingsData.settingsSidebarAvatarSize
                }
                onSliderValueChanged: value => SettingsData.set("settingsSidebarAvatarSize", value)
            }
        }

        SettingsCard {
            title: I18n.tr("Sidebar details")
            iconName: "badge"
            settingKey: "profileDetails"
            tags: ["name", "username", "hostname", "computer", "login", "nome", "computador"]

            SettingsToggleRow {
                text: I18n.tr("Show name")
                checked: SettingsData.settingsSidebarShowName
                onToggled: checked => SettingsData.set("settingsSidebarShowName", checked)
            }

            DankTextField {
                id: nameField
                width: parent.width
                visible: SettingsData.settingsSidebarShowName
                labelText: I18n.tr("Display name")
                placeholderText: UserInfoService.fullName || UserInfoService.username || I18n.tr("User")
                hidePlaceholderOnFocus: false
                maximumLength: 80
                showClearButton: true
                text: SettingsData.settingsSidebarDisplayName
                placeholderColor: Theme.surfaceVariantText
                onTextChanged: {
                    if (text !== SettingsData.settingsSidebarDisplayName)
                        saveName.restart();
                }
                onEditingFinished: {
                    saveName.stop();
                    SettingsData.set("settingsSidebarDisplayName", text.trim());
                }

                Timer {
                    id: saveName
                    interval: 350
                    onTriggered: SettingsData.set("settingsSidebarDisplayName", nameField.text)
                }
            }

            SettingsToggleRow {
                text: I18n.tr("Show username")
                checked: SettingsData.settingsSidebarShowUsername
                onToggled: checked => SettingsData.set("settingsSidebarShowUsername", checked)
            }

            SettingsToggleRow {
                text: I18n.tr("Show computer name")
                checked: SettingsData.settingsSidebarShowHostname
                onToggled: checked => SettingsData.set("settingsSidebarShowHostname", checked)
            }
        }
    }
}
