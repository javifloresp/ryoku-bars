# Nami

![Nami](screenshots/bar.png)

A bar for [Ryoku](https://github.com/Ryoku-dev/ryoku) made of three islands hanging from the top edge. Click one and its panel grows out of it. The interface is in Spanish.

## What's in it

- **Left:** workspaces as dots that stretch.
- **Center:** time, music and Claude usage. Opens the calendar with the weather, and the music panel.
- **Right:** weather, Bluetooth, updates, CPU, GPU, disks, network, volume and notifications. Opens quick settings.
- **Between the islands:** audio bars that move with whatever is playing and pick their color from the wallpaper.

Everything can be changed in Ryoku Settings › Desktop › Subshell settings › Nami.

## Install

Needs Ryoku 2.0 on Hyprland. From this folder:

```sh
ryostore test .
ryoku-shell barstyle nami
```

To go back to another bar: `ryoku-shell barstyle <name>`.

## What it touches

- Captures the strip behind the bar (`grim`) to pick the audio bars' color. The picture is never saved.
- Reads disks with `lsblk`, and mounts or unmounts them with `udisksctl` when you ask.
- Shows and dismisses notifications, and changes volume, network and Bluetooth.
- Claude usage only shows up if you have the `claude-uso` plugin, which is not included.

## If the audio bars stop moving

Nami reopens the capture by itself after 8 seconds. By hand: `ryoku-shell ipc call nami reopenAudio`.

## Credits

Own code, inspired by zenith-shell's islands and end4-pC's bar.

GPL-3.0-or-later · Javier Flores
