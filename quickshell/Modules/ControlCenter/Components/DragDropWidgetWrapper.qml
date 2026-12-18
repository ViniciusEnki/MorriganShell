pragma ComponentBehavior: Bound
import QtQuick
import qs.Common
import qs.Widgets
import "../utils/layout.js" as LayoutUtils

EditModeWidgetDelegate {
    id: root

    readonly property var widgetData: JSON.parse(json)
    readonly property int savedIndex: grid.shownIndices[index] ?? -1
    readonly property bool grouped: widgetData.id === "quickTiles"
    readonly property bool compact: width < grid.options.compactWidth
    readonly property bool configurable: ["wifi", "bluetooth", "diskUsage", "brightnessSlider", "mediaPlayer", "quickTiles", "userProfile", "notificationCenter"].includes(widgetData.id)
    passthrough: grouped ? tileLoader.item : null

    onResizeRequested: (w, h) => {
        const gap = Theme.ccGap;
        const available = Math.min(grid.resizeHeight, grid.resizeBottom - slot.y);
        const size = LayoutUtils.size({
            id: widgetData.id,
            w: Math.min(grid.columns - slot.col, (w + gap) / (grid.baseLayout.colW + gap)),
            h: Math.min(LayoutUtils.resizeLimit(available, grid.baseLayout.rowUnit, gap),
                        (h + gap) / (grid.baseLayout.rowUnit + gap))
        }, grid.columns);
        grid.previewSize(index, size);
    }
    onPressAndHold: {
        if (configurable)
            grid.configRequested(savedIndex, widgetData, root);
    }

    Loader {
        id: tileLoader
        opacity: root.widgetData.enabled === false ? 0.35 : (Theme.ccStyle?.widgetOpacity ?? 100) / 100
        anchors.fill: parent
        property var widgetData: root.widgetData
        property int widgetIndex: root.savedIndex
        property int widgetWidth: root.compact ? 25 : 50
        sourceComponent: root.grid.componentForWidget(widgetData, root.compact)
        enabled: !root.grid.editMode || root.grouped
        clip: true
    }

    Rectangle {
        anchors.fill: parent
        visible: root.grid.editMode
        color: "transparent"
        radius: tileLoader.item?.radius ?? Theme.ccRadius
        border.color: root.resizing || root.dragging ? Theme.primary : Theme.outlineMedium
        border.width: root.resizing || root.dragging ? 2 : 1
    }

    Loader {
        anchors.fill: parent
        active: root.grid.editMode
        z: 3
        sourceComponent: Item {
            enabled: root.interactionEnabled
            DankActionButton {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: -Theme.spacingXS
                iconName: "remove"
                tooltipText: I18n.tr("Remove widget")
                backgroundColor: Theme.error
                iconColor: Theme.surface
                buttonSize: 22
                iconSize: 16
                onClicked: root.grid.removeWidget(root.savedIndex)
            }
            DankActionButton {
                visible: root.configurable
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: -Theme.spacingXS
                iconName: "settings"
                tooltipText: I18n.tr("Configure widget")
                backgroundColor: Theme.surfaceContainerHigh
                buttonSize: 22
                iconSize: 16
                onClicked: root.grid.configRequested(root.savedIndex, root.widgetData, root)
            }
            SizeControls {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: -Theme.spacingXS
                tile: root
            }
            Rectangle {
                anchors.centerIn: parent
                visible: root.resizing
                width: sizeLabel.implicitWidth + Theme.spacingS
                height: sizeLabel.implicitHeight + Theme.spacingXS
                color: Theme.primary
                radius: Theme.cornerRadius
                StyledText {
                    id: sizeLabel
                    anchors.centerIn: parent
                    text: root.slot ? root.slot.cols + " × " + root.slot.rows : ""
                    color: Theme.onPrimary
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
        }
    }
}
