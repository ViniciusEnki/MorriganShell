pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets

Item {
    id: root

    required property NotificationPopupStyle appearance
    required property var actions
    signal triggered(var action)
    signal dismissed()

    readonly property int count: actions.length + (actions.length < 3 ? 1 : 0)
    readonly property string alignment: root.appearance.values.alignment ?? "right"
    implicitHeight: root.appearance.buttonHeight

    Row {
        id: buttons
        x: root.alignment === "left" ? 0 : (root.width - width) / (root.alignment === "center" ? 2 : 1)
        spacing: Math.min(root.appearance.buttonSpacing, root.width / (root.count * 3))

        Repeater {
            model: root.count

            Rectangle {
                id: button
                required property int index
                readonly property var action: index < root.actions.length ? root.actions[index] : null
                readonly property real available: (root.width - buttons.spacing * (root.count - 1)) / root.count
                width: Math.max(0, Math.min(available, Math.max(label.implicitWidth + root.appearance.buttonPadding * 2, Theme.notificationActionMinWidth)))
                height: root.height
                radius: root.appearance.buttonRadius
                color: pointer.containsMouse ? root.appearance.resolve("buttonHover", Theme.withAlpha(Theme.primary, Theme.stateLayerHover)) : root.appearance.resolve("buttonBackground", "transparent")

                StyledText {
                    id: label
                    anchors.centerIn: parent
                    width: Math.max(0, parent.width - 4)
                    horizontalAlignment: Text.AlignHCenter
                    text: button.action ? (button.action.text || I18n.tr("Open")) : I18n.tr("Dismiss")
                    color: root.appearance.resolve("buttonText", pointer.containsMouse ? Theme.primary : Theme.surfaceVariantText)
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }

                MouseArea {
                    id: pointer
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: button.action ? root.triggered(button.action) : root.dismissed()
                }
            }
        }
    }
}
