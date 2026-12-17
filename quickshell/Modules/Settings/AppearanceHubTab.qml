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
                            name: "palette"
                            size: Theme.iconSize
                            color: Theme.primary
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Column {
                            width: parent.width - Theme.iconSize - Theme.spacingM
                            spacing: Theme.spacingXS
                            anchors.verticalCenter: parent.verticalCenter

                            StyledText {
                                text: I18n.tr("Appearance")
                                font.pixelSize: Theme.fontSizeLarge
                                font.weight: Font.Medium
                                color: Theme.surfaceText
                                width: parent.width
                            }

                            StyledText {
                                text: I18n.tr("Configure themes, typography, time, sounds, and compositor layout")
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
                        iconName: "format_paint"
                        title: I18n.tr("Theme & Colors")
                        description: I18n.tr("Color themes, wallpaper-based theming, and color customization")
                        onClicked: root.parentModal?.openAppearanceSubPage("appearance_theme")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "text_fields"
                        title: I18n.tr("Typography & Motion")
                        description: I18n.tr("Font families, weights, scaling, and animation settings")
                        onClicked: root.parentModal?.openAppearanceSubPage("appearance_typography")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "layers"
                        title: I18n.tr("Compositor Layout")
                        description: I18n.tr("Window gaps, borders, radius, and blur overrides per compositor")
                        onClicked: root.parentModal?.openAppearanceSubPage("appearance_compositor_layout")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "schedule"
                        title: I18n.tr("Time & Weather")
                        description: I18n.tr("Time formats, date display, calendar, and weather settings")
                        onClicked: root.parentModal?.openAppearanceSubPage("appearance_time_weather")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "volume_up"
                        title: I18n.tr("Sounds")
                        description: I18n.tr("System sound events, themes, and volume feedback")
                        onClicked: root.parentModal?.openAppearanceSubPage("appearance_sounds")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "tune"
                        title: I18n.tr("Settings Interface")
                        description: I18n.tr("Customize the appearance and behavior of the Settings interface.")
                        onClicked: root.parentModal?.openAppearanceSubPage("settings_window")
                    }
                }
            }
        }
    }
}
