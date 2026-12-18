import QtQuick
import Quickshell.Widgets
import qs.DankCommon.Common
import qs.DankCommon.Widgets

Rectangle {
    id: root

    property string imageSource: ""
    property string fallbackIcon: "notifications"
    property string fallbackText: ""
    property bool cacheImages: true
    property real imageInset: 2
    property real imageRadius: Math.min(width, height) / 2
    property bool hasImage: imageSource !== ""
    readonly property bool shouldProbe: imageSource !== "" && !imageSource.startsWith("image://")

    // Image providers only support Image. For files, inspect the frame count
    // before handing single-frame content to the size-limited decoder.
    readonly property bool useStaticImage: !shouldProbe || probe.status === Image.Error || (probe.status === Image.Ready && probe.frameCount <= 1)
    readonly property Image activeImage: useStaticImage ? staticImage : probe
    readonly property int imageStatus: imageSource === "" ? Image.Null : (activeImage?.status ?? Image.Null)
    readonly property bool showFallback: imageSource === "" || imageStatus === Image.Error

    radius: width / 2
    color: Style.primaryHover
    border.color: "transparent"
    border.width: 0

    ClippingRectangle {
        anchors.fill: parent
        anchors.margins: root.imageInset
        radius: root.imageRadius
        color: "transparent"

        AnimatedImage {
            id: probe
            anchors.fill: parent
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            smooth: true
            mipmap: true
            cache: root.cacheImages
            visible: root.activeImage === probe && root.imageStatus === Image.Ready
            source: root.shouldProbe ? root.imageSource : ""
        }

        Image {
            id: staticImage
            anchors.fill: parent
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            smooth: true
            mipmap: true
            cache: root.cacheImages
            visible: root.activeImage === staticImage && root.imageStatus === Image.Ready
            sourceSize.width: Math.max(width * 2, 128)
            sourceSize.height: Math.max(height * 2, 128)
            source: root.useStaticImage ? root.imageSource : ""
        }
    }

    AppIconRenderer {
        anchors.centerIn: parent
        width: Math.round(parent.width * 0.75)
        height: width
        visible: root.showFallback && root.fallbackIcon !== ""
        iconValue: root.showFallback ? root.fallbackIcon : ""
        iconSize: width
        iconColor: Style.surfaceVariantText
        materialIconSizeAdjustment: 0
        fallbackText: root.fallbackText
        fallbackBackgroundColor: "transparent"
        fallbackTextColor: Style.surfaceVariantText
    }

    StyledText {
        anchors.centerIn: parent
        visible: root.showFallback && root.fallbackIcon === "" && root.fallbackText !== ""
        text: root.fallbackText
        font.pixelSize: Math.max(12, parent.width * 0.5)
        font.weight: Font.Bold
        color: Style.surfaceVariantText
    }
}
