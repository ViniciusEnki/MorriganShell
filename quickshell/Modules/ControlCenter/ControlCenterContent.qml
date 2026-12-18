pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Modules.ControlCenter.Components
import qs.Modules.ControlCenter.Models
import qs.Modules.ControlCenter.Details
import qs.Widgets
import qs.Modules.Notifications.Center
import "./utils/layout.js" as LayoutUtils

Rectangle {
    id: root

    required property var host

    readonly property bool editing: host.editMode
    readonly property var options: SettingsData.centerProfiles.options
    readonly property real columnCap: host.panelGeometry.cap
    readonly property real columnFloor: host.panelGeometry.floor
    readonly property real columns: host.panelGeometry.columns
    readonly property string editState: editing ? JSON.stringify([SettingsData.controlCenterWidgets, SettingsData.controlCenterColumns]) : ""
    property string original: ""
    property string previous: ""
    property var history: []
    property bool restoring: false

    function restore(state) {
        const [widgets, count] = JSON.parse(state);
        restoring = true;
        SettingsData.setControlCenterLayout(widgets, count);
        previous = editState;
        restoring = false;
    }

    function undo() {
        if (!history.length || widgetGrid.interacting)
            return;
        restore(history[history.length - 1]);
        history = history.slice(0, -1);
    }

    function discard() {
        widgetGrid.cancelInteraction();
        if (original)
            restore(original);
        host.editMode = false;
    }

    function changeColumns(count) {
        const next = Math.max(root.columnFloor, Math.min(columnCap, LayoutUtils.snap(count)));
        if (next !== SettingsData.controlCenterColumns)
            SettingsData.set("controlCenterColumns", next);
    }

    Connections {
        target: SettingsData.centerProfiles
        function onProfileSwitched() {
            widgetGrid.cancelInteraction();
            root.host.collapseAll();
            root.host.columnPreview = 0;
            widgetConfigOverlay.widgetIndex = -1;
            audioPortSelector.hide();
            bluetoothCodecSelector.hide();
            contentFlickable.contentY = 0;
            root.history = [];
            root.original = root.editState;
            root.previous = root.editState;
        }
    }

    onEditingChanged: {
        history = [];
        original = editing ? JSON.stringify([SettingsData.controlCenterWidgets, SettingsData.controlCenterColumns]) : "";
        previous = original;
        if (editing)
            host.collapseAll();
        else {
            host.columnPreview = 0;
            widgetConfigOverlay.close();
            host.settingsOpen = false;
        }
    }
    onEditStateChanged: {
        if (!editing || restoring || !previous || !editState || editState === previous)
            return;
        history = history.concat([previous]).slice(-50);
        previous = editState;
    }

    Shortcut {
        sequence: "Ctrl+E"
        enabled: root.host.shouldBeVisible && !root.editing
        onActivated: root.host.editMode = true
    }
    Shortcut {
        sequence: "Ctrl+Z"
        enabled: root.host.shouldBeVisible && root.editing && !widgetConfigOverlay.visible && !root.host.settingsOpen && !editControls.libraryOpen
        onActivated: root.undo()
    }

    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    readonly property real targetImplicitHeight: {
        let total = Theme.ccPadding + widgetGrid.targetImplicitHeight;
        if (editControls.visible)
            total += Theme.ccGap * 2 + editControls.height + editTools.height;
        return Math.max(total + Theme.ccPadding, widgetConfigOverlay.visible ? 480 : 0);
    }
    readonly property alias catalog: editControls.catalog
    readonly property bool widgetOptionsOpen: widgetConfigOverlay.visible

    implicitHeight: targetImplicitHeight
    color: "transparent"
    radius: Theme.ccRadius
    clip: true

    WidgetModel {
        id: widgetModel
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.6)
        radius: parent.radius
        visible: root.host.powerMenuOpen
        z: 5000

        Behavior on opacity {
            enabled: !Theme.isDirectionalEffect
            NumberAnimation {
                duration: Theme.shortDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.host.shouldBeVisible ? Theme.variantPopoutEnterCurve : Theme.variantPopoutExitCurve
            }
        }
    }

    Component {
        id: profile
        HeaderPane {
            options: parent.widgetData
            editMode: root.host.editMode
            tapToClose: root.host.headerTogglesClose ?? false
            onHeaderTapped: root.host.close()
            onEditModeToggled: root.host.editMode = true
            onPowerButtonClicked: {
                const loader = root.host.powerMenuModalLoader;
                if (!loader)
                    return;
                loader.active = true;
                if (loader.item) {
                    const bounds = Qt.rect(root.host.alignedX, root.host.alignedY, root.host.popupWidth, root.host.popupHeight);
                    loader.item.openFromControlCenter(bounds, root.host.screen);
                }
            }
            onLockRequested: {
                root.host.close();
                root.host.lockRequested();
            }
            onSettingsButtonClicked: root.host.close()
        }
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        enabled: !root.editing
        onTapped: point => {
            const p = point.position;
            if (Math.min(p.x, p.y, root.width - p.x, root.height - p.y) <= Theme.ccPadding)
                root.host.editMode = true;
        }
    }

    Row {
        id: editTools
        y: Theme.ccPadding
        visible: root.editing
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: Theme.spacingXS

        DankActionButton {
            iconName: "tune"
            backgroundColor: root.host.settingsOpen ? Theme.primaryContainer : "transparent"
            tooltipText: I18n.tr("Control Center settings")
            onClicked: root.host.settingsOpen = !root.host.settingsOpen
        }
        DankActionButton {
            iconName: "undo"
            tooltipText: I18n.tr("Undo")
            enabled: root.history.length > 0 && !widgetGrid.interacting
            onClicked: root.undo()
        }
        DankActionButton {
            iconName: "close"
            tooltipText: I18n.tr("Discard changes")
            onClicked: root.discard()
        }
        DankActionButton {
            iconName: "remove"
            tooltipText: I18n.tr("Narrower panel")
            enabled: root.columns > root.columnFloor
            onClicked: root.changeColumns(root.columns - LayoutUtils.STEP)
        }
        StyledText {
            text: root.width < 380 ? String(root.columns) : I18n.tr("%1 columns").arg(root.columns)
            anchors.verticalCenter: parent.verticalCenter
            font.pixelSize: Theme.fontSizeSmall
        }
        DankActionButton {
            iconName: "add"
            tooltipText: I18n.tr("Wider panel")
            enabled: root.columns < root.columnCap
            onClicked: root.changeColumns(root.columns + LayoutUtils.STEP)
        }
        DankActionButton {
            iconName: "done"
            iconColor: Theme.primary
            tooltipText: I18n.tr("Done")
            onClicked: root.host.editMode = false
        }
        DankIcon {
            visible: !SettingsData.controlCenterWritable
            name: "save_as"
            color: Theme.warning
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    DankFlickable {
        id: contentFlickable
        scrollbarEnabled: root.options.showScrollbar
        mouseWheelSpeed: root.options.wheelStep

        anchors.fill: parent
        anchors.topMargin: root.editing ? editTools.height + Theme.ccPadding : 0
        anchors.bottomMargin: root.editing ? editControls.height + Theme.ccPadding : 0
        readonly property real inset: root.editing ? Theme.ccGap : Theme.ccPadding
        clip: true
        contentWidth: width
        contentHeight: Math.max(height, widgetGrid.implicitHeight + 2 * inset)
        interactive: contentHeight > height && !widgetGrid.interacting

        DragDropGrid {
            id: widgetGrid
            live: root.host.shouldBeVisible && root.visible
            columns: root.columns
            trashTarget: trash
            profileComponent: profile
            transientSurfaceTracker: root.host.transientSurfaceTracker ?? null
            onCloseRequested: root.host.close()

            width: Math.max(0, contentFlickable.width - Theme.ccPadding * 2)
            x: Theme.ccPadding
            y: contentFlickable.inset
            editMode: root.host.editMode
            maxPopoutHeight: root.host.maxContentHeight - Theme.ccPadding * 2
            resizeHeight: maxPopoutHeight - editControls.height - editTools.height - 2 * Theme.ccGap
            resizeBottom: resizeHeight + contentFlickable.contentY
            onDurationRequested: anchor => durationOverlay.open(anchor)
            expandedSection: root.host.expandedSection
            expandedWidgetIndex: root.host.expandedWidgetIndex
            expandedWidgetData: root.host.expandedWidgetData
            model: widgetModel
            bluetoothCodecSelector: bluetoothCodecSelector
            audioPortSelector: audioPortSelector
            colorPickerModal: root.host.colorPickerModal
            screenName: root.host.triggerScreen?.name || ""
            screenModel: root.host.triggerScreen?.model || ""
            parentScreen: root.host.triggerScreen
            onExpandClicked: (widgetData, globalIndex) => {
                root.host.expandedWidgetIndex = globalIndex;
                root.host.expandedWidgetData = widgetData;
                if (widgetData.id === "diskUsage") {
                    root.host.toggleSection("diskUsage_" + (widgetData.instanceId || "default"));
                } else if (widgetData.id === "brightnessSlider") {
                    root.host.toggleSection("brightnessSlider_" + (widgetData.instanceId || "default"));
                } else {
                    root.host.toggleSection(widgetData.id);
                }
            }
            onRemoveWidget: index => widgetModel.removeWidget(index)
            onCollapseRequested: root.host.collapseAll()
            onConfigRequested: (idx, data, anchor) => widgetConfigOverlay.open(idx)
        }
    }

    EditControls {
        id: editControls

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.ccPadding
        width: parent.width - Theme.ccPadding * 2
        visible: root.host.editMode
        popupScreen: root.host.screen
        popoutX: root.host.alignedX + root.x
        popoutY: root.host.alignedY
        popoutWidth: root.width
        popoutHeight: root.host.alignedHeight
        readonly property var catalog: root.editing ? widgetModel.baseWidgetDefinitions.concat(widgetModel.getPluginWidgets()) : []
        availableWidgets: {
            if (!root.host.editMode)
                return [];
            const existingIds = (SettingsData.controlCenterWidgets || []).map(w => w.id);
            return catalog.filter(w => w.allowMultiple || !existingIds.includes(w.id));
        }
        onAddWidget: widgetId => widgetModel.addWidget(widgetId)
        onResetToDefault: () => widgetModel.resetToDefault()
        onClearAll: () => widgetModel.clearAll()
    }

    Item {
        readonly property bool empty: widgetGrid.shownIndices.length === 0
        visible: !root.editing && !SettingsData.controlCenterWidgets.some(w => w.id === "userProfile" && w.enabled !== false)
        width: 44
        height: width
        x: empty ? (root.width - width) / 2 : root.width - width
        y: empty ? (root.height - height) / 2 : root.height - height
        HoverHandler { id: corner }
        DankActionButton {
            anchors.centerIn: parent
            buttonSize: 26
            iconSize: 16
            visible: parent.empty || corner.hovered
            backgroundColor: Theme.surfaceContainerHigh
            iconName: "edit"
            tooltipText: I18n.tr("Edit widgets") + " (Ctrl+E)"
            onClicked: root.host.editMode = true
        }
    }

    Repeater {
        model: root.editing && root.options.resizeHandles && root.columnCap > root.columnFloor ? [-1, 1] : []
        delegate: MouseArea {
            required property int modelData
            width: Math.min(Theme.spacingL, Theme.ccPadding)
            height: root.height
            x: modelData < 0 ? 0 : root.width - width
            cursorShape: Qt.SizeHorCursor
            preventStealing: true
            property real startX
            property real initial
            onPressed: mouse => {
                startX = mapToGlobal(mouse.x, mouse.y).x;
                initial = root.columns;
            }
            onPositionChanged: mouse => {
                if (!pressed)
                    return;
                const delta = (mapToGlobal(mouse.x, mouse.y).x - startX) * modelData;
                root.host.columnPreview = Math.max(root.columnFloor, Math.min(root.columnCap, LayoutUtils.snap(initial + delta / 64)));
            }
            onReleased: {
                if (root.host.columnPreview)
                    root.changeColumns(root.host.columnPreview);
                root.host.columnPreview = 0;
            }
            onCanceled: root.host.columnPreview = 0
            Rectangle {
                anchors.centerIn: parent
                width: 4
                height: 36
                radius: 2
                color: parent.pressed ? Theme.primary : Theme.outlineMedium
            }
        }
    }

    Rectangle {
        id: trash
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: Theme.spacingS
        width: Math.min(parent.width - 2 * Theme.spacingL, trashLabel.implicitWidth + 2 * Theme.spacingL)
        height: 40
        visible: widgetGrid.draggingSourceIndex >= 0
        color: widgetGrid.overTrash ? Theme.error : Theme.surfaceContainerHigh
        radius: Theme.cornerRadius
        border.color: Theme.error
        StyledText {
            id: trashLabel
            anchors.centerIn: parent
            text: I18n.tr("Drop here to remove")
            color: widgetGrid.overTrash ? Theme.surface : Theme.error
        }
    }

    BluetoothCodecSelector {
        id: bluetoothCodecSelector

        anchors.fill: parent
        z: 10000
    }

    AudioPortSelector {
        id: audioPortSelector

        anchors.fill: parent
        z: 10000
    }

    Item {
        id: durationOverlay
        anchors.fill: parent
        z: 9999
        property Item trigger: null
        property point origin
        visible: !!trigger

        Connections {
            target: durationOverlay.trigger
            function onVisibleChanged() {
                if (!durationOverlay.trigger?.visible)
                    durationOverlay.trigger = null;
            }
        }
        Connections {
            target: root.host
            function onShouldBeVisibleChanged() {
                if (!root.host.shouldBeVisible) {
                    durationOverlay.trigger = null;
                    audioPortSelector.hide();
                    bluetoothCodecSelector.hide();
                }
            }
            function onEditModeChanged() {
                durationOverlay.trigger = null;
            }
        }

        function open(anchor) {
            origin = anchor.mapToItem(durationOverlay, 0, 0);
            trigger = anchor;
            durationScroll.contentY = 0;
        }

        MouseArea {
            anchors.fill: parent
            onClicked: durationOverlay.trigger = null
            onWheel: event => event.accepted = true
        }

        DankFlickable {
            scrollbarEnabled: SettingsData.centerProfiles.options.showDetailScrollbar
            id: durationScroll
            readonly property real gap: Theme.spacingS
            readonly property real below: durationOverlay.origin.y + (durationOverlay.trigger?.height ?? 0) + gap
            width: Math.min(300, parent.width - gap * 2)
            readonly property real spaceBelow: parent.height - below - gap
            readonly property real spaceAbove: durationOverlay.origin.y - 2 * gap
            readonly property bool openBelow: spaceBelow >= contentHeight || spaceBelow >= spaceAbove
            height: Math.max(0, Math.min(contentHeight, openBelow ? spaceBelow : spaceAbove))
            x: Math.max(gap, Math.min(durationOverlay.origin.x, parent.width - width - gap))
            y: openBelow ? below : durationOverlay.origin.y - gap - height
            clip: true
            contentWidth: width
            contentHeight: durationMenu.implicitHeight
            interactive: contentHeight > height

            DndDurationMenu {
                id: durationMenu
                width: parent.width
                onDismissed: durationOverlay.trigger = null
            }
        }
    }

    WidgetConfigOverlay {
        id: widgetConfigOverlay

        anchors.fill: parent
    }
}
