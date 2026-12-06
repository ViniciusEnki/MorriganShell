import QtQuick
import Quickshell.Widgets
import qs.Common

Item {
    id: root

    property string source: ""
    property int glyphSize: 14
    property bool badgeVisible: true

    readonly property string assetPath: ShellIcons.packageSourceMap[source] || ""

    visible: badgeVisible && SettingsData.dankLauncherV2ShowSourceBadges && assetPath.length > 0
    implicitWidth: glyphSize
    implicitHeight: glyphSize

    IconImage {
        anchors.fill: parent
        source: root.assetPath
        implicitSize: root.glyphSize * 2
        backer.sourceSize: Qt.size(root.glyphSize * 2, root.glyphSize * 2)
        smooth: true
        mipmap: true
        asynchronous: true
    }
}
