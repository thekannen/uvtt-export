# UVTT Export

Universal VTT export for Wonderdraft: a free, unofficial mod, loaded by
[Cartouche](https://github.com/thekannen/cartouche), a mod manager for
Wonderdraft.

Adds "Universal VTT" to Wonderdraft's export options. The .dd2vtt file carries
the map image and its grid scale, for importing into virtual tabletops that
read Universal VTT, such as Roll20 and Foundry VTT.

Tested in Wonderdraft 1.1.8.2. Imports into Roll20 and Foundry VTT are not
yet tried. How it works and what was tested:
[docs/how-it-works.md](docs/how-it-works.md).

This mod is unofficial and free. It is not made, sponsored or endorsed by
Megasploot or Tailwind Games, LLC, who make Wonderdraft. It needs a copy of
Wonderdraft you own, and Cartouche 1.0.0 or later.

## Install

In Cartouche, find **UVTT Export** under **Browse** and install it. Or choose
**Install Mod…** and paste this release address:

```
https://github.com/thekannen/uvtt-export/releases/latest/download/mod.json
```

Turn the mod on, then restart Wonderdraft. Cartouche's **Check for updates**
offers new releases.

## Use

1. Open a map.
2. Choose **Export**, and pick **Universal VTT** in the export type list.
3. Set the options and press **Export**, then choose where to save the file.

![The Export window with Universal VTT picked: grid, presets, Grid PPI, cell size and the output size](docs/images/export-options.png)

| Option | What it does |
|---|---|
| Draw the map's grid | Keep Wonderdraft's grid lines in the image, or leave them out and let the tabletop draw its own. |
| Grid Presets | Common pixels-per-cell sizes: Roll20 (70), Foundry VTT (100), Fantasy Grounds (50). |
| Grid PPI | Pixels per grid cell in the exported image, 50 to 400. |
| Cell size | Shown only when the map has no grid: how many map pixels make one cell. |

The readout shows the image size and an upper bound for the file size. Images
are limited to 16384 pixels a side; the readout says the largest Grid PPI that
fits. Large exports take a while (a 16384-pixel export took about 90 seconds)
and need several GB of memory.

**Square grids** line up with the tabletop's grid: the image starts on a grid
line, and one cell is exactly Grid PPI pixels.

**Hex grids** export too, with one hex (across its flat sides) as one cell.
The Universal VTT format has no hex setting, so the tabletop makes a square
grid: switch the scene's grid to hex there, and adjust its size and offset if
the hexes don't sit on the drawn ones. Leaving the grid out of the image
avoids two grids that disagree.

The file has no walls, doors or lights (a Wonderdraft map has none). It marks
the lighting as baked in with full ambient light, so the map is not dark when
it opens. If a tabletop darkens it anyway, turn off its dynamic lighting or fog
for that scene.

## What it touches

- **Network:** none. The mod sends and receives nothing, and needs no
  account.
- **Your files:** it writes the `.dd2vtt` file where you choose to save it,
  replacing the file if you pick one that already exists.
- **Its data folder** (Cartouche's `data\uvtt-export`): your last export
  options (`settings.json`), and the render while an export runs, deleted
  when it finishes.
- **Wonderdraft:** it adds the Universal VTT entry, its options and an
  Export button to the Export window. While it exports, it shows or hides the
  map's grid as you chose and sets the export's zoom, then puts both back.
  It remembers the folder you saved in, as Wonderdraft's own export does. The
  map itself is never changed.
- **Open folder:** if Wonderdraft's "open folder when finished" box is
  ticked, it opens the folder in your file manager afterwards.

## Develop

Tests run in stock Godot 3.0.6 and Python 3, and need a checkout of
[Cartouche](https://github.com/thekannen/cartouche) for its Godot 3.0 syntax
check: beside this repository as `cartouche`, or named in `CARTOUCHE_DIR`.

```powershell
$env:GODOT = "C:\path\to\Godot_v3.0.6-stable_win64.exe"
.\tools\test.ps1
```

`mod\` is the mod folder: point Cartouche's Developer tools at it, or check
it with `cartouche validate mod`.

### Release

1. Set `version` in `mod\mod.json` (`X.Y.Z`) and test the mod on every
   Wonderdraft version in `supported_wonderdraft`.
2. `python tools\release.py` writes `dist\uvtt-export-<version>.zip` and
   `dist\mod.json`, the release manifest (the ZIP's address and SHA-256).
3. Make a GitHub release tagged `<version>` (no `v`), marked Latest, and
   attach both files.

`tools\make_icon.py` redraws `mod\icon.png`.

## License

MIT. See [LICENSE](LICENSE) and [NOTICE.md](NOTICE.md).
