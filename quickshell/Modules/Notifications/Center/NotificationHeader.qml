import QtQuick
import qs.Common
import qs.Services
import qs.Widgets

Item {
    id: root

    property var keyboardController: null
    property int currentTab: 0
    property bool showDndMenu: false
    property var transientSurfaceTracker: null
    property bool tapToClose: false

    property var displayOptions: null
    readonly property bool embedded: !!displayOptions
    readonly property bool narrow: embedded && width < 330
    signal durationRequested(Item anchor)
    function toggleDuration(anchor) {
        if (embedded)
            durationRequested(anchor);
        else
            showDndMenu = !showDndMenu;
    }

    signal headerTapped

    signal settingsRequested

    onShowDndMenuChanged: transientSurfaceTracker?.setActive(root, showDndMenu, null)
    Component.onDestruction: transientSurfaceTracker?.unregister(root)

    Connections {
        target: root.transientSurfaceTracker
        ignoreUnknownSignals: true

        function onCloseRequested() {
            root.showDndMenu = false;
        }
    }

    onDisplayOptionsChanged: if (displayOptions?.showHistory === false) currentTab = 0

    onCurrentTabChanged: {
        if (currentTab === 1 && !SettingsData.notificationHistoryEnabled)
            currentTab = 0;
    }

    Connections {
        target: SettingsData
        function onNotificationHistoryEnabledChanged() {
            if (!SettingsData.notificationHistoryEnabled)
                root.currentTab = 0;
        }
    }

    width: parent.width
    height: headerColumn.implicitHeight

    DankTooltipV2 {
        id: sharedTooltip
    }

    Column {
        id: headerColumn
        width: parent.width
        spacing: Theme.spacingS

        Item {
            id: heading
            width: parent.width
            readonly property bool showTitle: root.displayOptions?.showLabel !== false
            readonly property bool stacked: showTitle && controlsHeight > 0
                && (root.narrow || titleMetrics.advanceWidth + titleRow.implicitWidth + actionsRow.implicitWidth + 2 * Theme.spacingS > width)
            readonly property real controlsHeight: Math.max(titleRow.implicitHeight, actionsRow.implicitHeight)
            visible: showTitle || controlsHeight > 0
            height: stacked ? title.height + Theme.spacingXS + controlsHeight : Math.max(title.visible ? title.height : 0, controlsHeight)

            MouseArea {
                anchors.fill: parent
                enabled: root.tapToClose
                acceptedButtons: Qt.LeftButton
                onClicked: root.headerTapped()
            }

            TextMetrics {
                id: titleMetrics
                text: title.text
                font: title.font
            }

            StyledText {
                id: title
                visible: heading.showTitle
                anchors.left: parent.left
                y: heading.stacked ? 0 : (parent.height - height) / 2
                width: heading.stacked ? parent.width : Math.min(Math.ceil(titleMetrics.advanceWidth), parent.width)
                wrapMode: Text.NoWrap
                maximumLineCount: 1
                elide: Text.ElideRight
                text: I18n.tr("Notification Center")
                font.pixelSize: Theme.fontSizeLarge
                font.weight: Font.Bold
                color: Theme.surfaceText
            }

            Row {
                id: titleRow
                anchors.left: parent.left
                anchors.leftMargin: title.visible && !heading.stacked ? title.width + Theme.spacingS : 0
                y: heading.stacked ? parent.height - height : (parent.height - height) / 2
                spacing: Theme.spacingXS

                DankActionButton {
                    id: doNotDisturbButton
                    visible: root.displayOptions?.showIcon !== false
                    Rectangle {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 3
                        width: 6
                        height: width
                        radius: 3
                        color: Theme.error
                        visible: root.embedded && root.displayOptions.showBadge !== false && NotificationService.unreadCount > 0
                    }
                    iconName: SessionData.doNotDisturb ? "notifications_off" : "notifications"
                    iconColor: SessionData.doNotDisturb ? Theme.error : Theme.surfaceText
                    buttonSize: Theme.iconSize + Theme.spacingS
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: {
                        if (SessionData.doNotDisturb) {
                            SessionData.setDoNotDisturb(false);
                            return;
                        }
                        root.toggleDuration(doNotDisturbButton);
                    }
                    onEntered: sharedTooltip.show(SessionData.doNotDisturb ? I18n.tr("Turn off Do Not Disturb") : I18n.tr("Do Not Disturb"), doNotDisturbButton, 0, 0, "bottom")
                    onExited: sharedTooltip.hide()
                }

                DankActionButton {
                    id: dndScheduleButton
                    visible: root.displayOptions?.showDnd !== false && (!root.narrow || !doNotDisturbButton.visible)
                    iconName: root.showDndMenu ? "expand_less" : "schedule"
                    iconColor: root.showDndMenu ? Theme.primary : Theme.surfaceText
                    buttonSize: Theme.iconSize + Theme.spacingS
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: root.toggleDuration(dndScheduleButton)
                    onEntered: sharedTooltip.show(I18n.tr("Silence for a while"), dndScheduleButton, 0, 0, "bottom")
                    onExited: sharedTooltip.hide()
                }
            }

            Row {
                id: actionsRow
                anchors.right: parent.right
                y: heading.stacked ? parent.height - height : (parent.height - height) / 2
                spacing: Theme.spacingXS

                DankActionButton {
                    id: helpButton
                    iconName: "info"
                    iconColor: (keyboardController && keyboardController.showKeyboardHints) ? Theme.primary : Theme.surfaceText
                    buttonSize: Theme.iconSize + Theme.spacingS
                    visible: keyboardController !== null
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: {
                        if (keyboardController)
                            keyboardController.showKeyboardHints = !keyboardController.showKeyboardHints;
                    }
                }

                DankActionButton {
                    id: settingsButton
                    tooltipText: I18n.tr("Notification settings")
                    visible: root.displayOptions?.showSettings !== false
                    iconName: "settings"
                    buttonSize: Theme.iconSize + Theme.spacingS
                    anchors.verticalCenter: parent.verticalCenter
                    onClicked: root.settingsRequested()
                }

                Rectangle {
                    id: clearAllButton
                    width: clearButtonContent.implicitWidth + Theme.spacingM * 2
                    height: Theme.iconSize + Theme.spacingS
                    radius: Theme.cornerRadius
                    visible: root.displayOptions?.showClear !== false && (root.currentTab === 0 ? NotificationService.notifications.length > 0 : NotificationService.historyList.length > 0)
                    color: clearArea.containsMouse ? Theme.primaryHoverLight : Theme.nestedSurface
                    border.color: Theme.outlineMedium
                    border.width: Theme.layerOutlineWidth

                    Row {
                        id: clearButtonContent
                        anchors.centerIn: parent
                        spacing: Theme.spacingXS

                        DankIcon {
                            name: "delete_sweep"
                            size: Theme.iconSizeSmall
                            color: clearArea.containsMouse ? Theme.primary : Theme.surfaceText
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        StyledText {
                            visible: !root.narrow
                            text: I18n.tr("Clear")
                            font.pixelSize: Theme.fontSizeSmall
                            color: clearArea.containsMouse ? Theme.primary : Theme.surfaceText
                            font.weight: Font.Medium
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    MouseArea {
                        id: clearArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: if (root.narrow) sharedTooltip.show(I18n.tr("Clear"), clearAllButton, 0, 0, "top")
                        onExited: sharedTooltip.hide()
                        onClicked: {
                            sharedTooltip.hide();
                            if (root.currentTab === 0) {
                                NotificationService.clearAllNotifications();
                            } else {
                                NotificationService.clearHistory();
                            }
                        }
                    }
                }
            }
        }

        DndDurationMenu {
            id: dndMenu
            width: parent.width
            visible: root.showDndMenu
            onDismissed: root.showDndMenu = false
        }

        DankButtonGroup {
            id: tabGroup
            width: parent.width
            currentIndex: root.currentTab
            buttonHeight: 32
            buttonPadding: Theme.spacingM
            checkEnabled: false
            textSize: Theme.fontSizeSmall
            visible: SettingsData.notificationHistoryEnabled && root.displayOptions?.showHistory !== false
            model: root.displayOptions?.showCount === false ? [I18n.tr("Current"), I18n.tr("History")] : [I18n.tr("Current", "notification center tab") + " (" + NotificationService.notifications.length + ")", I18n.tr("History", "notification center tab") + " (" + NotificationService.historyList.length + ")"]
            onSelectionChanged: (index, selected) => {
                if (selected)
                    root.currentTab = index;
            }
        }
    }
}
