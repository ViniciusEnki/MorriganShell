pragma ComponentBehavior: Bound

import QtQuick
import qs.Common

Row {
    spacing: Theme.spacingM

    component Sample: SettingsToggleRow {
        id: sample
        width: effToggleWidth + Theme.spacingM * 3 + labelMetrics.advanceWidth
        opacity: effToggleOpacity
        activeFocusOnTab: false

        TextMetrics {
            id: labelMetrics
            text: sample.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeMedium
            font.weight: Font.Medium
        }
    }

    Sample {
        text: I18n.tr("On")
        checked: true
    }

    Sample {
        text: I18n.tr("Off")
        checked: false
    }
}
