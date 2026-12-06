extends Reference

var t


func _fake():
	return load("res://fake_wonderdraft.gd")


func _runner(data):
	var r = Node.new()
	r.set_script(t.mod_script("export_runner.gd"))
	r.data_dir = data
	t.root.add_child(r)
	return r


func _data():
	var data = OS.get_user_data_dir().plus_file("runner_data")
	Directory.new().make_dir_recursive(data)
	return data


func _square(size):
	return {"pattern": 1, "layer": 0, "size": size, "line_width": 4, "color": Color(0, 0, 0, 0.5), "offset": Vector2(0, 0)}


func test_run_with_path_writes_cropped_scaled_file():
	var g = _fake().build(t.root)
	var data = _data()
	var r = _runner(data)
	var out = OS.get_user_data_dir().plus_file("run_out.dd2vtt")
	var grid = g.canvas.grid
	grid.visible = true
	r.run({"grid": false, "ppi": 100, "cell": 100, "trace": false, "open_folder": false,
		"grid_settings": _square(128), "path": out})
	var f = File.new()
	t.assert_true(f.file_exists(out), "file written")
	f.open(out, File.READ)
	var d = parse_json(f.get_as_text())
	f.close()
	t.assert_near(d["resolution"]["pixels_per_grid"], 100, "ppg")
	t.assert_near(d["resolution"]["map_size"]["x"], 14.5, "map_size x")
	var img = Image.new()
	img.load_png_from_buffer(Marshalls.base64_to_raw(d["image"]))
	t.assert_eq(img.get_width(), 1450, "image width")
	t.assert_eq(img.get_height(), 822, "image height")
	var export_dialog = t.root.get_node("Editor/Export_Dialog")
	t.assert_eq(export_dialog.grid_seen, false, "grid hidden while rendering")
	t.assert_eq(grid.visible, true, "grid visible again")
	t.assert_eq(f.file_exists(data.plus_file("render.png")), false, "render temp removed")
	t.assert_eq(f.file_exists(data.plus_file("scaled.png")), false, "scaled temp removed")
	t.assert_eq(r.busy, false, "not busy")
	r.free()
	_fake().teardown(t.root)
	return true


func test_run_refuses_while_exporting():
	var g = _fake().build(t.root)
	var r = _runner(_data())
	var out = OS.get_user_data_dir().plus_file("run_busy.dd2vtt")
	if File.new().file_exists(out):
		Directory.new().remove(out)
	t.root.get_node("Editor/Export_Dialog").is_exporting = true
	r.run({"grid": true, "ppi": 100, "cell": 100, "trace": false, "open_folder": false,
		"grid_settings": null, "path": out})
	t.assert_eq(File.new().file_exists(out), false, "nothing written")
	r.free()
	_fake().teardown(t.root)
	return true


func test_failed_write_restores_grid_and_reports():
	var g = _fake().build(t.root)
	var data = _data()
	var r = _runner(data)
	var out = OS.get_user_data_dir().plus_file("no_such_dir/fail.dd2vtt")
	g.canvas.grid.visible = true
	r.run({"grid": false, "ppi": 100, "cell": 100, "trace": false, "open_folder": false,
		"grid_settings": _square(128), "path": out})
	t.assert_eq(g.canvas.grid.visible, true, "grid visible again")
	t.assert_eq(File.new().file_exists(out), false, "no file")
	t.assert_eq(File.new().file_exists(out + ".part"), false, "no part file")
	t.assert_eq(g.editor.warning_dialog.shown, 1, "error shown")
	t.assert_true(g.editor.warning_dialog.text.find("Could not write") != -1, "message: " + g.editor.warning_dialog.text)
	t.assert_eq(File.new().file_exists(data.plus_file("render.png")), false, "render temp removed")
	t.assert_eq(r.busy, false, "not busy")
	r.free()
	_fake().teardown(t.root)
	return true


func test_render_that_never_finishes_is_given_up():
	var g = _fake().build(t.root)
	var data = _data()
	var r = _runner(data)
	r.timeout_ms = 0
	var export_dialog = t.root.get_node("Editor/Export_Dialog")
	export_dialog.hang = true
	var out = OS.get_user_data_dir().plus_file("hang.dd2vtt")
	g.canvas.grid.visible = true
	r.run({"grid": false, "ppi": 100, "cell": 100, "trace": true, "open_folder": false,
		"grid_settings": _square(128), "path": out})
	# Given up: says so, but Wonderdraft is still rendering, so nothing is
	# touched until it has finished.
	t.assert_true(g.editor.warning_dialog.text.find("did not finish") != -1, "message: " + g.editor.warning_dialog.text)
	t.assert_eq(File.new().file_exists(out), false, "no file")
	t.assert_eq(r.busy, true, "still busy while Wonderdraft renders")
	t.assert_eq(export_dialog.export_trace, true, "settings left alone mid-render")
	r.finish_late()
	t.assert_eq(r.busy, true, "still busy")
	export_dialog.is_exporting = false
	r.finish_late()
	t.assert_eq(g.canvas.grid.visible, true, "grid visible again")
	t.assert_eq(export_dialog.export_trace, false, "trace setting put back")
	t.assert_eq(File.new().file_exists(data.plus_file("render.png")), false, "late render removed")
	t.assert_eq(r.busy, false, "not busy")
	r.free()
	_fake().teardown(t.root)
	return true


func test_missing_render_says_render_failed():
	var g = _fake().build(t.root)
	var r = _runner(_data())
	t.root.get_node("Editor/Export_Dialog").no_output = true
	r.run({"grid": true, "ppi": 100, "cell": 100, "trace": false, "open_folder": false,
		"grid_settings": _square(128), "path": OS.get_user_data_dir().plus_file("nr.dd2vtt")})
	t.assert_true(g.editor.warning_dialog.text.find("render failed") != -1, "message: " + g.editor.warning_dialog.text)
	t.assert_eq(r.busy, false, "not busy")
	r.free()
	_fake().teardown(t.root)
	return true


func test_no_map_reports_and_stays_ready():
	var g = _fake().build(t.root)
	var r = _runner(_data())
	var canvas = g.canvas
	g.canvas = null
	r.run({"grid": true, "ppi": 100, "cell": 100, "trace": false, "open_folder": false,
		"grid_settings": null, "path": OS.get_user_data_dir().plus_file("nomap.dd2vtt")})
	t.assert_eq(r.busy, false, "not busy")
	t.assert_eq(g.editor.warning_dialog.shown, 1, "error shown")
	g.canvas = canvas
	r.free()
	_fake().teardown(t.root)
	return true


func test_second_run_while_busy_says_so():
	var g = _fake().build(t.root)
	var r = _runner(_data())
	r.busy = true
	r.run({"grid": true, "ppi": 100, "cell": 100, "trace": false, "open_folder": false,
		"grid_settings": null, "path": OS.get_user_data_dir().plus_file("busy2.dd2vtt")})
	t.assert_true(g.editor.warning_dialog.text.find("already running") != -1, "message: " + g.editor.warning_dialog.text)
	r.free()
	_fake().teardown(t.root)
	return true


func test_dd2vtt_added_unless_already_there():
	var g = _fake().build(t.root)
	var r = _runner(_data())
	var base = OS.get_user_data_dir()
	for pair in [["ext_a.v2", "ext_a.v2.dd2vtt"], ["ext_b", "ext_b.dd2vtt"], ["ext_c.DD2VTT", "ext_c.DD2VTT"]]:
		Directory.new().remove(base.plus_file(pair[1]))
		r.run({"grid": true, "ppi": 100, "cell": 100, "trace": false, "open_folder": false,
			"grid_settings": _square(128), "path": base.plus_file(pair[0])})
		t.assert_true(File.new().file_exists(base.plus_file(pair[1])), "written as " + pair[1])
	r.free()
	_fake().teardown(t.root)
	return true
