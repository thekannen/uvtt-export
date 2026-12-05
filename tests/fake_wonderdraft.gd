extends Reference

# Stand-ins for the parts of Wonderdraft the mod touches, built under the
# test SceneTree's root: /root/global, /root/Editor/Export_Options_Dialog,
# /root/Editor/Export_Dialog and the editor's warning dialog. Shapes as found
# in Wonderdraft 1.1.8.2.

const GLOBAL_SRC = "extends Node\nvar map_width = 1920\nvar map_height = 1080\nvar canvas = null\nvar editor = null\nvar is_windows = true\nvar is_osx = false\nvar config = ConfigFile.new()\n"
# export_image renders a flat image of the map's size times zoom, as
# Wonderdraft's does, and records the grid's visibility while rendering.
# hang: it starts and never finishes; no_output: it finishes without a file.
const EXPORT_SRC = "extends FileDialog\nvar zoom = 1.0\nvar export_trace = false\nvar is_exporting = false\nvar grid_seen = null\nvar hang = false\nvar no_output = false\nfunc export_image(path):\n\tvar g = get_node('/root/global')\n\tgrid_seen = g.canvas.grid.visible\n\tif hang:\n\t\tis_exporting = true\n\t\treturn\n\tif no_output:\n\t\treturn\n\tvar img = Image.new()\n\timg.create(int(g.map_width * zoom), int(g.map_height * zoom), false, Image.FORMAT_RGBA8)\n\timg.fill(Color(0.3, 0.5, 0.2, 1))\n\timg.save_png(path)\n"
const GRID_SRC = "extends Node\nvar data = null\nfunc save():\n\treturn data\n"
const CANVAS_SRC = "extends Node2D\nvar grid = null\n"
const EDITOR_SRC = "extends Control\nvar warning_dialog = null\n"
# Records the last message instead of showing it.
const WARNING_SRC = "extends Node\nvar window_title = ''\nvar text = ''\nvar shown = 0\nfunc set_ok():\n\tpass\nfunc set_text(t):\n\ttext = t\nfunc popup_centered():\n\tshown += 1\n"


static func _script(src):
	var s = GDScript.new()
	s.source_code = src
	s.reload()
	return s


static func _node(base, src, name):
	var n = base.new()
	n.set_script(_script(src))
	n.name = name
	return n


static func build(root):
	var g = _node(Node, GLOBAL_SRC, "global")
	root.add_child(g)
	var canvas = _node(Node2D, CANVAS_SRC, "Canvas")
	var grid_layer = Node2D.new()
	grid_layer.name = "Grid"
	canvas.add_child(grid_layer)
	canvas.grid = grid_layer
	var tools = Node.new()
	tools.name = "Overlay_Tools"
	tools.add_child(_node(Node, GRID_SRC, "Grid_Tool"))
	canvas.add_child(tools)
	g.canvas = canvas

	var editor = _node(Control, EDITOR_SRC, "Editor")
	root.add_child(editor)
	editor.add_child(canvas)
	var warning = _node(Node, WARNING_SRC, "Warning_Dialog")
	editor.add_child(warning)
	editor.warning_dialog = warning
	g.editor = editor
	var options = ConfirmationDialog.new()
	options.name = "Export_Options_Dialog"
	var box = VBoxContainer.new()
	box.name = "VBoxContainer"
	options.add_child(box)
	var type = OptionButton.new()
	type.name = "Type_OptionButton"
	for item in ["Normal", "2x Upscale", "Multiplane", "Heightmap"]:
		type.add_item(item)
	box.add_child(type)
	for check in ["OpenFolder_CheckBox", "ExportTrace_CheckBox"]:
		var c = CheckBox.new()
		c.name = check
		box.add_child(c)
	editor.add_child(options)
	editor.add_child(_node(FileDialog, EXPORT_SRC, "Export_Dialog"))
	return g


static func teardown(root):
	for name in ["Editor", "global"]:
		if root.has_node(name):
			root.get_node(name).free()


# Buttons in the dialog's button bar with this text.
static func buttons(dialog, text):
	var n = 0
	for child in dialog.get_ok().get_parent().get_children():
		if child is Button and child.text == text:
			n += 1
	return n
