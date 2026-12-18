pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets

DankActionButton {
    id: root

    required property NotificationPopupStyle appearance
    property bool previewHover: false
    property bool pointerInside: false
    readonly property bool highlighted: previewHover || pointerInside

    iconName: "close"
    buttonSize: appearance.closeSize
    iconSize: Math.min(buttonSize - 2, appearance.values.closeIconSize ?? (appearance.compact ? 14 : 16))
    radius: appearance.values.closeRadius ?? Theme.cornerRadius
    iconColor: appearance.stateColor("closeColor", "closeHoverColor", highlighted, Theme.surfaceText)
    backgroundColor: appearance.stateColor("closeBackground", "closeHoverBackground", highlighted, "transparent")
    border.width: appearance.values.closeBorderWidth ?? 0
    border.color: appearance.stateColor("closeBorder", "closeHoverBorder", highlighted, Theme.outline)
    onEntered: pointerInside = true
    onExited: pointerInside = false
    Accessible.name: I18n.tr("Close")
}
