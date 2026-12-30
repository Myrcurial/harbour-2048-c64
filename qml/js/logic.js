.pragma library

// The board is a flat array of 16 numbers, row by row; 0 is an empty cell.
var SIZE = 4

function emptyBoard() {
    var cells = []
    for (var i = 0; i < SIZE * SIZE; i++) cells.push(0)
    return cells
}

// Cell indices of one row or column, starting at the edge tiles move towards.
function lineIndices(direction, n) {
    var out = []
    for (var i = 0; i < SIZE; i++) {
        if (direction === "left") out.push(n * SIZE + i)
        else if (direction === "right") out.push(n * SIZE + SIZE - 1 - i)
        else if (direction === "up") out.push(i * SIZE + n)
        else out.push((SIZE - 1 - i) * SIZE + n)
    }
    return out
}

function move(cells, direction) {
    var result = emptyBoard()
    var merged = []
    var gained = 0
    for (var n = 0; n < SIZE; n++) {
        var idx = lineIndices(direction, n)
        var target = 0
        var canMerge = false
        for (var i = 0; i < SIZE; i++) {
            var v = cells[idx[i]]
            if (!v) continue
            if (canMerge && result[idx[target - 1]] === v) {
                result[idx[target - 1]] = v * 2
                merged.push(idx[target - 1])
                gained += v * 2
                canMerge = false   // a tile merges only once per move
            } else {
                result[idx[target++]] = v
                canMerge = true
            }
        }
    }
    var moved = false
    for (var c = 0; c < cells.length; c++)
        if (cells[c] !== result[c]) moved = true
    return { cells: result, moved: moved, merged: merged, gained: gained }
}

// Puts a 2 (90%) or a 4 on a random empty cell; returns its index, or -1.
function addTile(cells) {
    var free = []
    for (var i = 0; i < cells.length; i++)
        if (!cells[i]) free.push(i)
    if (!free.length) return -1
    var at = free[Math.floor(Math.random() * free.length)]
    cells[at] = Math.random() < 0.9 ? 2 : 4
    return at
}

function canMove(cells) {
    return ["left", "right", "up", "down"].some(function (d) { return move(cells, d).moved })
}

function isBoard(cells) {
    return Array.isArray(cells) && cells.length === SIZE * SIZE && cells.every(function (v) {
        return v === 0 || (v >= 2 && (v & (v - 1)) === 0)
    })
}
