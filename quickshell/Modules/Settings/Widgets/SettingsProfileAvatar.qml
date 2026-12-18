import QtQuick
import qs.Common
import qs.Services
import qs.Widgets

DankCircularImage {
    readonly property string localPath: SettingsData.settingsSidebarAvatarPath
    height: width
    color: Theme.surfaceContainerHighest
    imageSource: {
        if (localPath.startsWith("/"))
            return Paths.toFileUrl(localPath.split("/").map(encodeURIComponent).join("/"));
        const photo = PortalService.profileImage;
        return photo.startsWith("/") ? Paths.toFileUrl(photo) : photo;
    }
    fallbackIcon: "material:person"
    imageInset: 0
}
