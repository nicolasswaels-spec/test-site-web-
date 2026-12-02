extends HBoxContainer
## Sélecteur de quantité utilisable à la souris ET à la manette : [ − ]  12  [ + ]  [ MAX ].
## (Le SpinBox de Godot demande de taper au clavier dans son champ : inutilisable dans nos menus.)
## Boutons focalisables : A sur « − » / « + » change la valeur ; la croix ou le stick vont de l'un à l'autre.
## Remplace un SpinBox : mêmes propriétés value / min_value / max_value et signal value_changed.

signal value_changed(v: float)

var min_value := 1.0
var max_value := 99.0
var value := 1.0:
	set(v):
		var nv := clampf(roundf(v), min_value, maxf(min_value, max_value))
		var changed := nv != value
		value = nv
		if num:
			num.text = str(int(value))
		if changed:
			value_changed.emit(value)
var num: Label
var minus_b: Button
var plus_b: Button
var max_b: Button
var step_big := 10.0


func _init(lo := 1.0, hi := 99.0, v := 1.0, with_max := true, big := false) -> void:
	min_value = lo
	max_value = hi
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 8)
	if big:
		var mb := _btn("−10")
		mb.custom_minimum_size.x = 64
		mb.pressed.connect(func(): value -= step_big)
	minus_b = _btn("−")
	minus_b.pressed.connect(func(): value -= 1.0)
	num = Label.new()
	num.custom_minimum_size = Vector2(64, 44)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.add_theme_font_size_override("font_size", 26)
	num.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	var nb := StyleBoxFlat.new()
	nb.bg_color = Color(0.05, 0.05, 0.1, 0.85)
	nb.border_color = Color(1.0, 0.8, 0.42, 0.5)
	nb.set_border_width_all(2)
	nb.set_corner_radius_all(6)
	num.add_theme_stylebox_override("normal", nb)
	add_child(num)
	plus_b = _btn("+")
	plus_b.pressed.connect(func(): value += 1.0)
	if big:
		var pb := _btn("+10")
		pb.custom_minimum_size.x = 64
		pb.pressed.connect(func(): value += step_big)
	max_b = _btn("MAX")
	max_b.custom_minimum_size = Vector2(72, 44)
	max_b.pressed.connect(func(): value = max_value)
	max_b.visible = with_max
	value = v
	num.text = str(int(value))


func _btn(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(48, 44)
	b.add_theme_font_size_override("font_size", 24)
	b.focus_mode = Control.FOCUS_ALL
	add_child(b)
	return b


## Molette sur le sélecteur : ±1 (Maj : ±10).
func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		var k := step_big if ev.shift_pressed else 1.0
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			value += k
			accept_event()
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			value -= k
			accept_event()


func set_range(lo: float, hi: float) -> void:
	min_value = lo
	max_value = maxf(lo, hi)
	value = value
