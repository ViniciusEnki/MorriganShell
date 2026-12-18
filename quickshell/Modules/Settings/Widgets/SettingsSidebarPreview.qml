pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Widgets

Rectangle {
    id: root

    width: SettingsData.settingsSidebarWidth
    height: navigation.implicitHeight + SettingsData.settingsSidebarPaddingV * 2
    radius: SettingsData.settingsSidebarRadius
    color: SettingsData.settingsSidebarBgColor !== "default" ? Qt.color(SettingsData.settingsSidebarBgColor) : Theme.floatingWindowSurfaceHigh
    border.color: SettingsData.settingsSidebarBorderColor !== "default" ? Qt.color(SettingsData.settingsSidebarBorderColor) : Theme.outlineMedium
    border.width: SettingsData.settingsSidebarBorderWidth

    component Entry: Rectangle {
        id: entry

        required property string iconName
        required property string label
        property bool child: false
        property bool selected: false
        readonly property color foreground: selected ? Theme.buttonText : SettingsData.settingsSidebarFontColor !== "default" ? Qt.color(SettingsData.settingsSidebarFontColor) : Theme.surfaceText
        readonly property real defaultSize: child ? Theme.fontSizeSmall : Theme.fontSizeMedium

        width: parent.width
        height: Math.max(child ? SettingsData.settingsSidebarItemHeightChild : SettingsData.settingsSidebarItemHeightCat, content.implicitHeight)
        radius: root.radius
        color: selected ? Theme.buttonBg : "transparent"

        RowLayout {
            id: content
            anchors.fill: parent
            anchors.leftMargin: entry.child ? Theme.spacingXL : Theme.spacingS
            anchors.rightMargin: Theme.spacingS
            spacing: Theme.spacingS

            DankIcon {
                name: entry.iconName
                size: entry.child ? SettingsData.settingsSidebarIconSizeChild : SettingsData.settingsSidebarIconSizeCat
                color: entry.foreground
            }

            StyledText {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: entry.label
                font.family: SettingsData.settingsSidebarFontFamily !== "default" ? SettingsData.settingsSidebarFontFamily : Theme.fontFamily
                font.styleName: ""
                font.pixelSize: (SettingsData.settingsSidebarFontSize >= 0 ? SettingsData.settingsSidebarFontSize : entry.defaultSize) * (SettingsData.settingsSidebarFontScale >= 0 ? SettingsData.settingsSidebarFontScale : 1)
                font.weight: SettingsData.settingsSidebarFontWeight >= 0 ? SettingsData.settingsSidebarFontWeight : Theme.fontWeight
                color: entry.foreground
                elide: Text.ElideRight
            }

            DankIcon {
                visible: !entry.child
                name: "expand_less"
                size: Theme.iconSizeSmall
                color: entry.foreground
            }
        }
    }

    Column {
        id: navigation
        anchors.centerIn: parent
        width: parent.width - SettingsData.settingsSidebarPaddingH * 2
        spacing: SettingsData.settingsSidebarSpacing

        Entry {
            iconName: "palette"
            label: I18n.tr("Appearance")
        }

        Entry {
            child: true
            iconName: "format_paint"
            label: I18n.tr("Theme & Colors")
        }

        Entry {
            child: true
            selected: true
            iconName: "tune"
            label: I18n.tr("Settings Interface")
        }
    }
}
