# Tsuki 月

A black hole in the middle of the top edge, with the modules in islands at each side, for [Ryoku](https://github.com/Ryoku-dev/ryoku). The interface is in Spanish.

- **The disc is the sound.** It turns and lights up with the beat. In silence it stops, and nothing is redrawn.
- **The time** lives in the shadow of the hole. Press it for the calendar and the weather.
- **Every window opens inside the hole**, which grows until the page fits.
- **Left.** Launcher, workspaces, the song and Tsuba's agents.
- **Right.** Tray, processor, graphics card, disk, Claude usage, weather, volume, network, Bluetooth, updates and notices.

## The launcher, the notices and the volume

- **The launcher.** The hole grows with the search inside: apps, windows, files, actions and sums, through Ryoku's own search. Tab goes down to what the chosen row can do. Under another bar, a hole of its own opens at the top edge.
- **A notice is a dark island on the right.** Its ring of light is the six seconds it has left, the pointer stops it, and at the end the hole swallows the island. An urgent one, such as an agent waiting for you, keeps its ring whole and stays on top. At most three others show at once.
- **The volume, the microphone and the brightness** fill the ring of a small hole.
- **Tsuki Luna** is a colour scheme for the whole desktop: black and moonlight. Pick it in Ryoku Settings → Appearance → Style → Colours → Fixed palette.

## Install

```sh
cd ryoku-bars/tsuki
ryostore test .
ryoku-shell barstyle tsuki
```

To put on the launcher, the notices and the volume too: `ryoku-shell shells apply tsuki tsuki-default`.

## Commands

| | |
|---|---|
| Open or close a window | `ryoku-shell ipc call tsuki panel music` |
| Reopen the audio capture | `ryoku-shell ipc call tsuki reopenAudio` |
| See what the disc is getting | `ryoku-shell ipc call tsuki audioState` |

The windows are `music`, `calendar`, `ai`, `sys`, `tsuba` and `notifs`.

## Settings

Ryoku Settings → Desktop → Subshell settings → Tsuki, or right-click 力: the colour of the disc (the wallpaper's, fire or moon), speed, whether it turns with the sound and how strongly, and what the bar shows.

After changing `hole.frag`, compile it again:

```sh
/usr/lib/qt6/bin/qsb --glsl "100 es,120,150,300 es" --hlsl 50 --msl 12 -o hole.frag.qsb hole.frag
```

## License

The code is GPL-3.0.
