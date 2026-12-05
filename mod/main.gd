extends Node

# UVTT Export: adds "Universal VTT" to Wonderdraft's Export Options.
#
# Cartouche starts mods before Wonderdraft's editor is built, so this waits
# for the export dialogs, then adds the entry (export_ui.gd) and the export
# itself (export_runner.gd). It checks again every few seconds and adds the
# entry back if Wonderdraft rebuilt the dialog. Nothing of Wonderdraft's is
# changed or disconnected: we only add an item, controls and a button.

const OPTIONS_PATH = "/root/Editor/Export_Options_Dialog"
const TYPE_PATH = "/root/Editor/Export_Options_Dialog/VBoxContainer/Type_OptionButton"
const EXPORT_PATH = "/root/Editor/Export_Dialog"
const CHECK_SECONDS = 2.0
const GIVE_UP_SECONDS = 120.0

var _info = {}
var _ui = null
var _dialog_id = 0
var _runner = null
var _waited = 0.0
var _gave_up = false


func _cartouche_init(info):
	_info = info


func _ready():
	var timer = Timer.new()
	timer.wait_time = CHECK_SECONDS
	timer.connect("timeout", self, "_check")
	add_child(timer)
	timer.start()
	call_deferred("_check")


func _check():
	var why = _missing()
	if why != "":
		_waited += CHECK_SECONDS
		if _waited >= GIVE_UP_SECONDS and not _gave_up:
			_gave_up = true
			print("uvtt-export: not available: " + why)
		return
	if _runner == null:
		_runner = _new_script("export_runner.gd")
		_runner.data_dir = str(_info["data_dir"])
		add_child(_runner)
	# Godot 3.0 has no is_instance_valid: the dialog is known by its id.
	var options = get_node(OPTIONS_PATH)
	if _ui == null or _dialog_id != options.get_instance_id():
		if _ui != null:
			_ui.queue_free()
		_dialog_id = options.get_instance_id()
		_ui = _new_script("export_ui.gd")
		_ui.data_dir = str(_info["data_dir"])
		_ui.runner = _runner
		add_child(_ui)
		_ui.install(options)


# What Wonderdraft lacks that we need, or "" when everything is there.
func _missing():
	if not has_node(TYPE_PATH) or not has_node(EXPORT_PATH):
		return "Wonderdraft's export dialogs were not found"
	if get_node(TYPE_PATH).get_item_count() < 4:
		return "Wonderdraft's export types are not set up yet"
	var export_dialog = get_node(EXPORT_PATH)
	for method in ["export_image"]:
		if not export_dialog.has_method(method):
			return "Wonderdraft's export dialog has no " + method
	return ""


func _new_script(file):
	var script = load(str(_info["mod_dir"]).plus_file(file))
	var node = Node.new()
	node.set_script(script)
	return node
