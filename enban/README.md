# Enban 円盤

A record on the desktop that turns with your music and becomes a window, for [Ryoku](https://github.com/Ryoku-dev/ryoku). The interface is in Spanish.

- **The strip along the top.** Workspaces with the icons of their apps and the song on the left, the time in the middle, and on the right the machine, Claude, Tsuba, the weather, the volume, Bluetooth, the network, the notices, the wallpapers and the way out. Press one to open its section. When they do not all fit, the least important go first.
- **The record.** It lies on the desktop, under your windows, with the cover of what plays. It turns with the music and its rays follow the sound. Press it and it becomes the music window; close the window and it goes back to its place.
- **One window for everything.** From one section to another it does not close and open: it travels there and changes size, and the record leaves it on the way.
- **Water at the sides of the dock.** Low waves follow the sound under your windows, and presses go through them. They make room for the dock while it is up, and meet in the middle when it hides.
- **Change your mind halfway.** Everything moves on springs that keep their speed, so opening, changing and closing bend instead of starting over.
- **In silence nothing is drawn.** Paused, or with nobody looking, it only redraws when a reading changes. With reduced motion on in Ryoku nothing turns or bounces.

## The sections

- **Music:** the cover, the progress, the controls, the volume and a ten-band equalizer with eight presets. Choose one and a bolt crosses the bands, which jump as it goes by.
- **The day:** the month, with the next twelve hours of weather in orbit around the clock.
- **The machine:** the processor and the graphics card with how they have been doing, the memory, the network, the disks and who holds the memory.
- **Claude:** the limits of the plan and when they start again, what it would cost at API prices, day by day and by model. It reads the «Consumo de Claude» plugin; without it, its sign does not show.
- **Tsuba:** which agents wait for you, which work and on what, and which finished; press one to go to its pane. Its sign shows once Tsuba has been opened.
- **The notices:** the history, to remove one or all of them, and do not disturb. It comes out of the bell in the bar.
- **The network:** the connection in the middle and what is known of it around it; the Bluetooth devices that are connected, on the other side. It only shows them: it does not connect or disconnect anything.
- **The wallpapers:** the ones Ryogami keeps, as a row of leaning cards with the middle one open. Only photos, only videos, or one of eight colours; the die puts any of them. The window stays open, and the colours of the bar turn to the new ones.
- **The way out:** lock and sleep with one press; to log out, restart or shut down, hold it until its ring is full.

Tab and Shift+Tab go from one to the next, in the order of the bar, and Esc closes. In the music, Space pauses, the left and right arrows change the song, and up and down the volume. In the day, left and right change the month and Home goes back to today. In the network, they go between the network and Bluetooth. In the wallpapers, left and right go along the row and Enter puts the one in the middle.

The equalizer is Ryoku's own, `ryoku-eq`, so it changes the sound of the whole computer, and stays as you left it if you change bars.

## On the signs of the bar

The wheel over the volume changes it and the right button mutes it. The right button also turns Bluetooth on and off, sets do not disturb on the bell, opens the network settings on the network, brings Tsuba to the front on its mark, and puts any wallpaper on theirs. The weather opens the day, the volume the music, and Bluetooth its side of the network.

## Notices, volume and brightness

Notices arrive at the top right and move over as others come and go; the pointer over them stops the clock, and one that waits for an answer shows its whole question. The volume, the microphone and the brightness show for a moment under the time.

## The launcher

It comes up from the lower edge, with the search at its foot. It finds and opens apps, does sums, and `>` lists the commands of the desktop. Tab goes down to what the chosen row can do: another window, going to one that is open, or closing the app by force, which asks for a second press.

## Install

```sh
cd ryoku-bars/enban
ryostore test .
ryoku-shell shells apply enban enban-default
```

## Commands

`ryoku-shell ipc call enban panel music` opens or closes a section: `music`, `day`, `system`, `claude`, `tsuba`, `net`, `notices`, `walls` or `power`.

## Settings

Ryoku Settings → Desktop → Subshell settings → Enban: colour (the wallpaper's or a night blue), speed, the bounce, a 24-hour clock, the icons in the workspaces, each of the signs at the right, the folder of the Claude account to read, the size of the record and where it lies, and the water beside the dock.

The record always stays whole on the screen: if the place you choose does not fit, it stops at the nearest one that does. With several screens, the smallest one decides.

## Shaders

If you change `bolt.frag`, `card.frag`, `thread.frag` or `waves.frag`, compile it again:

```sh
/usr/lib/qt6/bin/qsb --glsl "100 es,120,150,300 es" --hlsl 50 --msl 12 -o waves.frag.qsb waves.frag
```

## Credits

The idea of a record that becomes a window, and of one window that travels, comes from [Serpantinum](https://github.com/ilyamiro/serpantinum) by ilyamiro; the code is its own.

## License

The code is GPL-3.0.
