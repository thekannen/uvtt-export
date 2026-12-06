extends Reference

var t


func _core():
	return t.mod_script("uvtt_core.gd")


func _grid(pattern, size, offset):
	return {"pattern": pattern, "layer": 0, "size": size, "line_width": 4,
		"color": Color(0, 0, 0, 0.5), "offset": offset}


func test_square_grid_crops_to_first_line():
	var p = _core().plan_export(1920, 1080, _grid(1, 128, Vector2(0, 0)), 100, 100)
	t.assert_true(p["ok"], "ok")
	t.assert_near(p["crop"].x, 64, "crop x")
	t.assert_near(p["crop"].y, 28, "crop y")
	t.assert_eq(p["zoom"], 1, "zoom")
	t.assert_eq(p["cell"], 128, "cell")
	t.assert_eq(p["out_w"], 1450, "out_w")
	t.assert_eq(p["out_h"], 822, "out_h")
	t.assert_near(p["map_size"].x, 14.5, "map_size x")
	t.assert_near(p["map_size"].y, 8.22, "map_size y")
	return true

func test_offset_moves_crop():
	var p = _core().plan_export(1920, 1080, _grid(1, 128, Vector2(64, 100)), 100, 100)
	t.assert_near(p["crop"].x, 0, "crop x snapped")
	t.assert_near(p["crop"].y, 0, "crop y")
	return true

func test_hex_and_none_do_not_crop():
	var hex = _core().plan_export(1920, 1080, _grid(2, 128, Vector2(10, 10)), 100, 100)
	t.assert_near(hex["crop"].x, 0, "hex crop x")
	t.assert_near(hex["crop"].y, 0, "hex crop y")
	t.assert_eq(hex["cell"], 128, "hex cell")
	var none = _core().plan_export(1920, 1080, null, 100, 100)
	t.assert_eq(none["cell"], 100, "none cell")
	t.assert_eq(none["out_w"], 1920, "none out_w")
	t.assert_eq(none["out_h"], 1080, "none out_h")
	var off = _core().plan_export(1920, 1080, _grid(0, 128, Vector2(0, 0)), 100, 90)
	t.assert_eq(off["cell"], 90, "pattern none uses fallback")
	return true

func test_zoom_two_when_upscaling():
	var p = _core().plan_export(1920, 1080, _grid(1, 50, Vector2(0, 0)), 100, 100)
	t.assert_true(p["ok"], "ok")
	t.assert_eq(p["zoom"], 2, "zoom")
	t.assert_eq(p["render_w"], 3840, "render_w")
	t.assert_eq(p["render_h"], 2160, "render_h")
	return true

func test_too_large_is_refused():
	var p = _core().plan_export(8192, 8192, _grid(1, 50, Vector2(0, 0)), 200, 100)
	t.assert_eq(p["ok"], false, "refused")
	t.assert_true(str(p["error"]).find("100") != -1, "names largest PPI: " + str(p["error"]))
	return true

func test_ppi_out_of_range():
	var p = _core().plan_export(1920, 1080, null, 20, 100)
	t.assert_eq(p["ok"], false, "refused")
	return true

func test_square_phase_snaps_near_cell():
	t.assert_near(_core().square_phase(1000, 0.3, 100), 0, "near cell snaps")
	t.assert_near(_core().square_phase(1000, 30, 100), 30, "plain phase")
	return true


func test_bad_grid_size_falls_back_to_cell():
	for size in [0, -64, "big", null]:
		var p = _core().plan_export(1920, 1080, _grid(1, size, Vector2(0, 0)), 100, 100)
		t.assert_true(p["ok"], "ok with size " + str(size))
		t.assert_near(p["cell"], 100, "fallback cell for size " + str(size))
		t.assert_true(p["out_w"] > 0 and p["out_h"] > 0, "positive output for size " + str(size))
	return true


func test_bad_offset_counts_as_zero():
	var p = _core().plan_export(1920, 1080, _grid(1, 128, "nonsense"), 100, 100)
	t.assert_true(p["ok"], "ok")
	t.assert_near(p["crop"].x, 64, "crop x as with no offset")
	return true
