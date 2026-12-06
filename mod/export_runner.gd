extends Node

# Renders the map through Wonderdraft's own export into a temp PNG, crops it
# to the first grid line and scales it to the chosen Grid PPI, then writes the
# .dd2vtt. Wonderdraft's grid is shown or hidden for the render as asked and
# always put back. The map itself is never changed.

const Core = preload("uvtt_core.gd")
const EXPORT_PATH = "/root/Editor/Export_Dialog"
const TITLE = "Universal VTT Export"
const WIN_FILTER = "Universal VTT (*.dd2vtt)|*.dd2vtt|"
const MAC_FILTER = "dd2vtt"

var data_dir = ""
var busy = false
# How long to wait for Wonderdraft's render before giving up; -1 = scaled to
# the render's size (a 16384 px square took about 80 s on the test machine).
var timeout_ms = -1

var _picked = ""
var _picking = false
# Set when a render was given up while Wonderdraft kept rendering: what to put
# back and remove once it has finished (see finish_late).
var _late = null


# options: {grid, ppi, cell, trace, open_folder, grid_settings} and optionally
# path. A coroutine.
func run(options):
	if busy:
		_error("A Universal VTT export is already running. Try again when it has finished.")
		return
	var export_dialog = Core.node_or_null(self, EXPORT_PATH)
	if export_dialog == null or export_dialog.is_exporting:
		_error("Another export is still running. Try again when it has finished.")
		return
	var g = Core.node_or_null(self, Core.GLOBAL)
	if g == null or g.canvas == null or g.canvas.grid == null:
		_error(Core.MSG_NO_MAP)
		return
	var plan = Core.plan_export(g.map_width, g.map_height, options["grid_settings"], options["ppi"], options["cell"])
	if not plan["ok"]:
		_error(plan["error"])
		return
	busy = true
	# A given path skips the save dialog (for tests).
	var path = options["path"] if options.has("path") else _ask_path_native(g)
	if path == null:
		var fd = _open_picker(g)
		while _picking:
			yield(get_tree(), "idle_frame")
		fd.queue_free()
		path = _picked
	if typeof(path) != TYPE_STRING or path == "":
		busy = false
		return
	if path.get_extension().to_lower() != "dd2vtt":
		path += ".dd2vtt"
	g.config.set_value("Export", "last_directory", path.get_base_dir())

	var render = data_dir.plus_file("render.png")
	var scaled = data_dir.plus_file("scaled.png")
	var grid_node = g.canvas.grid
	var grid_was = grid_node.visible
	var trace_was = export_dialog.export_trace
	var zoom_was = export_dialog.zoom
	grid_node.visible = options["grid"]
	export_dialog.export_trace = options["trace"]
	export_dialog.zoom = float(plan["zoom"])
	var dir = Directory.new()
	dir.remove(render)
	export_dialog.export_image(render)
	var limit = timeout_ms
	if limit < 0:
		limit = 60000 + int(plan["render_w"] * plan["render_h"] / 1000000.0 * 1000)
	var deadline = OS.get_ticks_msec() + limit
	while export_dialog.is_exporting and OS.get_ticks_msec() < deadline:
		yield(get_tree(), "idle_frame")
	var state = {"export_dialog": export_dialog, "grid_node": grid_node, "grid": grid_was,
		"trace": trace_was, "zoom": zoom_was, "files": [render, scaled]}
	if export_dialog.is_exporting:
		# Wonderdraft is still rendering: leave its settings alone and stay
		# busy until it is done, then put them back (finish_late).
		_late = state
		set_process(true)
		_error("Wonderdraft's export did not finish within %d seconds. Nothing was written." % (limit / 1000))
		return
	_restore(state)

	var message = ""
	if not dir.file_exists(render):
		message = "Wonderdraft's render failed. Nothing was written."
	else:
		var err = _scale(render, scaled, plan)
		if err != OK:
			message = "Could not scale the render (error %d). Nothing was written." % err
		else:
			err = Core.write_uvtt(path, options["ppi"], plan["map_size"], scaled)
			if err != OK:
				message = "Could not write %s (error %d)." % [path, err]
	_remove_files(state)
	busy = false
	if message != "":
		_error(message)
		return
	print("uvtt-export: wrote %s (%d x %d px, %s grid px)" % [path, plan["out_w"], plan["out_h"], options["ppi"]])
	if options["open_folder"]:
		OS.shell_open(path.get_base_dir())


func _ready():
	set_process(false)


func _process(_delta):
	finish_late()


# After a render that was given up: once Wonderdraft has finished it, puts the
# settings back, removes the late files and ends the busy state.
func finish_late():
	if _late == null or _late["export_dialog"].is_exporting:
		return
	_restore(_late)
	_remove_files(_late)
	_late = null
	busy = false
	set_process(false)


func _restore(state):
	state["grid_node"].visible = state["grid"]
	state["export_dialog"].export_trace = state["trace"]
	state["export_dialog"].zoom = state["zoom"]


func _remove_files(state):
	var dir = Directory.new()
	for f in state["files"]:
		dir.remove(f)


# Crops the render to the first grid line and scales it to the output size.
func _scale(render, scaled, plan):
	var img = Image.new()
	var err = img.load(render)
	if err != OK:
		return err
	var zoom = plan["zoom"]
	var crop = (plan["crop"] * zoom).round()
	if crop.x > 0 or crop.y > 0:
		var size = img.get_size() - crop
		var cropped = Image.new()
		cropped.create(int(size.x), int(size.y), false, img.get_format())
		cropped.blit_rect(img, Rect2(crop, size), Vector2(0, 0))
		img = cropped
	if img.get_width() != plan["out_w"] or img.get_height() != plan["out_h"]:
		img.resize(plan["out_w"], plan["out_h"], Image.INTERPOLATE_CUBIC)
	return img.save_png(scaled)


func _start_dir(g):
	var dir = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if g.config.has_section_key("Export", "last_directory"):
		dir = g.config.get_value("Export", "last_directory")
	return dir


# Wonderdraft's engine has a native save dialog on Windows and macOS: the
# path, "" when cancelled, or null when there is none.
func _ask_path_native(g):
	if not OS.has_method("show_save_dialog") or not (g.is_windows or g.is_osx):
		return null
	var dir = _start_dir(g)
	if g.is_windows:
		return OS.show_save_dialog("Export", WIN_FILTER, dir.replace("/", "\\"))
	return OS.show_save_dialog("Export", MAC_FILTER, dir)


# Elsewhere, a Godot file dialog of our own; run() waits while _picking.
func _open_picker(g):
	var fd = FileDialog.new()
	fd.mode = FileDialog.MODE_SAVE_FILE
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.add_filter("*.dd2vtt ; Universal VTT")
	fd.current_dir = _start_dir(g)
	fd.window_title = TITLE
	fd.connect("file_selected", self, "_on_picked")
	fd.connect("popup_hide", self, "_on_pick_closed")
	g.editor.add_child(fd)
	_picked = ""
	_picking = true
	fd.popup_centered_ratio(0.6)
	return fd


func _on_picked(path):
	_picked = path


func _on_pick_closed():
	_picking = false


func _error(text):
	print("uvtt-export: " + text)
	var g = Core.node_or_null(self, Core.GLOBAL)
	if g == null or g.editor == null or g.editor.warning_dialog == null:
		return
	var w = g.editor.warning_dialog
	w.window_title = TITLE
	if w.has_method("set_ok"):
		w.set_ok()
	w.set_text(text)
	w.popup_centered()
