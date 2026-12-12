import QtQuick
import QtQuick.Window
import Quickshell.Widgets
import qs.DankCommon.Common
import qs.DankCommon.Widgets

Rectangle {
    id: root

    property string imageSource: ""
    property string fallbackIcon: "notifications"
    property string fallbackText: ""
    property bool cacheImages: true
    property bool hasImage: imageSource !== ""
    readonly property bool shouldProbe: imageSource !== "" && !imageSource.startsWith("image://")

    // State machine to avoid binding loops
    enum ImageState {
        Probing,
        StaticReady,
        Animated
    }
    property int _imageState: root.shouldProbe ? ImageState.Probing : ImageState.StaticReady

    // Probe starts loading immediately if shouldProbe
    readonly property bool _probeActive: root.shouldProbe

    signal imageSaved(string filePath)

    property string _pendingSavePath: ""
    property var _attachedWindow: root.Window.window

    on_AttachedWindowChanged: {
        if (_attachedWindow && _pendingSavePath !== "") {
            Qt.callLater(function () {
                if (root._pendingSavePath !== "") {
                    let path = root._pendingSavePath;
                    root._pendingSavePath = "";
                    root.saveImageToFile(path);
                }
            });
        }
    }

    function _getActiveImage() {
        if (_imageState === ImageState.Animated)
            return probe;
        if (staticImage.status === Image.Ready)
            return staticImage;
        if (probe.status === Image.Ready && probe.source !== "")
            return probe;
        return staticImage;
    }

    function saveImageToFile(filePath) {
        var active = _getActiveImage();
        if (active.status !== Image.Ready)
            return false;

        if (!active.Window.window) {
            _pendingSavePath = filePath;
            return true;
        }

        active.grabToImage(function (result) {
            if (result && result.saveToFile(filePath)) {
                root.imageSaved(filePath);
            }
        });
        return true;
    }

    // State transitions for probe
    function _updateImageState() {
        if (!shouldProbe)
            return;

        if (_imageState === ImageState.Probing) {
            if (probe.status === Image.Ready) {
                if (probe.frameCount > 1) {
                    _imageState = ImageState.Animated;
                } else {
                    _imageState = ImageState.StaticReady;
                }
            } else if (probe.status === Image.Error) {
                _imageState = ImageState.StaticReady;
            }
        }
    }

    radius: width / 2
    color: Style.primaryHover
    border.color: "transparent"
    border.width: 0

    ClippingRectangle {
        anchors.fill: parent
        anchors.margins: 2
        radius: Math.min(width, height) / 2
        color: "transparent"

        // Probes as AnimatedImage to read frameCount; retires once staticImage is ready.
        AnimatedImage {
            id: probe
            anchors.fill: parent
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            smooth: true
            mipmap: true
            cache: root.cacheImages
            visible: _imageState === ImageState.Animated && probe.status === Image.Ready && root.imageSource !== ""
            source: _probeActive ? root.imageSource : ""
            onStatusChanged: _updateImageState()
            onFrameCountChanged: _updateImageState()
        }

        // Takes over once the probe settles on a non-animated image, then latches.
        Image {
            id: staticImage
            anchors.fill: parent
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            smooth: true
            mipmap: true
            cache: root.cacheImages
            visible: _imageState === ImageState.StaticReady && staticImage.status === Image.Ready && root.imageSource !== ""
            sourceSize.width: Math.max(width * 2, 128)
            sourceSize.height: Math.max(height * 2, 128)
            source: {
                if (!root.shouldProbe)
                    return root.imageSource;
                if ((probe.status === Image.Ready || probe.status === Image.Error) && probe.frameCount <= 1)
                    return root.imageSource;
                if (staticImage.status !== Image.Null)
                    return root.imageSource;
                return "";
            }
        }
    }

    AppIconRenderer {
        anchors.centerIn: parent
        width: Math.round(parent.width * 0.75)
        height: width
        visible: (root._getActiveImage().status !== Image.Ready || root.imageSource === "") && root.fallbackIcon !== ""
        iconValue: root.fallbackIcon
        iconSize: width
        iconColor: Style.surfaceVariantText
        materialIconSizeAdjustment: 0
        fallbackText: root.fallbackText
        fallbackBackgroundColor: "transparent"
        fallbackTextColor: Style.surfaceVariantText
    }

    StyledText {
        anchors.centerIn: parent
        visible: root.imageSource === "" && root.fallbackIcon === "" && root.fallbackText !== ""
        text: root.fallbackText
        font.pixelSize: Math.max(12, parent.width * 0.5)
        font.weight: Font.Bold
        color: Style.surfaceVariantText
    }
}
