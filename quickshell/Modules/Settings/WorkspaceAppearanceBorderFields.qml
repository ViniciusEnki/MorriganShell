pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Modules.Settings.Widgets

Column {
    id: root

    property var borderColorOptions: []
    property string borderColorKey: ""
    property string borderCustomColorKey: ""
    property string borderThicknessKey: ""
    property var extraTags: []

    width: parent?.width ?? 0
    spacing: Theme.spacingS
    leftPadding: Theme.spacingM

    ColorDropdownRow {
        width: parent.width - parent.leftPadding
        text: I18n.tr("Border Color")
        settingKey: root.borderColorKey
        tags: ["workspace", "focused", "border", "color", "custom"].concat(root.extraTags)
        options: root.borderColorOptions
        currentMode: SettingsUiState.workspaces[root.borderColorKey]
        customColor: SettingsUiState.workspaces[root.borderCustomColorKey] || "#6750A4"
        onModeSelected: mode => SettingsUiState.setWorkspace(root.borderColorKey, mode)
        onCustomColorSelected: selectedColor => SettingsUiState.setWorkspace(root.borderCustomColorKey, selectedColor.toString())
    }

    SettingsSliderRow {
        width: parent.width - parent.leftPadding
        text: I18n.tr("Thickness")
        value: SettingsUiState.workspaces[root.borderThicknessKey]
        minimum: 1
        maximum: 6
        unit: "px"
        defaultValue: 2
        onSliderValueChanged: newValue => SettingsUiState.setWorkspace(root.borderThicknessKey, newValue)
    }
}
