extends Reference

var t


func _settings():
	return t.mod_script("settings.gd")


func _dir(name):
	var path = OS.get_user_data_dir().plus_file(name)
	Directory.new().make_dir_recursive(path)
	var f = File.new()
	if f.file_exists(path.plus_file("settings.json")):
		Directory.new().remove(path.plus_file("settings.json"))
	return path


func test_missing_file_gives_defaults():
	var d = _settings().load_settings(_dir("s_missing"))
	t.assert_eq(d["grid"], true, "grid")
	t.assert_eq(d["ppi"], 100, "ppi")
	t.assert_eq(d["preset"], 2, "preset Foundry (100)")
	t.assert_eq(d["cell"], 100, "cell")
	return true


func test_round_trip():
	var dir = _dir("s_round")
	_settings().save_settings(dir, {"grid": false, "ppi": 70, "preset": 1, "cell": 64})
	var d = _settings().load_settings(dir)
	t.assert_eq(d["grid"], false, "grid")
	t.assert_eq(d["ppi"], 70, "ppi")
	t.assert_eq(d["preset"], 1, "preset")
	t.assert_eq(d["cell"], 64, "cell")
	return true


func test_bad_values_fall_back():
	var dir = _dir("s_bad")
	var f = File.new()
	f.open(dir.plus_file("settings.json"), File.WRITE)
	f.store_string("{\"grid\": \"yes\", \"ppi\": 9999, \"preset\": 42, \"cell\": 3}")
	f.close()
	var d = _settings().load_settings(dir)
	t.assert_eq(d["grid"], true, "grid")
	t.assert_eq(d["ppi"], 100, "ppi")
	t.assert_eq(d["preset"], 2, "preset")
	t.assert_eq(d["cell"], 100, "cell")
	return true


func test_not_json_gives_defaults():
	var dir = _dir("s_junk")
	var f = File.new()
	f.open(dir.plus_file("settings.json"), File.WRITE)
	f.store_string("not json")
	f.close()
	t.assert_eq(_settings().load_settings(dir)["ppi"], 100, "ppi")
	return true


func test_preset_agrees_with_ppi():
	var dir = _dir("s_mismatch")
	var f = File.new()
	f.open(dir.plus_file("settings.json"), File.WRITE)
	f.store_string("{\"ppi\": 100, \"preset\": 1}")
	f.close()
	var d = _settings().load_settings(dir)
	t.assert_eq(d["ppi"], 100, "ppi kept")
	t.assert_eq(d["preset"], 2, "preset follows the PPI")
	f.open(dir.plus_file("settings.json"), File.WRITE)
	f.store_string("{\"ppi\": 123, \"preset\": 0}")
	f.close()
	t.assert_eq(_settings().load_settings(dir)["preset"], 0, "custom stays custom")
	return true
