pragma ComponentBehavior: Bound

import QtQuick
import qs.Common

Rectangle {
    id: bar

    required property NotificationPopupStyle appearance
    property real surfaceRadius: appearance.radius
    property real progress: 1
    readonly property real offset: appearance.values.progressOffset ?? 0
    readonly property real margin: appearance.values.progressMargin ?? surfaceRadius

    anchors.left: parent.left
    anchors.right: parent.right
    anchors.leftMargin: margin
    anchors.rightMargin: margin
    y: appearance.values.progressTop ? offset : parent.height - height - offset
    height: appearance.progressHeight
    radius: appearance.values.progressRadius ?? height / 2
    color: appearance.resolve("progressTrack", "transparent")
    opacity: 0.9
    z: 50

    Rectangle {
        anchors.left: parent.left
        width: parent.width * bar.progress
        height: parent.height
        radius: bar.radius
        color: bar.appearance.resolve("progressColor", bar.appearance.critical ? Theme.error : Theme.primary)
    }
}
