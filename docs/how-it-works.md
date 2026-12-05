# How UVTT Export works

User docs, kept up to date for each release:
[knownframe.com/uvtt-export/docs](https://knownframe.com/uvtt-export/docs/),
whose [How it works](https://knownframe.com/uvtt-export/docs/how-it-works/)
page is the published copy of this one.

## The export

Picking **Universal VTT** in Wonderdraft's Export window shows the mod's
options and an **Export** button in place of OK. On export, the mod:

1. asks where to save the `.dd2vtt` file;
2. shows or hides the map's grid as chosen, and has Wonderdraft render the
   map to a temporary PNG in the mod's data folder, at the scale the chosen
   Grid PPI needs (Wonderdraft's own export, at a set zoom);
3. puts the grid and the export settings back as they were;
4. crops the render so a grid line sits on the image's top and left edges,
   and resizes it so one cell is exactly Grid PPI pixels;
5. writes the file and deletes the temporary images.

The map itself is never changed, and the export records no undo step.

## The file

A `.dd2vtt` file is JSON:

| Key | Value |
| --- | --- |
| `format` | `0.3` |
| `resolution` | `map_origin` `{x: 0, y: 0}`, `map_size` in grid cells (may be fractional), `pixels_per_grid` = Grid PPI |
| `line_of_sight`, `objects_line_of_sight`, `portals`, `lights` | empty: a Wonderdraft map has no walls, doors or lights |
| `environment` | `baked_lighting: true`, `ambient_light: "ffffffff"`, so the map isn't dark |
| `image` | the map as a base64 PNG |

The format has no grid-type key, so tabletops make a square grid from
`pixels_per_grid`. A hex map exports with one hex, across its flat sides,
as one cell; switch the scene to hex in the tabletop.

With no grid on the map, **Cell Size** says how many map pixels make one
cell.

## Limits

An image is at most 16384 pixels a side. When the chosen Grid PPI would go
past that, the readout says so and names the largest Grid PPI that fits.
The readout's file size is an upper bound: a plain map compresses well.

## Tested

In Wonderdraft 1.1.8.2, on 2026-12-03:

- 128 px squares at 100 PPI: a 1920 x 1080 map exports at 1450 x 822, with
  grid lines at 0, 100, 200 px on both axes.
- Grid off leaves no lines, whichever layer the grid is drawn on, and the
  grid shows again afterwards.
- 200 PPI renders at twice the size (2900 x 1644).
- Flat hexes of 128 px at 100 PPI: 1500 x 844, hexes 100 px across the flats.
- An 8192 x 8192 map with 64 px squares at 128 PPI (16384 x 16384) took about
  90 seconds and 3.7 GB of memory, and wrote a 219 MB file.

On 2026-12-05, an export saved through the save dialog was imported into
Foundry VTT and worked (tested by the maintainer).

Not yet tried: pointed hexes and a moved grid offset (both tested only in
the offline tests), and imports into Roll20.
