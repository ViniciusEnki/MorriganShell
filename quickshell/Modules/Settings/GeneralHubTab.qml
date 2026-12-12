import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Settings.Widgets

Item {
    id: root

    property var parentModal: null

    DankFlickable {
        anchors.fill: parent
        clip: true
        contentHeight: mainColumn.height + Theme.spacingXL
        contentWidth: width
        scrollbarEnabled: SettingsData.settingsShowScrollbar

        Column {
            id: mainColumn
            width: parent.width
            spacing: Theme.spacingL

            StyledRect {
                id: hubCard
                width: parent.width
                radius: Theme.cornerRadius
                color: Theme.floatingWindowNestedSurface
                border.color: Theme.outlineMedium
                border.width: Theme.layerOutlineWidth
                implicitHeight: hubContent.implicitHeight + Theme.spacingL * 2

                Column {
                    id: hubContent
                    anchors.fill: parent
                    anchors.margins: Theme.spacingL
                    spacing: Theme.spacingM

                    Row {
                        width: parent.width
                        spacing: Theme.spacingM

                        DankIcon {
                            name: "settings"
                            size: Theme.iconSize
                            color: Theme.primary
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Column {
                            width: parent.width - Theme.iconSize - Theme.spacingM
                            spacing: Theme.spacingXS
                            anchors.verticalCenter: parent.verticalCenter

                            StyledText {
                                text: I18n.tr("General")
                                font.pixelSize: Theme.fontSizeLarge
                                font.weight: Font.Medium
                                color: Theme.surfaceText
                                width: parent.width
                            }

                            StyledText {
                                text: I18n.tr("Configure default applications, locale, plugins, and system settings")
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.surfaceVariantText
                                wrapMode: Text.WordWrap
                                width: parent.width
                            }
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Theme.outline
                        opacity: 0.15
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "star"
                        title: I18n.tr("Default Apps")
                        description: I18n.tr("Configure default applications for common tasks")
                        onClicked: root.parentModal?.openGeneralSubPage("general_default_apps")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "app_registration"
                        title: I18n.tr("Running Apps")
                        description: I18n.tr("Manage and view currently running applications")
                        onClicked: root.parentModal?.openGeneralSubPage("general_running_apps")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "select_window"
                        title: I18n.tr("Window Rules")
                        description: I18n.tr("Define rules for window behavior and appearance")
                        onClicked: root.parentModal?.openGeneralSubPage("general_window_rules")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "language"
                        title: I18n.tr("Locale")
                        description: I18n.tr("Configure language, region, and format settings")
                        onClicked: root.parentModal?.openGeneralSubPage("general_locale")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "refresh"
                        title: I18n.tr("System Updater")
                        description: I18n.tr("Manage system updates and package sources")
                        onClicked: root.parentModal?.openGeneralSubPage("general_updater")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "extension"
                        title: I18n.tr("Plugins")
                        description: I18n.tr("Manage and configure installed plugins")
                        onClicked: root.parentModal?.openGeneralSubPage("general_plugins")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "info"
                        title: I18n.tr("About")
                        description: I18n.tr("View system information and version details")
                        onClicked: root.parentModal?.openGeneralSubPage("general_about")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "terminal"
                        title: I18n.tr("Multiplexers")
                        description: I18n.tr("Configure terminal multiplexer integration")
                        onClicked: root.parentModal?.openGeneralSubPage("general_multiplexers")
                    }
                }
            }
        }
    }
}
