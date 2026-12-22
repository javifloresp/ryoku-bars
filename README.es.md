<div align="center">

<img src="docs/media/portada.png" alt="ryoku-bars. Barras que cuelgan del borde. La Gran Ola de Hokusai, grabada en hueso sobre negro" width="100%" />

<br />

[English](README.md) &middot; **Español**

**波** &middot; *Nami* es ola en japonés, y es la primera barra de aquí.<br />
En este repo guardo las barras que hago para [Ryoku](https://github.com/Ryoku-dev/ryoku), cada una en su carpeta.

<kbd>[Barras](#-las-barras)</kbd> &middot; <kbd>[Instalar](#-instalar)</kbd> &middot; <kbd>[Comandos](#-comandos)</kbd> &middot; <kbd>[Ajustes](#-ajustes)</kbd> &middot; <kbd>[Qué toca](#-qué-toca)</kbd>

</div>

<img src="nami/screenshots/bar.png" alt="Nami: tres islas oscuras que cuelgan del borde de arriba, con barras de audio entre ellas" width="100%" />

<table>
  <tr>
    <td width="33%" valign="top"><img src="docs/media/music.png" alt="El panel de música: carátula, avance, onda en vivo, controles y volumen" width="100%" /><br /><sub><b>Música.</b> Carátula, avance, una onda en vivo, controles y volumen.</sub></td>
    <td width="33%" valign="top"><img src="docs/media/calendar.png" alt="El panel del calendario: el mes y cinco días de clima" width="100%" /><br /><sub><b>Calendario.</b> El mes, y el clima de los próximos días.</sub></td>
    <td width="33%" valign="top"><img src="docs/media/system.png" alt="El panel del sistema: procesador, memoria, gráfica y discos" width="100%" /><br /><sub><b>Sistema.</b> Procesador, memoria, gráfica y cada disco.</sub></td>
  </tr>
</table>

## // Las barras

| Barra | | Estado |
|---|---|---|
| [**Nami**](nami/) 波 | Tres islas que cuelgan del borde de arriba | En uso diario en Hyprland, Ryoku 2.0.7 |

**Nami** deja casi vacío el borde de arriba. Haz clic en una isla y su panel crece desde ella.

- **Izquierda.** Los escritorios, como puntos que se estiran.
- **Centro.** La hora, lo que suena y el consumo de Claude.
- **Derecha.** Clima, Bluetooth, actualizaciones, procesador, gráfica, discos, red, volumen y notificaciones.
- **En medio.** Barras de audio que se mueven con lo que suena y se aclaran u oscurecen según el fondo.

## // Instalar

Necesitas Ryoku 2.0 o posterior con Hyprland.

```sh
git clone https://github.com/javifloresp/ryoku-bars
cd ryoku-bars/nami
ryostore test .
ryoku-shell barstyle nami
```

Para volver: `ryoku-shell barstyle <nombre>`. Para actualizar: `git pull` y otra vez `ryostore test .`.

## // Comandos

Puedes ponerlos en un atajo de teclado.

| | |
|---|---|
| Abrir o cerrar un panel | `ryoku-shell ipc call nami panel music` |
| Volver a abrir la captura de audio | `ryoku-shell ipc call nami reopenAudio` |
| Ver qué les llega a las barras de audio | `ryoku-shell ipc call nami audioState` |

Los paneles son `music`, `calendar`, `ai`, `sys`, `quick`, `bt` y `notifs`.

Si las barras de audio se quedan planas con música, Nami vuelve a abrir la captura sola a los 8 segundos.

## // Ajustes

En Ryoku Settings → Desktop → Subshell settings → Nami: tamaño y redondez de las islas, opacidad, velocidad y rebote,
las barras de audio, y qué muestra cada isla.

## // Qué toca

- Captura con `grim` la franja detrás de la barra para elegir el color de las barras de audio. La imagen no se guarda.
- Lee los discos con `lsblk`, y los monta o desmonta con `udisksctl` cuando lo pides.
- Muestra y descarta notificaciones, y cambia volumen, red y Bluetooth.
- El consumo de Claude solo sale con el plugin `claude-uso`, que no viene incluido.

## // Arte y licencia

El código es [GPL-3.0](LICENSE). La portada sale de
[*La gran ola de Kanagawa*](https://www.metmuseum.org/art/collection/search/45434) de Hokusai, de dominio público, del
Metropolitan Museum of Art. Las tipografías son Fraunces y JetBrainsMono Nerd Font, bajo la OFL.

Las islas de Nami le deben mucho a zenith-shell y a end4-pC; el código es propio.
