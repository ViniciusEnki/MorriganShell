pragma ComponentBehavior: Bound

import QtQuick
import qs.Common

Row {
    spacing: Theme.spacingM

    SettingsButton {
        iconName: "check"
        text: I18n.tr("Apply")
        activeFocusOnTab: false
    }

    SettingsButton {
        text: I18n.tr("Cancel")
        activeFocusOnTab: false
    }

    SettingsButton {
        iconName: "delete"
        enabled: false
    }
}
