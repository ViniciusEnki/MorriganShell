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
                            name: "toolbar"
                            size: Theme.iconSize
                            color: Theme.primary
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Column {
                            width: parent.width - Theme.iconSize - Theme.spacingM
                            spacing: Theme.spacingXS
                            anchors.verticalCenter: parent.verticalCenter

                            StyledText {
                                text: I18n.tr("TopBar")
                                font.pixelSize: Theme.fontSizeLarge
                                font.weight: Font.Medium
                                color: Theme.surfaceText
                                width: parent.width
                            }

                            StyledText {
                                text: I18n.tr("Configure the top bar, widgets, workspaces, and related surfaces")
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

                    SettingsCard {
                        width: parent.width
                        iconName: "toolbar"
                        title: I18n.tr("Layout")
                        settingKey: "barLayout"
                        tags: ["layout", "standard", "frame", "island", "mode", "bar"]

                        SettingsLayoutPicker {}
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "palette"
                        title: I18n.tr("Appearance")
                        description: I18n.tr("Style, colors, and visual behavior of the top bar")
                        onClicked: root.parentModal?.openTopBarSubPage("topbar_appearance")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "tune"
                        title: I18n.tr("General")
                        description: I18n.tr("Position, behavior, and core top bar settings")
                        onClicked: root.parentModal?.openTopBarSubPage("topbar_settings")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "widgets"
                        title: I18n.tr("Widgets")
                        description: I18n.tr("Choose and arrange widgets shown in the top bar")
                        onClicked: root.parentModal?.openTopBarSubPage("topbar_widgets")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "view_module"
                        title: I18n.tr("Workspaces")
                        description: I18n.tr("Workspace indicators and switching behavior")
                        onClicked: root.parentModal?.openTopBarSubPage("workspaces")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "frame_source"
                        title: I18n.tr("Frame")
                        description: I18n.tr("Configure frame layout and surface behavior")
                        onClicked: root.parentModal?.openTopBarSubPage("frame")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "view_in_ar"
                        title: I18n.tr("Island")
                        description: I18n.tr("Configure the Dank Island and its instances")
                        onClicked: root.parentModal?.openTopBarSubPage("dank_island")
                    }

                    SettingsNavCard {
                        width: parent.width
                        iconName: "space_dashboard"
                        title: I18n.tr("Dashboard")
                        description: I18n.tr("Manage dashboard tabs and quick-access content")
                        onClicked: root.parentModal?.openTopBarSubPage("dashboard")
                    }
                }
            }
        }
    }
}
