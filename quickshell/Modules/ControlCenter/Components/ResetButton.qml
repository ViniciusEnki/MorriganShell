import QtQuick
import qs.Common
import qs.Widgets

DankActionButton {
    buttonSize: 26
    iconSize: 16
    iconName: "restart_alt"
    tooltipText: I18n.tr("Restore default")
    opacity: enabled ? 1 : 0.35
}
