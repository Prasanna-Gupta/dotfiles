import QtQuick

// One big button: dark glass, green when focused or hovered
FocusScope {
    id: tile
    property string label
    property string icon
    property string hint
    signal triggered()

    readonly property bool lit: activeFocus || mouse.containsMouse
    width: 128; height: 140
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: triggered()

    Shortcut { sequence: tile.hint; enabled: tile.visible && tile.hint !== "Esc"; onActivated: tile.triggered() }
    Keys.onReturnPressed: triggered()
    Keys.onEnterPressed: triggered()
    Keys.onSpacePressed: triggered()
    Keys.onLeftPressed: move(false)
    Keys.onRightPressed: move(true)
    Keys.onUpPressed: move(false)
    Keys.onDownPressed: move(true)
    function move(forward) { nextItemInFocusChain(forward).forceActiveFocus(Qt.TabFocusReason); }

    Rectangle {
        anchors.fill: parent
        radius: 24
        color: tile.lit ? "#3f7a54" : "#e60a0f0f"
        border { width: 1; color: tile.lit ? "#66f3e9c6" : "#1fffffff" }
        scale: mouse.pressed ? 0.96 : 1
        Behavior on color { ColorAnimation { duration: 120 } }
        Behavior on scale { NumberAnimation { duration: 90 } }
    }
    Image {
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 32 }
        source: "icons/" + tile.icon + ".svg"
        sourceSize: Qt.size(40, 40)
    }
    Text {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 24 }
        text: tile.label
        color: tile.lit ? "#ffffff" : "#dfe6dc"
        font { family: "Inter"; pixelSize: 16; weight: Font.Medium }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.triggered()
    }
}
