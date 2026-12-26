# Shoji 障子

A dark frame along the top edge with the modules as panes, and a lattice between them that lights up with the music, for [Ryoku](https://github.com/Ryoku-dev/ryoku). The interface is in Spanish.

- **The lattice is the sound.** Its small panes light up from the clock outwards, the bass first. In silence they go dark, and nothing is redrawn.
- **The time** is on a sheet of lit paper, with the day and the weather. Press it for the calendar.
- **Every window comes down closed**, and then its paper doors slide open.
- **Left.** Launcher, workspaces and the song.
- **Right.** Tray, Tsuba's agents, processor, graphics card, disk, Claude usage, volume, network, Bluetooth, updates and notices.

## The launcher, the notices and the volume

- **The launcher** is one more window, with the search and its results as panes: apps, windows, files, actions and sums, through Ryoku's own search. Tab goes down to what the chosen row can do.
- **A notice is a small window on the right.** The row of panes at its foot goes dark one by one during its six seconds, the pointer stops it, and at the end its doors close. An urgent one, such as an agent waiting for you, keeps its light and stays on top. At most three others show at once.
- **The volume, the microphone and the brightness** light up a small lattice, five per cent in each pane.
- **Shoji Papel** is a colour scheme for the whole desktop: dark wood and warm paper. Pick it in Ryoku Settings → Appearance → Style → Colours → Fixed palette.

## Install

```sh
cd ryoku-bars/shoji
ryostore test .
ryoku-shell barstyle shoji
```

To put on the launcher, the notices and the volume too: `ryoku-shell shells apply shoji shoji-default`.

## Commands

| | |
|---|---|
| Open or close a window | `ryoku-shell ipc call shoji panel music` |
| Reopen the audio capture | `ryoku-shell ipc call shoji reopenAudio` |
| See what the lattice is getting | `ryoku-shell ipc call shoji audioState` |

The windows are `music`, `calendar`, `ai`, `sys`, `tsuba` and `notifs`.

## Settings

Ryoku Settings → Desktop → Subshell settings → Shoji, or right-click 力: the paper (the wallpaper's colour, washi or a lantern), speed, whether the lattice follows the sound and how strongly, and what the bar shows.

After changing `lattice.frag` or `doors.frag`, compile it again:

```sh
/usr/lib/qt6/bin/qsb --glsl "100 es,120,150,300 es" --hlsl 50 --msl 12 -o doors.frag.qsb doors.frag
```

## License

The code is GPL-3.0.
