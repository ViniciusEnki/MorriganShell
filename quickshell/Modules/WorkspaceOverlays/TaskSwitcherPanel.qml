pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Common
import qs.Widgets

PanelWindow {
    id: panel

    required property var controller
    readonly property int count: controller.groups.length
    readonly property int gap: Theme.spacingM
    readonly property int padding: Theme.spacingL
    readonly property int availableWidth: Math.max(1, width - 4 * padding)
    readonly property int columns: Math.max(1, Math.min(4, count, Math.floor((availableWidth + gap) / (280 + gap))))
    readonly property int rows: height >= 590 ? 2 : 1
    readonly property int capacity: columns * rows
    readonly property int start: Math.floor(Math.max(0, controller.selected) / capacity) * capacity
    readonly property var page: controller.groups.slice(start, start + capacity)
    readonly property int cellWidth: Math.min(440, Math.floor((availableWidth + gap) / columns) - gap)
    readonly property int cellHeight: Math.min(Math.round((cellWidth - Theme.spacingL) * 9 / 16) + 2 * Theme.spacingL + Theme.iconSize, Math.max(120, Math.floor((height - 160) / (count > columns ? rows : 1))))
    readonly property int visibleRows: Math.max(1, Math.ceil(page.length / columns))

    property bool hadFocus: false

    function previewCount() {
        let total = 0;
        for (let i = 0; i < cards.count; ++i)
            total += cards.itemAt(i)?.previewCount() ?? 0;
        return total;
    }

    screen: controller.output
    visible: controller.opened
    color: "transparent"
    WlrLayershell.namespace: "morrigan:task-switcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: panel.controller.cancel()
        onWheel: event => {
            if (event.angleDelta.y)
                panel.controller.cycle(event.angleDelta.y < 0 ? 1 : -1);
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.36)
    }

    Rectangle {
        id: surface
        anchors.centerIn: parent
        width: Math.max(grid.width, Math.min(420, panel.availableWidth)) + panel.padding * 2
        height: grid.height + footer.height + panel.padding * 2 + panel.gap
        radius: Theme.cornerRadius + Theme.spacingS
        color: Theme.readableSurface
        border.width: Theme.layerOutlineWidth
        border.color: Theme.outlineMedium

        Component.onCompleted: enter.start()
        NumberAnimation {
            id: enter
            target: surface
            property: "scale"
            from: 0.97
            to: 1
            duration: Theme.shortDuration
            easing.type: Easing.OutCubic
        }

        focus: true
        onActiveFocusChanged: {
            if (activeFocus)
                panel.hadFocus = true;
            else if (panel.hadFocus && panel.controller.opened)
                panel.controller.cancel();
        }

        Keys.onReleased: event => {
            if (event.key === Qt.Key_Alt && !event.isAutoRepeat) {
                event.accepted = true;
                panel.controller.confirm(panel.controller.selected);
            }
        }

        Keys.onPressed: event => {
            event.accepted = true;
            switch (event.key) {
            case Qt.Key_Tab:
            case Qt.Key_Backtab:
                panel.controller.cycle(event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier) ? -1 : 1);
                break;
            case Qt.Key_Left:
            case Qt.Key_Up:
                panel.controller.cycle(-1);
                break;
            case Qt.Key_Right:
            case Qt.Key_Down:
                panel.controller.cycle(1);
                break;
            case Qt.Key_Return:
            case Qt.Key_Enter:
                panel.controller.confirm(panel.controller.selected);
                break;
            case Qt.Key_Escape:
                panel.controller.cancel();
                break;
            default:
                if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9)
                    panel.controller.selectWorkspace(event.key - Qt.Key_0);
                else
                    event.accepted = false;
            }
        }

        MouseArea {
            anchors.fill: parent
        }

        Item {
            id: grid
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: panel.padding
            width: panel.columns * (panel.cellWidth + panel.gap) - panel.gap
            height: panel.visibleRows * (panel.cellHeight + panel.gap) - panel.gap

            Repeater {
                id: cards
                model: panel.page

                TaskSwitcherCard {
                    required property int index
                    required property var modelData
                    readonly property int row: Math.floor(index / panel.columns)
                    readonly property int rowCount: Math.min(panel.columns, panel.page.length - row * panel.columns)
                    group: modelData
                    width: panel.cellWidth
                    height: panel.cellHeight
                    x: (index % panel.columns + (panel.columns - rowCount) / 2) * (width + panel.gap)
                    y: row * (height + panel.gap)
                    current: panel.controller.selected === panel.start + index
                    onChosen: panel.controller.confirm(panel.start + index)
                }
            }
        }

        Item {
            id: footer
            anchors.top: grid.bottom
            anchors.topMargin: panel.gap
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - panel.padding * 2
            height: Math.max(Theme.iconSize, caption.height)

            Flickable {
                id: caption
                anchors.left: parent.left
                anchors.right: counter.left
                anchors.rightMargin: Theme.spacingM
                anchors.verticalCenter: parent.verticalCenter
                height: Math.min(title.height, Theme.fontSizeMedium * 4)
                contentHeight: title.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                StyledText {
                    id: title
                    width: caption.width
                    color: Theme.surfaceText
                    font.pixelSize: Theme.fontSizeMedium
                    text: panel.controller.choice?.tiles[0]?.item.toplevel?.title ?? ""
                    wrapMode: Text.Wrap
                    elide: Text.ElideNone
                    onTextChanged: caption.contentY = 0
                }
            }

            StyledText {
                id: counter
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: (panel.controller.selected + 1) + " / " + panel.count
                color: Theme.primary
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
            }
        }
    }
}
