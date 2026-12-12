import QtQuick
import qs.Common
import qs.Services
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
                            name: "monitor"
                            size: Theme.iconSize
                            color: Theme.primary
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Column {
                            width: parent.width - Theme.iconSize - Theme.spacingM
                            spacing: Theme.spacingXS
                            anchors.verticalCenter: parent.verticalCenter

                            StyledText {
                                text: I18n.tr("Display")
                                font.pixelSize: Theme.fontSizeLarge
                                font.weight: Font.Medium
                                color: Theme.surfaceText
                                width: parent.width
                            }

                            StyledText {
                                text: I18n.tr("Configure displays, night mode, and screen assignments")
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
                        iconName: "display_settings"
                        title: I18n.tr("Configure Display Settings")
                        description: I18n.tr("Arrangement, resolution, scale, and profiles")
                        onClicked: root.parentModal?.openDisplaySubPage("display_config")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "brightness_6"
                        title: I18n.tr("Gamma Control")
                        description: I18n.tr("Night mode, gamma, and contrast settings")
                        onClicked: root.parentModal?.openDisplaySubPage("display_gamma")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "widgets"
                        title: I18n.tr("Display Widgets")
                        description: I18n.tr("Choose which displays show shell components")
                        onClicked: root.parentModal?.openDisplaySubPage("display_widgets")
                    }
                }
            }
        }
    }
}
