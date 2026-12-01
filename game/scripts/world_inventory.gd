extends ColorRect
## Inventaire du monde ouvert (provisoire) : « INVENTAIRE », le pistolet usé en grand (3D, il tourne
## lentement), et une grille de cases encore vides. Même interface que inventory_ui.gd
## (open(), next_page(), visible) pour que hud.gd puisse l'utiliser à sa place.

const UI = preload("res://scripts/ui.gd")
const PistolView = preload("res://scripts/pistol_view.gd")
const COLS := 8
const ROWS := 3

var p
var view
var slots: Array[PanelContainer] = []
var items_l: Label
var use_b: Button
var selected := ""           # objet sélectionné (clic sur une case)
var slot_ids: Array[String] = []   # objet de chaque case remplie (repéré par la quête)
const Items = preload("res://scripts/items.gd")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	material = UI.blur_material(Color(0.04, 0.03, 0.11, 0.7))
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS     # le pistolet tourne même jeu en pause
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(col)

	var title := Label.new()
	title.text = "INVENTAIRE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(title, 64)
	title.add_theme_color_override("font_color", UI.YELLOW)
	col.add_child(title)

	# --- le pistolet en gros plan
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.05, 0.14, 0.75), 18, 10.0, 10.0))
	col.add_child(frame)
	view = PistolView.new(Vector2(900, 290))
	frame.add_child(view)

	var name_l := Label.new()
	name_l.text = "PISTOLET USÉ"
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.add_theme_font_size_override("font_size", 28)
	name_l.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	col.add_child(name_l)
	var desc := Label.new()
	desc.text = "Trouvé à ton réveil, près de la sphère. Son cristal est gris et éteint."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 18)
	desc.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	col.add_child(desc)

	# --- cases (objets ramassés)
	var grid := GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var gc := CenterContainer.new()
	gc.add_child(grid)
	col.add_child(gc)
	for i in COLS * ROWS:
		var s := PanelContainer.new()
		s.custom_minimum_size = Vector2(76, 76)
		var st := UI.box(Color(0.08, 0.07, 0.18, 0.8), 10, 6.0, 6.0)
		st.border_color = Color(1.0, 0.8, 0.42, 0.22)
		st.set_border_width_all(2)
		s.add_theme_stylebox_override("panel", st)
		grid.add_child(s)
		slots.append(s)

	# fiche de l'objet sélectionné + bouton UTILISER
	var info := HBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 20)
	col.add_child(info)
	items_l = Label.new()
	items_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	items_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	items_l.custom_minimum_size = Vector2(760, 0)
	items_l.add_theme_font_size_override("font_size", 17)
	items_l.add_theme_color_override("font_color", Color(0.75, 0.85, 0.8))
	info.add_child(items_l)
	use_b = Button.new()
	use_b.text = "UTILISER"
	use_b.custom_minimum_size = Vector2(150, 44)
	use_b.add_theme_font_size_override("font_size", 18)
	use_b.pressed.connect(_use)
	use_b.visible = false
	info.add_child(use_b)

	var hint := Label.new()
	hint.text = "I / Échap / Select : fermer"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	col.add_child(hint)


func open(player) -> void:
	p = player
	visible = true
	view.reset_pose()
	_refresh()


## Remplit les cases avec les objets possédés (icône + quantité). Clic sur une case : sa fiche.
func _refresh() -> void:
	for sl in slots:
		for c in sl.get_children():
			c.queue_free()
		sl.tooltip_text = ""
		sl.modulate = Color.WHITE
	var i := 0
	slot_ids.clear()
	var owned: Array[String] = []
	for id in Items.LIST:
		var it: Dictionary = Items.LIST[id]
		var n := Items.count(p, id)
		if n <= 0:
			continue
		owned.append(id)
		slot_ids.append(id)
		var sl := slots[i]
		i += 1
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_ALL
		b.tooltip_text = "%s × %d" % [it["name"], n]
		b.pressed.connect(func(): _select(id))
		sl.add_child(b)
		var ic := TextureRect.new()
		ic.texture = load(it["icon"])
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
		var q := Label.new()
		q.text = "×%d" % n
		q.add_theme_font_size_override("font_size", 18)
		q.add_theme_constant_override("outline_size", 6)
		q.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		q.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		q.offset_left = -44
		q.offset_top = -26
		q.offset_right = -2
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(q)
		if id == selected:
			sl.modulate = Color(1.3, 1.25, 1.0)
	if not owned.has(selected):
		selected = owned[0] if not owned.is_empty() else ""
		if selected != "":
			slots[0].modulate = Color(1.3, 1.25, 1.0)
	if selected == "":
		items_l.text = "Rien pour l'instant. Caresse les chats mousse de la forêt..."
		use_b.visible = false
		return
	var it: Dictionary = Items.LIST[selected]
	var txt := "%s × %d — %s" % [it["name"], Items.count(p, selected), it["desc"]]
	if it["use"]:
		txt += "\nPV : %d / %d" % [int(ceil(p.hp)), int(p.max_hp())]
	items_l.text = txt
	use_b.visible = it["use"]
	use_b.disabled = selected == "potion_heal" and p.hp >= p.max_hp()


## Case d'un objet (pour la mettre en surbrillance), ou null.
func slot_of(id: String) -> Control:
	var k := slot_ids.find(id)
	return slots[k] if k >= 0 else null


func _select(id: String) -> void:
	selected = id
	_refresh()


func _use() -> void:
	if selected == "potion_heal" and p.use_potion():
		if p.hud:
			p.hud.flash_message("+%d PV" % int(p.POTION_HEAL))
	_refresh()


func next_page(_dir: int) -> void:
	pass
