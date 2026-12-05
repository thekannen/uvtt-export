extends Reference

# Pure logic for the Universal VTT export: where to crop, how far to scale,
# and (writer) the file itself. No scene access, so it is tested in stock
# Godot 3.0.6 (tests/test_core.gd). Godot 3.0: no `:=`, typed vars or
# Dictionary.get().

const MAX_SIDE = 16384
const PPI_MIN = 50
const PPI_MAX = 400
const DEFAULT_PPI = 100
const DEFAULT_CELL = 100
# Grid patterns as Wonderdraft's grid tool saves them.
const PATTERN_NONE = 0
const PATTERN_SQUARE = 1
# Common tabletop grid sizes, in pixels per cell.
const PRESETS = [["Custom", 0], ["Roll20 (70)", 70], ["Foundry VTT (100)", 100], ["Fantasy Grounds (50)", 50]]


static func _dget(d, key, fallback):
	if typeof(d) == TYPE_DICTIONARY and d.has(key):
		return d[key]
	return fallback


# Where the first square grid line falls, in map pixels from the map's edge.
# Wonderdraft centres its square grid: lines sit at map_len / 2 + offset + k * cell.
static func square_phase(map_len, offset, cell):
	var phase = fposmod(map_len / 2.0 + offset, cell)
	if phase < 0.5 or cell - phase < 0.5:
		return 0.0
	return phase


# The cell size in map pixels: the grid's own, else the user's fallback.
static func cell_size(grid, fallback_cell):
	var pattern = int(_dget(grid, "pattern", PATTERN_NONE))
	if pattern != PATTERN_NONE:
		return _dget(grid, "size", fallback_cell)
	return fallback_cell


# grid: Wonderdraft's Grid_Tool.save() (or null). ppg: pixels per grid cell in
# the output. Returns {ok, error, zoom, cell, crop (map px), out_w, out_h,
# map_size (grid units), render_w, render_h}.
static func plan_export(map_w, map_h, grid, ppg, fallback_cell):
	var p = _measure(map_w, map_h, grid, ppg, fallback_cell)
	if ppg < PPI_MIN or ppg > PPI_MAX:
		p["ok"] = false
		p["error"] = "Grid PPI must be %d to %d." % [PPI_MIN, PPI_MAX]
	elif not _fits(p):
		p["ok"] = false
		var best = 0
		var try_ppg = int(ppg) - 1
		while try_ppg >= PPI_MIN and best == 0:
			if _fits(_measure(map_w, map_h, grid, try_ppg, fallback_cell)):
				best = try_ppg
			try_ppg -= 1
		if best > 0:
			p["error"] = "Too large: images can be at most %d pixels a side. The largest Grid PPI that fits is %d." % [MAX_SIDE, best]
		else:
			p["error"] = "Too large: images can be at most %d pixels a side, even at %d Grid PPI." % [MAX_SIDE, PPI_MIN]
	return p


static func _measure(map_w, map_h, grid, ppg, fallback_cell):
	var cell = cell_size(grid, fallback_cell)
	var crop = Vector2(0, 0)
	if int(_dget(grid, "pattern", PATTERN_NONE)) == PATTERN_SQUARE:
		var offset = _dget(grid, "offset", Vector2(0, 0))
		crop = Vector2(square_phase(map_w, offset.x, cell), square_phase(map_h, offset.y, cell))
	var zoom = 2 if ppg > cell else 1
	var out_w = int(round((map_w - crop.x) * ppg / float(cell)))
	var out_h = int(round((map_h - crop.y) * ppg / float(cell)))
	return {
		"ok": true, "error": "", "zoom": zoom, "cell": cell, "crop": crop,
		"out_w": out_w, "out_h": out_h,
		"map_size": Vector2(out_w / float(ppg), out_h / float(ppg)),
		"render_w": int(map_w * zoom), "render_h": int(map_h * zoom),
	}


static func _fits(p):
	return p["out_w"] <= MAX_SIDE and p["out_h"] <= MAX_SIDE and p["render_w"] <= MAX_SIDE and p["render_h"] <= MAX_SIDE


# Writes a Universal VTT file at `path`: the image at `png_path` and the grid
# scale, with no walls, doors or lights (a Wonderdraft map has none) and the
# lighting marked as baked with full ambient light, so tabletops don't darken
# the map. Writes `path + ".part"` first and renames it over `path`, so a
# failure never leaves a half-written file. Returns a Godot Error.
static func write_uvtt(path, ppg, map_size, png_path):
	var src = File.new()
	var err = src.open(png_path, File.READ)
	if err != OK:
		return err
	var bytes = src.get_buffer(src.get_len())
	src.close()
	if bytes.size() == 0:
		return ERR_FILE_CORRUPT

	var header = to_json({
		"format": 0.3,
		"resolution": {
			"map_origin": {"x": 0, "y": 0},
			"map_size": {"x": map_size.x, "y": map_size.y},
			"pixels_per_grid": ppg,
		},
		"line_of_sight": [],
		"objects_line_of_sight": [],
		"portals": [],
		"environment": {"baked_lighting": true, "ambient_light": "ffffffff"},
		"lights": [],
	})
	var part = path + ".part"
	var out = File.new()
	err = out.open(part, File.WRITE)
	if err != OK:
		return err
	# The image goes in as its own string: by far the largest part of the
	# file, so it is never joined into a bigger one.
	out.store_string(header.substr(0, header.length() - 1))
	out.store_string(",\"image\":\"")
	out.store_string(Marshalls.raw_to_base64(bytes))
	out.store_string("\"}")
	err = out.get_error()
	out.close()
	var dir = Directory.new()
	if err != OK:
		dir.remove(part)
		return err
	if dir.file_exists(path):
		err = dir.remove(path)
		if err != OK:
			dir.remove(part)
			return err
	err = dir.rename(part, path)
	if err != OK:
		dir.remove(part)
	return err
