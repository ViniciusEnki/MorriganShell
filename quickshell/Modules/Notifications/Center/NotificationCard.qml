import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Services.Notifications
import qs.Common
import qs.Modules.Notifications.Popup
import qs.Services
import qs.Widgets

Rectangle {
    id: root

    property var notificationGroup
    property bool expanded: (NotificationService.expandedGroups[notificationGroup && notificationGroup.key] || false)
    property bool descriptionExpanded: (NotificationService.expandedMessages[(notificationGroup && notificationGroup.latestNotification && notificationGroup.latestNotification.notification && notificationGroup.latestNotification.notification.id) ? (notificationGroup.latestNotification.notification.id + "_desc") : ""] || false)
    property bool userInitiatedExpansion: false
    property bool isAnimating: false
    property bool animateExpansion: true
    property bool lightweight: false
    property bool isDescriptionToggleAnimation: false
    property bool _retainedExpandedContent: false
    property bool _clipAnimatedContent: false
    property real expandedContentOpacity: expanded ? 1 : 0
    property real collapsedContentOpacity: expanded ? 0 : 1
    readonly property bool renderExpandedContent: expanded || _retainedExpandedContent
    readonly property bool renderCollapsedContent: !expanded

    property bool isGroupSelected: false
    property int selectedNotificationIndex: -1
    property bool keyboardNavigationActive: false
    property int swipingNotificationIndex: -1
    property real swipingNotificationOffset: 0
    property real listLevelAdjacentScaleInfluence: 1.0
    property bool listLevelScaleAnimationsEnabled: true
    property var transientSurfaceTracker: null

    readonly property NotificationPopupStyle appearance: notificationGroup?.latestNotification?.urgency === NotificationUrgency.Critical ? NotificationStyle.critical : NotificationStyle.normal
    readonly property bool highlighted: cardHoverHandler.hovered
    readonly property bool compactMode: appearance.compact
    readonly property real cardPadding: appearance.verticalPadding
    readonly property real iconSize: appearance.iconSize
    readonly property real messageHeight: Math.max(message.implicitHeight, iconSize, appearance.closeSize)
    readonly property real baseCardHeight: appearance.centerHeight(true, messageHeight)
    readonly property real badgeSize: compactMode ? 16 : 18
    readonly property bool connectedFrameMode: FrameTransitionState.effectiveConnectedFrameModeActive

    width: parent ? parent.width : 400
    height: expanded ? (expandedContent.height + cardPadding * 2) : baseCardHeight
    readonly property real targetHeight: expanded ? (expandedContent.height + cardPadding * 2) : baseCardHeight
    radius: connectedFrameMode ? Theme.connectedSurfaceRadius : appearance.radius
    scale: (highlighted ? appearance.hoverScale : 1) * listLevelAdjacentScaleInfluence
    readonly property bool shadowsAllowed: !lightweight && Theme.elevationEnabled && Quickshell.env("DMS_DISABLE_LAYER") !== "true" && Quickshell.env("DMS_DISABLE_LAYER") !== "1"
    readonly property var shadowElevation: Theme.elevationLevel1
    readonly property real baseShadowBlurPx: (shadowElevation && shadowElevation.blurPx !== undefined) ? shadowElevation.blurPx : 4
    readonly property real hoverShadowBlurBoost: cardHoverHandler.hovered ? Math.min(2, baseShadowBlurPx * 0.25) : 0
    property real shadowBlurPx: shadowsAllowed ? (baseShadowBlurPx + hoverShadowBlurBoost) : 0
    property real shadowOffsetXPx: shadowsAllowed ? Theme.elevationOffsetX(shadowElevation) : 0
    property real shadowOffsetYPx: shadowsAllowed ? (Theme.elevationOffsetY(shadowElevation, 1) + (cardHoverHandler.hovered ? 0.35 : 0)) : 0
    property bool __initialized: false

    Component.onCompleted: {
        Qt.callLater(() => {
            if (root)
                root.__initialized = true;
        });
    }

    Component.onDestruction: {
        transientSurfaceTracker?.unregister(root);
        notificationCardContextMenu.close();
    }

    Connections {
        target: root.transientSurfaceTracker
        ignoreUnknownSignals: true

        function onCloseRequested() {
            notificationCardContextMenu.close();
        }
    }

    function expansionMotionDuration() {
        if (isDescriptionToggleAnimation)
            return descriptionExpanded ? Theme.notificationInlineExpandDuration : Theme.notificationInlineCollapseDuration;
        return Theme.variantDuration(Theme.popoutAnimationDuration, root.expanded);
    }

    function expansionMotionCurve() {
        return root.expanded ? Theme.variantPopoutEnterCurve : Theme.variantPopoutExitCurve;
    }

    Behavior on scale {
        enabled: !root.lightweight && listLevelScaleAnimationsEnabled
        NumberAnimation {
            duration: Theme.shortDuration
            easing.type: Theme.standardEasing
        }
    }

    Behavior on shadowBlurPx {
        enabled: !root.lightweight && !root.connectedFrameMode
        NumberAnimation {
            duration: Theme.shortDuration
            easing.type: Theme.standardEasing
        }
    }

    Behavior on shadowOffsetXPx {
        enabled: !root.lightweight && !root.connectedFrameMode
        NumberAnimation {
            duration: Theme.shortDuration
            easing.type: Theme.standardEasing
        }
    }

    Behavior on shadowOffsetYPx {
        enabled: !root.lightweight && !root.connectedFrameMode
        NumberAnimation {
            duration: Theme.shortDuration
            easing.type: Theme.standardEasing
        }
    }

    Behavior on border.color {
        enabled: root.__initialized
        ColorAnimation {
            duration: root.__initialized ? Theme.shortDuration : 0
            easing.type: Theme.standardEasing
        }
    }

    Behavior on expandedContentOpacity {
        enabled: root.__initialized && root.userInitiatedExpansion && root.animateExpansion
        NumberAnimation {
            duration: root.expansionMotionDuration()
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.expansionMotionCurve()
        }
    }

    Behavior on collapsedContentOpacity {
        enabled: root.__initialized && root.userInitiatedExpansion && root.animateExpansion
        NumberAnimation {
            duration: root.expansionMotionDuration()
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.expansionMotionCurve()
        }
    }

    color: {
        if (isGroupSelected && keyboardNavigationActive) {
            return Theme.primaryPressed;
        }
        if (keyboardNavigationActive && expanded && selectedNotificationIndex >= 0) {
            return Theme.primaryHoverLight;
        }
        return appearance.stateColor("background", "hoverBackground", highlighted, Theme.readableSurface);
    }
    border.color: {
        if (isGroupSelected && keyboardNavigationActive) {
            return Theme.withAlpha(Theme.primary, 0.5);
        }
        if (keyboardNavigationActive && expanded && selectedNotificationIndex >= 0) {
            return Theme.primaryPressed;
        }
        return appearance.stateColor("borderColor", "hoverBorder", highlighted, appearance.critical ? Theme.withAlpha(appearance.accentColor, 0.3) : BlurService.borderColor);
    }
    border.width: {
        if (isGroupSelected && keyboardNavigationActive) {
            return 1.5;
        }
        if (keyboardNavigationActive && expanded && selectedNotificationIndex >= 0) {
            return 1;
        }
        return appearance.outlineWidth(highlighted, appearance.critical ? 2 : BlurService.borderWidth);
    }
    clip: _clipAnimatedContent

    onExpandedChanged: {
        if (__initialized && userInitiatedExpansion && animateExpansion)
            _clipAnimatedContent = true;
        if (expanded) {
            _retainedExpandedContent = false;
            return;
        }
        if (__initialized && userInitiatedExpansion && animateExpansion)
            _retainedExpandedContent = true;
    }

    onHeightChanged: {
        if (Math.abs(height - targetHeight) > 0.5)
            return;
        _clipAnimatedContent = false;
        if (!expanded && _retainedExpandedContent)
            _retainedExpandedContent = false;
    }

    onExpandedContentOpacityChanged: {
        if (!expanded && _retainedExpandedContent && expandedContentOpacity <= 0.01)
            _retainedExpandedContent = false;
    }

    HoverHandler {
        id: cardHoverHandler
    }

    ElevationShadow {
        id: shadowLayer
        anchors.fill: parent
        z: -1
        level: root.shadowElevation
        targetRadius: root.radius
        targetColor: root.color
        borderColor: root.border.color
        borderWidth: root.border.width
        shadowBlurPx: root.shadowBlurPx
        shadowSpreadPx: 0
        shadowOffsetX: root.shadowOffsetXPx
        shadowOffsetY: root.shadowOffsetYPx
        shadowColor: root.shadowElevation ? Theme.elevationShadowColor(root.shadowElevation) : Theme.withAlpha(Theme.elevationShadowColor(root.shadowElevation), 0)
        shadowEnabled: root.shadowsAllowed && !root.connectedFrameMode
        visible: !root.lightweight
    }

    NotificationAccent {
        anchors.fill: parent
        radius: parent.radius
        appearance: root.appearance
    }

    Item {
        id: collapsedContent

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: cardPadding
        anchors.leftMargin: root.appearance.horizontalPadding
        anchors.rightMargin: root.appearance.horizontalPadding + Math.max(root.appearance.headerReserve, fixedControls.width)
        height: root.messageHeight
        visible: renderCollapsedContent
        opacity: root.collapsedContentOpacity

        DankCircularImage {
            id: iconContainer
            cacheImages: root.lightweight

            width: iconSize
            height: iconSize
            radius: root.appearance.iconRadius
            imageRadius: radius
            color: root.appearance.iconBackground
            border.width: root.appearance.values.iconBorderWidth ?? 0
            border.color: root.appearance.resolve("iconBorder", Theme.outline)
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter

            imageSource: notificationGroup?.latestNotification?.displayImage ?? ""
            hasImage: notificationGroup?.latestNotification?.hasDisplayImage ?? false
            fallbackIcon: notificationGroup?.latestNotification?.fallbackIconName ?? ""
            fallbackText: {
                const appName = notificationGroup?.appName || "?";
                return appName.charAt(0).toUpperCase();
            }

            Rectangle {
                width: badgeSize
                height: badgeSize
                radius: badgeSize / 2
                color: Theme.primary
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: -2
                anchors.rightMargin: -2
                visible: (notificationGroup?.count || 0) > 1

                StyledText {
                    anchors.centerIn: parent
                    text: (notificationGroup?.count || 0) > 99 ? "99+" : (notificationGroup?.count || 0).toString()
                    color: Theme.primaryText
                    font.pixelSize: compactMode ? 8 : 9
                    font.weight: Font.Bold
                }
            }
        }

        Rectangle {
            id: textContainer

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

                Row {
                    id: collapsedHeaderRow
                    width: parent.width
                    spacing: Theme.spacingXS
                    visible: (collapsedHeaderAppNameText.text.length > 0 || collapsedHeaderTimeText.text.length > 0)

                    StyledText {
                        id: collapsedHeaderAppNameText
                        text: root.appearance.showApp ? notificationGroup?.appName || "" : ""
                        color: root.appearance.stateColor("text", "hoverText", root.highlighted, Theme.surfaceTextMedium)
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.Normal
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        TextMetrics { id: collapsedAppMetrics; font: collapsedHeaderAppNameText.font; text: collapsedHeaderAppNameText.text }
                        width: Math.max(0, Math.min(collapsedAppMetrics.advanceWidth, parent.width - collapsedHeaderSeparator.implicitWidth - collapsedHeaderTimeText.implicitWidth - parent.spacing * 2))
                    }

                    StyledText {
                        id: collapsedHeaderSeparator
                        text: (collapsedHeaderAppNameText.text.length > 0 && collapsedHeaderTimeText.text.length > 0) ? " • " : ""
                        color: root.appearance.stateColor("text", "hoverText", root.highlighted, Theme.surfaceTextMedium)
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.Normal
                    }

                    StyledText {
                        id: collapsedHeaderTimeText
                        text: root.appearance.showTime ? notificationGroup?.latestNotification?.timeStr || "" : ""
                        color: root.appearance.stateColor("text", "hoverText", root.highlighted, Theme.surfaceTextMedium)
                        font.pixelSize: Theme.fontSizeSmall
                        font.weight: Font.Normal
                    }
                }

                StyledText {
                    id: collapsedTitleText
                    width: parent.width
                    text: notificationGroup?.latestNotification?.summary || ""
                    color: root.appearance.stateColor("text", "hoverText", root.highlighted, Theme.surfaceText)
                    font.pixelSize: root.appearance.summarySize
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    visible: text.length > 0
                }

                StyledText {
                    id: descriptionText
                    property string fullText: (notificationGroup && notificationGroup.latestNotification && notificationGroup.latestNotification.htmlBody) || ""
                    property bool hasMoreText: truncated

                    text: fullText
                    textFormat: Text.StyledText
                    color: root.appearance.stateColor("text", "hoverText", root.highlighted, Theme.surfaceVariantText)
                    font.pixelSize: root.appearance.bodySize
                    width: parent.width
                    elide: Text.ElideRight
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
                                root.userInitiatedExpansion = true;
                                root.isDescriptionToggleAnimation = true;
                                const messageId = (notificationGroup && notificationGroup.latestNotification && notificationGroup.latestNotification.notification && notificationGroup.latestNotification.notification.id) ? (notificationGroup.latestNotification.notification.id + "_desc") : "";
                                NotificationService.toggleMessageExpansion(messageId);
                                Qt.callLater(() => {
                                    if (root && !root.isAnimating)
                                        root.userInitiatedExpansion = false;
                                });
                            }
                        }

                        propagateComposedEvents: false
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

    Column {
        id: expandedContent
        objectName: "expandedContent"
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: cardPadding
        anchors.leftMargin: root.appearance.horizontalPadding
        anchors.rightMargin: root.appearance.horizontalPadding
        spacing: compactMode ? Theme.spacingXS : Theme.spacingS
        visible: renderExpandedContent
        opacity: root.expandedContentOpacity

        Item {
            width: parent.width
            height: compactMode ? 32 : 40

            Row {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.rightMargin: root.appearance.horizontalPadding + Math.max(root.appearance.headerReserve, fixedControls.width)
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.spacingS

                StyledText {
                    width: Math.max(0, Math.min(implicitWidth, parent.width - root.badgeSize - parent.spacing))
                    text: notificationGroup?.appName || ""
                    color: root.appearance.stateColor("text", "hoverText", root.highlighted, Theme.surfaceText)
                    visible: root.appearance.showApp
                    font.pixelSize: Theme.fontSizeLarge
                    font.weight: Font.Bold
                    anchors.verticalCenter: parent.verticalCenter
                    elide: Text.ElideRight
                    maximumLineCount: 1
                }

                Rectangle {
                    width: badgeSize
                    height: badgeSize
                    radius: badgeSize / 2
                    color: Theme.primary
                    visible: (notificationGroup?.count || 0) > 1
                    anchors.verticalCenter: parent.verticalCenter

                    StyledText {
                        anchors.centerIn: parent
                        text: (notificationGroup?.count || 0) > 99 ? "99+" : (notificationGroup?.count || 0).toString()
                        color: Theme.primaryText
                        font.pixelSize: compactMode ? 8 : 9
                        font.weight: Font.Bold
                    }
                }
            }
        }

        Column {
            width: parent.width
            spacing: compactMode ? Theme.spacingS : Theme.spacingL

            Repeater {
                id: notificationRepeater
                objectName: "notificationRepeater"
                model: notificationGroup?.notifications?.slice(0, 10) || []

                delegate: Item {
                    id: expandedDelegateWrapper
                    required property var modelData
                    required property int index
                    readonly property bool messageExpanded: NotificationService.expandedMessages[modelData?.notification?.id] || false
                    readonly property bool isSelected: root.selectedNotificationIndex === index
                    readonly property NotificationPopupStyle profile: modelData?.urgency === NotificationUrgency.Critical ? NotificationStyle.critical : NotificationStyle.normal
                    readonly property real expandedIconSize: profile.iconSize

                    HoverHandler {
                        id: expandedDelegateHoverHandler
                    }
                    readonly property real expandedBaseHeight: profile.centerHeight(true, expandedMessage.implicitHeight)
                    property bool __delegateInitialized: false
                    property real swipeOffset: 0
                    property bool isDismissing: false
                    readonly property real dismissThreshold: width * 0.35

                    Component.onCompleted: {
                        Qt.callLater(() => {
                            if (expandedDelegateWrapper)
                                expandedDelegateWrapper.__delegateInitialized = true;
                        });
                    }

                    width: parent.width
                    height: delegateRect.height
                    clip: true

                    Rectangle {
                        id: delegateRect
                        width: parent.width

                        readonly property bool isAdjacentToSwipe: root.swipingNotificationIndex !== -1 && (expandedDelegateWrapper.index === root.swipingNotificationIndex - 1 || expandedDelegateWrapper.index === root.swipingNotificationIndex + 1)
                        readonly property real adjacentSwipeInfluence: isAdjacentToSwipe ? root.swipingNotificationOffset * 0.10 : 0
                        readonly property real adjacentScaleInfluence: isAdjacentToSwipe ? 1.0 - Math.abs(root.swipingNotificationOffset) / width * 0.02 : 1.0

                        x: expandedDelegateWrapper.swipeOffset + adjacentSwipeInfluence
                        scale: adjacentScaleInfluence
                        transformOrigin: Item.Center

                        Behavior on x {
                            enabled: !expandedSwipeHandler.active && !expandedDelegateWrapper.isDismissing
                            NumberAnimation {
                                duration: Theme.shortDuration
                                easing.type: Theme.standardEasing
                            }
                        }

                        Behavior on scale {
                            enabled: !expandedSwipeHandler.active
                            NumberAnimation {
                                duration: Theme.shortDuration
                                easing.type: Theme.standardEasing
                            }
                        }

                        height: expandedBaseHeight
                        radius: profile.radius
                        color: isSelected ? Theme.primaryPressed : profile.stateColor("background", "hoverBackground", expandedDelegateHoverHandler.hovered, Theme.readableSurface)
                        border.color: isSelected ? Theme.withAlpha(Theme.primary, 0.4) : profile.stateColor("borderColor", "hoverBorder", expandedDelegateHoverHandler.hovered, profile.critical ? Theme.withAlpha(profile.accentColor, 0.3) : BlurService.borderColor)
                        border.width: profile.outlineWidth(expandedDelegateHoverHandler.hovered, profile.critical ? 2 : BlurService.borderWidth)

                        NotificationAccent {
                            anchors.fill: parent
                            appearance: expandedDelegateWrapper.profile
                            radius: parent.radius
                        }

                        Behavior on border.color {
                            enabled: __delegateInitialized
                            ColorAnimation {
                                duration: __delegateInitialized ? Theme.shortDuration : 0
                                easing.type: Theme.standardEasing
                            }
                        }

                        Behavior on height {
                            enabled: expandedDelegateWrapper.__delegateInitialized && root.animateExpansion && root.userInitiatedExpansion
                            NumberAnimation {
                                duration: root.expansionMotionDuration()
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: root.expansionMotionCurve()
                            }
                        }

                        Item {
                            anchors.fill: parent
                            anchors.margins: expandedDelegateWrapper.profile.horizontalPadding
                            anchors.topMargin: expandedDelegateWrapper.profile.verticalPadding
                            anchors.bottomMargin: expandedDelegateWrapper.profile.bottomPadding

                            DankCircularImage {
                                id: messageIcon
                                cacheImages: root.lightweight

                                width: expandedIconSize
                                height: expandedIconSize
                                radius: expandedDelegateWrapper.profile.iconRadius
                                imageRadius: radius
                                color: expandedDelegateWrapper.profile.iconBackground
                                border.width: expandedDelegateWrapper.profile.values.iconBorderWidth ?? 0
                                border.color: expandedDelegateWrapper.profile.resolve("iconBorder", Theme.outline)
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.topMargin: Math.max(0, (expandedMessage.implicitHeight - height) / 2)

                                imageSource: modelData?.displayImage ?? ""
                                fallbackIcon: modelData?.fallbackIconName ?? ""

                                fallbackText: {
                                    const appName = modelData?.appName || "?";
                                    return appName.charAt(0).toUpperCase();
                                }
                            }

                            Item {
                                anchors.left: messageIcon.right
                                anchors.leftMargin: Theme.spacingM
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom

                                Column {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    id: expandedMessage
                                    anchors.top: parent.top
                                    anchors.topMargin: Math.max(0, (expandedIconSize - implicitHeight) / 2)
                                    spacing: Theme.notificationContentSpacing

                                    Row {
                                        id: expandedDelegateHeaderRow
                                        width: parent.width
                                        spacing: Theme.spacingXS
                                        visible: (expandedDelegateHeaderAppNameText.text.length > 0 || expandedDelegateHeaderTimeText.text.length > 0)

                                        StyledText {
                                            id: expandedDelegateHeaderAppNameText
                                            text: expandedDelegateWrapper.profile.showApp ? modelData?.appName || "" : ""
                                            color: expandedDelegateWrapper.profile.stateColor("text", "hoverText", expandedDelegateHoverHandler.hovered, Theme.surfaceTextMedium)
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.weight: Font.Normal
                                            elide: Text.ElideRight
                                            maximumLineCount: 1
                                            TextMetrics { id: expandedDelegateAppMetrics; font: expandedDelegateHeaderAppNameText.font; text: expandedDelegateHeaderAppNameText.text }
                                            width: Math.max(0, Math.min(expandedDelegateAppMetrics.advanceWidth, parent.width - expandedDelegateHeaderSeparator.implicitWidth - expandedDelegateHeaderTimeText.implicitWidth - parent.spacing * 2))
                                        }

                                        StyledText {
                                            id: expandedDelegateHeaderSeparator
                                            text: (expandedDelegateHeaderAppNameText.text.length > 0 && expandedDelegateHeaderTimeText.text.length > 0) ? " • " : ""
                                            color: expandedDelegateWrapper.profile.stateColor("text", "hoverText", expandedDelegateHoverHandler.hovered, Theme.surfaceTextMedium)
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.weight: Font.Normal
                                        }

                                        StyledText {
                                            id: expandedDelegateHeaderTimeText
                                            text: expandedDelegateWrapper.profile.showTime ? modelData?.timeStr || "" : ""
                                            color: expandedDelegateWrapper.profile.stateColor("text", "hoverText", expandedDelegateHoverHandler.hovered, Theme.surfaceTextMedium)
                                            font.pixelSize: Theme.fontSizeSmall
                                            font.weight: Font.Normal
                                        }
                                    }

                                    StyledText {
                                        id: expandedDelegateTitleText
                                        width: parent.width
                                        text: modelData?.summary || ""
                                        color: expandedDelegateWrapper.profile.stateColor("text", "hoverText", expandedDelegateHoverHandler.hovered, Theme.surfaceText)
                                        font.pixelSize: expandedDelegateWrapper.profile.summarySize
                                        font.weight: Font.Medium
                                        elide: Text.ElideRight
                                        maximumLineCount: 1
                                        visible: text.length > 0
                                    }

                                    StyledText {
                                        id: bodyText
                                        readonly property real collapsedLineCount: compactMode ? 1 : 2
                                        property bool hasMoreText: truncated

                                        text: modelData?.htmlBody || ""
                                        textFormat: Text.StyledText
                                        color: expandedDelegateWrapper.profile.stateColor("text", "hoverText", expandedDelegateHoverHandler.hovered, Theme.surfaceVariantText)
                                        font.pixelSize: expandedDelegateWrapper.profile.bodySize
                                        width: parent.width
                                        elide: messageExpanded ? Text.ElideNone : Text.ElideRight
                                        maximumLineCount: messageExpanded ? -1 : collapsedLineCount
                                        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                                        visible: text.length > 0
                                        linkColor: Theme.primary
                                        onLinkActivated: link => Qt.openUrlExternally(link)
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : (bodyText.hasMoreText || messageExpanded) ? Qt.PointingHandCursor : Qt.ArrowCursor

                                            onClicked: mouse => {
                                                if (!parent.hoveredLink && (bodyText.hasMoreText || messageExpanded)) {
                                                    root.userInitiatedExpansion = true;
                                                    root.isDescriptionToggleAnimation = true;
                                                    NotificationService.toggleMessageExpansion(modelData?.notification?.id || "");
                                                    Qt.callLater(() => {
                                                        if (root && !root.isAnimating)
                                                            root.userInitiatedExpansion = false;
                                                    });
                                                }
                                            }

                                            propagateComposedEvents: false
                                            onPressed: mouse => {
                                                if (parent.hoveredLink) {
                                                    mouse.accepted = false;
                                                }
                                            }
                                            onReleased: mouse => {
                                                if (parent.hoveredLink) {
                                                    mouse.accepted = false;
                                                }
                                            }
                                        }
                                    }
                                }

                                NotificationActions {
                                    id: buttonArea
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    appearance: expandedDelegateWrapper.profile
                                    visible: appearance.showActions
                                    height: visible ? implicitHeight : 0
                                    actions: expandedDelegateWrapper.modelData?.actions ?? []
                                    onTriggered: action => {
                                        action.invoke();
                                        PopoutService.closeNotificationCenter();
                                    }
                                    onDismissed: NotificationService.dismissNotification(expandedDelegateWrapper.modelData)
                                }
                            }
                        }
                    }

                    DragHandler {
                        id: expandedSwipeHandler
                        target: null
                        xAxis.enabled: true
                        yAxis.enabled: false
                        grabPermissions: PointerHandler.CanTakeOverFromItems | PointerHandler.CanTakeOverFromHandlersOfDifferentType

                        onActiveChanged: {
                            if (active) {
                                root.swipingNotificationIndex = expandedDelegateWrapper.index;
                            } else {
                                root.swipingNotificationIndex = -1;
                                root.swipingNotificationOffset = 0;
                            }
                            if (active || expandedDelegateWrapper.isDismissing)
                                return;
                            if (Math.abs(expandedDelegateWrapper.swipeOffset) > expandedDelegateWrapper.dismissThreshold) {
                                expandedDelegateWrapper.isDismissing = true;
                                expandedSwipeDismissAnim.start();
                            } else {
                                expandedDelegateWrapper.swipeOffset = 0;
                            }
                        }

                        onTranslationChanged: {
                            if (expandedDelegateWrapper.isDismissing)
                                return;
                            expandedDelegateWrapper.swipeOffset = translation.x;
                            root.swipingNotificationOffset = translation.x;
                        }
                    }

                    NumberAnimation {
                        id: expandedSwipeDismissAnim
                        target: expandedDelegateWrapper
                        property: "swipeOffset"
                        to: expandedDelegateWrapper.swipeOffset > 0 ? expandedDelegateWrapper.width : -expandedDelegateWrapper.width
                        duration: Theme.notificationExitDuration
                        easing.type: Easing.OutCubic
                        onStopped: NotificationService.dismissNotification(modelData)
                    }
                }
            }
        }
    }

    NotificationActions {
        appearance: root.appearance
        visible: root.renderCollapsedContent && appearance.showActions
        opacity: root.collapsedContentOpacity
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: appearance.horizontalPadding
        anchors.bottomMargin: appearance.bottomPadding
        actions: root.notificationGroup?.latestNotification?.actions ?? []
        onTriggered: action => {
            action.invoke();
            PopoutService.closeNotificationCenter();
        }
        onDismissed: NotificationService.dismissGroup(root.notificationGroup?.key || "")
    }

    MouseArea {
        anchors.fill: parent
        visible: renderCollapsedContent && (notificationGroup?.count || 0) > 1 && !descriptionExpanded
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.userInitiatedExpansion = true;
            root.isDescriptionToggleAnimation = false;
            NotificationService.toggleGroupExpansion(notificationGroup?.key || "");
        }
        z: -1
    }

    Item {
        id: fixedControls
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: cardPadding
        anchors.rightMargin: root.appearance.horizontalPadding
        width: root.appearance.closeSize + ((notificationGroup?.count || 0) > 1 ? (compactMode ? 28 : 32) : 0)
        height: Math.max(root.appearance.closeSize, compactMode ? 24 : 28)

        DankActionButton {
            anchors.left: parent.left
            anchors.top: parent.top
            visible: (notificationGroup?.count || 0) > 1
            iconName: expanded ? "expand_less" : "expand_more"
            iconSize: compactMode ? 16 : 18
            buttonSize: compactMode ? 24 : 28
            onClicked: {
                root.userInitiatedExpansion = true;
                root.isDescriptionToggleAnimation = false;
                NotificationService.toggleGroupExpansion(notificationGroup?.key || "");
            }
        }

        NotificationCloseButton {
            appearance: root.appearance
            anchors.right: parent.right
            anchors.top: parent.top
            onClicked: NotificationService.dismissGroup(notificationGroup?.key || "")
        }
    }

    Behavior on height {
        enabled: root.__initialized && root.userInitiatedExpansion && root.animateExpansion
        NumberAnimation {
            duration: root.expansionMotionDuration()
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.expansionMotionCurve()
            onRunningChanged: {
                if (running) {
                    root.isAnimating = true;
                } else {
                    root.isAnimating = false;
                    root.userInitiatedExpansion = false;
                    root.isDescriptionToggleAnimation = false;
                    root._retainedExpandedContent = false;
                    root._clipAnimatedContent = false;
                }
            }
        }
    }

    Menu {
        id: notificationCardContextMenu
        width: 220
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        onVisibleChanged: root.transientSurfaceTracker?.setActive(root, visible, null)

        background: Rectangle {
            color: BlurService.enabled ? Theme.surfaceContainer : Theme.withAlpha(Theme.surfaceContainer, Theme.popupTransparency)
            radius: Theme.cornerRadius
            border.width: 0
            border.color: Theme.outlineStrong
        }

        MenuItem {
            id: setNotificationRulesItem
            text: I18n.tr("Set notification rules")

            contentItem: StyledText {
                text: parent.text
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceText
                leftPadding: Theme.spacingS
                verticalAlignment: Text.AlignVCenter
            }

            background: Rectangle {
                color: parent.hovered ? Theme.primaryHoverLight : Theme.withAlpha(Theme.primaryHoverLight, 0)
                radius: Theme.cornerRadius / 2
            }

            onTriggered: {
                const appName = notificationGroup?.appName || "";
                const desktopEntry = notificationGroup?.latestNotification?.desktopEntry || "";
                SettingsData.addNotificationRuleForNotification(appName, desktopEntry);
                PopoutService.openSettingsWithTab("notifications");
            }
        }

        MenuItem {
            id: muteUnmuteItem
            readonly property bool isMuted: SettingsData.isAppMuted(notificationGroup?.appName || "", notificationGroup?.latestNotification?.desktopEntry || "")
            text: isMuted ? I18n.tr("Unmute popups for %1").arg(notificationGroup?.appName || I18n.tr("this app")) : I18n.tr("Mute popups for %1").arg(notificationGroup?.appName || I18n.tr("this app"))

            contentItem: StyledText {
                text: parent.text
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceText
                leftPadding: Theme.spacingS
                verticalAlignment: Text.AlignVCenter
            }

            background: Rectangle {
                color: parent.hovered ? Theme.primaryHoverLight : Theme.withAlpha(Theme.primaryHoverLight, 0)
                radius: Theme.cornerRadius / 2
            }

            onTriggered: {
                const appName = notificationGroup?.appName || "";
                const desktopEntry = notificationGroup?.latestNotification?.desktopEntry || "";
                if (isMuted) {
                    SettingsData.removeMuteRuleForApp(appName, desktopEntry);
                } else {
                    SettingsData.addMuteRuleForApp(appName, desktopEntry);
                    NotificationService.dismissGroup(notificationGroup?.key || "");
                }
            }
        }

        MenuItem {
            id: dndBypassItem
            readonly property bool isDndBypassed: SettingsData.isAppDndBypassed(notificationGroup?.appName || "", notificationGroup?.latestNotification?.desktopEntry || "")
            text: isDndBypassed ? I18n.tr("Block %1 in Do Not Disturb").arg(notificationGroup?.appName || I18n.tr("this app")) : I18n.tr("Allow %1 in Do Not Disturb").arg(notificationGroup?.appName || I18n.tr("this app"))

            contentItem: StyledText {
                text: parent.text
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceText
                leftPadding: Theme.spacingS
                verticalAlignment: Text.AlignVCenter
            }

            background: Rectangle {
                color: parent.hovered ? Theme.primaryHoverLight : Theme.withAlpha(Theme.primaryHoverLight, 0)
                radius: Theme.cornerRadius / 2
            }

            onTriggered: SettingsData.setAppDndBypass(notificationGroup?.appName || "", notificationGroup?.latestNotification?.desktopEntry || "", !isDndBypassed)
        }

        MenuItem {
            text: I18n.tr("Dismiss")

            contentItem: StyledText {
                text: parent.text
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceText
                leftPadding: Theme.spacingS
                verticalAlignment: Text.AlignVCenter
            }

            background: Rectangle {
                color: parent.hovered ? Theme.primaryHoverLight : Theme.withAlpha(Theme.primaryHoverLight, 0)
                radius: Theme.cornerRadius / 2
            }

            onTriggered: NotificationService.dismissGroup(notificationGroup?.key || "")
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        z: -2
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton && notificationGroup) {
                notificationCardContextMenu.popup();
            }
        }
    }
}
