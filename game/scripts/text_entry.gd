extends CanvasLayer
## Saisie d'un texte (nom d'une sauvegarde, d'un animal) au clavier OU à la manette.
## Clavier : on tape directement (Entrée valide, Échap annule, Retour arrière efface).
## Manette : clavier à l'écran (croix / stick pour se déplacer, A pour la touche, B efface, Start valide,
## Y : au hasard si proposé). La fenêtre capte toutes les touches tant qu'elle est ouverte (rien ne passe
## au jeu ni aux menus dessous) et fonctionne même jeu en pause.
##   TextEntry.open(parent, "NOM DE LA SAUVEGARDE", "texte de départ", 16, func(t): ..., func(): ..., random_cb)

const UI = preload("res://scripts/ui.gd")
const ROWS := [
	["A", "B", "C", "D", "E", "F", "G", "H", "I", "J"],
	["K", "L", "M", "N", "O", "P", "Q", "R", "S", "T"],
	["U", "V", "W", "X", "Y", "Z", "É", "È", "Ç", "-"],
	["MAJ", "ESPACE", "⌫", "OK"],
]

var title := ""
var text := ""
var max_len := 16
var on_done: Callable
var on_cancel: Callable
var random_cb: Callable   # renvoie un nom au hasard (facultatif)
var line: Label
var keys: Array = []       # [rangée][colonne] -> Button
var row := 0
var col := 0
var upper := true          # MAJ : majuscule (automatique pour la 1re lettre)
var _auto_upper := true
var _grace := 0.2          # ignore l'appui qui a ouvert la fenêtre
var _repeat := 0.0
var _prev_dir := Vector2i.ZERO


static func open(parent: Node, t: String, start: String, maxl: int, done: Callable, cancel := Callable(), rnd := Callable()):
	var te = load("res://scripts/text_entry.gd").new()
	te.title = t
	te.text = start.substr(0, maxl)
	te.max_len = maxl
	te.on_done = done
	te.on_cancel = cancel
	te.random_cb = rnd
	parent.get_tree().root.add_child(te)
	return te


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_auto_upper = text == ""
	upper = _auto_upper
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.08, 0.72)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.theme = UI.make_theme()
	dim.add_child(cc)
	var panel := PanelContainer.new()
	var st := UI.box(Color(0.07, 0.05, 0.15, 0.97), 16, 26.0, 20.0)
	st.border_color = Color(1.0, 0.8, 0.42, 0.6)
	st.set_border_width_all(3)
	panel.add_theme_stylebox_override("panel", st)
	cc.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var tl := Label.new()
	tl.text = title
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(tl, 34)
	v.add_child(tl)
	var lp := PanelContainer.new()
	var ls := UI.box(Color(0.95, 0.9, 0.8), 8, 14.0, 6.0)
	lp.add_theme_stylebox_override("panel", ls)
	lp.custom_minimum_size = Vector2(560, 58)
	v.add_child(lp)
	line = Label.new()
	line.add_theme_font_size_override("font_size", 30)
	line.add_theme_color_override("font_color", Color(0.12, 0.08, 0.05))
	line.add_theme_constant_override("outline_size", 0)
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lp.add_child(line)
	var grid := VBoxContainer.new()
	grid.add_theme_constant_override("separation", 6)
	v.add_child(grid)
	for r in ROWS.size():
		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 6)
		grid.add_child(hb)
		var rowk: Array = []
		for c in ROWS[r].size():
			var k: String = ROWS[r][c]
			var b := Button.new()
			b.text = k
			b.focus_mode = Control.FOCUS_ALL
			b.custom_minimum_size = Vector2(52, 52) if k.length() == 1 else Vector2(128 if k != "ESPACE" else 200, 52)
			b.add_theme_font_size_override("font_size", 22 if k.length() == 1 else 18)
			if k.length() > 1 or k == "⌫":
				b.theme_type_variation = "SecondaryButton"
			var rr: int = r
			var ccol: int = c
			b.pressed.connect(func():
				row = rr
				col = ccol
				_press(k))
			hb.add_child(b)
			rowk.append(b)
		keys.append(rowk)
	var help := Label.new()
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.add_theme_font_size_override("font_size", 15)
	help.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95, 0.85))
	help.text = "Clavier : tape le nom · Entrée valide · Échap annule\nManette : A touche · B efface · Start valide · Select annule" \
		+ (" · Y au hasard" if random_cb.is_valid() else "")
	v.add_child(help)
	if random_cb.is_valid():
		var rb := Button.new()
		rb.text = "AU HASARD"
		rb.theme_type_variation = "SecondaryButton"
		rb.custom_minimum_size = Vector2(200, 46)
		rb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		rb.focus_mode = Control.FOCUS_NONE
		rb.pressed.connect(_random)
		v.add_child(rb)
	UI.pop_in(panel)
	_refresh()
	_focus()


func _refresh() -> void:
	line.text = text + "_"
	for r in keys.size():
		for b in keys[r]:
			var k: String = (b as Button).text
			if k.length() == 1 and k != "-":
				(b as Button).text = k.to_upper() if upper else k.to_lower()
	(keys[3][0] as Button).modulate = Color(1.3, 1.2, 0.7) if upper else Color.WHITE


func _focus() -> void:
	row = clampi(row, 0, keys.size() - 1)
	col = clampi(col, 0, keys[row].size() - 1)
	(keys[row][col] as Button).grab_focus()


func _add(s: String) -> void:
	if text.length() >= max_len:
		Sfx.play("empty", -10.0)
		return
	text += s
	if _auto_upper:   # majuscule seulement pour la 1re lettre
		_auto_upper = false
		upper = false
	_refresh()


func _back() -> void:
	if text != "":
		text = text.substr(0, text.length() - 1)
	if text == "":
		_auto_upper = true
		upper = true
	_refresh()


func _press(k: String) -> void:
	match k:
		"MAJ":
			upper = not upper
			_auto_upper = false
			_refresh()
		"ESPACE":
			if text != "" and not text.ends_with(" "):
				_add(" ")
		"⌫":
			_back()
		"OK":
			_finish(true)
		_:
			_add(k.to_upper() if upper else k.to_lower())


func _random() -> void:
	if random_cb.is_valid():
		text = String(random_cb.call()).substr(0, max_len)
		_auto_upper = false
		upper = false
		_refresh()


func _finish(ok: bool) -> void:
	if ok and text.strip_edges() == "":
		Sfx.play("empty", -6.0)
		return
	var t := text.strip_edges()
	queue_free()
	if ok:
		if on_done.is_valid():
			on_done.call(t)
	elif on_cancel.is_valid():
		on_cancel.call()


## Tout ce qui est clavier / manette s'arrête ici ; la souris passe (clic sur les touches).
func _input(ev: InputEvent) -> void:
	if ev is InputEventMouse:
		return
	get_viewport().set_input_as_handled()
	if _grace > 0.0 or not ev.is_pressed():
		return
	if ev is InputEventKey:
		var k := ev as InputEventKey
		match k.keycode:
			KEY_ENTER, KEY_KP_ENTER:
				_finish(true)
			KEY_ESCAPE:
				_finish(false)
			KEY_BACKSPACE:
				_back()
			_:
				if k.unicode >= 32 and not k.ctrl_pressed:
					var ch := char(k.unicode)
					if ch == " " and (text == "" or text.ends_with(" ")):
						return
					if text.length() < max_len:
						text += ch
						_auto_upper = false
						upper = false
						_refresh()
		return
	if ev is InputEventJoypadButton:
		match (ev as InputEventJoypadButton).button_index:
			JOY_BUTTON_A:
				_press(String(ROWS[row][col]))
			JOY_BUTTON_B:
				_back()
			JOY_BUTTON_START:
				_finish(true)
			JOY_BUTTON_BACK:
				_finish(false)
			JOY_BUTTON_Y:
				_random()
			JOY_BUTTON_X:
				_press("ESPACE")
			JOY_BUTTON_DPAD_LEFT:
				_move(Vector2i(-1, 0))
			JOY_BUTTON_DPAD_RIGHT:
				_move(Vector2i(1, 0))
			JOY_BUTTON_DPAD_UP:
				_move(Vector2i(0, -1))
			JOY_BUTTON_DPAD_DOWN:
				_move(Vector2i(0, 1))


func _move(d: Vector2i) -> void:
	if d.y != 0:
		var frac := (col + 0.5) / float(keys[row].size())
		row = posmod(row + d.y, keys.size())
		col = int(frac * keys[row].size())
	else:
		col = posmod(col + d.x, keys[row].size())
	_focus()


## Stick gauche : une case par poussée, répétition si on le maintient.
func _process(delta: float) -> void:
	_grace -= delta
	var v := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	var dir := Vector2i.ZERO
	if v.length() > 0.6:
		dir = Vector2i(signi(roundi(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, signi(roundi(v.y)))
	if dir == Vector2i.ZERO:
		_prev_dir = dir
		return
	if dir != _prev_dir:
		_repeat = 0.35
		_move(dir)
	else:
		_repeat -= delta
		if _repeat <= 0.0:
			_repeat = 0.12
			_move(dir)
	_prev_dir = dir
