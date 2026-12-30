import QtQuick 2.6
import QtMultimedia 5.6

Item {
    function play(name) {
        var effect = name === "merge" ? merge : name === "win" ? win : name === "over" ? over : move
        effect.play()
    }
    SoundEffect { id: move; source: "sounds/move.wav"; volume: 0.6 }
    SoundEffect { id: merge; source: "sounds/merge.wav"; volume: 0.7 }
    SoundEffect { id: win; source: "sounds/win.wav" }
    SoundEffect { id: over; source: "sounds/over.wav" }
}
