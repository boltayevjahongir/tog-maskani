# Tog' Maskani — Mountain Retreat: Restoration

A cozy first-person restoration game: you walk up to an abandoned mountain estate and bring it back to life — cut the fallen pine,
blow the leaves off the trail, clear the thicket at the gate, pressure-wash the moss and get the old fountain running again.
No timer, no combat, no way to lose. Just walking around is meant to be restful; doing the work is twice as good.

Built with **Godot 4.8** (Forward+). Open source — see [License](#license).

![Mountain view](screenshots/manzara.jpg)

| | |
|---|---|
| ![Pressure washing](screenshots/v1_mox_yuvish.jpg) | ![Chainsaw](screenshots/v1_arra.jpg) |
| ![From-above camera](screenshots/v1_tepadan_suv.jpg) | ![Map](screenshots/v1_xarita.jpg) |

## Status

Early version (v1): free walking over a 480 × 480 m mountainside, day–night cycle, map, and the tasks of the first two zones
(trail and gate, central courtyard and fountain). Zones 3–5, tool upgrades, weather, wildlife, photo mode and co-op from the
[design document](manba/GDD.md) are not built yet. **The interface is in Uzbek for now.**

## Download and play

Ready builds for Windows, macOS and Linux are published on the [Releases](../../releases) page: unzip and run.
If the page is still empty, the first build is being prepared — use [Run from source](#run-from-source) meanwhile.

- **macOS:** the app is not notarized by Apple. The first time, right-click the app → **Open** → **Open**.
  If macOS says it is damaged, run `xattr -dr com.apple.quarantine "Tog' Maskani.app"` in Terminal.
- **Windows:** SmartScreen may warn about an unknown publisher: **More info** → **Run anyway**.
- A graphics card with Vulkan (or Metal on Mac / Direct3D 12 on Windows) is required.

## Run from source

1. Install [Godot 4.8](https://godotengine.org/download) (standard version, not .NET).
2. Clone and import (the first import unpacks the models and takes several minutes):

       git clone https://github.com/boltayevjahongir/tog-maskani.git
       cd tog-maskani
       godot --headless --path . --import
       godot --path .

   Or open the folder in the Godot editor and press **F5**.

## Controls

| Key | Action |
|---|---|
| W A S D | walk |
| Shift | run |
| Space | jump |
| Mouse | look around |
| Left button (hold) | use the tool in hand |
| 1–5 or wheel | pick a tool: hands, machete, chainsaw, leaf blower, pressure washer |
| E | take / put / open the valve / sit on a bench |
| M | full map |
| V | camera: from the eyes / from above |
| T | speed up time |
| G | graphics quality |
| H | help |
| Esc | pause |

Start at the workshop at the bottom of the trail and press **E** to take the tools.

## Contributing — every change is a branch

`main` is protected: **nobody pushes to it directly.** Whoever changes anything uploads it as a **branch** and opens a pull request.
The full rules are in [CONTRIBUTING.md](CONTRIBUTING.md).

## How it is made

Code, shaders and procedural meshes are written by hand (with an AI coding assistant). The 3D models and textures were generated:
a picture from an image generator → an image-to-3D model → `tools/tekisla.py`. Source pictures are in [`manba/`](manba).
Developer notes (in Uzbek): [docs/ISHLANMA.md](docs/ISHLANMA.md).

## License

Copyright (C) 2026 Tog' Maskani contributors.

This game — code, shaders, models, textures, sounds and documents — is free software under the
**GNU General Public License v3.0** ([LICENSE](LICENSE)). You may play, study, change and share it. If you distribute a changed
version, you must publish its source under the same license — and we ask you to send the change back here as a branch.

---

## O'zbekcha

**Tog' Maskani** — tog' yonbag'ridagi tashlandiq maskanni tiklash haqidagi sokin o'yin. Vaqt bosimi, jang va yutqazish yo'q.
Hozir v1: erkin sayr, kun–tun, xarita va dastlabki ikki hudud vazifalari.

- **O'ynash:** [Releases](../../releases) sahifasidan o'z tizimingizga mos arxivni yuklab oling, oching va ishga tushiring.
  Sahifa hali bo'sh bo'lsa, birinchi nusxa tayyorlanmoqda — ungacha koddan ishga tushiring.
- **Koddan ishga tushirish:** Godot 4.8 o'rnating, yuqoridagi to'rtta buyruqni bajaring.
- **O'zgartirish kiritish sharti:** `main` tarmog'iga hech kim to'g'ridan-to'g'ri yozmaydi. Kim nimani o'zgartirsa,
  o'zgarishini **alohida branch** qilib yuklaydi va pull request ochadi. Batafsil: [CONTRIBUTING.md](CONTRIBUTING.md).
- **Ishlanma daftari:** [docs/ISHLANMA.md](docs/ISHLANMA.md).
- **Litsenziya:** GPL-3.0. O'ynash, o'rganish, o'zgartirish va tarqatish mumkin; o'zgartirilgan nusxani tarqatsangiz, kodini
  shu litsenziya bilan ochiq qilishingiz shart.
