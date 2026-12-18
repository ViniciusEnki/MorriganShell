import QtQuick
import Quickshell
import qs.Common
import qs.Services
import qs.Widgets
import qs.Modules.Notifications.Popup

Rectangle {
    id: root

    required property var historyItem
    property bool isSelected: false
    property bool keyboardNavigationActive: false
    property bool descriptionExpanded: NotificationService.expandedMessages[historyItem?.id ? (historyItem.id + "_hist") : ""] || false
    property bool __initialized: false

    Component.onCompleted: {
        Qt.callLater(() => {
            if (root)
                root.__initialized = true;
        });
    }

    readonly property NotificationPopupStyle appearance: historyItem?.urgency === 2 ? NotificationStyle.critical : NotificationStyle.normal
    readonly property bool highlighted: cardHoverHandler.hovered
    readonly property bool compactMode: appearance.compact
    readonly property real cardPadding: appearance.verticalPadding
    readonly property real iconSize: appearance.iconSize
    readonly property real messageHeight: Math.max(message.implicitHeight, iconSize, appearance.closeSize)
    readonly property real baseCardHeight: appearance.centerHeight(false, messageHeight)
    HoverHandler { id: cardHoverHandler }

    function formatHistoryTime(timestamp) {
        NotificationService.timeUpdateTick;
        NotificationService.clockFormatChanged;
        const now = new Date();
        const date = new Date(timestamp);
        const diff = now.getTime() - timestamp;
        const minutes = Math.floor(diff / 60000);
        const hours = Math.floor(minutes / 60);
        if (hours < 1) {
            if (minutes < 1)
                return I18n.tr("now");
            return I18n.tr("%1m ago").arg(minutes);
        }
        const nowDate = new Date(now.getFullYear(), now.getMonth(), now.getDate());
        const itemDate = new Date(date.getFullYear(), date.getMonth(), date.getDate());
        const daysDiff = Math.floor((nowDate - itemDate) / (1000 * 60 * 60 * 24));
        const timeStr = SettingsData.use24HourClock ? date.toLocaleTimeString(Qt.locale(), "HH:mm") : date.toLocaleTimeString(Qt.locale(), "h:mm AP");
        if (daysDiff === 0)
            return timeStr;
        try {
            const localeName = (typeof I18n !== "undefined" && I18n.locale) ? I18n.locale().name : "en-US";
            const weekday = date.toLocaleDateString(localeName, {
                weekday: "long"
            });
            return weekday + ", " + timeStr;
        } catch (e) {
            return timeStr;
        }
    }

    width: parent ? parent.width : 400
    height: baseCardHeight
    radius: appearance.radius
    scale: highlighted ? appearance.hoverScale : 1
    clip: false
    readonly property bool shadowsAllowed: Theme.elevationEnabled && Quickshell.env("DMS_DISABLE_LAYER") !== "true" && Quickshell.env("DMS_DISABLE_LAYER") !== "1"

    ElevationShadow {
        id: shadowLayer
        anchors.fill: parent
        z: -1
        level: Theme.elevationLevel1
        fallbackOffset: 1
        targetRadius: root.radius
        targetColor: root.color
        borderColor: root.border.color
        borderWidth: root.border.width
        shadowEnabled: root.shadowsAllowed
    }

    color: {
        if (isSelected && keyboardNavigationActive)
            return Theme.primaryPressed;
        return appearance.stateColor("background", "hoverBackground", highlighted, Theme.readableSurface);
    }
    border.color: {
        if (isSelected && keyboardNavigationActive)
            return Theme.withAlpha(Theme.primary, 0.5);
        return appearance.stateColor("borderColor", "hoverBorder", highlighted, appearance.critical ? Theme.withAlpha(appearance.accentColor, 0.3) : BlurService.borderColor);
    }
    border.width: {
        if (isSelected && keyboardNavigationActive)
            return 1.5;
        return appearance.outlineWidth(highlighted, appearance.critical ? 2 : BlurService.borderWidth);
    }

    Behavior on border.color {
        enabled: root.__initialized
        ColorAnimation {
            duration: root.__initialized ? Theme.shortDuration : 0
            easing.type: Theme.standardEasing
        }
    }

    NotificationAccent {
        anchors.fill: parent
        radius: parent.radius
        appearance: root.appearance
    }

    Item {
        id: contentItem

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: cardPadding
        anchors.leftMargin: root.appearance.horizontalPadding
        anchors.rightMargin: root.appearance.horizontalPadding + root.appearance.headerReserve
        height: root.messageHeight

        DankCircularImage {
            id: iconContainer
            cacheImages: false

            width: iconSize
            height: iconSize
            radius: root.appearance.iconRadius
            imageRadius: radius
            color: root.appearance.iconBackground
            border.width: root.appearance.values.iconBorderWidth ?? 0
            border.color: root.appearance.resolve("iconBorder", Theme.outline)
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter

            imageSource: NotificationService.notificationImageSource(historyItem.image || "", historyItem.appIcon || "")
            hasImage: NotificationService.notificationHasImage(historyItem.image || "")
            fallbackIcon: NotificationService.notificationFallbackIcon(historyItem.image || "", historyItem.appIcon || "")
            fallbackText: {
                const appName = historyItem.appName || "?";
                return appName.charAt(0).toUpperCase();
            }
        }

        Rectangle {
            anchors.left: iconContainer.right
            anchors.leftMargin: Theme.spacingM
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            color: "transparent"

            Column {
                id: message
                width: parent.width
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.notificationContentSpacing

                StyledText {
                    width: parent.width
                    visible: text.length > 0
                    text: [root.appearance.showApp ? historyItem.appName : "", root.appearance.showTime ? root.formatHistoryTime(historyItem.timestamp) : ""].filter(Boolean).join(" • ")
                    color: root.appearance.stateColor("text", "hoverText", root.highlighted, Theme.surfaceTextMedium)
                    font.pixelSize: Theme.fontSizeSmall
                    elide: Text.ElideRight
                }

                StyledText {
                    width: parent.width
                    text: {
                        const title = historyItem.summary || "";
                        const prefix = (historyItem.appName || "") + " • ";
                        return title.toLowerCase().startsWith(prefix.toLowerCase()) ? title.substring(prefix.length) : title;
                    }
                    color: root.appearance.stateColor("text", "hoverText", root.highlighted, Theme.surfaceText)
                    font.pixelSize: root.appearance.summarySize
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                    visible: text.length > 0
                }

                StyledText {
                    id: descriptionText
                    property bool hasMoreText: truncated

                    text: historyItem.htmlBody || historyItem.body || ""
                    textFormat: Text.StyledText
                    color: root.appearance.stateColor("text", "hoverText", root.highlighted, Theme.surfaceVariantText)
                    font.pixelSize: root.appearance.bodySize
                    width: parent.width
                    elide: descriptionExpanded ? Text.ElideNone : Text.ElideRight
                    maximumLineCount: descriptionExpanded ? -1 : (compactMode ? 1 : 2)
                    wrapMode: Text.WordWrap
                    visible: text.length > 0
                    linkColor: Theme.primary
                    onLinkActivated: link => Qt.openUrlExternally(link)

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : (parent.hasMoreText || descriptionExpanded) ? Qt.PointingHandCursor : Qt.ArrowCursor

                        onClicked: mouse => {
                            if (!parent.hoveredLink && (parent.hasMoreText || descriptionExpanded)) {
                                const messageId = historyItem?.id ? (historyItem.id + "_hist") : "";
                                NotificationService.toggleMessageExpansion(messageId);
                            }
                        }

                        propagateComposedEvents: true
                        onPressed: mouse => {
                            if (parent.hoveredLink)
                                mouse.accepted = false;
                        }
                        onReleased: mouse => {
                            if (parent.hoveredLink)
                                mouse.accepted = false;
                        }
                    }
                }
            }
        }
    }

    NotificationCloseButton {
        appearance: root.appearance
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: cardPadding
        anchors.rightMargin: root.appearance.horizontalPadding
        onClicked: NotificationService.removeFromHistory(historyItem.id)
    }
}
