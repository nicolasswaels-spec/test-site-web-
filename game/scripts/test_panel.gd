extends ColorRect
## Menu pause > TEST : outils pour tout tester dans l'aventure.
## Toutes les ressources du catalogue (items.gd, automatiquement), plus l'EXPÉRIENCE et la RÉPUTATION.
## Clic : sélecteur de nombre + AJOUTER / RETIRER (directement dans l'inventaire / la progression ;
## expérience et réputation respectent les plafonds du jeu, comme en partie normale).

const UI = preload("res://scripts/ui.gd")
const Items = preload("res://scripts/items.gd")
const Prog = preload("res://scripts/progression.gd")
const SPECIAL := {"xp": ["EXPÉRIENCE"], "rep": ["RÉPUTATION"], "rank": ["RANG DE RÉPUTATION"], "zone2": ["ZONE 2"]}

signal close_requested

var p
var list: GridContainer
var picker: HBoxContainer
var picker_l: Label
var spin   # qty_picker.gd
const QtyPicker = preload("res://scripts/qty_picker.gd")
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
	panel.custom_minimum_size = Vector2(1240, 0)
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
	sub.text = "Ajouter ou retirer des ressources, de l'expérience et de la réputation"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(0.75, 0.78, 0.9))
	col.add_child(sub)
	# liste défilante (beaucoup d'objets) ; suit le bouton sélectionné à la manette
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 470)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	col.add_child(sc)
	list = GridContainer.new()
	list.columns = 4
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("h_separation", 8)
	list.add_theme_constant_override("v_separation", 6)
	sc.add_child(list)
	# progression d'abord, puis toutes les ressources du catalogue (une nouvelle ressource y apparaît d'elle-même)
	_entry("xp", "✦ EXPÉRIENCE", null)
	_entry("rep", "◆ RÉPUTATION", null)
	_entry("rank", "◆ RANG (± n rangs)", null)
	_entry("zone2", "✦ ZONE 2 (ajouter : débloquer)", null)
	for id in Items.LIST:
		_entry(id, Items.LIST[id]["name"], load(Items.LIST[id]["icon"]))
	# sélecteur de nombre (caché tant qu'aucun objet n'est choisi)
	picker = HBoxContainer.new()
	picker.alignment = BoxContainer.ALIGNMENT_CENTER
	picker.add_theme_constant_override("separation", 14)
	picker.visible = false
	col.add_child(picker)
	picker_l = Label.new()
	picker_l.add_theme_font_size_override("font_size", 18)
	picker.add_child(picker_l)
	spin = QtyPicker.new(1, 9999, 10, false, true)
	picker.add_child(spin)
	var add := Button.new()
	add.text = "AJOUTER"
	add.custom_minimum_size = Vector2(140, 44)
	add.add_theme_font_size_override("font_size", 18)
	add.pressed.connect(func(): _add(1))
	picker.add_child(add)
	var rem := Button.new()
	rem.text = "RETIRER"
	rem.custom_minimum_size = Vector2(130, 44)
	rem.add_theme_font_size_override("font_size", 18)
	rem.pressed.connect(func(): _add(-1))
	picker.add_child(rem)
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


func _entry(id: String, text: String, icon: Texture2D) -> void:
	var b := Button.new()
	b.text = ("  " if icon else "") + text
	b.icon = icon
	b.expand_icon = false
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.custom_minimum_size = Vector2(290, 48)
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_constant_override("icon_max_width", 40)
	b.pressed.connect(func(): _pick(id))
	list.add_child(b)


func _name(id: String) -> String:
	return SPECIAL[id][0] if SPECIAL.has(id) else Items.LIST[id]["name"]


func _state(id: String) -> String:
	match id:
		"xp":
			var li := Prog.level_info()
			return "Niveau %d · %d / %d XP%s" % [li[0], li[1], li[2], "  (niveau max pour l'instant)" if li[3] else ""]
		"rep":
			return "Réputation %d / %d · rang %s%s" % [Settings.reputation, Prog.rep_max(), Prog.AD.REPUTATION[Prog.rank()][0],
				("  · réserve %d" % Settings.rep_reserve) if Settings.rep_reserve > 0 else ""]
		"rank":
			return "Rang %d / %d : %s" % [Prog.rank() + 1, Prog.AD.REPUTATION.size(), Prog.AD.REPUTATION[Prog.rank()][0]]
		"zone2":
			return "Zone 2 : %s (bouton VOYAGER de la sphère)" % ("débloquée" if Settings.zone2_unlocked else "verrouillée")
	return "Tu en as %d." % Items.count(p, id)


func _pick(id: String) -> void:
	current = id
	picker.visible = true
	picker_l.text = _name(id) + " :"
	result_l.text = _state(id)
	spin.plus_b.call_deferred("grab_focus")


func _add(dir: int) -> void:
	if current == "" or p == null:
		return
	var n := int(spin.value) * dir
	match current:
		"xp":
			n = Prog.add_xp(n)
		"rep":
			n = Prog.add_rep(n)
		"rank":
			var before_r := Prog.rank()
			Settings.rep_rank = clampi(Settings.rep_rank + n, 0, Prog.AD.REPUTATION.size() - 1)
			Settings.reputation = maxi(Settings.reputation, Prog.rep_min())
			n = Prog.rank() - before_r
		"zone2":
			Settings.zone2_unlocked = dir > 0
		_:
			var before := Items.count(p, current)
			Items.add(p, current, n)
			n = Items.count(p, current) - before
	result_l.text = "%+d %s · %s" % [n, _name(current).to_lower(), _state(current)]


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
