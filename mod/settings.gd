extends Reference

# The export's own settings, kept in the mod's data folder as settings.json:
# {grid, ppi, preset, cell}. A missing, unreadable or out-of-range value falls
# back to its default.

const Core = preload("uvtt_core.gd")
const FILE = "settings.json"


static func defaults():
	return {"grid": true, "ppi": Core.DEFAULT_PPI, "preset": preset_for(Core.DEFAULT_PPI), "cell": Core.DEFAULT_CELL}


# The preset whose PPI this is, else Custom (0).
static func preset_for(ppi):
	for i in range(1, Core.PRESETS.size()):
		if int(Core.PRESETS[i][1]) == int(ppi):
			return i
	return 0


static func load_settings(data_dir):
	var d = defaults()
	var f = File.new()
	if f.open(data_dir.plus_file(FILE), File.READ) != OK:
		return d
	var text = f.get_as_text()
	f.close()
	var parsed = parse_json(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return d
	if parsed.has("grid") and typeof(parsed["grid"]) == TYPE_BOOL:
		d["grid"] = parsed["grid"]
	if _num_in(parsed, "ppi", Core.PPI_MIN, Core.PPI_MAX):
		d["ppi"] = int(parsed["ppi"])
	if _num_in(parsed, "preset", 0, Core.PRESETS.size() - 1):
		d["preset"] = int(parsed["preset"])
	if _num_in(parsed, "cell", Core.CELL_MIN, Core.CELL_MAX):
		d["cell"] = int(parsed["cell"])
	# A preset always names the PPI it stands for; Custom stays Custom.
	if d["preset"] != 0 and d["preset"] != preset_for(d["ppi"]):
		d["preset"] = preset_for(d["ppi"])
	return d


static func save_settings(data_dir, d):
	var f = File.new()
	if f.open(data_dir.plus_file(FILE), File.WRITE) != OK:
		return
	f.store_string(to_json(d))
	f.close()


static func _num_in(d, key, lo, hi):
	if not d.has(key):
		return false
	var t = typeof(d[key])
	if t != TYPE_INT and t != TYPE_REAL:
		return false
	return d[key] >= lo and d[key] <= hi
