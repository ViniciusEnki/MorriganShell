import QtQuick
import qs.Common
import qs.Widgets

// Resize from the lower trailing corner. Pass coordinates in the slot's space.
Rectangle {
    id: root
    required property var tile
    width: 24
    height: width
    radius: width / 2
    color: area.containsMouse || area.pressed ? Theme.primary : Theme.surfaceContainerHigh
    border.width: 1
    border.color: Theme.outlineMedium

    DankIcon {
        anchors.centerIn: parent
        name: "open_in_full"
        rotation: 90
        size: 15
        color: area.containsMouse || area.pressed ? Theme.onPrimary : Theme.surfaceText
    }

    DankTooltipV2 { id: tip }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: I18n.isRtl ? Qt.SizeBDiagCursor : Qt.SizeFDiagCursor
        onEntered: if (!pressed) tip.show(I18n.tr("Resize widget"), root, 0, 0, "top")
        onExited: tip.hide()
        onPressed: mouse => {
            tip.hide();
            const p = mapToItem(root.tile, mouse.x, mouse.y);
            root.tile.beginResize(p.x, p.y);
        }
        onPositionChanged: mouse => {
            if (!pressed)
                return;
            const p = mapToItem(root.tile, mouse.x, mouse.y);
            root.tile.resizeTo(p.x, p.y);
        }
        onReleased: root.tile.finishResize()
        onCanceled: root.tile.cancelResize()
    }
}
