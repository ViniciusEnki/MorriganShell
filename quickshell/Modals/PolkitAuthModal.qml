import QtQuick
import Quickshell
import qs.Common
import qs.Services
import qs.Modals.Common
import qs.Widgets

DankModal {
    id: root
    readonly property var log: Log.scoped("PolkitAuthModal")

    layerNamespace: "dms:polkit-auth"
    keepPopoutsOpen: true
    useOverlayLayer: true

    modalWidth: 460
    modalHeight: 220
    enableShadow: true
    positioning: "center"

    function show() {
        log.info("show() called, shouldBeVisible=" + shouldBeVisible + ", agent.active=" + (PolkitService.agent?.isActive ?? false));
        if (contentLoader && contentLoader.item)
            contentLoader.item.reset();
        shouldBeVisible = true;
        Qt.callLater(focusContent);
    }

    function hide() {
        log.info("hide() called");
        shouldBeVisible = false;
    }

    function focusContent() {
        if (contentLoader && contentLoader.item)
            contentLoader.item.focusPasswordField();
    }

    onShouldBeVisibleChanged: {
        log.info("onShouldBeVisibleChanged: " + shouldBeVisible);
        if (shouldBeVisible && contentLoader && contentLoader.item) {
            contentLoader.item.reset();
        }
    }

    onShouldHaveFocusChanged: {
        if (shouldHaveFocus) {
            Qt.callLater(() => contentLoader.item?.forceActiveFocus());
        }
    }

    onDialogClosed: () => {
        if (contentLoader && contentLoader.item)
            contentLoader.item.reset();
    }

    Connections {
        target: PolkitService.agent
        enabled: PolkitService.polkitAvailable

        function onIsActiveChanged() {
            if (!(PolkitService.agent?.isActive ?? false))
                root.hide();
        }
    }

    content: Component {
        PolkitAuthContent {
            anchors.fill: parent
            focus: true
            onCloseRequested: root.hide()
        }
    }
}
