extends RefCounted

const ACTIONS := ["move_left", "move_right", "move_up", "move_down", "fire"]
const DEFAULT_KEYS := [[KEY_A, KEY_D, KEY_W, KEY_S, KEY_SPACE],
	[KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_KP_ENTER]]
const BUTTONS := [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT,
	JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_A]
const PATH := "user://settings.cfg"

var keys: Array = DEFAULT_KEYS.duplicate(true)
# -1 means keyboard; nonnegative values are individual Godot joypad IDs.
var devices: Array[int] = [-1, -1]
var path: String

func _init(save_path: String = PATH) -> void:
	path = save_path

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	var candidate: Variant = cfg.get_value("controls", "keys", [])
	if candidate is Array and candidate.size() == 2:
		var valid := true
		var seen := {}
		for row in candidate:
			if not row is Array or row.size() != ACTIONS.size():
				valid = false
				break
			for key in row:
				if not key is int or key <= 0 or seen.has(key):
					valid = false
				seen[key] = true
		if valid:
			keys = candidate.duplicate(true)

func save_settings() -> Error:
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "keys", keys)
	return cfg.save(path)

func rebind(player: int, index: int, key: int) -> bool:
	if key <= 0:
		return false
	for p in range(2):
		for a in range(ACTIONS.size()):
			if keys[p][a] == key and (p != player or a != index):
				return false
	keys[player][index] = key
	return true

func reset_keys() -> void:
	keys = DEFAULT_KEYS.duplicate(true)

func install() -> void:
	for p in range(2):
		for a in range(ACTIONS.size()):
			var action := "p%d_%s" % [p + 1, ACTIONS[a]]
			if not InputMap.has_action(action):
				InputMap.add_action(action, 0.2)
			Input.action_release(action)
			InputMap.action_erase_events(action)
			if devices[p] < 0:
				var key := InputEventKey.new()
				key.physical_keycode = keys[p][a]
				InputMap.action_add_event(action, key)
			else:
				var button := InputEventJoypadButton.new()
				button.device = devices[p]
				button.button_index = BUTTONS[a]
				InputMap.action_add_event(action, button)
				if a < 4:
					var axis := InputEventJoypadMotion.new()
					axis.device = devices[p]
					axis.axis = JOY_AXIS_LEFT_X if a < 2 else JOY_AXIS_LEFT_Y
					axis.axis_value = -1.0 if a % 2 == 0 else 1.0
					InputMap.action_add_event(action, axis)
