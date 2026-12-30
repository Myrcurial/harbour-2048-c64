import QtQuick 2.6
import "js/logic.js" as Logic

// The whole game, in plain QtQuick. Laid out for 480x640 and scaled to fit.
Rectangle {
    id: screen
    width: 480
    height: 640
    color: look.border
    focus: true

    property var cells: Logic.emptyBoard()
    property var merged: []
    property int added: -1
    property int score: 0
    property int best: 0
    property var undoState: null
    property bool won: false        // 2048 has been reached in this game
    property bool winShown: false   // the win message is on screen
    property bool over: false
    property bool confirmNew: false
    property bool muted: false
    property bool phosphor: false
    property int turn: 0            // bumps on every change, to restart tile pops

    signal save(string json)
    signal sound(string name)

    readonly property var look: phosphor ? {
        border: "#000000", paper: "#031205", ink: "#33ff66", dim: "#1c9c40", cell: "#08240d"
    } : {
        border: "#7869c4", paper: "#40318d", ink: "#a5a5ff", dim: "#7869c4", cell: "#352879"
    }

    function tileColors(v) {
        var step = Math.min(Math.round(Math.log(v) / Math.LN2), 12) - 1
        if (phosphor) {
            var greens = ["#0d3b17", "#11501f", "#156627", "#197d30", "#1e9539", "#23ae43",
                          "#29c84d", "#30e258", "#38fb63", "#7dff98", "#c4ffd0", "#ffffff"]
            return { bg: greens[step], fg: step < 4 ? "#8dffab" : "#021004" }
        }
        // Colours from the C64's 16-colour palette.
        var bg = ["#bbbbbb", "#eeee77", "#dd8855", "#ff7777", "#880000", "#cc44cc",
                  "#aaffee", "#00cc55", "#aaff66", "#0088ff", "#ffffff", "#000000"]
        var light = step === 4 || step === 5 || step === 9 || step === 11
        return { bg: bg[step], fg: light ? "#ffffff" : "#000000" }
    }

    function persist() {
        save(JSON.stringify({ cells: cells, score: score, best: best, undo: undoState,
                              won: won, muted: muted, phosphor: phosphor }))
    }

    function restore(text) {
        var s = null
        try { s = JSON.parse(text) } catch (e) {}
        if (s) {
            best = s.best || 0
            muted = !!s.muted
            phosphor = !!s.phosphor
        }
        if (!s || !Logic.isBoard(s.cells)) {
            newGame()
            return
        }
        cells = s.cells
        score = s.score || 0
        undoState = s.undo && Logic.isBoard(s.undo.cells) ? s.undo : null
        won = !!s.won
        over = !Logic.canMove(cells)
    }

    function newGame() {
        var fresh = Logic.emptyBoard()
        Logic.addTile(fresh)
        Logic.addTile(fresh)
        merged = []
        added = -1
        cells = fresh
        score = 0
        undoState = null
        won = winShown = over = confirmNew = false
        turn++
        persist()
    }

    function play(direction) {
        if (over || winShown) return
        var result = Logic.move(cells, direction)
        if (!result.moved) return
        undoState = { cells: cells, score: score, won: won }
        var next = result.cells
        added = Logic.addTile(next)
        merged = result.merged
        cells = next
        score += result.gained
        best = Math.max(best, score)
        turn++

        var name = result.merged.length ? "merge" : "move"
        if (!won && next.indexOf(2048) >= 0) {
            won = winShown = true
            name = "win"
        }
        if (!Logic.canMove(next)) {
            over = true
            name = "over"
        }
        if (!muted) sound(name)
        persist()
    }

    function undo() {
        if (!undoState) return
        merged = []
        added = -1
        cells = undoState.cells
        score = undoState.score
        won = undoState.won
        undoState = null
        winShown = over = false
        if (!muted) sound("move")
        persist()
    }

    function askNewGame() {
        if (over || confirmNew) newGame()
        else confirmNew = true
    }

    Keys.onPressed: {
        var direction = ""
        switch (event.key) {
        case Qt.Key_Up: case Qt.Key_5: direction = "up"; break
        case Qt.Key_Down: case Qt.Key_8: direction = "down"; break
        case Qt.Key_Left: case Qt.Key_7: direction = "left"; break
        case Qt.Key_Right: case Qt.Key_9: direction = "right"; break
        case Qt.Key_1: case Qt.Key_3: case Qt.Key_0: case Qt.Key_NumberSign:
        case Qt.Key_Select: case Qt.Key_Return: case Qt.Key_Enter:
            break
        default:
            return   // leave Back and everything else to the system
        }
        event.accepted = true
        if (event.isAutoRepeat) return

        if (event.key === Qt.Key_0) {
            askNewGame()
            return
        }
        confirmNew = false   // any other key cancels a pending "new game"
        if (direction) play(direction)
        else if (event.key === Qt.Key_1) undo()
        else if (event.key === Qt.Key_3) { phosphor = !phosphor; persist() }
        else if (event.key === Qt.Key_NumberSign) { muted = !muted; persist() }
        else if (winShown) winShown = false
        else if (over) newGame()
    }


    Rectangle {
        anchors { fill: parent; margins: 16 }
        color: screen.look.paper

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 12
            spacing: 10

            PixelText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "**** C64 2048 ****"
                font.pixelSize: 16
            }

            Row {
                spacing: 8
                Repeater {
                    model: [{ label: "SCORE", value: screen.score }, { label: "BEST", value: screen.best }]
                    Rectangle {
                        width: 216; height: 48
                        color: screen.look.cell
                        border { color: screen.look.dim; width: 2 }
                        PixelText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 8
                            text: modelData.label
                            font.pixelSize: 10
                        }
                        PixelText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 25
                            text: modelData.value
                            font.pixelSize: 16
                        }
                    }
                }
            }

            Item {
                width: 440; height: 440

                Repeater {
                    model: 16
                    Rectangle {
                        id: cell
                        property int value: screen.cells[index]
                        x: 8 + (index % 4) * 108
                        y: 8 + Math.floor(index / 4) * 108
                        width: 100; height: 100
                        color: screen.look.cell

                        Rectangle {
                            id: tile
                            objectName: "tile" + index
                            anchors.fill: parent
                            visible: cell.value > 0
                            color: cell.value ? screen.tileColors(cell.value).bg : "transparent"
                            // chunky two-tone bevel
                            Rectangle { width: parent.width; height: 6; color: "#40ffffff" }
                            Rectangle { y: parent.height - 6; width: parent.width; height: 6; color: "#60000000" }
                            PixelText {
                                anchors.centerIn: parent
                                text: cell.value || ""
                                color: cell.value ? screen.tileColors(cell.value).fg : "transparent"
                                font.pixelSize: cell.value < 100 ? 32 : cell.value < 1000 ? 28
                                              : cell.value < 10000 ? 22 : 18
                            }
                        }

                        NumberAnimation {
                            id: pop
                            target: tile
                            property: "scale"
                            to: 1
                            duration: 110
                        }
                        Connections {
                            target: screen
                            onTurnChanged: {   // old syntax on purpose: Sailfish ships Qt 5.6
                                pop.stop()
                                tile.scale = 1
                                if (index === screen.added) pop.from = 0.4
                                else if (screen.merged.indexOf(index) >= 0) pop.from = 1.14
                                else return
                                pop.start()
                            }
                        }
                    }
                }

                // Win, game over and new game messages.
                Rectangle {
                    anchors.centerIn: parent
                    visible: screen.over || screen.winShown || screen.confirmNew
                    width: 400; height: 150
                    color: screen.look.paper
                    border { color: screen.look.ink; width: 4 }
                    Column {
                        anchors.centerIn: parent
                        spacing: 16
                        PixelText {
                            objectName: "message"
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: screen.confirmNew ? "NEW GAME?" : screen.over ? "?GAME OVER  ERROR" : "YOU MADE 2048!"
                            font.pixelSize: screen.over && !screen.confirmNew ? 20 : 24
                        }
                        PixelText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            horizontalAlignment: Text.AlignHCenter
                            lineHeight: 1.6
                            text: screen.confirmNew ? "PRESS 0 AGAIN"
                                : screen.over ? "OK=NEW GAME\n1=UNDO" : "OK=KEEP GOING"
                            font.pixelSize: 14
                        }
                    }
                }
            }

            Item {
                width: 440; height: 48
                PixelText {
                    text: "READY."
                    font.pixelSize: 12
                }
                Rectangle {
                    y: 18; width: 12; height: 12
                    color: screen.look.ink
                    Timer {
                        interval: 500; repeat: true; running: Qt.application.active
                        onTriggered: parent.visible = !parent.visible
                    }
                }
                PixelText {
                    anchors.right: parent.right
                    horizontalAlignment: Text.AlignRight
                    lineHeight: 1.7
                    text: "1 UNDO    0 NEW GAME\n3 COLOUR  # " + (screen.muted ? "SOUND OFF" : "SOUND ON ")
                    font.pixelSize: 12
                }
            }
        }

        // CRT scanlines.
        Column {
            anchors.fill: parent
            Repeater {
                model: Math.floor(parent.height / 4)
                Item {
                    width: parent ? parent.width : 0; height: 4
                    Rectangle { width: parent.width; height: 1; color: "#28000000" }
                }
            }
        }
    }
}
