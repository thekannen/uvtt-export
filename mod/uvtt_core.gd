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
const CELL_MIN = 16
const CELL_MAX = 512
# Bytes of image read and base64-encoded at a time (a multiple of 3: no
# padding mid-file).
const CHUNK = 768 * 1024
const GLOBAL = "/root/global"
const MSG_NO_MAP = "Open a map first."
# Grid patterns as Wonderdraft's grid tool saves them.
const PATTERN_NONE = 0
const PATTERN_SQUARE = 1
# Common tabletop grid sizes, in pixels per cell.
const PRESETS = [["Custom", 0], ["Roll20 (70)", 70], ["Foundry VTT (100)", 100], ["Fantasy Grounds (50)", 50]]


static func _dget(d, key, fallback):
	if typeof(d) == TYPE_DICTIONARY and d.has(key):
		return d[key]
	return fallback


# The node at `path` in `node`'s tree, or null (Godot 3.0 has no
# get_node_or_null).
static func node_or_null(node, path):
	return node.get_node(path) if node.has_node(path) else null


# The grid's pattern (PATTERN_NONE when there is no grid).
static func pattern(grid):
	return int(_dget(grid, "pattern", PATTERN_NONE))


# Where the first square grid line falls, in map pixels from the map's edge.
# Wonderdraft centres its square grid: lines sit at map_len / 2 + offset + k * cell.
static func square_phase(map_len, offset, cell):
	var phase = fposmod(map_len / 2.0 + offset, cell)
	if phase < 0.5 or cell - phase < 0.5:
		return 0.0
	return phase


# The cell size in map pixels: the grid's own, else the user's fallback. A
# saved size that is not a number of at least 1 counts as no size.
static func cell_size(grid, fallback_cell):
	if pattern(grid) != PATTERN_NONE:
		var size = _dget(grid, "size", null)
		var t = typeof(size)
		if (t == TYPE_INT or t == TYPE_REAL) and size >= 1:
			return size
	return fallback_cell


# The grid's offset, or none when it is missing or not a Vector2.
static func _offset(grid):
	var offset = _dget(grid, "offset", Vector2(0, 0))
	if typeof(offset) != TYPE_VECTOR2:
		return Vector2(0, 0)
	return offset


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
	if pattern(grid) == PATTERN_SQUARE:
		var offset = _offset(grid)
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
	return p["out_w"] >= 1 and p["out_h"] >= 1 and p["out_w"] <= MAX_SIDE and p["out_h"] <= MAX_SIDE and p["render_w"] <= MAX_SIDE and p["render_h"] <= MAX_SIDE


# Writes a Universal VTT file at `path`: the image at `png_path` and the grid
# scale, with no walls, doors or lights (a Wonderdraft map has none) and the
# lighting marked as baked with full ambient light, so tabletops don't darken
# the map. Writes `path + ".part"` first, checks its length, and only then
# swaps it in for `path`, so a failure never leaves a half-written file or
# loses the old one. The image is read and base64-encoded `chunk` bytes at a
# time (a multiple of 3), so the largest maps never sit in memory whole.
# Returns a Godot Error.
static func write_uvtt(path, ppg, map_size, png_path, chunk = CHUNK):
	var src = File.new()
	var err = src.open(png_path, File.READ)
	if err != OK:
		return err
	var left = src.get_len()
	if left == 0:
		src.close()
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
		src.close()
		return err
	var written = _put(out, header.substr(0, header.length() - 1) + ",\"image\":\"")
	var step = max(3, int(chunk / 3) * 3)
	while left > 0:
		var want = min(step, left)
		var piece = src.get_buffer(want)
		if piece.size() != want:
			err = ERR_FILE_CANT_READ
			break
		left -= want
		written += _put(out, Marshalls.raw_to_base64(piece))
	src.close()
	written += _put(out, "\"}")
	if err == OK:
		err = out.get_error()
	out.close()
	# A failed write (a full disk) is not always reported: check the length.
	var dir = Directory.new()
	if err == OK and out.open(part, File.READ) == OK:
		if out.get_len() != written:
			err = ERR_FILE_CANT_WRITE
		out.close()
	if err != OK:
		dir.remove(part)
		return err
	err = replace_file(part, path)
	if err != OK:
		dir.remove(part)
	return err


# Writes ASCII text and returns its length in bytes.
static func _put(out, text):
	out.store_string(text)
	return text.length()


# Moves `part` to `path`. An existing `path` is set aside first and put back
# if the move fails, so the user's old file is never lost.
static func replace_file(part, path):
	var dir = Directory.new()
	var backup = path + ".uvtt-old"
	var had_old = dir.file_exists(path)
	if had_old:
		dir.remove(backup)
		var moved = dir.rename(path, backup)
		if moved != OK:
			return moved
	var err = dir.rename(part, path)
	if err != OK:
		if had_old:
			dir.rename(backup, path)
		return err
	if had_old:
		dir.remove(backup)
	return OK
