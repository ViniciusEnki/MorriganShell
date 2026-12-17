pragma ComponentBehavior: Bound

import QtQuick
import qs.Common

Row {
    spacing: Theme.spacingS

    SettingsNavCard {
        width: (parent.width - parent.spacing) / 2
        iconName: "check"
        title: I18n.tr("Selected")
        isActive: true
        showChevron: false
        activeFocusOnTab: false
    }

    SettingsNavCard {
        width: (parent.width - parent.spacing) / 2
        iconName: "block"
        title: I18n.tr("Disabled")
        disabled: true
    }
}
