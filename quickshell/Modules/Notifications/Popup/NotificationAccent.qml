pragma ComponentBehavior: Bound

import QtQuick
import qs.Common

Rectangle {
    id: accent

    required property NotificationPopupStyle appearance
    visible: appearance.accentWidth > 0
    gradient: Gradient {
        orientation: Gradient.Horizontal

        GradientStop {
            position: accent.appearance.accentWidth / Math.max(1, accent.width)
            color: accent.appearance.accentColor
        }
        GradientStop {
            position: (accent.appearance.accentWidth + 0.5) / Math.max(1, accent.width)
            color: "transparent"
        }
    }
}
