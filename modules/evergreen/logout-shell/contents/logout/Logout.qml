/*
 * Evergreen logout screen for Plasma 6.8.
 *
 * Plasma provides: sdtype, ShutdownType, spdMethods, maysd, canLogout,
 * softwareUpdatePending. Only QtQuick is imported here. Anything KDE-specific
 * sits in its own file behind a Loader, so a Plasma update that changes it
 * costs one detail, not the whole screen.
 */
import QtQuick
import QtCore

FocusScope {
    id: root

    signal logoutRequested()
    signal haltRequested()
    signal haltUpdateRequested()
    signal suspendRequested(int spdMethod)
    signal rebootRequested()
    signal rebootRequested2(int opt)
    signal rebootUpdateRequested()
    signal cancelRequested()
    signal lockScreenRequested()
    signal cancelSoftwareUpdateRequested()

    // Set to true once hibernate resumes reliably on this machine
    readonly property bool offerHibernate: false

    readonly property string home: String(StandardPaths.writableLocation(StandardPaths.HomeLocation))
    readonly property string stateDir: home + "/.local/state/prasanna/"
    readonly property bool showAll: sdtype === ShutdownType.ShutdownTypeDefault
    readonly property bool restarting: sdtype === ShutdownType.ShutdownTypeReboot
    readonly property bool halting: sdtype === ShutdownType.ShutdownTypeHalt
    readonly property color cream: "#f3e9c6"
    readonly property color lit: accent.item ? accent.item.lit : "#3f7a54"

    property int remaining: 30
    property bool counting: !showAll

    function act() {
        if (restarting) {
            softwareUpdatePending ? rebootUpdateRequested() : rebootRequested();
        } else if (halting) {
            softwareUpdatePending ? haltUpdateRequested() : haltRequested();
        } else {
            logoutRequested();
        }
    }

    Loader { id: accent; source: "Accent.qml" }   // follows the wallpaper

    focus: true
    Shortcut { sequence: "Escape"; onActivated: root.cancelRequested() }
    HoverHandler { onHoveredChanged: if (hovered && root.Window.window) root.Window.window.requestActivate() }

    Timer {
        interval: 1000; repeat: true
        running: root.counting
        onTriggered: if (--root.remaining <= 0) { root.counting = false; root.act(); }
    }

    // Backdrop: the lock screen picture under dark glass, plain black without it
    Rectangle { anchors.fill: parent; color: "#080c0c"; opacity: picture.status === Image.Ready ? 1 : 0.88 }
    Image {
        id: picture
        anchors.fill: parent
        source: root.stateDir + "lockscreen.jpg"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        opacity: status === Image.Ready ? 0.42 : 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
    }
    MouseArea { anchors.fill: parent; onClicked: root.cancelRequested() }

    Column {
        id: column
        anchors.centerIn: parent
        spacing: 0

        Loader {
            id: user
            anchors.horizontalCenter: parent.horizontalCenter
            source: "User.qml"
            onStatusChanged: if (status === Loader.Error) source = ""
        }
        Item { width: 1; height: 26 }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.restarting ? "Restart" : root.halting ? "Shut down" : root.showAll ? "Done for now?" : "Log out"
            color: root.cream
            font { family: "Inter"; pixelSize: 34; weight: Font.DemiBold }
        }
        Item { width: 1; height: 10 }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            height: 24
            color: "#c9d6cc"
            font { family: "Inter"; pixelSize: 16 }
            text: {
                const wait = root.counting ? " in " + root.remaining + (root.remaining === 1 ? " second" : " seconds") : "";
                const update = softwareUpdatePending ? "Updates will be installed first. " : "";
                if (root.showAll) return update || "Arrow keys to move, Enter to choose, Esc to go back.";
                if (!root.counting) return update + "Press Enter to go ahead, or Esc to stay.";
                if (root.restarting) return update + "Restarting" + wait;
                if (root.halting) return update + "Shutting down" + wait;
                return "Logging out" + wait;
            }
        }
        Item { width: 1; height: 38 }

        Row {
            id: tiles
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 18

            Tile {
                litColor: root.lit
                label: "Sleep"; icon: "sleep"
                focus: root.showAll   // so a stray Enter never turns the laptop off
                visible: root.showAll && spdMethods.SuspendState
                onTriggered: root.suspendRequested(2)
            }
            Tile {
                litColor: root.lit
                label: "Hibernate"; icon: "hibernate"
                visible: root.showAll && root.offerHibernate && spdMethods.HibernateState
                onTriggered: root.suspendRequested(4)
            }
            Tile {
                litColor: root.lit
                label: "Lock"; icon: "lock"
                visible: root.showAll
                onTriggered: root.lockScreenRequested()
            }
            Tile {
                litColor: root.lit
                label: "Log out"; icon: "logout"
                visible: canLogout && (root.showAll || (!root.restarting && !root.halting))
                focus: !root.showAll && !root.restarting && !root.halting
                onTriggered: root.logoutRequested()
            }
            Tile {
                litColor: root.lit
                label: "Restart"; icon: "restart"
                visible: maysd && (root.showAll || root.restarting)
                focus: root.restarting
                onTriggered: softwareUpdatePending ? root.rebootUpdateRequested() : root.rebootRequested()
            }
            Tile {
                litColor: root.lit
                label: "Shut down"; icon: "shutdown"
                visible: maysd && (root.showAll || root.halting)
                focus: root.halting
                onTriggered: softwareUpdatePending ? root.haltUpdateRequested() : root.haltRequested()
            }
            Tile {
                litColor: root.lit
                label: "Cancel"; icon: "cancel"
                visible: !root.showAll
                onTriggered: root.cancelRequested()
            }
        }
        Item { width: 1; height: 34 }

        // Restart straight into Windows or the BIOS. Needs ./install.sh boot.
        Loader {
            id: nextBoot
            anchors.horizontalCenter: parent.horizontalCenter
            active: maysd && (root.showAll || root.restarting)
            source: root.stateDir + "NextBoot.qml"
            Connections {
                target: nextBoot.item
                ignoreUnknownSignals: true
                function onDone() { root.cancelRequested(); }
            }
        }
    }

    opacity: 0
    Component.onCompleted: opacity = 1
    Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
}
