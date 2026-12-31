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
    property string arcadeMode: "splash"
    property string returnMode: "splash"
    property bool pauseAttract: false
    property int attractStep: 0
    property int credits: 0
    property var highScores: []
    property int pendingScore: 0
    property string initials: "AAA"
    property int initialIndex: 0

    signal save(string json)
    signal scoresSave(string json)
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

    function restoreScores(text) {
        try {
            var parsed = JSON.parse(text)
            if (Array.isArray(parsed)) highScores = parsed.slice(0, 10)
        } catch (e) {}
    }

    function qualifies(value) {
        return value > 0 && (highScores.length < 10 || value > highScores[highScores.length - 1].score)
    }

    function saveHighScore() {
        var entry = { initials: initials, score: pendingScore }
        var next = highScores.slice(0)
        next.push(entry)
        next.sort(function (a, b) { return b.score - a.score })
        highScores = next.slice(0, 10)
        scoresSave(JSON.stringify(highScores))
        arcadeMode = credits > 0 ? "ready" : "over"
    }

    function beginScoreEntry(value) {
        if (!qualifies(value)) {
            arcadeMode = credits > 0 ? "ready" : "over"
            return
        }
        pendingScore = value
        initials = "AAA"
        initialIndex = 0
        arcadeMode = "initials"
    }

    function adjustInitial(direction) {
        var code = initials.charCodeAt(initialIndex) + direction
        if (code > 90) code = 65
        if (code < 65) code = 90
        initials = initials.substring(0, initialIndex) + String.fromCharCode(code)
                   + initials.substring(initialIndex + 1)
    }

    function confirmInitial() {
        if (initialIndex < 2) initialIndex++
        else saveHighScore()
    }

    function insertCredit() {
        credits++
        if (arcadeMode !== "playing" && arcadeMode !== "initials") arcadeMode = "ready"
        pauseAttract = false
    }

    function startArcade() {
        if (credits <= 0) return
        credits--
        newGame()
        arcadeMode = "playing"
    }

    function cycleAttract() {
        if (arcadeMode === "splash") arcadeMode = "attract"
        else if (arcadeMode === "attract") arcadeMode = "highscores"
        else arcadeMode = "splash"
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
            beginScoreEntry(score)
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
        case Qt.Key_1: case Qt.Key_2: case Qt.Key_3: case Qt.Key_NumberSign:
        case Qt.Key_Select: case Qt.Key_Return: case Qt.Key_Enter:
        case Qt.Key_4: case Qt.Key_5: case Qt.Key_6: case Qt.Key_7: case Qt.Key_9:
            break
        default:
            return   // leave Back and everything else to the system
        }
        event.accepted = true
        if (event.isAutoRepeat) return

        if (event.key === Qt.Key_4) {
            if (arcadeMode === "highscores") {
                arcadeMode = returnMode
                pauseAttract = false
                return
            }
            returnMode = arcadeMode
            arcadeMode = "highscores"
            pauseAttract = true
            return
        }
        if (event.key === Qt.Key_6) {
            insertCredit()
            return
        }
        if (arcadeMode === "initials") {
            if (event.key === Qt.Key_7 || event.key === Qt.Key_Left) adjustInitial(-1)
            else if (event.key === Qt.Key_9 || event.key === Qt.Key_Right) adjustInitial(1)
            else if (event.key === Qt.Key_5 || event.key === Qt.Key_Select
                     || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) confirmInitial()
            return
        }
        if (arcadeMode === "highscores") {
            arcadeMode = returnMode
            pauseAttract = false
            return
        }
        if (arcadeMode === "over") {
            arcadeMode = "splash"
            pauseAttract = false
            return
        }
        if ((arcadeMode === "splash" || arcadeMode === "attract")
                && event.key !== Qt.Key_3 && event.key !== Qt.Key_NumberSign) return
        if (arcadeMode === "ready" && direction) {
            startArcade()
        }
        if (arcadeMode !== "playing") {
            if (event.key === Qt.Key_3) { phosphor = !phosphor; persist() }
            else if (event.key === Qt.Key_NumberSign) { muted = !muted; persist() }
            return
        }

        if (event.key === Qt.Key_2) {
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

    Timer {
        id: arcadeTimer
        interval: 2600
        repeat: true
        running: Qt.application.active && screen.arcadeMode !== "ready"
                 && screen.arcadeMode !== "playing" && screen.arcadeMode !== "initials"
                 && screen.arcadeMode !== "over" && !screen.pauseAttract
        onTriggered: screen.cycleAttract()
    }

    Timer {
        interval: 700
        repeat: true
        running: Qt.application.active && screen.arcadeMode === "attract"
        onTriggered: screen.attractStep++
    }


    Rectangle {
        anchors { fill: parent; margins: 16 }
        color: screen.look.paper
        clip: true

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
                            text: screen.confirmNew ? "PRESS 2 AGAIN"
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
                    text: "1 UNDO    2 NEW GAME\n3 COLOUR  # " + (screen.muted ? "SOUND ON " : "SOUND OFF")
                    font.pixelSize: 12
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            z: 5
            visible: screen.arcadeMode !== "playing"
            color: screen.look.paper
            border.color: screen.look.ink
            border.width: 3

            MouseArea { anchors.fill: parent; onClicked: {} }

            Column {
                anchors.centerIn: parent
                width: parent.width - 36
                spacing: 22

                PixelText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "**** C64 2048 ****"
                    font.pixelSize: 18
                }
                PixelText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: screen.arcadeMode === "attract" ? ""
                        : screen.arcadeMode === "highscores" ? "TOP 10 SCORES"
                        : screen.arcadeMode === "ready" ? "READY PLAYER 1"
                        : screen.arcadeMode === "initials" ? "NEW HIGH SCORE"
                        : screen.arcadeMode === "over" ? "GAME OVER" : "INSERT COIN"
                    font.pixelSize: 15
                }
                Item {
                    width: parent.width
                    height: 190
                    visible: screen.arcadeMode === "attract"
                    Row {
                        anchors.centerIn: parent
                        spacing: 8
                        Repeater {
                            model: 4
                            Rectangle {
                                property int demoValue: Math.pow(2, ((index + screen.attractStep) % 8) + 1)
                                width: 74; height: 74
                                color: screen.tileColors(demoValue).bg
                                PixelText {
                                    anchors.centerIn: parent
                                    text: parent.demoValue
                                    color: screen.tileColors(parent.demoValue).fg
                                    font.pixelSize: 19
                                }
                            }
                        }
                    }
                    PixelText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 136
                        text: "SLIDE TILES  •  REACH 2048"
                        font.pixelSize: 10
                    }
                }
                Column {
                    width: parent.width
                    visible: screen.arcadeMode === "highscores"
                    spacing: 9
                    Repeater {
                        model: 10
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 24
                            PixelText { width: 28; text: (index + 1) + "."; font.pixelSize: 12 }
                            PixelText {
                                width: 80
                                text: index < screen.highScores.length ? screen.highScores[index].initials : "---"
                                font.pixelSize: 12
                            }
                            PixelText {
                                width: 110
                                horizontalAlignment: Text.AlignRight
                                text: index < screen.highScores.length ? screen.highScores[index].score : "-----"
                                font.pixelSize: 12
                            }
                        }
                    }
                }
                PixelText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: screen.arcadeMode === "initials"
                    text: screen.initials.substring(0, screen.initialIndex) + "[" +
                          screen.initials.charAt(screen.initialIndex) + "]" +
                          screen.initials.substring(screen.initialIndex + 1) + "   " + screen.pendingScore
                    font.pixelSize: 15
                }
                PixelText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: screen.arcadeMode === "highscores" ? "4 BACK"
                        : screen.arcadeMode === "initials" ? "7/9 LETTER   5 SELECT"
                        : screen.arcadeMode === "ready" ? "PRESS A DIRECTION TO START"
                        : screen.arcadeMode === "over" ? "6 INSERT COIN"
                        : screen.arcadeMode === "attract" ? "4 HIGH SCORES   6 INSERT COIN"
                        : "6 INSERT COIN   4 HIGH SCORES"
                    font.pixelSize: 11
                }
                PixelText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: screen.arcadeMode === "ready"
                    text: "CREDITS " + screen.credits
                    font.pixelSize: 11
                }
            }
        }

        // CRT scanlines.
        Column {
            anchors.fill: parent
            z: 6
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
