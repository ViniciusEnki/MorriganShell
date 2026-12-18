import QtQuick
import qs.Common
import qs.Widgets

Image {
    id: icon
    height: width
    sourceSize: Qt.size(width * 2, height * 2)
    fillMode: Image.PreserveAspectFit

    DankIcon {
        anchors.centerIn: parent
        visible: icon.status !== Image.Ready
        name: "window"
        size: icon.width
        color: Theme.surfaceVariantText
    }
}
