pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell.Widgets
import qs.Common
import qs.Services
import qs.Widgets
import "../utils/media.js" as Media
import "../../../Common/Format.js" as Format

// Adaptation of inir's controlPanel/MediaSection using the shell's shared player and artwork.
ClippingRectangle {
    id: root

    required property bool live
    required property bool editing
    required property var options
    required property var player
    readonly property bool globalPlayer: player === MprisController.activePlayer
    readonly property real blurAmount: Math.max(0, Math.min(100, options?.backgroundBlur ?? 65)) / 100
    readonly property bool playing: player?.isPlaying ?? false
    readonly property real duration: globalPlayer ? MprisController.activePlayerStableLength : player?.lengthSupported ? player.length : 0
    readonly property real position: Math.max(0, player?.position ?? 0)
    readonly property string art: !player ? "" : globalPlayer ? TrackArtService.resolvedArtUrl : TrackArtService.getArtworkUrl(player)
    readonly property bool compact: height < 155 || width < 390
    readonly property bool narrow: width < 314
    readonly property bool showArt: options?.showArt !== false
    readonly property bool showBackground: options?.showBackground !== false
    readonly property string playerName: options?.showPlayer !== false ? player?.identity ?? "" : ""
    readonly property string artist: options?.showArtist !== false ? player?.trackArtist ?? "" : ""
    readonly property int titleSize: width < 165 ? Theme.fontSizeSmall : compact ? Theme.fontSizeLarge : Theme.fontSizeXLarge
    readonly property bool showTimes: !!player && options?.showTimes !== false && width >= 195
    readonly property bool showProgress: !!player && options?.showProgress !== false
    readonly property bool showControls: !!player && options?.showControls !== false
    readonly property real waveScale: Math.max(0.25, Math.min(3, (options?.visualizerScale ?? 100) / 100))
    readonly property int inset: width < 165 ? 8 : compact ? 12 : 16
    readonly property int coverSize: Media.coverSize(width, height, inset, narrow,
        showProgress, showControls ? (compact ? 38 : 44) : showTimes ? 18 : 0,
        Theme.spacingXS, options?.artScale ?? 100)
    readonly property bool visualize: options?.showVisualizer !== false && live && !editing && visible && playing && SettingsData.audioVisualizerEnabled && CavaService.cavaAvailable
    readonly property color accent: globalPlayer ? MediaAccentService.accent : Theme.primary
    readonly property color ink: "#ffffff"
    readonly property color mutedInk: "#cfffffff"
    radius: Theme.ccStyle?.radius ?? 22
    color: "#24252b"

    Timer {
        interval: 1000
        repeat: true
        running: (root.showTimes || root.showProgress) && root.live && !root.editing && root.visible && root.playing && !!root.player?.positionSupported
        onTriggered: root.player?.positionChanged()
    }

    Image {
        anchors.fill: parent
        source: root.live && root.showBackground ? root.art : ""
        sourceSize.width: Math.min(600, root.width)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        opacity: 0.82
        visible: root.live && status === Image.Ready
        layer.enabled: visible && root.blurAmount > 0
        layer.effect: MultiEffect {
            blurEnabled: true
            blurMax: 48
            blur: root.blurAmount
        }
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0; color: "#700e0f13" }
            GradientStop { position: 0.6; color: "#92111219" }
            GradientStop { position: 1; color: "#aa101216" }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.color: "#30ffffff"
    }

    Ref {
        service: CavaService
        active: root.visualize
    }
    Canvas {
        id: wave
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Math.min(root.height, (root.compact ? 28 : 40) * root.waveScale)
        visible: root.visualize
        opacity: 0.4
        onVisibleChanged: if (visible) requestPaint()
        Connections {
            target: CavaService
            enabled: root.visualize
            function onValuesChanged() { wave.requestPaint(); }
        }
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            const values = CavaService.values;
            if (!values.length)
                return;
            const step = width / values.length;
            ctx.fillStyle = root.accent;
            ctx.beginPath();
            ctx.moveTo(0, height);
            for (let i = 0; i < values.length; ++i) {
                const y = height * (1 - Math.min(1, (values[i] || 0) / 100));
                const next = height * (1 - Math.min(1, (values[i + 1] || 0) / 100));
                ctx.quadraticCurveTo((i + 0.5) * step, y, (i + 1) * step, (y + next) / 2);
            }
            ctx.lineTo(width, height);
            ctx.closePath();
            ctx.fill();
        }
    }

    component Metadata: CenterScrollingText {
        media: true
        active: root.live && !root.editing
        Layout.minimumWidth: 0
        Layout.fillWidth: true
        font.pixelSize: Theme.fontSizeSmall
        color: root.mutedInk
    }

    component TransportButton: DankActionButton {
        visible: root.showControls
        iconColor: root.ink
        iconFilled: true
        backgroundColor: "transparent"
    }

    GridLayout {
        anchors.fill: parent
        anchors.margins: root.inset
        columns: root.showArt ? 2 : 1
        rowSpacing: Theme.spacingXS
        columnSpacing: root.inset

        DankCircularImage {
            Layout.rowSpan: root.narrow ? 1 : 1 + Number(root.showProgress) + Number(root.showControls || root.showTimes)
            Layout.preferredWidth: root.coverSize
            Layout.preferredHeight: Layout.preferredWidth
            Layout.alignment: Qt.AlignLeft | Qt.AlignVCenter
            visible: root.showArt
            imageSource: root.showArt ? root.art : ""
            imageInset: 0
            radius: Math.min(width / 2, Theme.ccStyle?.innerRadius ?? Math.min(width / 5, 14))
            imageRadius: radius
            fallbackIcon: ""
            DankIcon {
                anchors.centerIn: parent
                visible: parent.showFallback
                name: "music_note"
                size: Math.min(36, root.coverSize * 0.7)
                color: root.ink
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            spacing: Theme.spacingS
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: Theme.spacingXS
                Metadata {
                    visible: !!root.player
                    text: root.player ? MprisController.displayTrackTitle(root.player) : ""
                    font.pixelSize: root.titleSize
                    color: root.ink
                    font.weight: Font.DemiBold
                }
                StyledText {
                    visible: !root.player
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: I18n.tr("Nothing is playing")
                    font.pixelSize: root.titleSize
                    color: root.ink
                    font.weight: Font.DemiBold
                    wrapMode: Text.WordWrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                }
                Metadata {
                    visible: text.length > 0
                    text: root.artist || (root.options?.showArtist !== false ? root.playerName : "")
                }
            }
            Metadata {
                visible: root.width >= 385 && !!root.playerName && (!!root.artist || root.options?.showArtist === false)
                Layout.fillWidth: false
                Layout.preferredWidth: Math.min(implicitTextWidth, root.width * 0.28)
                text: root.playerName
            }
        }

        Item {
            id: progress
            visible: root.showProgress
            Layout.columnSpan: root.narrow && root.showArt ? 2 : 1
            Layout.fillWidth: true
            implicitHeight: 18
            readonly property real fraction: seek.pressed ? seek.fraction : (root.duration > 0 ? Math.min(1, root.position / root.duration) : 0)
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 4
                radius: height / 2
                color: "#50ffffff"
                Rectangle {
                    width: parent.width * progress.fraction
                    height: parent.height
                    radius: parent.radius
                    color: root.ink
                }
            }
            MouseArea {
                id: seek
                anchors.fill: parent
                enabled: !!root.player?.canSeek && root.duration > 0
                cursorShape: Qt.PointingHandCursor
                preventStealing: true
                readonly property real fraction: Math.max(0, Math.min(1, mouseX / Math.max(1, width)))
                onReleased: if (enabled) root.player.position = fraction * root.duration
            }
        }

        RowLayout {
            visible: root.showControls || root.showTimes
            Layout.columnSpan: root.narrow && root.showArt ? 2 : 1
            Layout.fillWidth: true
            spacing: 0
            Item { Layout.fillWidth: true; visible: !root.showTimes }
            StyledText {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.minimumWidth: 0
                visible: root.showTimes
                text: Format.formatDuration(seek.pressed ? progress.fraction * root.duration : root.position)
                font.pixelSize: Theme.fontSizeSmall
                color: root.mutedInk
            }
            TransportButton {
                buttonSize: root.narrow ? 28 : 36
                iconSize: root.narrow ? 19 : 23
                iconName: "fast_rewind"
                tooltipText: I18n.tr("Previous")
                enabled: !!root.player?.canGoPrevious
                onClicked: root.player?.previous()
            }
            TransportButton {
                buttonSize: root.compact ? 38 : 44
                iconSize: root.narrow ? 26 : 34
                iconName: root.playing ? "pause" : "play_arrow"
                tooltipText: root.playing ? I18n.tr("Pause") : I18n.tr("Play")
                enabled: !!root.player?.canTogglePlaying
                onClicked: root.player?.togglePlaying()
            }
            TransportButton {
                buttonSize: root.narrow ? 28 : 36
                iconSize: root.narrow ? 19 : 23
                iconName: "fast_forward"
                tooltipText: I18n.tr("Next")
                enabled: !!root.player?.canGoNext
                onClicked: root.player?.next()
            }
            StyledText {
                Layout.fillWidth: true
                Layout.preferredWidth: 0
                Layout.minimumWidth: 0
                visible: root.showTimes
                horizontalAlignment: Text.AlignRight
                text: root.duration > 0 ? Format.formatDuration(root.duration) : root.player ? I18n.tr("Live") : "0:00"
                font.pixelSize: Theme.fontSizeSmall
                color: root.mutedInk
            }
            Item { Layout.fillWidth: true; visible: !root.showTimes }
        }
    }
}
