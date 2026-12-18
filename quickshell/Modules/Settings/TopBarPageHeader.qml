pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Widgets

RowLayout {
    id: header

    required property string title
    required property bool showBack
    property bool selectBar: false
    property string contextLabel: ""
    signal back()

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    spacing: Theme.spacingM
    visible: showBack || selectBar
    height: visible ? implicitHeight : 0
    z: 1

    DankActionButton {
        visible: header.showBack
        iconName: I18n.isRtl ? "chevron_right" : "chevron_left"
        tooltipText: I18n.tr("Back to TopBar")
        buttonSize: 36
        onClicked: header.back()
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        spacing: Theme.spacingXS

        StyledText {
            text: I18n.tr("TopBar")
            color: Theme.primary
            font.pixelSize: Theme.fontSizeSmall
            font.weight: Font.Medium
        }

        StyledText {
            Layout.fillWidth: true
            text: header.title
            color: Theme.surfaceText
            font.pixelSize: Theme.fontSizeLarge
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
    }

    StyledText {
        visible: text.length > 0
        Layout.maximumWidth: header.width * 0.45
        text: header.selectBar ? (SettingsData.barConfigs.length === 1 ? SettingsUiState.selectedBar?.name ?? "" : "") : header.contextLabel
        textFormat: Text.PlainText
        color: Theme.surfaceVariantText
        elide: Text.ElideRight
    }

    DankDropdown {
        id: selector
        visible: header.selectBar && SettingsData.barConfigs.length > 1
        dropdownWidth: Math.min(260, Math.round(header.width * 0.45))
        Layout.preferredWidth: dropdownWidth
        Accessible.name: I18n.tr("Select Bar")
        options: SettingsData.barConfigs.map(bar => bar.name)
        currentValue: SettingsUiState.selectedBar?.name ?? ""
        onValueChanged: value => {
            const bar = SettingsData.barConfigs.find(item => item.name === value);
            if (bar)
                SettingsUiState.selectedBarId = bar.id;
            currentValue = Qt.binding(() => SettingsUiState.selectedBar?.name ?? "");
        }
    }
}
