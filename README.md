# C64 2048 for Sailfish OS


| C64 blue | Green phosphor |
| --- | --- |
| ![C64 blue](docs/c64-blue.png) | ![Green phosphor](docs/green-phosphor.png) |
2048 with an 8-bit home computer look, made for the Commodore Callback 8020.

## Install on the phone

Download the `.noarch.rpm` from [Releases](https://github.com/Myrcurial/harbour-2048-c64/releases).

1. Settings -> Untrusted software -> allow.
2. Copy the `.noarch.rpm` to the phone and open it.

## Keys

| Key | Does |
| --- | --- |
| D-pad, or 5 / 7 / 8 / 9 | move up / left / down / right |
| 1 | undo one move |
| 2, then 2 again | new game |
| 3 | switch between C64 blue and green phosphor |
| # | sound on or off |
| OK | dismiss the win or game over message |

## Develop

- `./build.sh` builds the RPM into `dist/` (needs `rpmbuild`)
- `./tests/run.sh` checks the game rules and the keys (node and Qt 5)
- `node tools/make-assets.js` regenerates sounds and icons

## License

[MIT](LICENSE). The bundled Press Start 2P font is under the SIL Open Font License, see [qml/fonts/OFL.txt](qml/fonts/OFL.txt).

When the version changes, update both the spec and `X-CallRack-Version` in the desktop file (version-release, e.g. 1.0.1-1).
