extends Node

# Adds "Universal VTT" to Wonderdraft's Export Options dialog: an item in its
# type list, our rows under it, and our own Export button, which stands in for
# OK while our type is picked (Wonderdraft's own OK would open a PNG save
# dialog and export nothing for a type it does not know).

const Core = preload("uvtt_core.gd")
const Settings = preload("settings.gd")
const ITEM_TEXT = "Universal VTT"
const ACTION = "uvtt_export"
const ROWS_NAME = "UVTT_Export_Rows"
const WARN_MB = 50
const GRID_TOOL = "Overlay_Tools/Grid_Tool"

var data_dir = ""
var runner = null
var dialog = null
var _dialog_ref = null

var _type = null
var _item = -1
var _rows = null
var _grid = null
var _preset = null
var _ppi = null
var _cell_label = null
var _cell = null
var _readout = null
var _button = null
var _settings = {}
var _quiet = false
var _base_size = Vector2(0, 0)


func install(options_dialog):
	dialog = options_dialog
	_base_size = dialog.rect_size
	_dialog_ref = weakref(dialog)
	_type = dialog.get_node("VBoxContainer/Type_OptionButton")
	_settings = Settings.load_settings(data_dir)
	_item = _find_item()
	if _item == -1:
		_type.add_item(ITEM_TEXT)
		_item = _type.get_item_count() - 1
		_type.set_item_metadata(_item, -1)
	var box = dialog.get_node("VBoxContainer")
	if box.has_node(ROWS_NAME):
		box.get_node(ROWS_NAME).free()
	_rows = _build_rows()
	box.add_child(_rows)
	box.move_child(_rows, _type.get_index() + 1)
	_button = dialog.add_button("Export", true, ACTION)
	_place_beside_ok(_button)
	dialog.connect("custom_action", self, "_on_custom_action")
	dialog.connect("about_to_show", self, "_refresh")
	_type.connect("item_selected", self, "_refresh")
	_refresh()


# add_button puts the button at the end of the row with a spacer after it.
# Move it to just after OK, which it stands in for, and drop that spacer, so
# Export sits where OK does and the row keeps the dialog's own spacing.
func _place_beside_ok(button):
	var row = button.get_parent()
	var last = row.get_child(row.get_child_count() - 1)
	if last != button and not (last is BaseButton):
		last.free()
	row.move_child(button, dialog.get_ok().get_index() + 1)


# Godot 3.0 has no is_instance_valid: the dialog is held through a weakref.
func _alive():
	return _dialog_ref != null and _dialog_ref.get_ref() != null


func _exit_tree():
	if not _alive():
		return
	for pair in [[dialog, "custom_action", "_on_custom_action"], [dialog, "about_to_show", "_refresh"], [_type, "item_selected", "_refresh"]]:
		if pair[0].is_connected(pair[1], self, pair[2]):
			pair[0].disconnect(pair[1], self, pair[2])


func _find_item():
	for i in range(_type.get_item_count()):
		if _type.get_item_text(i) == ITEM_TEXT:
			return i
	return -1


func _build_rows():
	var rows = VBoxContainer.new()
	rows.name = ROWS_NAME
	_grid = CheckBox.new()
	_grid.text = "Draw the map's grid"
	_grid.pressed = _settings["grid"]
	_grid.connect("toggled", self, "_refresh")
	rows.add_child(_grid)

	_preset = OptionButton.new()
	for p in Core.PRESETS:
		_preset.add_item(p[0])
	_preset.selected = _settings["preset"]
	_preset.connect("item_selected", self, "_on_preset")
	_add_labelled(rows, "Grid Presets", _preset)

	_ppi = _spin(Core.PPI_MIN, Core.PPI_MAX, _settings["ppi"])
	_ppi.connect("value_changed", self, "_on_ppi")
	_add_labelled(rows, "Grid PPI (px per cell)", _ppi)

	_cell = _spin(Core.CELL_MIN, Core.CELL_MAX, _settings["cell"])
	_cell.connect("value_changed", self, "_refresh")
	_cell_label = _add_labelled(rows, "Cell Size (map px; the map has no grid)", _cell)

	_readout = Label.new()
	rows.add_child(_readout)
	return rows


# A label on its own line above its control, as Wonderdraft's own options
# are laid out ("Image" above the type list). Returns the label.
func _add_labelled(rows, text, control):
	var label = Label.new()
	label.text = text
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_child(label)
	rows.add_child(control)
	return label


# Units are in the labels: Godot 3.0 puts a suffix inside the editable text.
func _spin(lo, hi, value):
	var spin = SpinBox.new()
	spin.min_value = lo
	spin.max_value = hi
	spin.step = 1
	spin.value = value
	return spin


func _selected():
	return _type.selected == _item


func _on_preset(index):
	var ppi = int(Core.PRESETS[index][1])
	if ppi > 0:
		_quiet = true
		_ppi.value = ppi
		_quiet = false
	_refresh()


func _on_ppi(_value):
	if _quiet:
		return
	_preset.selected = Settings.preset_for(_ppi.value)
	_refresh()


# Shows our rows and button in place of OK while our type is picked, and
# puts the readout in step with the open map. Connected to signals with and
# without an argument, which it ignores.
func _refresh(_arg = null):
	if not _alive():
		return
	var ours = _selected()
	_rows.visible = ours
	_button.visible = ours
	dialog.get_ok().visible = not ours
	if not ours:
		# Back to Wonderdraft's own size once our rows are gone.
		dialog.rect_size = _base_size
		return
	var grid = grid_settings()
	var no_grid = Core.pattern(grid) == Core.PATTERN_NONE
	_cell_label.visible = no_grid
	_cell.visible = no_grid
	var plan = _plan_for(grid)
	if not plan["ok"]:
		_readout.text = plan["error"]
		_readout.autowrap = true
		_readout.modulate = Color(1, 0.55, 0.55)
		_button.disabled = true
	else:
		var mb = int(round(plan["out_w"] * plan["out_h"] * 2 / 1000000.0))
		_readout.text = "Output: %d x %d px\nUp to about %d MB" % [plan["out_w"], plan["out_h"], max(mb, 1)]
		_readout.autowrap = false
		# Wonderdraft's own text colour, unless the file will be large.
		_readout.modulate = Color(1, 0.8, 0.4) if mb > WARN_MB else Color(1, 1, 1)
		_button.disabled = runner == null or runner.busy
	var need = dialog.get_combined_minimum_size()
	if dialog.rect_size.y < need.y or dialog.rect_size.x < need.x:
		dialog.rect_size = Vector2(max(dialog.rect_size.x, need.x), max(dialog.rect_size.y, need.y))


func options():
	return {"grid": _grid.pressed, "ppi": int(_ppi.value), "preset": _preset.selected, "cell": int(_cell.value)}


# The map's grid as Wonderdraft's grid tool saves it, or null.
func grid_settings():
	var g = Core.node_or_null(self, Core.GLOBAL)
	if g == null or g.canvas == null or not g.canvas.has_node(GRID_TOOL):
		return null
	var grid_tool = g.canvas.get_node(GRID_TOOL)
	if not grid_tool.has_method("save"):
		return null
	return grid_tool.save()


func current_plan():
	return _plan_for(grid_settings())


func _plan_for(grid):
	var g = Core.node_or_null(self, Core.GLOBAL)
	if g == null:
		return {"ok": false, "error": Core.MSG_NO_MAP}
	return Core.plan_export(g.map_width, g.map_height, grid, int(_ppi.value), int(_cell.value))


func _on_custom_action(action):
	if action != ACTION or not _selected():
		return
	var o = options()
	Settings.save_settings(data_dir, o)
	o["trace"] = dialog.get_node("VBoxContainer/ExportTrace_CheckBox").pressed
	# Wonderdraft's open-folder box counts only while the user can see it: a
	# hidden box's stale value would open folders unasked.
	var open_box = dialog.get_node("VBoxContainer/OpenFolder_CheckBox")
	o["open_folder"] = open_box.visible and open_box.pressed
	o["grid_settings"] = grid_settings()
	if dialog.has_method("save_settings"):
		dialog.save_settings()
	dialog.hide()
	if runner != null:
		runner.run(o)
