extends RefCounted

var path: String


func _init(save_path: String = "user://high_score.cfg") -> void:
	path = save_path


func load_score() -> int:
	var config := ConfigFile.new()
	var error: Error = config.load(path)
	if error != OK:
		return 0
	var value: Variant = config.get_value("scores", "high_score", 0)
	if typeof(value) != TYPE_INT or value < 0:
		return 0
	return value


func save_score(value: int) -> Error:
	var config := ConfigFile.new()
	config.set_value("scores", "high_score", maxi(0, value))
	var temporary_path: String = path + ".tmp"
	var error: Error = config.save(temporary_path)
	if error != OK:
		return error
	return DirAccess.rename_absolute(temporary_path, path)
