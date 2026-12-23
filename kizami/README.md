# Kizami 刻み

*Kizami* is Japanese for a notch cut by hand. Three beams near the top edge, the middle one raised, held by stepped joints from Japanese carpentry (*kama*) with a key in each. It is drawn in the style you chose in Ryoku, with a ruler along its lower edge.

## What it does

- The ruler rises with whatever is playing, lights up under the open window and turns amber under the processor or Claude when they reach their limit.
- **Left.** Launcher, numbered workspaces and the song.
- **Middle.** Time, date and weather.
- **Right.** Tray, Bluetooth, updates, Tsuba's agents, Claude usage, processor, graphics, disk, network, volume and notifications.

## How you use it

Press the song, the clock, Tsuba, Claude, the system or the bell and its window unfolds below. Wheel over the volume to change it, press it to mute. Right click on 力, or press the seal, for the settings. To move the modules, turn on "Acomodar los módulos" there and drag them along the bar.

```sh
ryostore test .
ryoku-shell barstyle kizami
```

## Why install it

It follows Ryoku's four styles, light and dark, and it draws nothing while nothing changes.

## Notes

Tsuba's agents show up only if Tsuba is installed and leaves `agentes/ahora.json` in its state folder. Claude usage needs the `claude-uso` plugin, which is not included. The plugin picks the most recent account; set its folder in Kizami's settings to keep one. The quick settings and Bluetooth windows are not here yet.

Code under GPL-3.0-or-later.
