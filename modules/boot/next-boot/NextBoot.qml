// Installed by ./install.sh boot to ~/.local/state/prasanna/NextBoot.qml.
// Buttons on the logout screen that restart straight into something else.
import QtQuick
import org.kde.plasma.workspace.dbus as DBus

Row {
    id: row
    signal done()
    property bool failed: false
    spacing: 12

    // The service picks the boot entry once, then restarts Plasma the normal way
    function go(target) {
        const reply = DBus.SessionBus.asyncCall({
            "service": "org.freedesktop.systemd1",
            "path": "/org/freedesktop/systemd1",
            "iface": "org.freedesktop.systemd1.Manager",
            "member": "StartUnit",
            "arguments": [new DBus.string("evergreen-next-boot@" + target + ".service"), new DBus.string("replace")],
            "signature": "(ss)"
        });
        reply.finished.connect(() => reply.isError ? row.failed = true : row.done());
    }

    Repeater {
        model: [ /*ENTRIES*/ ]
        delegate: FocusScope {
            id: pill
            required property var modelData
            readonly property bool lit: activeFocus || mouse.containsMouse
            width: caption.implicitWidth + 40; height: 42
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: modelData.label
            Accessible.onPressAction: row.go(modelData.target)
            Keys.onReturnPressed: row.go(modelData.target)
            Keys.onEnterPressed: row.go(modelData.target)
            Keys.onLeftPressed: nextItemInFocusChain(false).forceActiveFocus(Qt.TabFocusReason)
            Keys.onRightPressed: nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocusReason)
            Rectangle {
                anchors.fill: parent
                radius: 21
                color: pill.lit ? "#3f7a54" : "#e60a0f0f"
                border { width: 1; color: pill.lit ? "#66f3e9c6" : "#1fffffff" }
            }
            Text {
                id: caption
                anchors.centerIn: parent
                text: row.failed ? "Could not set that up" : pill.modelData.label
                color: pill.lit ? "#ffffff" : "#dfe6dc"
                font { family: "Inter"; pixelSize: 15; weight: Font.Medium }
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: row.go(pill.modelData.target)
            }
        }
    }
}
