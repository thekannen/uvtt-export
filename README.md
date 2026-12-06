# UVTT Export

Universal VTT export for Wonderdraft: a free, unofficial mod, loaded by
[Cartouche](https://github.com/thekannen/cartouche), a mod manager for
Wonderdraft.

Adds "Universal VTT" to Wonderdraft's export options. The .dd2vtt file carries
the map image and its grid scale, for importing into virtual tabletops that
read Universal VTT, such as Roll20 and Foundry VTT.

**Docs: [knownframe.com/uvtt-export/docs](https://knownframe.com/uvtt-export/docs/)**,
covering install, the export options, grids and tabletops, and
troubleshooting.

Tested in Wonderdraft 1.1.8.2, and an export imported into Foundry VTT.
Imports into Roll20 are not yet tried.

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

Open a map, choose **Export**, pick **Universal VTT**, set the options and
press **Export**.

![The Export window with Universal VTT picked: grid, presets, Grid PPI, cell size and the output size](docs/images/export-options.png)

The options, square and hex grids, and what to set in your tabletop:
[Export a map](https://knownframe.com/uvtt-export/docs/export/) and
[Grids and tabletops](https://knownframe.com/uvtt-export/docs/grids-and-tabletops/).

## What it touches

No network: the mod sends and receives nothing, and needs no account. It
writes the `.dd2vtt` file where you save it, keeps your last export options
in Cartouche's data folder, and never changes the map. The details:
[What it touches](https://knownframe.com/uvtt-export/docs/what-it-touches/).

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

1. Set `version` in `mod\mod.json` (`X.Y.Z`), give the release its date in
   [CHANGELOG.md](CHANGELOG.md), and test the mod on every Wonderdraft
   version in `supported_wonderdraft`.
2. `python tools\release.py` writes `dist\uvtt-export-<version>.zip` and
   `dist\mod.json`, the release manifest (the ZIP's address and SHA-256).
3. Make a GitHub release tagged `<version>` (no `v`), marked Latest, with
   the version's CHANGELOG section as its notes, and attach both files.
4. If what users see or do changed, update the
   [docs](https://knownframe.com/uvtt-export/docs/) for the release, taking a
   snapshot of the current docs first.

`tools\make_icon.py` redraws `mod\icon.png`.

## License

MIT. See [LICENSE](LICENSE) and [NOTICE.md](NOTICE.md).
