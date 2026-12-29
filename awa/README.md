# Awa 泡

Three loose pills at the top of the screen; the one in the middle grows like a bubble into a window, for [Ryoku](https://github.com/Ryoku-dev/ryoku). The interface is in Spanish.

- **Left.** Workspaces with the icons of their apps. Press an icon again to go to that app's next window.
- **Middle.** The time, the date and the song. Press it to open the island.
- **Right.** Processor, graphics card and memory, Claude usage, Tsuba's agents, weather, network, Bluetooth, volume and notices. Each one opens its section.
- **Eight sections:** home, music, Tsuba, Claude, system, notices, network and control center. Tab and Shift+Tab go from one to the next, and the foot shows the keys that work in each.
- **Change your mind halfway.** Everything moves on springs that keep their speed, so opening, changing and closing bend instead of starting over.
- **Closed and in silence** it only redraws when a reading changes.

## The launcher, the notices and the volume

They come out of the island too, with the same movement.

- **The launcher** uses Ryoku's own search. Tab goes down to what the chosen row can do, and `>` lists what the desktop can do. Under another bar it opens a window of its own.
- **A notice** stretches the pill. Its line runs out in six seconds and the pointer stops it. One that waits for you, such as an agent with a question, stays on top until you answer. With the island open, it comes out below.
- **The volume, the microphone and the brightness** take the pill for a moment.
- **Awa Espuma** is a colour scheme for the whole desktop: dark water and foam. Pick it in Ryoku Settings → Appearance → Style → Colours → Fixed palette.

Awa draws the notices and the levels itself. If you choose another style for them in Ryoku Settings, that one is used and the island stays quiet. They are part of the bar, so they cannot be used under another one.

## Install

```sh
cd ryoku-bars/awa
ryostore test .
ryoku-shell shells apply awa awa-default
```

## Commands

`ryoku-shell ipc call awa panel music` opens or closes a section: `home`, `music`, `tsuba`, `claude`, `system`, `notices`, `net` or `center`.

## Settings

Ryoku Settings → Desktop → Subshell settings → Awa: colour (the wallpaper's or a night blue), speed, the bounce, the size of the pills, a 24-hour clock and what the pills show.

On a narrow screen the right pill makes room by itself: first the weather goes, then the words, Bluetooth and last the figures.

## Credits

The idea of one island for everything comes from Onogoro, the shell of [Kazahana](https://neshhari.github.io/Kazahana/); the code is its own.

## License

The code is GPL-3.0.
