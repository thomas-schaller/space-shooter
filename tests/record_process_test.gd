extends SceneTree

const Store = preload("res://scripts/high_score_store.gd")


func _initialize() -> void:
	if OS.get_environment("SPACE_SHOOTER_TEST_USERDATA") != "1":
		push_error("Run via bash tests/run_tests.sh to isolate the user record")
		quit(1)
		return
	var store = Store.new()
	if "--write" in OS.get_cmdline_user_args():
		var error: Error = store.save_score(12345)
		if error != OK:
			push_error("Unable to write test record")
		quit(0 if error == OK else 1)
	else:
		var correct: bool = store.load_score() == 12345
		if not correct:
			push_error("Record must survive process exit")
		else:
			print("PASS: persistent record across two independent processes")
		quit(0 if correct else 1)
