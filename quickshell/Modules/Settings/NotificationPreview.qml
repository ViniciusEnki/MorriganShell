pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Notifications.Popup

StyledRect {
    id: preview
    required property NotificationPopupStyle appearance
    required property bool simulateHover
    required property real availableHeight
    readonly property bool highlighted: simulateHover || pointer.hovered
    width: parent.width
    height: sample.height * sample.scale + Theme.spacingL * 2
    color: Theme.surfaceContainerLow
    radius: Theme.cornerRadius

    Rectangle {
        id: sample
        anchors.centerIn: parent
        width: preview.appearance.widthFor(Screen.width) - preview.appearance.inset * 2
        readonly property real contentTop: preview.appearance.verticalPadding + preview.appearance.topGap
        readonly property real rowHeight: Math.max(message.implicitHeight, icon.height, preview.appearance.closeSize)
        readonly property real contentHeight: preview.appearance.showActions ? preview.appearance.collapsedHeight : rowHeight
        height: Math.max(preview.appearance.surfaceHeight(contentHeight), (preview.appearance.values.minimumHeight ?? 0) - preview.appearance.inset * 2)
        scale: (preview.highlighted ? preview.appearance.hoverScale : 1) * Math.max(0, Math.min(1, (parent.width - Theme.spacingL * 2) / width, preview.availableHeight * 0.32 / height))
        radius: preview.appearance.radius
        color: preview.appearance.stateColor("background", "hoverBackground", preview.highlighted, Theme.readableSurface)
        border.width: preview.appearance.outlineWidth(preview.highlighted, preview.appearance.critical ? 2 : BlurService.borderWidth)
        border.color: preview.appearance.stateColor("borderColor", "hoverBorder", preview.highlighted, preview.appearance.critical ? Theme.withAlpha(preview.appearance.accentColor, 0.3) : BlurService.borderColor)

        HoverHandler {
            id: pointer
        }

        NotificationAccent {
            anchors.fill: parent
            radius: parent.radius
            appearance: preview.appearance
        }

        NotificationProgressBar {
            appearance: preview.appearance
            visible: appearance.showProgress
            progress: 0.65
        }

        Rectangle {
            id: icon
            x: preview.appearance.horizontalPadding
            y: sample.contentTop + Math.round((sample.rowHeight - height) / 2)
            width: preview.appearance.iconSize
            height: width
            radius: preview.appearance.iconRadius
            color: preview.appearance.iconBackground
            border.width: preview.appearance.values.iconBorderWidth ?? 0
            border.color: preview.appearance.resolve("iconBorder", Theme.outline)

            DankIcon {
                anchors.centerIn: parent
                name: preview.appearance.critical ? "battery_alert" : "mail"
                color: Theme.primary
                size: Math.round(icon.width * 0.6)
            }
        }

        Column {
            id: message
            x: icon.x + icon.width + Theme.spacingM
            y: sample.contentTop + Math.round((sample.rowHeight - height) / 2)
            width: parent.width - x - preview.appearance.horizontalPadding - preview.appearance.headerReserve
            spacing: Theme.notificationContentSpacing

            StyledText {
                width: parent.width
                visible: preview.appearance.showApp || preview.appearance.showTime
                text: [preview.appearance.showApp ? (preview.appearance.critical ? I18n.tr("Power") : I18n.tr("Mail")) : "", preview.appearance.showTime ? I18n.tr("Now") : ""].filter(Boolean).join(" • ")
                color: preview.appearance.stateColor("text", "hoverText", preview.highlighted, Theme.surfaceTextMedium)
                font.pixelSize: Theme.fontSizeSmall
                elide: Text.ElideRight
            }

            StyledText {
                width: parent.width
                text: preview.appearance.critical ? I18n.tr("Battery critically low") : I18n.tr("New message")
                color: preview.appearance.stateColor("text", "hoverText", preview.highlighted, Theme.surfaceText)
                font.pixelSize: preview.appearance.summarySize
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            StyledText {
                width: parent.width
                text: preview.appearance.critical ? I18n.tr("Connect the charger.") : I18n.tr("The photos are ready to view.")
                color: preview.appearance.stateColor("text", "hoverText", preview.highlighted, Theme.surfaceVariantText)
                font.pixelSize: preview.appearance.bodySize
                maximumLineCount: preview.appearance.compact ? 1 : 2
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                elide: Text.ElideRight
            }
        }

        NotificationCloseButton {
            appearance: preview.appearance
            previewHover: preview.simulateHover
            anchors.right: parent.right
            anchors.rightMargin: preview.appearance.horizontalPadding
            y: sample.contentTop
        }

        NotificationActions {
            appearance: preview.appearance
            visible: appearance.showActions
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: preview.appearance.horizontalPadding
            y: parent.height - preview.appearance.bottomPadding - preview.appearance.bottomGap - height
            actions: [
                {
                    text: I18n.tr("Open")
                },
                {
                    text: I18n.tr("Reply")
                }
            ]
        }
    }
}
