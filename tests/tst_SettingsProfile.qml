import QtQuick
import QtTest
import "../quickshell/Common/settings/SettingsSpec.js" as Spec
import "../quickshell/Common/settings/SettingsStore.js" as Store

TestCase {
    name: "SettingsProfile"

    function test_sidebarDefaults() {
        const defaults = {
            settingsSidebarShowAvatar: true,
            settingsSidebarAvatarSize: 48,
            settingsSidebarAvatarPath: "",
            settingsSidebarShowName: true,
            settingsSidebarDisplayName: "",
            settingsSidebarShowUsername: false,
            settingsSidebarShowHostname: true
        };
        for (const key of Object.keys(defaults)) {
            verify(Spec.isInterfaceKey(key), key);
            compare(Spec.SPEC[key].def, defaults[key], key);
        }
    }

    function test_profileSurvivesGeneralReload() {
        const active = { settingsSidebarDisplayName: "Ada", settingsSidebarShowName: false, settingsSidebarAvatarPath: "/tmp/avatar #1.png" };
        const root = Object.assign({ settingsConfigVersion: 20 }, active);
        Store.parse(root, { settingsSidebarDisplayName: "Legacy", settingsSidebarShowName: true });
        const general = Store.toJson(root);
        const exported = Store.toJson(root, active);
        for (const key of Object.keys(active)) {
            compare(root[key], active[key]);
            verify(!(key in general));
            compare(exported[key], active[key]);
        }
    }
}
