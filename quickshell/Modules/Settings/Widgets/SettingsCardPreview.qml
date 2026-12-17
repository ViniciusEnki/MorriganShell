pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets

SettingsCard {
    iconName: "palette"
    title: I18n.tr("Appearance")

    StyledText {
        width: parent.width
        text: I18n.tr("Customize colors, fonts, and spacing.")
        font.pixelSize: SettingsData.settingsCardTextFontSize
        color: SettingsData.settingsCardTextColor !== "default" ? Qt.color(SettingsData.settingsCardTextColor) : Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }
}
