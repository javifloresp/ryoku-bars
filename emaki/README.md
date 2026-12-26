# Emaki 絵巻

A black sheet of paper that comes out of the top edge and burns with the music, for [Ryoku](https://github.com/Ryoku-dev/ryoku). The interface is in Spanish.

- **The fire is the sound.** Louder parts eat more paper, glow more and drop sparks. In silence it stops, and nothing is redrawn.
- **Every window is the same sheet**, which comes further down under the module you press.
- **Written in ink.** Each module is a kanji with its name: 曲 music, 鍔 Tsuba, 算 processor, 画 graphics card, 蔵 disk, 智 Claude, 音 volume, 空 weather, 網 network, 歯 Bluetooth, 新 updates, 報 notices.
- **The time** sits inside an ensō, a circle in one brush stroke.

## The launcher and the colours

- **The launcher is the same sheet.** It comes further down with the search written on it: apps, windows, files, actions and sums, through Ryoku's own search. The chosen row is one flat brush stroke and gets its colours back; the rest stay in ink. Under another bar, a sheet of its own comes out of the top edge. Pick it in Ryoku Settings → App launcher → Emaki.
- **Emaki Tinta** is a colour scheme for the whole desktop: black, bone and the red of the seal. Pick it in Ryoku Settings → Appearance → Style → Colours → Fixed palette.

## The notices and the volume

- **A notice is a sheet that comes down on the right.** Its lower edge burns for the six seconds it has left, the pointer stops the fire, and at the end the whole sheet goes. An urgent one, such as an agent waiting for you, has the red seal, stays on top and does not burn. At most three others show at once.
- **The volume, the microphone and the brightness** paint an ensō up to the level: 音, 声, 光, and 黙 when muted.
- Pick them in `shell.json` (`designs.notification`: `emaki-notification`, `designs.osd`: `emaki-osd`); `ryoku` brings Ryoku's own back. **Los avisos y el volumen se queman** in the settings turns their fire off.

## Install

```sh
cd ryoku-bars/emaki
ryostore test .
ryoku-shell barstyle emaki
```

It uses Noto Serif CJK JP for the text (`noto-fonts-cjk` on Arch).

## Commands

| | |
|---|---|
| Open or close a window | `ryoku-shell ipc call emaki panel music` |
| Reopen the audio capture | `ryoku-shell ipc call emaki reopenAudio` |
| See what the fire is getting | `ryoku-shell ipc call emaki audioState` |

The windows are `music`, `calendar`, `ai`, `sys`, `tsuba` and `notifs`.

## Settings

Ryoku Settings → Desktop → Subshell settings → Emaki, or right-click the 力 seal: paper (burnt, light or the wallpaper's colours), whether the sheet reaches both sides of the screen, speed, the fire and how strong it is, and what the bar shows.

After changing `paper.frag`, `burn.frag` or `ring.frag`, compile it again:

```sh
/usr/lib/qt6/bin/qsb --glsl "100 es,120,150,300 es" --hlsl 50 --msl 12 -o paper.frag.qsb paper.frag
```

## Credits and license

The code is GPL-3.0. The kanji are a subset of [Yuji Boku](https://github.com/Kinutafontfactory/Yuji), under the OFL (`yuji-boku-OFL.txt`). The first idea came from the centre notch of [Ax-Shell](https://github.com/Axenide/Ax-Shell); the code is its own.
