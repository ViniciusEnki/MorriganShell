import QtQuick
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Settings.Widgets

Item {
    id: root

    property var parentModal: null

    Column {
        id: headerColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Theme.spacingS
        visible: root.parentModal?.appearanceSubPage === "settings_window"
        height: visible ? implicitHeight : 0

        Row {
            width: parent.width
            spacing: Theme.spacingM
            visible: root.parentModal?.appearanceSubPage === "settings_window"

            DankActionButton {
                iconName: I18n.isRtl ? "chevron_right" : "chevron_left"
                iconSize: Theme.iconSize
                iconColor: Theme.surfaceText
                buttonSize: 36
                anchors.verticalCenter: parent.verticalCenter
                onClicked: root.parentModal?.goBackAppearanceHub()
            }

            StyledText {
                text: I18n.tr("Settings Window")
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.Medium
                color: Theme.surfaceText
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    DankFlickable {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: headerColumn.bottom
        anchors.bottom: parent.bottom
        anchors.topMargin: headerColumn.visible ? Theme.spacingM : 0
        clip: true
        contentHeight: mainColumn.height + Theme.spacingXL
        contentWidth: width
        scrollbarEnabled: SettingsData.settingsShowScrollbar

        Column {
            id: mainColumn
            topPadding: 4
            width: parent.width
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theme.spacingXL

            SettingsCard {
                width: parent.width
                iconName: "tune"
                title: I18n.tr("Settings Window")
                settingKey: "settings_window"
                tags: ["settings", "window", "scrollbar", "appearance"]

                SettingsToggleRow {
                    tab: "settings_window"
                    tags: ["settings", "window", "scrollbar", "appearance"]
                    settingKey: "settingsShowScrollbar"
                    text: I18n.tr("Show Scrollbar")
                    description: I18n.tr("Display the visual scrollbar indicator when scrolling through Settings pages.")
                    checked: SettingsData.settingsShowScrollbar
                    onToggled: checked => SettingsData.set("settingsShowScrollbar", checked)
                }

                SettingsToggleRow {
                    tab: "settings_window"
                    tags: ["settings", "window", "scrollbar", "appearance", "sidebar"]
                    settingKey: "settingsShowSidebarScrollbar"
                    text: I18n.tr("Show Sidebar Scrollbar")
                    description: I18n.tr("Display the visual scrollbar indicator in the Settings navigation sidebar.")
                    checked: SettingsData.settingsShowSidebarScrollbar
                    onToggled: checked => SettingsData.set("settingsShowSidebarScrollbar", checked)
                }

                SettingsToggleRow {
                    tab: "settings_window"
                    tags: ["settings", "window", "maximize", "appearance"]
                    settingKey: "settingsShowMaximizeButton"
                    text: I18n.tr("Show Maximize Button")
                    description: I18n.tr("Display the maximize control in the Settings window titlebar.")
                    checked: SettingsData.settingsShowMaximizeButton
                    onToggled: checked => SettingsData.set("settingsShowMaximizeButton", checked)
                }

                Column {
                    width: parent.width
                    spacing: Theme.spacingXS

                    Row {
                        width: parent.width
                        spacing: Theme.spacingM

                        DankIcon {
                            name: "info"
                            size: Theme.iconSizeSmall
                            color: Theme.primary
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        StyledText {
                            width: parent.width - Theme.iconSizeSmall - Theme.spacingM
                            anchors.verticalCenter: parent.verticalCenter
                            wrapMode: Text.WordWrap
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.surfaceVariantText
                            text: I18n.tr("Window Manager Compatibility", "maximize button compatibility disclaimer title")
                            font.weight: Font.Medium
                            horizontalAlignment: Text.AlignLeft
                        }
                    }

                    StyledText {
                        width: parent.width
                        wrapMode: Text.WordWrap
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceVariantText
                        text: I18n.tr("Window maximization is handled by the compositor or window manager. Behavior may vary between environments, including Hyprland. Displaying this button does not guarantee that the compositor will honor the maximize request.", "maximize button compatibility disclaimer body")
                        horizontalAlignment: Text.AlignLeft
                    }
                }
            }
        }
    }
}
