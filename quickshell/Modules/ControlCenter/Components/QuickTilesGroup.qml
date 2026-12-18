pragma ComponentBehavior: Bound

import QtQuick
import qs.Common
import qs.Widgets
import "../utils/layout.js" as LayoutUtils

Rectangle {
    id: root

    required property var grid
    required property string groupId
    required property bool showBackground
    readonly property var members: grid.savedWidgets.reduce((result, item, index) => {
        if ((grid.editMode || item.enabled !== false) && groupId && item.group === groupId && LayoutUtils.canGroup(item.id))
            result.push(index);
        return result;
    }, [])
    readonly property bool targeted: grid.hoverGroup === groupId
    color: targeted ? Theme.primaryHover : showBackground ? Theme.nestedSurface : "transparent"
    radius: Theme.ccRadius
    border.color: targeted ? Theme.primary : Theme.outlineMedium
    border.width: targeted ? 2 : showBackground ? Theme.layerOutlineWidth : 0

    DankIcon {
        anchors.centerIn: parent
        visible: !root.members.length
        name: "grid_view"
        color: root.targeted ? Theme.primary : Theme.surfaceVariantText
        size: Theme.iconSize
    }

    DankFlickable {
        scrollbarEnabled: SettingsData.centerProfiles.options.showDetailScrollbar
        anchors.fill: parent
        anchors.margins: Theme.spacingXS
        clip: true
        contentWidth: width
        contentHeight: tiles.implicitHeight
        interactive: contentHeight > height
        Grid {
            id: tiles
            width: parent.width
            columns: Math.max(1, Math.floor((width + spacing) / (48 + spacing)))
            spacing: Theme.ccStyle?.innerGap ?? Theme.spacingXS
            Repeater {
                model: root.members
                delegate: Item {
                    id: member
                    required property int modelData
                    required property int index
                    width: (tiles.width - tiles.spacing * (tiles.columns - 1)) / tiles.columns
                    height: 48

                    Loader {
                        anchors.fill: parent
                        property var widgetData: root.grid.savedWidgets[member.modelData] ?? ({})
                        property int widgetIndex: member.modelData
                        property int widgetWidth: 25
                        opacity: widgetData.enabled === false ? 0.35 : 1
                        sourceComponent: root.grid.componentForWidget(widgetData, true)
                        enabled: !root.grid.editMode
                    }

                    MouseArea {
                        anchors.fill: parent
                        visible: root.grid.editMode
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton && member.index > 0)
                                root.grid.model.moveToGroup(member.modelData, root.groupId, root.members[member.index - 1]);
                            else if (mouse.button === Qt.LeftButton)
                                root.grid.model.moveToGroup(member.modelData, "");
                        }
                        DankIcon {
                            anchors.right: parent.right
                            name: "open_in_new"
                            size: 14
                            color: Theme.primary
                        }
                    }
                    DankActionButton {
                        visible: root.grid.editMode && ["wifi", "bluetooth"].includes(root.grid.savedWidgets[member.modelData]?.id)
                        anchors.left: parent.left
                        anchors.top: parent.top
                        buttonSize: 20
                        iconSize: 14
                        iconName: "settings"
                        tooltipText: I18n.tr("Configure widget")
                        backgroundColor: Theme.surfaceContainerHigh
                        onClicked: root.grid.configRequested(member.modelData, root.grid.savedWidgets[member.modelData], member)
                    }
                }
            }
        }
    }
}
