import QtQuick 2.6
import QtTest 1.2
import "../qml"

// Drives the real screen with key events: qmltestrunner -input tests
Item {
    width: 480
    height: 640

    GameScreen { id: game }

    TestCase {
        name: "Keys"
        when: windowShown

        function row(values) {
            var cells = values.slice()
            while (cells.length < 16) cells.push(0)
            return cells
        }
        function set(cells) {
            game.restore(JSON.stringify({ cells: cells }))
            game.arcadeMode = "playing"
            game.forceActiveFocus()
        }

        function test_directions_data() {
            var start = [0, 0, 0, 0, 0, 2]   // one tile at row 1, column 1
            return [
                { tag: "up", key: Qt.Key_Up, at: 1 }, { tag: "5", key: Qt.Key_5, at: 1 },
                { tag: "down", key: Qt.Key_Down, at: 13 }, { tag: "8", key: Qt.Key_8, at: 13 },
                { tag: "left", key: Qt.Key_Left, at: 4 }, { tag: "7", key: Qt.Key_7, at: 4 },
                { tag: "right", key: Qt.Key_Right, at: 7 }, { tag: "9", key: Qt.Key_9, at: 7 }
            ]
        }
        function test_directions(data) {
            set(row([0, 0, 0, 0, 0, 1024]))
            keyClick(data.key)
            compare(game.cells[data.at], 1024)
        }

        function test_merge_and_undo() {
            set(row([2, 2]))
            keyClick(Qt.Key_7)
            compare(game.cells[0], 4)
            compare(game.score, 4)
            keyClick(Qt.Key_1)
            compare(game.cells, row([2, 2]))
            compare(game.score, 0)
        }

        function test_new_game_needs_two_presses() {
            set(row([512, 256]))
            keyClick(Qt.Key_0)              // the old key does nothing now
            keyClick(Qt.Key_0)
            compare(game.cells[0], 512)
            keyClick(Qt.Key_2)
            compare(game.cells[0], 512)
            keyClick(Qt.Key_2)
            verify(game.cells.indexOf(512) < 0)
        }

        function test_win_then_keep_going() {
            set(row([1024, 1024]))
            keyClick(Qt.Key_Left)
            verify(game.winShown)
            keyClick(Qt.Key_Select)
            verify(!game.winShown)
            verify(game.won)
        }

        function test_game_over() {
            set([2, 4, 2, 4, 4, 2, 4, 2, 2, 4, 2, 4, 4, 2, 4, 2])
            verify(game.over)
            keyClick(Qt.Key_Return)
            verify(!game.over)
        }

        function test_coin_start_high_scores_and_initials() {
            game.arcadeMode = "splash"
            game.highScores = []
            keyClick(Qt.Key_Left)
            compare(game.arcadeMode, "splash")
            keyClick(Qt.Key_6)
            compare(game.arcadeMode, "ready")
            keyClick(Qt.Key_Left)
            compare(game.arcadeMode, "playing")
            keyClick(Qt.Key_4)
            compare(game.arcadeMode, "highscores")
            keyClick(Qt.Key_4)
            compare(game.arcadeMode, "playing")
            var boardBeforeCredit = game.cells.slice(0)
            keyClick(Qt.Key_6)
            compare(game.arcadeMode, "playing")
            compare(game.credits, 1)
            compare(game.cells, boardBeforeCredit)

            var storedScores = ""
            var scoreCatcher = function (json) { storedScores = json }
            game.scoresSave.connect(scoreCatcher)
            game.beginScoreEntry(100)
            keyClick(Qt.Key_9)
            keyClick(Qt.Key_5)
            keyClick(Qt.Key_5)
            keyClick(Qt.Key_5)
            compare(game.highScores.length, 1)
            compare(game.highScores[0].initials, "BAA")
            compare(game.highScores[0].score, 100)
            compare(JSON.parse(storedScores)[0].score, 100)
            game.scoresSave.disconnect(scoreCatcher)
        }

        function test_toggles_are_saved() {
            var saved = ""
            var catcher = function (s) { saved = s }
            game.save.connect(catcher)
            set(row([2, 2]))
            keyClick(Qt.Key_3)
            keyClick(Qt.Key_NumberSign)
            verify(JSON.parse(saved).phosphor)
            verify(JSON.parse(saved).muted)
            keyClick(Qt.Key_3)
            keyClick(Qt.Key_NumberSign)
            game.save.disconnect(catcher)
        }

        function test_screenshots() {
            var shots = { c64: false, phosphor: true }
            for (var name in shots) {
                game.restore(JSON.stringify({ cells: [2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096, 8192, 16384, 0, 2],
                                              score: 123456, best: 234567, phosphor: shots[name] }))
                game.arcadeMode = "playing"
                wait(150)
                var done = false
                var file = "shot-" + name + ".png"
                game.grabToImage(function (result) { done = result.saveToFile(file) })
                tryVerify(function () { return done })
            }
            game.arcadeMode = "attract"
            var attractDone = false
            game.grabToImage(function (result) { attractDone = result.saveToFile("shot-attract.png") })
            tryVerify(function () { return attractDone })
        }
    }
}
