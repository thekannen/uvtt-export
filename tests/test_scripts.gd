extends Reference

# The scene-facing scripts run only inside Wonderdraft; here we check that
# each one compiles in Godot 3.0 and has the entry points the others call.

var t


func test_mod_scripts_compile():
	var expect = {
		"main.gd": ["_cartouche_init", "_ready"],
		"export_ui.gd": ["install", "options", "current_plan"],
		"export_runner.gd": ["run"],
	}
	for file in expect:
		var script = t.mod_script(file)
		t.assert_true(script != null, file + " loads")
		if script == null:
			continue
		var node = Node.new()
		node.set_script(script)
		for method in expect[file]:
			t.assert_true(node.has_method(method), file + " has " + method)
		node.free()
	return true
