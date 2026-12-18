pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Services
import qs.Widgets

ListView {
    id: root

    signal closeRequested

    model: CompositorService.sortedToplevels
    clip: true
    spacing: Theme.spacingXS

    StyledText {
        anchors.centerIn: parent
        visible: !root.count
        text: I18n.tr("No open windows")
        color: Theme.surfaceVariantText
    }

    delegate: Rectangle {
        id: row
        required property var modelData
        width: ListView.view.width
        height: 52
        color: activate.containsMouse ? Theme.primaryHover : Theme.nestedSurface
        radius: Theme.cornerRadius

        MouseArea {
            id: activate
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                if (row.modelData) {
                    CompositorService.activateToplevel(row.modelData);
                    root.closeRequested();
                }
            }
        }

        Column {
            anchors.left: parent.left
            anchors.right: closeButton.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: Theme.spacingM
            StyledText {
                width: parent.width
                text: row.modelData?.title || row.modelData?.appId || ""
                elide: Text.ElideRight
            }
            StyledText {
                width: parent.width
                text: row.modelData?.appId || ""
                color: Theme.surfaceVariantText
                font.pixelSize: Theme.fontSizeSmall
                elide: Text.ElideRight
            }
        }
        DankActionButton {
            id: closeButton
            anchors.right: parent.right
            anchors.rightMargin: Theme.spacingS
            anchors.verticalCenter: parent.verticalCenter
            iconName: "close"
            tooltipText: I18n.tr("Close window")
            onClicked: row.modelData?.close()
        }
    }
}
