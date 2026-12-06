pragma ComponentBehavior: Bound

import QtQuick
import qs.Common

Item {
    id: root

    property real maxContentWidth: 600
    property real horizontalPadding: Theme.spacingL
    property real verticalPadding: Theme.spacingL
    property bool centerHorizontally: true
    property bool fillHeight: true

    // The loaded page component
    property Component pageComponent: null

    implicitWidth: Math.min(parent ? parent.width : 0, maxContentWidth + horizontalPadding * 2)
    implicitHeight: pageComponent ? verticalPadding * 2 : 0

    width: parent ? Math.min(parent.width, maxContentWidth + horizontalPadding * 2) : implicitWidth
    height: fillHeight ? (parent ? parent.height : implicitHeight) : implicitHeight

    anchors.horizontalCenter: centerHorizontally ? parent.horizontalCenter : undefined

    Item {
        id: contentWrapper
        width: Math.min(parent.width - horizontalPadding * 2, root.maxContentWidth)
        anchors.horizontalCenter: root.centerHorizontally ? parent.horizontalCenter : undefined
        height: parent.height
        clip: false

        Loader {
            id: pageLoader
            anchors.fill: parent
            active: root.pageComponent !== null
            sourceComponent: root.pageComponent
        }
    }
}