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
            // The wallpaper's colours, written by modules/theming/lib/logout_accent.sh
            Loader { id: accent; source: "Accent.qml" }
            readonly property color base: accent.item ? accent.item.base : "#0d0d0d"
            readonly property color ink: accent.item ? accent.item.text : "#e6e6e6"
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
                color: pill.lit ? (accent.item ? accent.item.lit : "#5f5f5f") : Qt.alpha(pill.base, 0.9)
                border { width: 1; color: Qt.alpha(pill.ink, pill.lit ? 0.4 : 0.12) }
            }
            Text {
                id: caption
                anchors.centerIn: parent
                text: row.failed ? "Could not set that up" : pill.modelData.label
                color: pill.lit ? (accent.item ? accent.item.onLit : "#ffffff") : pill.ink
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
