pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Common
import qs.Widgets

Rectangle {
    id: card

    required property var group
    required property bool current
    signal chosen()

    function previewCount() {
        let count = 0;
        for (let i = 0; i < tiles.count; ++i) {
            if (tiles.itemAt(i)?.ready)
                ++count;
        }
        return count;
    }

    radius: Theme.cornerRadius + Theme.spacingS
    color: current ? Theme.withAlpha(Theme.primary, 0.14) : pointer.containsMouse ? Theme.surfaceContainerHighest : Theme.surfaceContainerHigh
    border.width: current ? 2 : 1
    border.color: current ? Theme.primary : pointer.containsMouse ? Theme.surfaceVariantText : Theme.outlineMedium

    Behavior on color {
        ColorAnimation { duration: Theme.shortDuration }
    }

    Item {
        anchors.fill: parent
        anchors.margins: Theme.spacingS

        Item {
            id: viewport
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: caption.top
            anchors.bottomMargin: Theme.spacingS

            ClippingRectangle {
                id: map
                anchors.centerIn: parent
                width: Math.min(viewport.width, viewport.height * card.group.aspect)
                height: width / card.group.aspect
                radius: Theme.cornerRadius
                color: Theme.surfaceContainerLowest

                Repeater {
                    id: tiles
                    model: card.group.tiles

                    ClippingRectangle {
                        id: tile
                        required property var modelData
                        required property int index
                        readonly property var client: modelData.item
                        readonly property bool ready: preview.hasContent
                        readonly property var bounds: modelData.rect ?? ({
                            x: index / card.group.tiles.length, y: 0,
                            width: 1 / card.group.tiles.length, height: 0.25
                        })

                        x: bounds.x * map.width
                        y: bounds.y * map.height
                        width: bounds.width * map.width
                        height: bounds.height * map.height
                        z: (!modelData.rect ? 3 : client.floating ? 2 : 1) - index / card.group.tiles.length
                        radius: Math.min(Theme.spacingS, width / 5, height / 5)
                        color: Theme.surfaceContainerHighest

                        ScreencopyView {
                            id: preview
                            anchors.centerIn: parent
                            readonly property real fit: sourceSize.width > 0 && sourceSize.height > 0
                                                        ? Math.min(tile.width / sourceSize.width, tile.height / sourceSize.height) : 0
                            width: fit > 0 ? sourceSize.width * fit : tile.width
                            height: fit > 0 ? sourceSize.height * fit : tile.height
                            constraintSize: Qt.size(Math.max(1, tile.width), Math.max(1, tile.height))
                            captureSource: tile.client.toplevel?.wayland ?? null
                            // Filter down from at most twice the displayed pixel size.
                            readonly property real pixelScale: Screen.devicePixelRatio
                            layer.enabled: hasContent && sourceSize.width > width * pixelScale * 1.25
                            layer.textureSize: Qt.size(Math.max(1, Math.min(sourceSize.width, Math.ceil(width * pixelScale * 2))),
                                                       Math.max(1, Math.min(sourceSize.height, Math.ceil(height * pixelScale * 2))))
                            layer.smooth: true
                            layer.mipmap: true
                            layer.effect: ShaderEffect {
                                fragmentShader: Qt.resolvedUrl("../../Shaders/qsb/task_preview.frag.qsb")
                            }
                            live: card.current || !hasContent
                            paintCursor: false
                        }

                        TaskSwitcherIcon {
                            anchors.centerIn: parent
                            visible: !tile.ready
                            width: Math.min(Theme.iconSizeLarge, Math.min(tile.width, tile.height) * 0.56)
                            source: visible ? Paths.getAppIcon(tile.client.appId, DesktopEntries.heuristicLookup(Paths.moddedAppId(tile.client.appId))) : ""
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: tile.radius
                            color: "transparent"
                            border.width: tile.client.floating ? 2 : 1
                            border.color: tile.client.floating ? Theme.secondary : Theme.outlineMedium
                        }
                    }
                }
            }
        }

        Item {
            id: caption
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: Theme.spacingXS
            anchors.rightMargin: Theme.spacingXS
            height: Math.max(Theme.iconSize, label.implicitHeight)

            DankIcon {
                id: mark
                anchors.verticalCenter: parent.verticalCenter
                name: card.current ? "check_circle" : "desktop_windows"
                size: Theme.iconSizeSmall
                color: card.current ? Theme.primary : Theme.surfaceVariantText
            }

            StyledText {
                id: label
                anchors.left: mark.right
                anchors.leftMargin: Theme.spacingS
                anchors.right: monitor.left
                anchors.rightMargin: Theme.spacingS
                anchors.verticalCenter: parent.verticalCenter
                text: I18n.tr("Workspace %1").arg(card.group.name)
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.DemiBold
                color: card.current ? Theme.primary : Theme.surfaceText
                wrapMode: Text.NoWrap
            }

            StyledText {
                id: monitor
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, parent.width * 0.35)
                text: card.group.monitor
                color: Theme.surfaceVariantText
                font.pixelSize: Theme.fontSizeSmall
                wrapMode: Text.NoWrap
            }
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.chosen()
    }
}
