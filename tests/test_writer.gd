extends Reference

var t


func _core():
	return t.mod_script("uvtt_core.gd")


func _png(path):
	var img = Image.new()
	img.create(40, 30, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.2, 0.4, 0.6, 1))
	img.save_png(path)
	var f = File.new()
	f.open(path, File.READ)
	var bytes = f.get_buffer(f.get_len())
	f.close()
	return bytes


func _read_json(path):
	var f = File.new()
	if f.open(path, File.READ) != OK:
		return null
	var text = f.get_as_text()
	f.close()
	return parse_json(text)


func test_writer_round_trip():
	var bytes = _png("user://t.png")
	var err = _core().write_uvtt("user://t.dd2vtt", 100, Vector2(0.4, 0.3), "user://t.png")
	t.assert_eq(err, OK, "write ok")
	var d = _read_json("user://t.dd2vtt")
	t.assert_eq(typeof(d), TYPE_DICTIONARY, "parses")
	t.assert_near(d["format"], 0.3, "format")
	var res = d["resolution"]
	t.assert_near(res["map_origin"]["x"], 0, "origin x")
	t.assert_near(res["map_origin"]["y"], 0, "origin y")
	t.assert_near(res["map_size"]["x"], 0.4, "size x")
	t.assert_near(res["map_size"]["y"], 0.3, "size y")
	t.assert_near(res["pixels_per_grid"], 100, "ppg")
	for key in ["line_of_sight", "objects_line_of_sight", "portals", "lights"]:
		t.assert_eq(d[key], [], key)
	t.assert_eq(d["environment"]["baked_lighting"], true, "baked")
	t.assert_eq(d["environment"]["ambient_light"], "ffffffff", "ambient")
	t.assert_eq(Marshalls.base64_to_raw(d["image"]) == bytes, true, "image bytes")
	t.assert_eq(File.new().file_exists("user://t.dd2vtt.part"), false, "no .part left")
	return true


func test_writer_replaces_existing():
	_png("user://r.png")
	var f = File.new()
	f.open("user://r.dd2vtt", File.WRITE)
	f.store_string("junk")
	f.close()
	var err = _core().write_uvtt("user://r.dd2vtt", 70, Vector2(1, 1), "user://r.png")
	t.assert_eq(err, OK, "write ok")
	var d = _read_json("user://r.dd2vtt")
	t.assert_eq(typeof(d), TYPE_DICTIONARY, "replaced and parses")
	return true


func test_writer_bad_dir_fails():
	_png("user://b.png")
	var path = "user://no_such_dir/b.dd2vtt"
	var err = _core().write_uvtt(path, 100, Vector2(1, 1), "user://b.png")
	t.assert_true(err != OK, "error returned")
	t.assert_eq(File.new().file_exists(path), false, "no file")
	t.assert_eq(File.new().file_exists(path + ".part"), false, "no part")
	return true


func test_writer_missing_png_fails():
	var err = _core().write_uvtt("user://m.dd2vtt", 100, Vector2(1, 1), "user://missing.png")
	t.assert_true(err != OK, "error returned")
	t.assert_eq(File.new().file_exists("user://m.dd2vtt"), false, "no file")
	return true


func test_writer_chunks_base64_exactly():
	var bytes = _png("user://c.png")
	for chunk in [3, 30, 999]:
		var err = _core().write_uvtt("user://c.dd2vtt", 100, Vector2(1, 1), "user://c.png", chunk)
		t.assert_eq(err, OK, "write ok, chunk " + str(chunk))
		var d = _read_json("user://c.dd2vtt")
		t.assert_eq(Marshalls.base64_to_raw(d["image"]) == bytes, true, "image bytes, chunk " + str(chunk))
	return true


func test_replace_keeps_old_file_when_it_fails():
	var f = File.new()
	f.open("user://keep.dd2vtt", File.WRITE)
	f.store_string("old")
	f.close()
	# No such part file: the rename fails.
	var err = _core().replace_file("user://missing.part", "user://keep.dd2vtt")
	t.assert_true(err != OK, "error returned")
	f.open("user://keep.dd2vtt", File.READ)
	t.assert_eq(f.get_as_text(), "old", "old file kept")
	f.close()
	t.assert_eq(File.new().file_exists("user://keep.dd2vtt.uvtt-old"), false, "no backup left")
	return true


func test_replace_swaps_and_leaves_no_backup():
	var f = File.new()
	for pair in [["user://sw.dd2vtt", "old"], ["user://sw.part", "new"]]:
		f.open(pair[0], File.WRITE)
		f.store_string(pair[1])
		f.close()
	t.assert_eq(_core().replace_file("user://sw.part", "user://sw.dd2vtt"), OK, "ok")
	f.open("user://sw.dd2vtt", File.READ)
	t.assert_eq(f.get_as_text(), "new", "new content")
	f.close()
	t.assert_eq(File.new().file_exists("user://sw.part"), false, "part gone")
	t.assert_eq(File.new().file_exists("user://sw.dd2vtt.uvtt-old"), false, "no backup left")
	return true
