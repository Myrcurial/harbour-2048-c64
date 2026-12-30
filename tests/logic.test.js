// node tests/logic.test.js
const assert = require("assert")
const fs = require("fs")
const path = require("path")
const source = fs.readFileSync(path.join(__dirname, "../qml/js/logic.js"), "utf8").replace(".pragma library", "")
const L = new Function(source + "; return { emptyBoard, move, addTile, canMove, isBoard }")()

const board = row => [...row, ...Array(12).fill(0)]
const left = row => L.move(board(row), "left")
assert.deepStrictEqual(left([2, 2, 2, 2]).cells.slice(0, 4), [4, 4, 0, 0])
assert.deepStrictEqual(left([4, 4, 8, 0]).cells.slice(0, 4), [8, 8, 0, 0]) // no double merge
assert.deepStrictEqual(left([2, 0, 0, 2]).cells.slice(0, 4), [4, 0, 0, 0])
assert.deepStrictEqual(L.move(board([2, 2, 2, 0]), "right").cells.slice(0, 4), [0, 0, 2, 4])
assert.strictEqual(left([2, 2, 4, 4]).gained, 12)
assert.strictEqual(left([2, 4, 8, 16]).moved, false)

const column = [2, 0, 0, 0, 2, 0, 0, 0, 4, 0, 0, 0, 4, 0, 0, 0]
assert.deepStrictEqual([0, 4, 8, 12].map(i => L.move(column, "up").cells[i]), [4, 8, 0, 0])
assert.deepStrictEqual([0, 4, 8, 12].map(i => L.move(column, "down").cells[i]), [0, 0, 4, 8])

const stuck = [2, 4, 2, 4, 4, 2, 4, 2, 2, 4, 2, 4, 4, 2, 4, 2]
assert.strictEqual(L.canMove(stuck), false)
assert.strictEqual(L.addTile(stuck.slice()), -1)
const empty = L.emptyBoard()
const at = L.addTile(empty)
assert.ok([2, 4].includes(empty[at]))
assert.ok(L.isBoard(stuck) && !L.isBoard([3]) && !L.isBoard(null))
console.log("logic: all checks passed")
