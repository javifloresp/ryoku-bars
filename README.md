<div align="center">

<img src="docs/media/cover.png" alt="ryoku-bars. Bars that hang from the edge. Hokusai's Great Wave, engraved in bone on black" width="100%" />

<br />

**English** &middot; [Español](README.es.md)

**波** &middot; *Nami* is Japanese for wave, and the first bar here.<br />
This is where I keep the bars I make for [Ryoku](https://github.com/Ryoku-dev/ryoku), one folder each.

<kbd>[Bars](#-the-bars)</kbd> &middot; <kbd>[Install](#-install)</kbd> &middot; <kbd>[Commands](#-commands)</kbd> &middot; <kbd>[Settings](#-settings)</kbd> &middot; <kbd>[What it touches](#-what-it-touches)</kbd>

</div>

<img src="nami/screenshots/bar.png" alt="Nami: three dark islands hanging from the top edge, with audio bars between them" width="100%" />

<table>
  <tr>
    <td width="33%" valign="top"><img src="docs/media/music.png" alt="The music panel: cover, progress, live wave, controls and volume" width="100%" /><br /><sub><b>Music.</b> Cover, progress, a live wave, controls and volume.</sub></td>
    <td width="33%" valign="top"><img src="docs/media/calendar.png" alt="The calendar panel: the month and five days of weather" width="100%" /><br /><sub><b>Calendar.</b> The month, and the weather for the next days.</sub></td>
    <td width="33%" valign="top"><img src="docs/media/system.png" alt="The system panel: processor, memory, graphics card and disks" width="100%" /><br /><sub><b>System.</b> Processor, memory, graphics card and every disk.</sub></td>
  </tr>
</table>

## // The bars

| Bar | | Status |
|---|---|---|
| [**Nami**](nami/) 波 | Three islands hanging from the top edge | In daily use on Hyprland, Ryoku 2.0.7 |
| [**Kizami**](kizami/) 刻み | Three beams held by stepped joints, over a ruler that follows the sound | New, on Hyprland, Ryoku 2.0.7 |

**Nami** keeps the top of the screen almost empty. Click an island and its panel grows out of it.

- **Left.** Workspaces as dots that stretch.
- **Center.** The time, what is playing, and Claude usage.
- **Right.** Weather, Bluetooth, updates, processor, graphics card, disks, network, volume and notifications.
- **In between.** Audio bars that move with whatever is playing and turn light or dark with the wallpaper.

<img src="docs/media/kizami-bar.png" alt="Kizami: three dark beams, the middle one raised, joined by zigzag cuts with a key in each" width="100%" />

<table>
  <tr>
    <td width="50%" valign="top"><img src="docs/media/kizami-music.png" alt="Kizami's music window, stepped like the bar" width="100%" /></td>
    <td width="50%" valign="top"><img src="docs/media/kizami-calendar.png" alt="Kizami's calendar window, with the month and the weather" width="100%" /></td>
  </tr>
</table>

**Kizami** is cut like Japanese joinery and drawn in the style you chose in Ryoku. The window of each module unfolds below it.

- **Left.** Launcher, numbered workspaces and the song.
- **Middle.** Time, date and weather.
- **Right.** Tray, Bluetooth, updates, Tsuba's agents, Claude usage, processor, graphics card, disk, network, volume and notifications.
- **Along the edge.** A ruler that rises with the sound and lights up under the open window.
- **Yours to arrange.** Drag the modules to another place or to the other side.

Both interfaces are in Spanish.

## // Install

You need Ryoku 2.0 or later on Hyprland.

```sh
git clone https://github.com/javifloresp/ryoku-bars
cd ryoku-bars/nami
ryostore test .
ryoku-shell barstyle nami
```

For Kizami, use `kizami` instead of `nami` in the last three lines.

To go back: `ryoku-shell barstyle <name>`. To update: `git pull` and `ryostore test .` again.

## // Commands

They can go on a keybind.

| | |
|---|---|
| Open or close a panel | `ryoku-shell ipc call nami panel music` |
| Reopen the audio capture | `ryoku-shell ipc call nami reopenAudio` |
| See what the audio bars are getting | `ryoku-shell ipc call nami audioState` |

The panels are `music`, `calendar`, `ai`, `sys`, `quick`, `bt` and `notifs`.

If the audio bars stay flat while music plays, Nami reopens the capture by itself after 8 seconds.

Kizami has the same three commands, with `kizami` instead of `nami`. Its panels are `music`, `calendar`, `ai`, `sys` and `notifs`.

## // Settings

In Ryoku Settings → Desktop → Subshell settings → Nami: size and roundness of the islands, opacity, speed and bounce,
the audio bars, and what each island shows.

In Subshell settings → Kizami: width, opacity, speed, the ruler, what the bar shows, and the switch to move the modules.

## // What it touches

- Nami captures the strip behind the bar with `grim` to choose the audio bars' color. The picture is never saved.
- They read the disks with `lsblk`, and mount them with `udisksctl` when you ask. Nami also unmounts them.
- They show and dismiss notifications, and change the volume. Nami also changes the network and Bluetooth.
- Claude usage only shows up with the `claude-uso` plugin, which is not included.

## // Art and license

The code is [GPL-3.0](LICENSE). The cover comes from Hokusai's
[*Under the Wave off Kanagawa*](https://www.metmuseum.org/art/collection/search/45434), in the public domain, from the
Metropolitan Museum of Art. The typefaces are Fraunces and JetBrainsMono Nerd Font, under the OFL.

Nami's islands owe a lot to zenith-shell and end4-pC; the code is its own.
