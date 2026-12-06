# Changelog

UVTT Export's releases. Versions are `X.Y.Z`, which Cartouche compares to
offer updates.

## 0.1.1 (2026-12-06)

- Replacing an existing `.dd2vtt` no longer risks losing it: the old file is
  set aside until the new one is in place, and a write that comes up short
  (a full disk) is refused.
- Lower memory use when writing the largest maps.
- If Wonderdraft's render takes longer than the time limit, the mod now waits
  for it to finish before putting the grid and export settings back.
- `.dd2vtt` is added to a file name unless it already ends in it, so a name
  such as `Island v1.2` gets `Island v1.2.dd2vtt`.
- The folder opens after an export only if Wonderdraft's "open folder" box is
  shown and ticked.
- A map whose saved grid size is zero or unreadable falls back to the cell
  size instead of producing a broken plan.

## 0.1.0 (2026-12-04)

First release: Universal VTT in Wonderdraft's Export window, with the grid
drawn or left out, grid presets, Grid PPI, and a cell size for maps without a
grid. Tested in Wonderdraft 1.1.8.2.
