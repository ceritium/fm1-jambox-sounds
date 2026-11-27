# Jambox FM-1 with sounds built in

[Jambox FM-1](https://github.com/RayDNoper/fm1-jambox) 0.8.1 for the M-VAVE FM-1, with 64 DX7 sounds built into
the firmware, picked from the device itself: no computer or editor needed.

![The Play page: Marimba on the strings, Organo on the chord](media/play.png)

## Install

Open **<https://ceritium.github.io/fm1-jambox-sounds/>** in Chrome or Edge, connect the FM-1 by USB and press
**Install** next to *Jambox 0.8.1-sounds1*. The same page puts Jambox 0.8.1 as published back. The package is
also attached to each [release](https://github.com/ceritium/fm1-jambox-sounds/releases).

## Use

On the Play page (HOME):

- **KNOB 1 (Sound)** picks the strings' sound, **KNOB 2 (Chord snd)** the chord's. The knob shows its number; the
  name shows beside the chord, the strings' in orange and the chord's in green.
- **OM** is Jambox's own sound: the Omnichord-style harp for the strings, the organ for the chord.
- Patches loaded with Jambox's editor (DX7 tab) still work: they come first, as **U1** to **U32**.
- **Voice 1** and **Voice 2**, the levels of the two OM harps, move to Setup 2 (GLO twice).

Everything else is Jambox 0.8.1 as published.

## The sounds

From the SynprezFM cartridges that ship with [Dexed](https://github.com/asb2m10/dexed) (compiled by Jean-Marc
Desprez), named in Spanish without accents (the FM-1's font has none), their levels evened out in Jambox's host
simulator.

1. Instruments: Piano, Piano 2, Piano elec, Honky-tonk, Clavecin, Celesta, Caja music, Marimba, Vibrafono, Xilofono, Metalofono, Kalimba, Steel drum, Campanas, Campanitas, Cristal, Arpa, Arpa celta, Guitarra, Guitarra 2, Banjo, Sitar, Koto, Pizzicato, Organo, Organo 2, Acordeon, Violines, Coro, Flauta, Flauta pan, Trompeta.
2. More instruments, synths and fun sounds: Clarinete, Saxofon, Armonica, Gaita, Violin, Chelo, Oboe, Tuba, Trompa, Silbido, Gamelan, Tronco, Sinte 1, Sinte 2, Sinte 3, Sinte 4, Videojuego, Hadas, Brillos, Estrellas, Cielo, Angeles, Gatito, Tiovivo, Pajaros, Elefante, Risas, Helicopter, Laser, Marcianos, Reloj, Timbre.

`sounds/instrumentos-ninos.syx` and `sounds/sonidos-magicos.syx` are the same 64 sounds as two banks for the
published Jambox's editor.

## Also: GUIDE

The editor's SysEx gets one more command, GUIDE (16): `F0 7D 46 4F 10 page F7` answers
`page pages sig×4 text`, the screen's parts as lines of `id x y w h arg`, so an app can explain what the screen
shows. Page 0 takes the screen as it is now; the signature changes when the screen does.

## Build

```sh
python3 sounds/make_bank.py   # sounds/jx_factory.h and the two banks, from Dexed's cartridges
sh build.sh                   # build/jambox-0.8.1-sounds1.fwsc
sh site.sh                    # docs/, the install page
```

`build.sh` fetches Jambox 0.8.1, applies `patch.sh` and builds it as Jambox's
[BUILDING.md](https://github.com/RayDNoper/fm1-jambox/blob/main/BUILDING.md) says (Docker, its toolchain, the AC79
SDK), with Python's Pillow and libraqm for the font.

## License

GPL-3.0-only, as Jambox (see `LICENSE` and Jambox's
[LICENSING.md](https://github.com/RayDNoper/fm1-jambox/blob/main/LICENSING.md)). The install page is Jambox's
firmware switcher.
