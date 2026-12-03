extends Node
## Déclare les actions d'entrée au démarrage.
## On utilise les touches PHYSIQUES : W/A/S/D correspondent à Z/Q/S/D sur un clavier AZERTY.

func _ready() -> void:
	_key("move_forward", KEY_W)
	_key("move_back", KEY_S)
	_key("move_left", KEY_A)
	_key("move_right", KEY_D)
	_key("move_forward", KEY_UP)
	_key("move_back", KEY_DOWN)
	_key("move_left", KEY_LEFT)
	_key("move_right", KEY_RIGHT)
	_key("jump", KEY_SPACE)
	_key("sprint", KEY_SHIFT)
	_key("reload", KEY_R)
	_key("interact", KEY_E)
	_key("weapon_1", KEY_1)
	_key("weapon_2", KEY_2)
	_key("weapon_3", KEY_3)
	_key("weapon_4", KEY_4)
	_key("inventory", KEY_I)
	_key("inventory", KEY_TAB)
	_key("map", KEY_M)
	_key("map", KEY_SEMICOLON)   # touche « M » d'un clavier AZERTY (touches physiques)
	_key("cycle_piece", KEY_F)
	_key("piece_wall", KEY_F1)
	_key("piece_floor", KEY_F2)
	_key("piece_ramp", KEY_F3)
	_key("pause", KEY_ESCAPE)
	_key("repair", KEY_G)
	_key("upgrade", KEY_T)
	_key("build_material", KEY_V)
	_key("edit", KEY_X)
	_key("trap", KEY_B)
	_key("skill", KEY_C)
	_key("quick_use", KEY_H)       # aventure : emplacement rapide (potion) — même place en AZERTY
	_mouse("fire", MOUSE_BUTTON_LEFT)
	_mouse("aim", MOUSE_BUTTON_RIGHT)

	# --- Manette (Xbox / PlayStation), disposition proche de Fortnite
	_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_axis("look_left", JOY_AXIS_RIGHT_X, -1.0)
	_axis("look_right", JOY_AXIS_RIGHT_X, 1.0)
	_axis("look_up", JOY_AXIS_RIGHT_Y, -1.0)
	_axis("look_down", JOY_AXIS_RIGHT_Y, 1.0)
	_axis("fire", JOY_AXIS_TRIGGER_RIGHT, 1.0)    # RT / R2
	_axis("aim", JOY_AXIS_TRIGGER_LEFT, 1.0)      # LT / L2
	_button("jump", JOY_BUTTON_A)                 # A / Croix
	_button("build_toggle", JOY_BUTTON_B)         # B / Rond
	_button("reload", JOY_BUTTON_X)               # X / Carré
	_button("interact", JOY_BUTTON_X)
	_button("weapon_swap", JOY_BUTTON_Y)          # Y / Triangle : fusil <-> hache
	_button("weapon_prev", JOY_BUTTON_LEFT_SHOULDER)
	_button("weapon_next", JOY_BUTTON_RIGHT_SHOULDER)
	_button("sprint_toggle", JOY_BUTTON_LEFT_STICK)   # clic stick gauche
	_button("piece_next", JOY_BUTTON_DPAD_LEFT)
	_button("skill", JOY_BUTTON_DPAD_LEFT)       # hors construction : compétence (boule de feu)
	_button("edit", JOY_BUTTON_DPAD_RIGHT)
	_button("quick_use", JOY_BUTTON_DPAD_RIGHT)   # aventure : potion rapide (edit ne sert qu'en défense)
	_button("trap", JOY_BUTTON_RIGHT_STICK)   # clic stick droit : barbelés
	_button("upgrade", JOY_BUTTON_DPAD_UP)
	_button("map", JOY_BUTTON_DPAD_UP)           # aventure : carte (la croix ne sert pas en exploration)
	_button("repair", JOY_BUTTON_DPAD_DOWN)
	# En mode construction : RT = mur, LT = sol, RB = rampe
	_axis("pad_build_wall", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_axis("pad_build_floor", JOY_AXIS_TRIGGER_LEFT, 1.0)
	_button("pad_build_ramp", JOY_BUTTON_RIGHT_SHOULDER)
	_button("pause", JOY_BUTTON_START)
	_button("inventory", JOY_BUTTON_BACK)   # bouton Vue / Share
	# Navigation dans les menus à la manette
	_button("ui_accept", JOY_BUTTON_A)
	_button("ui_cancel", JOY_BUTTON_B)
	_button("ui_up", JOY_BUTTON_DPAD_UP)
	_button("ui_down", JOY_BUTTON_DPAD_DOWN)
	_button("ui_left", JOY_BUTTON_DPAD_LEFT)
	_button("ui_right", JOY_BUTTON_DPAD_RIGHT)
	# stick gauche : géré par stick_nav.gd (menus natifs) et hud.gd _stick_nav (menus en jeu),
	# un pas par poussée — les évènements bruts du stick arrivaient en rafale
	for a in ["ui_up", "ui_down", "ui_left", "ui_right"]:
		for e in InputMap.action_get_events(a):
			if e is InputEventJoypadMotion:
				InputMap.action_erase_event(a, e)
	for a in ["move_left", "move_right", "move_forward", "move_back"]:
		InputMap.action_set_deadzone(a, 0.2)
	for a in ["look_left", "look_right", "look_up", "look_down"]:
		InputMap.action_set_deadzone(a, 0.12)
	for a in ["fire", "aim", "pad_build_wall", "pad_build_floor"]:
		InputMap.action_set_deadzone(a, 0.35)

	# Navigation manuelle des menus en jeu (par joueur : voir setup_player)
	_key("nav_up", KEY_UP)
	_key("nav_down", KEY_DOWN)
	_key("nav_left", KEY_LEFT)
	_key("nav_right", KEY_RIGHT)
	_key("nav_accept", KEY_ENTER)
	_key("nav_accept", KEY_KP_ENTER)
	_key("nav_back", KEY_ESCAPE)
	_button("nav_up", JOY_BUTTON_DPAD_UP)
	_button("nav_down", JOY_BUTTON_DPAD_DOWN)
	_button("nav_left", JOY_BUTTON_DPAD_LEFT)
	_button("nav_right", JOY_BUTTON_DPAD_RIGHT)
	_axis("nav_up", JOY_AXIS_LEFT_Y, -1.0)
	_axis("nav_down", JOY_AXIS_LEFT_Y, 1.0)
	_axis("nav_left", JOY_AXIS_LEFT_X, -1.0)
	_axis("nav_right", JOY_AXIS_LEFT_X, 1.0)
	_button("nav_accept", JOY_BUTTON_A)
	_button("nav_back", JOY_BUTTON_B)
	for a in ["nav_up", "nav_down", "nav_left", "nav_right"]:
		InputMap.action_set_deadzone(a, 0.6)

	# Copie de référence de toutes les actions du jeu (pour les dupliquer par joueur)
	for action in InputMap.get_actions():
		var name := String(action)
		if name.begins_with("ui_"):
			continue
		base_actions[name] = [InputMap.action_get_deadzone(action), InputMap.action_get_events(action).duplicate()]
	for action in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_accept", "ui_cancel", "ui_select", "ui_focus_next", "ui_focus_prev"]:
		ui_backup[action] = InputMap.action_get_events(action).duplicate()
	setup_player(0, true, -2)


# ------------------------------------------------------------------ joueurs

var base_actions := {}
var ui_backup := {}
## Dernier périphérique utilisé (pour savoir si le joueur 1 joue à la manette)
var last_kind := "kbm"
var last_pad := -1
var prev_kind := "kbm"
var prev_pad := -1


## Crée les actions « nom@index » d'un joueur.
## kbm : clavier + souris ; pad : -2 toutes les manettes, -1 aucune, sinon l'identifiant de la manette.
func setup_player(index: int, kbm: bool, pad: int) -> void:
	for name in base_actions:
		var act: String = "%s@%d" % [name, index]
		if InputMap.has_action(act):
			InputMap.erase_action(act)
		InputMap.add_action(act, base_actions[name][0])
		for ev in base_actions[name][1]:
			if ev is InputEventKey or ev is InputEventMouseButton:
				if kbm:
					InputMap.action_add_event(act, ev)
			elif pad != -1:
				var d: InputEvent = ev.duplicate()
				d.device = -1 if pad == -2 else pad
				InputMap.action_add_event(act, d)


## En jeu, les menus se pilotent « à la main » par joueur : on coupe la navigation
## automatique de Godot (sinon la manette d'un joueur bougerait le menu de l'autre).
func set_builtin_ui_nav(enabled: bool) -> void:
	for action in ui_backup:
		InputMap.action_erase_events(action)
		if enabled:
			for ev in ui_backup[action]:
				InputMap.action_add_event(action, ev)


func _input(event: InputEvent) -> void:
	# état AVANT cet évènement (utile pour savoir si une manette « nouvelle » appuie sur Start)
	prev_kind = last_kind
	prev_pad = last_pad
	if event is InputEventJoypadButton and event.pressed:
		last_kind = "pad"
		last_pad = event.device
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		last_kind = "pad"
		last_pad = event.device
	elif (event is InputEventKey and event.pressed) or event is InputEventMouseButton:
		last_kind = "kbm"


func _ensure(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)


func _key(action: String, code: Key) -> void:
	_ensure(action)
	var e := InputEventKey.new()
	e.physical_keycode = code
	InputMap.action_add_event(action, e)


func _mouse(action: String, button: MouseButton) -> void:
	_ensure(action)
	var e := InputEventMouseButton.new()
	e.button_index = button
	InputMap.action_add_event(action, e)


func _button(action: String, button: JoyButton) -> void:
	_ensure(action)
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.device = -1
	if not InputMap.action_has_event(action, e):
		InputMap.action_add_event(action, e)


func _axis(action: String, axis: JoyAxis, direction: float) -> void:
	_ensure(action)
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = direction
	e.device = -1
	if not InputMap.action_has_event(action, e):
		InputMap.action_add_event(action, e)
