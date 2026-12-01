extends ColorRect
## Menu pause > TEST : outils pour tout tester dans l'aventure. Pour l'instant : ajouter des objets.
## Clic sur un objet : sélecteur de nombre + AJOUTER (va directement dans l'inventaire).

const UI = preload("res://scripts/ui.gd")
const Items = preload("res://scripts/items.gd")

signal close_requested

var p
var list: VBoxContainer
var picker: HBoxContainer
var picker_l: Label
var spin: SpinBox
var result_l: Label
var current := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	material = UI.blur_material(Color(0.04, 0.03, 0.11, 0.75))
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 0)
	panel.add_theme_stylebox_override("panel", UI.box(Color(0.07, 0.06, 0.16, 0.95), 16, 30.0, 26.0))
	cc.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	panel.add_child(col)
	var title := Label.new()
	title.text = "TEST"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(title, 52)
	col.add_child(title)
	var sub := Label.new()
	sub.text = "Ajouter des objets dans l'inventaire"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(0.75, 0.78, 0.9))
	col.add_child(sub)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	col.add_child(list)
	for id in Items.TEST_ITEMS:
		var it: Dictionary = Items.LIST[id]
		var b := Button.new()
		b.text = "   " + it["name"]
		b.icon = load(it["icon"])
		b.expand_icon = false
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 64)
		b.add_theme_font_size_override("font_size", 20)
		b.add_theme_constant_override("icon_max_width", 52)
		b.pressed.connect(func(): _pick(id))
		list.add_child(b)
	# sélecteur de nombre (caché tant qu'aucun objet n'est choisi)
	picker = HBoxContainer.new()
	picker.alignment = BoxContainer.ALIGNMENT_CENTER
	picker.add_theme_constant_override("separation", 14)
	picker.visible = false
	col.add_child(picker)
	picker_l = Label.new()
	picker_l.add_theme_font_size_override("font_size", 18)
	picker.add_child(picker_l)
	spin = SpinBox.new()
	spin.min_value = 1
	spin.max_value = 9999
	spin.value = 10
	spin.custom_minimum_size = Vector2(140, 44)
	picker.add_child(spin)
	var add := Button.new()
	add.text = "AJOUTER"
	add.custom_minimum_size = Vector2(140, 44)
	add.add_theme_font_size_override("font_size", 18)
	add.pressed.connect(_add)
	picker.add_child(add)
	result_l = Label.new()
	result_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_l.add_theme_font_size_override("font_size", 17)
	result_l.add_theme_color_override("font_color", Color(0.6, 1.0, 0.7))
	col.add_child(result_l)
	var back := Button.new()
	back.text = "RETOUR"
	back.custom_minimum_size = Vector2(0, 46)
	back.add_theme_font_size_override("font_size", 18)
	back.pressed.connect(func(): close_requested.emit())
	col.add_child(back)


func _pick(id: String) -> void:
	current = id
	picker.visible = true
	picker_l.text = Items.LIST[id]["name"] + " :"
	result_l.text = "Tu en as %d." % Items.count(p, id)
	spin.get_line_edit().call_deferred("grab_focus")


func _add() -> void:
	if current == "" or p == null:
		return
	var n := int(spin.value)
	Items.add(p, current, n)
	result_l.text = "+%d %s · tu en as maintenant %d." % [n, Items.LIST[current]["name"].to_lower(), Items.count(p, current)]


func open(player) -> void:
	p = player
	visible = true
	picker.visible = false
	result_l.text = ""
	current = ""
	if list.get_child_count() > 0:
		(list.get_child(0) as Button).call_deferred("grab_focus")


func next_page(_dir: int) -> void:
	pass


func handle(_ev: InputEvent) -> bool:
	return false
