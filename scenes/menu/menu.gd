extends Control

const Controls = preload("res://scripts/player_controls.gd")
const GAME = preload("res://scenes/game/game.tscn")
var controls := Controls.new()
var key_buttons: Array[Button] = []
var status: Label
var waiting := Vector2i(-1, -1)
var device_selects: Array[OptionButton] = []
var testing := false
var test_button: Button
var test_labels: Array[Label] = []

func _ready() -> void:
	controls.load_settings()
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 560
	column.add_theme_constant_override("separation", 10)
	center.add_child(column)
	var title := Label.new()
	title.text = "SPACE SHOOTER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	column.add_child(title)
	var solo := Button.new()
	solo.text = "Jouer en solo"
	solo.pressed.connect(func(): start(false))
	column.add_child(solo)
	var coop := Button.new()
	coop.text = "Coopération locale"
	coop.pressed.connect(func(): start(true))
	column.add_child(coop)
	var heading := Label.new()
	heading.text = "Commandes · cliquez sur une touche pour la modifier"
	column.add_child(heading)
	var grid := GridContainer.new()
	grid.columns = 3
	column.add_child(grid)
	for text in ["Action", "Joueur 1", "Joueur 2"]:
		var label := Label.new()
		label.text = text
		grid.add_child(label)
	for a in range(Controls.ACTIONS.size()):
		var label := Label.new()
		label.text = ["Gauche", "Droite", "Haut", "Bas", "Tirer"][a]
		grid.add_child(label)
		for p in range(2):
			var button := Button.new()
			button.custom_minimum_size.x = 150
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.pressed.connect(func():
				if testing:
					stop_test()
				waiting = Vector2i(p, a)
				status.text = "Appuyez sur une touche (Échap pour annuler).")
			grid.add_child(button)
			key_buttons.append(button)
	var device_label := Label.new()
	device_label.text = "Périphérique"
	grid.add_child(device_label)
	for p in range(2):
		var choice := OptionButton.new()
		choice.add_item("Clavier", 0)
		for id in Input.get_connected_joypads():
			choice.add_item("Manette %d" % (id + 1), id + 1)
		grid.add_child(choice)
		device_selects.append(choice)
		choice.item_selected.connect(func(_index: int):
			if testing:
				stop_test())
	var reset := Button.new()
	reset.text = "Rétablir les touches par défaut"
	reset.pressed.connect(func():
		if testing:
			stop_test()
		controls.reset_keys()
		waiting = Vector2i(-1, -1)
		save_keys()
		refresh_keys())
	column.add_child(reset)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status)
	var warning := Label.new()
	warning.text = "Clavier partagé : certaines combinaisons peuvent être bloquées par le matériel (ghosting)."
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warning.custom_minimum_size.x = 560
	column.add_child(warning)
	test_button = Button.new()
	test_button.text = "Tester les commandes"
	test_button.pressed.connect(toggle_test)
	column.add_child(test_button)
	for p in range(2):
		var indicator := Label.new()
		indicator.text = "J%d : —" % (p + 1)
		column.add_child(indicator)
		test_labels.append(indicator)
	var exit := Button.new()
	exit.text = "Quitter"
	exit.pressed.connect(func(): get_tree().quit())
	column.add_child(exit)
	refresh_keys()
	solo.grab_focus()

func refresh_keys() -> void:
	for a in range(Controls.ACTIONS.size()):
		for p in range(2):
			var key: int = controls.keys[p][a]
			key_buttons[a * 2 + p].text = OS.get_keycode_string(key if DisplayServer.get_name() == "headless" else DisplayServer.keyboard_get_keycode_from_physical(key))

func toggle_test() -> void:
	if testing:
		stop_test()
		return
	waiting = Vector2i(-1, -1)
	for p in range(2):
		controls.devices[p] = device_selects[p].get_selected_id() - 1
	if controls.devices[0] >= 0 and controls.devices[0] == controls.devices[1]:
		status.text = "Choisissez une manette différente pour chaque joueur."
		return
	controls.install()
	testing = true
	test_button.text = "Terminer le test (Échap)"
	test_button.release_focus()
	status.text = "Maintenez plusieurs commandes simultanément."
	refresh_test()

func stop_test() -> void:
	testing = false
	test_button.text = "Tester les commandes"
	for p in range(2):
		test_labels[p].text = "J%d : —" % (p + 1)
	status.text = ""

func detected_actions(player: int) -> Array[String]:
	var detected: Array[String] = []
	for a in range(Controls.ACTIONS.size()):
		if Input.is_action_pressed("p%d_%s" % [player + 1, Controls.ACTIONS[a]]):
			detected.append(["Gauche", "Droite", "Haut", "Bas", "Tir"][a])
	return detected

func refresh_test() -> void:
	for p in range(2):
		var detected := detected_actions(p)
		test_labels[p].text = "J%d (%d/5) : %s" % [p + 1, detected.size(), " · ".join(detected) if not detected.is_empty() else "—"]

func _process(_delta: float) -> void:
	if testing:
		refresh_test()

func _input(event: InputEvent) -> void:
	if testing:
		if event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
			get_viewport().set_input_as_handled()
			if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
				stop_test()
		return
	if waiting.x < 0 or not event is InputEventKey or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	if event.physical_keycode == KEY_ESCAPE:
		status.text = "Modification annulée."
	elif controls.rebind(waiting.x, waiting.y, event.physical_keycode):
		save_keys()
		refresh_keys()
	else:
		status.text = "Cette touche est déjà utilisée."
	waiting = Vector2i(-1, -1)

func save_keys() -> void:
	status.text = "Commandes enregistrées." if controls.save_settings() == OK else "Impossible d'enregistrer les commandes."

func start(coop: bool) -> void:
	if testing:
		stop_test()
		return
	for p in range(2):
		controls.devices[p] = device_selects[p].get_selected_id() - 1
	if coop and controls.devices[0] >= 0 and controls.devices[0] == controls.devices[1]:
		status.text = "Choisissez une manette différente pour chaque joueur."
		return
	var game = GAME.instantiate()
	game.local_coop = coop
	# Preserve the legacy solo controls when defaults and keyboard are selected.
	if coop or controls.keys[0] != Controls.DEFAULT_KEYS[0] or controls.devices[0] >= 0:
		game.controls = controls
	get_tree().change_scene_to_node(game)
