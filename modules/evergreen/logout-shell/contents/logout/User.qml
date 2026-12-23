import QtQuick
import org.kde.coreaddons as KCoreAddons

// scripts/set-avatar.sh already cuts the picture into a circle
Item {
    id: frame
    property color ring
    width: 104; height: face.status === Image.Ready ? 104 : 0
    KCoreAddons.KUser { id: kuser }
    Image {
        id: face
        anchors.fill: parent
        source: kuser.faceIconUrl
        sourceSize: Qt.size(208, 208)
        fillMode: Image.PreserveAspectCrop
    }
    Rectangle {
        anchors { fill: parent; margins: -3 }
        visible: face.status === Image.Ready
        radius: width / 2; color: "transparent"
        border { width: 2; color: frame.ring }
    }
}
