// Regenerates the sound effects and icons: node tools/make-assets.js
const fs = require("fs")
const zlib = require("zlib")
const path = require("path")
const root = path.join(__dirname, "..")

// --- sounds: single SID-like voices, 22.05 kHz mono 16-bit ---
const RATE = 22050
let lfsr = 0x7ffff8
const waves = {
    pulse: p => (p < 0.25 ? 1 : -1),
    triangle: p => 4 * Math.abs(p - 0.5) - 1,
    noise: () => {
        lfsr = ((lfsr << 1) | (((lfsr >> 22) ^ (lfsr >> 17)) & 1)) & 0x7fffff
        return ((lfsr & 0xff) - 128) / 128
    }
}
function note(wave, freq, seconds, level = 0.35) {
    const n = Math.round(RATE * seconds)
    return Array.from({ length: n }, (_, i) => {
        const envelope = Math.min(1, i / 60) * (1 - i / n)
        return waves[wave]((i * freq / RATE) % 1) * envelope * level
    })
}
function wav(name, samples) {
    const b = Buffer.alloc(44 + samples.length * 2)
    b.write("RIFF", 0); b.writeUInt32LE(36 + samples.length * 2, 4); b.write("WAVEfmt ", 8)
    b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22)
    b.writeUInt32LE(RATE, 24); b.writeUInt32LE(RATE * 2, 28); b.writeUInt16LE(2, 32)
    b.writeUInt16LE(16, 34); b.write("data", 36); b.writeUInt32LE(samples.length * 2, 40)
    samples.forEach((s, i) => b.writeInt16LE(Math.round(s * 32767), 44 + i * 2))
    fs.writeFileSync(path.join(root, "qml/sounds", name + ".wav"), b)
}
wav("move", note("pulse", 220, 0.05, 0.2))
wav("merge", [...note("pulse", 523, 0.05), ...note("pulse", 784, 0.09)])
wav("win", [523, 659, 784, 1047, 784, 1047].flatMap(f => note("triangle", f, 0.13, 0.6)))
wav("over", [...[392, 294, 220, 147].flatMap(f => note("pulse", f, 0.14)), ...note("noise", 0, 0.3, 0.2)])

// --- icons: "2048" tile in C64 colours ---
const DIGITS = {
    "2": ["111", "001", "111", "100", "111"], "0": ["111", "101", "101", "101", "111"],
    "4": ["101", "101", "111", "001", "001"], "8": ["111", "101", "111", "101", "111"]
}
const rgb = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16))
function pixel(u, v) { // u, v on a 24x24 grid
    if (u < 2 || v < 2 || u >= 22 || v >= 22) return rgb("#7869c4")
    const digits = [["2", 7, 5], ["0", 13, 5], ["4", 7, 13], ["8", 13, 13]]
    for (const [d, x, y] of digits) {
        const col = Math.floor((u - x) / 1.34), row = Math.floor((v - y) / 1.2)
        if (col >= 0 && col < 3 && row >= 0 && row < 5 && DIGITS[d][row][col] === "1") return rgb("#eeee77")
    }
    return rgb("#40318d")
}
const table = Array.from({ length: 256 }, (_, n) => {
    for (let k = 0; k < 8; k++) n = n & 1 ? 0xedb88320 ^ (n >>> 1) : n >>> 1
    return n >>> 0
})
function chunk(type, data) {
    const body = Buffer.concat([Buffer.from(type), data])
    let c = 0xffffffff
    for (const byte of body) c = table[(c ^ byte) & 0xff] ^ (c >>> 8)
    const out = Buffer.alloc(body.length + 8)
    out.writeUInt32BE(data.length, 0); body.copy(out, 4)
    out.writeUInt32BE((c ^ 0xffffffff) >>> 0, body.length + 4)
    return out
}
for (const size of [86, 108, 128, 172]) {
    const raw = Buffer.alloc(size * (size * 3 + 1))
    for (let y = 0; y < size; y++)
        for (let x = 0; x < size; x++)
            raw.set(pixel(x * 24 / size, y * 24 / size), y * (size * 3 + 1) + 1 + x * 3)
    const header = Buffer.alloc(13)
    header.writeUInt32BE(size, 0); header.writeUInt32BE(size, 4); header[8] = 8; header[9] = 2
    fs.writeFileSync(path.join(root, "icons", size + ".png"), Buffer.concat([
        Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk("IHDR", header),
        chunk("IDAT", zlib.deflateSync(raw)), chunk("IEND", Buffer.alloc(0))]))
}
