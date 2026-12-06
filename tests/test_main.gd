extends Reference

var t


func _fake():
	return load("res://fake_wonderdraft.gd")


func _start_main():
	var main = Node.new()
	main.set_script(t.mod_script("main.gd"))
	var data = OS.get_user_data_dir().plus_file("main_data")
	Directory.new().make_dir_recursive(data)
	var mod_dir = ProjectSettings.globalize_path("res://").plus_file("../mod")
	main._cartouche_init({"id": "uvtt-export", "mod_dir": mod_dir, "data_dir": data})
	t.root.add_child(main)
	return main


func test_entry_is_added_once():
	_fake().build(t.root)
	var main = _start_main()
	main._check()
	main._check()
	main._check()
	var options = t.root.get_node("Editor/Export_Options_Dialog")
	var type = options.get_node("VBoxContainer/Type_OptionButton")
	t.assert_eq(type.get_item_count(), 5, "one Universal VTT item")
	t.assert_eq(_fake().buttons(options, "Export"), 1, "one Export button")
	t.assert_eq(options.get_node("VBoxContainer").get_child_count(), 4, "one set of rows")
	main.free()
	_fake().teardown(t.root)
	return true


func test_picking_our_type_swaps_ok_for_export():
	var g = _fake().build(t.root)
	g.canvas.get_node("Overlay_Tools/Grid_Tool").data = {"pattern": 1, "layer": 0, "size": 128,
		"line_width": 4, "color": Color(0, 0, 0, 0.5), "offset": Vector2(0, 0)}
	var main = _start_main()
	main._check()
	var options = t.root.get_node("Editor/Export_Options_Dialog")
	var type = options.get_node("VBoxContainer/Type_OptionButton")
	var rows = options.get_node("VBoxContainer/UVTT_Export_Rows")
	var base_size = options.rect_size
	t.assert_eq(rows.visible, false, "rows hidden for Normal")
	t.assert_eq(options.get_ok().visible, true, "OK shown for Normal")
	type.select(4)
	type.emit_signal("item_selected", 4)
	t.assert_eq(rows.visible, true, "rows shown")
	t.assert_eq(options.get_ok().visible, false, "OK hidden")
	# Export takes OK's place: beside it, on the same side of Cancel.
	var ok_at = options.get_ok().get_index()
	var cancel_at = options.get_cancel().get_index()
	var export_at = -1
	for child in options.get_ok().get_parent().get_children():
		if child is Button and child.text == "Export":
			export_at = child.get_index()
	t.assert_eq(export_at, ok_at + 1, "Export right after OK")
	t.assert_eq(export_at < cancel_at, ok_at < cancel_at, "Export on OK's side of Cancel")
	var stock = ConfirmationDialog.new()
	var stock_count = stock.get_ok().get_parent().get_child_count()
	stock.free()
	t.assert_eq(options.get_ok().get_parent().get_child_count(), stock_count + 1, "only the button added, no spacer")
	var readout = rows.get_child(rows.get_child_count() - 1)
	t.assert_eq(readout.text, "Output: 1450 x 822 px\nUp to about 2 MB", "readout")
	t.assert_eq(readout.autowrap, false, "readout does not wrap")
	t.assert_eq(readout.modulate, Color(1, 1, 1), "plain colour under the warning size")
	for name in ["Grid Presets", "Grid PPI (px per cell)", "Cell Size (map px; the map has no grid)"]:
		var found = false
		for child in rows.get_children():
			if child is Label and child.text == name:
				found = true
		t.assert_true(found, name + " label on its own line")
	# Units live in the labels: Godot 3.0 puts a suffix inside the editable text.
	for child in rows.get_children():
		if child is SpinBox:
			t.assert_eq(child.suffix, "", "no editable suffix")
			t.assert_eq(child.get_line_edit().text, str(int(child.value)), "only the number is editable")
	# A typo leaves a number in range and a working readout.
	var ppi = rows.get_child(4)
	ppi.get_line_edit().text = "1oo px"
	ppi.get_line_edit().emit_signal("text_entered", "1oo px")
	t.assert_true(ppi.value >= ppi.min_value and ppi.value <= ppi.max_value, "PPI still in range")
	t.assert_true(readout.text.begins_with("Output: "), "readout still works")
	type.select(0)
	type.emit_signal("item_selected", 0)
	t.assert_eq(rows.visible, false, "rows hidden again")
	t.assert_eq(options.get_ok().visible, true, "OK back")
	t.assert_eq(options.rect_size, base_size, "dialog back to its own size")
	main.free()
	_fake().teardown(t.root)
	return true


const STUB_RUNNER = "extends Node\nvar busy = false\nvar got = null\nfunc run(o):\n\tgot = o\n"


func test_open_folder_follows_only_a_shown_box():
	_fake().build(t.root)
	var main = _start_main()
	main._check()
	var options = t.root.get_node("Editor/Export_Options_Dialog")
	var type = options.get_node("VBoxContainer/Type_OptionButton")
	type.select(4)
	var stub = Node.new()
	var s = GDScript.new()
	s.source_code = STUB_RUNNER
	s.reload()
	stub.set_script(s)
	main._ui.runner = stub
	var box = options.get_node("VBoxContainer/OpenFolder_CheckBox")
	box.pressed = true
	box.visible = false
	main._ui._on_custom_action("uvtt_export")
	t.assert_eq(stub.got["open_folder"], false, "a hidden box doesn't open the folder")
	box.visible = true
	main._ui._on_custom_action("uvtt_export")
	t.assert_eq(stub.got["open_folder"], true, "a shown, ticked box does")
	stub.free()
	main.free()
	_fake().teardown(t.root)
	return true


func test_plan_without_global_is_not_ok():
	_fake().build(t.root)
	var main = _start_main()
	main._check()
	t.root.get_node("global").free()
	var plan = main._ui.current_plan()
	t.assert_eq(plan["ok"], false, "not ok")
	t.assert_true(plan["error"] != "", "says why")
	main.free()
	_fake().teardown(t.root)
	return true
