// Virtual desktops as dots; the current one takes the link colour, which is a
// bright version of the accent and so follows the wallpaper. Click to switch, scroll to move.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.taskmanager as TaskManager

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation

    TaskManager.VirtualDesktopInfo { id: desktops }

    function step(by) {
        const i = desktops.desktopIds.indexOf(desktops.currentDesktop) + by;
        if (i >= 0 && i < desktops.desktopIds.length) {
            desktops.requestActivate(desktops.desktopIds[i]);
        }
    }

    fullRepresentation: Item {
        Layout.minimumWidth: row.implicitWidth + 12
        Layout.preferredWidth: row.implicitWidth + 12
        Layout.maximumWidth: row.implicitWidth + 12

        WheelHandler {
            property real turned: 0
            onWheel: event => {
                turned += event.angleDelta.y;
                if (Math.abs(turned) >= 120) {
                    root.step(turned > 0 ? -1 : 1);
                    turned = 0;
                }
            }
        }

        Row {
            id: row
            anchors.centerIn: parent
            height: parent.height
            Repeater {
                model: desktops.desktopIds
                delegate: MouseArea {
                    id: cell
                    required property int index
                    required property var modelData
                    readonly property bool current: modelData === desktops.currentDesktop
                    width: 20
                    height: row.height
                    hoverEnabled: true
                    Accessible.role: Accessible.Button
                    Accessible.name: desktops.desktopNames[index] ?? ""
                    onClicked: desktops.requestActivate(modelData)
                    PlasmaCore.ToolTipArea {
                        anchors.fill: parent
                        mainText: cell.Accessible.name
                    }
                    Rectangle {
                        anchors.centerIn: parent
                        width: 10
                        height: 10
                        radius: 5
                        color: cell.current ? Kirigami.Theme.linkColor : Kirigami.Theme.textColor
                        opacity: cell.current ? 1 : cell.containsMouse ? 0.7 : 0.35
                        Behavior on color { ColorAnimation { duration: 150 } }
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                    }
                }
            }
        }
    }
}
