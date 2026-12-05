extends SceneTree

# Runs every test_* method of every tests/test_*.gd in stock Godot 3.0.6:
#   godot --no-window --path tests -s run_tests.gd
# Prints one line per failure, then "PASS n / FAIL n", and quits with 1 on any
# failure. Test scripts extend Reference and get this runner as `t`. Every
# test ends with `return true`: a script error aborts the test, call() then
# returns null, and the test counts as failed ("did not finish").

var failures = 0
var passes = 0
var current = ""


func _init():
	var dir = Directory.new()
	var names = []
	if dir.open("res://") == OK:
		dir.list_dir_begin(true, true)
		var name = dir.get_next()
		while name != "":
			if name.begins_with("test_") and name.ends_with(".gd"):
				names.append(name)
			name = dir.get_next()
		dir.list_dir_end()
	names.sort()
	for name in names:
		var script = load("res://" + name)
		# A test file that does not parse fails the run instead of hanging it.
		if script == null or not script.can_instance():
			current = name
			_fail("does not load (parse error above?)", null, name)
			continue
		var suite = script.new()
		suite.t = self
		for m in suite.get_method_list():
			if str(m["name"]).begins_with("test_"):
				current = name + ":" + m["name"]
				var before = failures
				var finished = suite.call(m["name"])
				if typeof(finished) != TYPE_BOOL or not finished:
					_fail("did not finish (script error above?)", finished, true)
				if failures == before:
					passes += 1
	print("PASS %d / FAIL %d" % [passes, failures])
	OS.exit_code = 1 if failures > 0 else 0
	quit()


func mod_script(file):
	return load(ProjectSettings.globalize_path("res://").plus_file("../mod").plus_file(file))


func assert_eq(actual, expected, msg):
	if typeof(actual) != typeof(expected) and not (_is_num(actual) and _is_num(expected)):
		_fail(msg, actual, expected)
	elif actual != expected:
		_fail(msg, actual, expected)


func assert_near(actual, expected, msg):
	if abs(float(actual) - float(expected)) > 0.0001:
		_fail(msg, actual, expected)


func assert_true(value, msg):
	if not value:
		_fail(msg, value, true)


func _is_num(v):
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_REAL


func _fail(msg, actual, expected):
	failures += 1
	print("FAIL %s: %s (got %s, expected %s)" % [current, msg, str(actual), str(expected)])
