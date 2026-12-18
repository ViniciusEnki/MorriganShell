import QtQuick
import qs.Common
import qs.Services
import qs.Widgets

Rectangle {
    id: root

    LayoutMirroring.enabled: I18n.isRtl
    LayoutMirroring.childrenInherit: true

    required property var options
    readonly property bool narrow: width < 310
    readonly property int actionSize: narrow ? Math.min(32, Math.floor((height - 8) / 2)) : 36
    property bool editMode: false
    // Hosts that morph in place reuse the header's dead space as their close target.
    property bool tapToClose: false

    signal powerButtonClicked
    signal lockRequested
    signal editModeToggled
    signal settingsButtonClicked
    signal headerTapped

    Ref {
        service: DgopService
        modules: "system"
        active: root.options?.showUptime !== false && root.visible && (root.Window.window?.visible ?? false)
    }

    implicitHeight: 70
    radius: Theme.ccRadius
    color: Theme.nestedSurface
    border.color: Theme.outlineMedium
    border.width: Theme.layerOutlineWidth

    MouseArea {
        anchors.fill: parent
        enabled: root.tapToClose
        acceptedButtons: Qt.LeftButton
        onClicked: root.headerTapped()
    }

    Row {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: actionButtonsRow.left
        anchors.leftMargin: root.narrow ? Theme.spacingS : Theme.spacingL
        anchors.rightMargin: root.narrow ? Theme.spacingXS : Theme.spacingL
        spacing: root.narrow ? Theme.spacingXS : Theme.spacingM

        DankCircularImage {
            id: avatarContainer

            visible: root.options?.showAvatar !== false
            width: Math.max(0, Math.min(root.height - 8, root.narrow ? 36 : root.width < 380 ? 44 : 60))
            height: width
            imageSource: {
                if (PortalService.profileImage === "")
                    return "";

                if (PortalService.profileImage.startsWith("/"))
                    return "file://" + PortalService.profileImage;

                return PortalService.profileImage;
            }
            fallbackIcon: ""
            DankIcon {
                anchors.centerIn: parent
                visible: parent.showFallback
                name: "person"
                size: parent.width * 0.6
                color: Theme.surfaceVariantText
            }
        }

        Column {
            width: Math.max(0, parent.width - (avatarContainer.visible ? avatarContainer.width + parent.spacing : 0))
            clip: true
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.spacingXXS

            Typography {
                width: parent.width
                maximumLineCount: 1
                elide: Text.ElideRight
                visible: root.options?.showName !== false
                text: UserInfoService.fullName || UserInfoService.username || I18n.tr("User")
                style: Typography.Style.Subtitle
                color: Theme.surfaceText
            }

            Typography {
                width: parent.width
                maximumLineCount: 1
                elide: Text.ElideRight
                visible: root.options?.showUptime !== false
                text: DgopService.uptime ? I18n.tr("up", "uptime prefix, e.g. 'up 4h 2m'") + " " + DgopService.uptime.slice(3) : I18n.tr("Unknown")
                style: Typography.Style.Caption
                color: Theme.surfaceVariantText
            }
        }
    }

    Grid {
        id: actionButtonsRow
        columns: root.narrow ? 2 : 4
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.rightMargin: Theme.spacingXS
        spacing: Theme.spacingXS

        DankActionButton {
            buttonSize: root.actionSize
            visible: root.options?.showLock !== false
            iconName: "lock"
            iconSize: Theme.iconSize - 4
            iconColor: Theme.surfaceText
            backgroundColor: "transparent"
            onClicked: {
                root.lockRequested();
            }
        }

        DankActionButton {
            buttonSize: root.actionSize
            visible: root.options?.showPower !== false
            iconName: "power_settings_new"
            iconSize: Theme.iconSize - 4
            iconColor: Theme.surfaceText
            backgroundColor: "transparent"
            onClicked: root.powerButtonClicked()
        }

        DankActionButton {
            buttonSize: root.actionSize
            visible: root.options?.showSettings !== false
            iconName: "settings"
            iconSize: Theme.iconSize - 4
            iconColor: Theme.surfaceText
            backgroundColor: "transparent"
            onClicked: {
                root.settingsButtonClicked();
                PopoutService.focusOrToggleSettings();
            }
        }

        DankActionButton {
            buttonSize: root.actionSize
            visible: !root.editMode
            iconName: "edit"
            tooltipText: I18n.tr("Edit widgets")
            iconSize: Theme.iconSize - 4
            iconColor: Theme.surfaceText
            backgroundColor: "transparent"
            onClicked: root.editModeToggled()
        }
    }
}
