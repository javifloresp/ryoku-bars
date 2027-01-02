# Waku 枠

A thin frame around the screen whose left side is the bar, for [Ryoku](https://github.com/Ryoku-dev/ryoku). The interface is in Spanish.

- **Top.** Launcher, workspaces as dots and the open apps. Press an app again to go to its next window.
- **Bottom.** Processor, graphics card and memory, Claude usage, Tsuba's agents, the time, network, Bluetooth, sound, battery, notices and power.
- **Every window comes out of the bar** as part of the same frame.
- **The dashboard** comes down when the pointer rests on the middle of the top border: weather, time, month, machine and music, with tabs for the music, the performance and the forecast. The cover in the bar opens it on the music; right-click it to pause.
- **Leaving** is on the right side.
- **The launcher** rises from the bottom, and `>` lists what the desktop can do, and **the control center** comes out of the right side.
- **The notices, the volume and a palette** («Waku Noche») come with it.
- **The wheel over the speaker** changes the volume, and a right click mutes it. Restarting, shutting down and logging out ask for a second press.
- **Send to.** If you have a program of your own at `~/.local/bin/envio`, the sound window also sends the sound to other places with it. It is not included, and without it nothing is shown.

## Install

```sh
cd ryoku-bars/waku
ryostore test .
ryoku-shell shells apply waku waku-default
```

For the palette: Ryoku Settings → Appearance → Style → Colours → Fixed palette → Waku Noche.

## Commands

`ryoku-shell ipc call waku panel calendar` opens or closes a window: `calendar`, `sound`, `net`, `bt`, `notifs`, `power`, `ai`, `tsuba`, `center`, `dash`, `music`, `perf` or `weather`.

`ryoku-shell ipc call waku slack`, or `>slack` in the launcher, copies a Slack theme with the colours of the moment. Paste it in Slack → Preferences → Appearance → Custom theme → Import theme.

## Settings

Ryoku Settings → Desktop → Subshell settings → Waku, or right-click the logo: colour (night blue or the wallpaper's), the width of the bar and the border, the inner corners, speed, a 24-hour clock and what the bar shows.

## Credits

The layout takes after [Caelestia](https://github.com/caelestia-dots/shell); the code is its own.

## License

The code is GPL-3.0.
