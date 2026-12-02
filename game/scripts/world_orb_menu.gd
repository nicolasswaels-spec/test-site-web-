extends ColorRect
## Menu de la sphère du monde ouvert : grand panneau de pierre runique (comme la stèle).
## À gauche le pistolet usé ; à droite la réputation (niveaux), les onglets QUÊTES / DÉFIS
## (vides pour l'instant) et LANCER LA DÉFENSE (mini-jeu). Même interface que les autres menus
## du HUD (open(), next_page(), visible).

const UI = preload("res://scripts/ui.gd")
const PistolView = preload("res://scripts/pistol_view.gd")
const Items = preload("res://scripts/items.gd")

signal close_requested
signal launch_requested

const STONE := Color(0.11, 0.12, 0.17)
const STONE_LIGHT := Color(0.19, 0.21, 0.28)
const RUNE := Color(0.25, 0.92, 0.86)
const RUNE_DIM := Color(0.25, 0.92, 0.86, 0.35)

## Niveaux de réputation (provisoires) : nom, réputation nécessaire.
const AD = preload("res://scripts/adventure_data.gd")
const LEVELS: Array = AD.REPUTATION   # classeur de l'aventure, onglet Réputation

var p
var view
var level_name: Label
var level_num: Label
var rep_bar: ProgressBar
var rep_txt: Label
var level_row: HBoxContainer
var tab_quests: Button
var tab_challenges: Button
var tab_body: RichTextLabel
var launch_b: Button
var tab := 0
var main_view: Control
var offer_view: VBoxContainer
var craft_view: VBoxContainer
var craft_list: VBoxContainer
var craft_detail: VBoxContainer
var craft_icon: TextureRect
var craft_name: Label
var craft_desc: Label
var craft_cost: Label
var craft_spin   # qty_picker.gd (sélecteur − / + / MAX, souris et manette)
const QtyPicker = preload("res://scripts/qty_picker.gd")
var craft_make: Button
var craft_msg: Label
var recipe: Dictionary = {}
# boutons repérés par la quête (mise en surbrillance)
var craft_btn: Button
var close_btn: Button
var craft_back_btn: Button
var offer_back_btn: Button


## Panneau de pierre avec un liseré de runes turquoise qui pulse.
class RuneFrame extends PanelContainer:
	func _process(_d: float) -> void:
		if is_visible_in_tree():
			queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(-10)
		var glow := 0.55 + 0.25 * sin(Time.get_ticks_msec() * 0.002)
		var c := Color(0.25, 0.92, 0.86, glow)
		draw_rect(r, c, false, 2.0)
		draw_rect(r.grow(-8), Color(c, glow * 0.4), false, 1.0)
		# losanges runiques le long du bord
		var step := 64.0
		var x := r.position.x + step
		while x < r.end.x - step * 0.5:
			_diamond(Vector2(x, r.position.y), 7.0, c)
			_diamond(Vector2(x, r.end.y), 7.0, c)
			x += step
		var y := r.position.y + step
		while y < r.end.y - step * 0.5:
			_diamond(Vector2(r.position.x, y), 7.0, c)
			_diamond(Vector2(r.end.x, y), 7.0, c)
			y += step
		for corner in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			_diamond(corner, 13.0, c)
	func _diamond(at: Vector2, s: float, c: Color) -> void:
		var pts := PackedVector2Array([at + Vector2(0, -s), at + Vector2(s * 0.7, 0), at + Vector2(0, s), at + Vector2(-s * 0.7, 0)])
		draw_colored_polygon(pts, Color(0.11, 0.12, 0.17))
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), c, 2.0)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	material = UI.blur_material(Color(0.02, 0.03, 0.07, 0.7))
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var frame := RuneFrame.new()
	var st := StyleBoxFlat.new()
	st.bg_color = STONE
	st.set_corner_radius_all(6)
	st.border_color = Color(0.05, 0.05, 0.08)
	st.set_border_width_all(6)
	st.shadow_color = Color(0, 0, 0, 0.7)
	st.shadow_size = 30
	st.set_content_margin_all(36)
	frame.add_theme_stylebox_override("panel", st)
	cc.add_child(frame)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 20)
	frame.add_child(col)
	var title := Label.new()
	title.text = "◆  SPHÈRE DE LA FORÊT  ◆"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(title, 48, RUNE)
	col.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 36)
	col.add_child(row)
	main_view = row
	_build_offer(col)
	_build_craft(col)

	# --- gauche : le pistolet usé
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	row.add_child(left)
	var pv_frame := PanelContainer.new()
	pv_frame.add_theme_stylebox_override("panel", _inset())
	left.add_child(pv_frame)
	view = PistolView.new(Vector2(520, 420))
	pv_frame.add_child(view)
	left.add_child(_label("PISTOLET USÉ", 26, Color(0.85, 0.87, 0.92), true))
	left.add_child(_label("Cristal éteint · la sphère pourrait peut-être le rallumer", 17, Color(0.6, 0.65, 0.75), true))

	# --- droite : réputation, quêtes / défis, lancer la défense
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(600, 0)
	right.add_theme_constant_override("separation", 14)
	row.add_child(right)
	var rep := PanelContainer.new()
	rep.add_theme_stylebox_override("panel", _inset())
	right.add_child(rep)
	var rcol := VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 8)
	rep.add_child(rcol)
	rcol.add_child(_label("RÉPUTATION", 20, RUNE_DIM.lightened(0.3), false))
	var nrow := HBoxContainer.new()
	rcol.add_child(nrow)
	level_name = _label("", 32, Color(1.0, 0.85, 0.5), false)
	level_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	level_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nrow.add_child(level_name)
	level_num = _label("", 20, Color(0.75, 0.8, 0.9), false)
	level_num.autowrap_mode = TextServer.AUTOWRAP_OFF
	nrow.add_child(level_num)
	rep_bar = ProgressBar.new()
	rep_bar.show_percentage = false
	rep_bar.custom_minimum_size = Vector2(0, 18)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.06, 0.09)
	bg.set_corner_radius_all(9)
	bg.border_color = RUNE_DIM
	bg.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = RUNE
	fill.set_corner_radius_all(9)
	rep_bar.add_theme_stylebox_override("background", bg)
	rep_bar.add_theme_stylebox_override("fill", fill)
	rcol.add_child(rep_bar)
	rep_txt = _label("", 16, Color(0.7, 0.75, 0.85), false)
	rcol.add_child(rep_txt)
	level_row = HBoxContainer.new()
	level_row.add_theme_constant_override("separation", 6)
	rcol.add_child(level_row)

	# onglets
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	right.add_child(tabs)
	tab_quests = _button("QUÊTES", 20)
	tab_quests.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_quests.pressed.connect(func(): _set_tab(0))
	tabs.add_child(tab_quests)
	tab_challenges = _button("DÉFIS", 20)
	tab_challenges.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_challenges.pressed.connect(func(): _set_tab(1))
	tabs.add_child(tab_challenges)
	var body := PanelContainer.new()
	body.custom_minimum_size = Vector2(0, 150)
	body.add_theme_stylebox_override("panel", _inset())
	right.add_child(body)
	tab_body = RichTextLabel.new()
	tab_body.bbcode_enabled = true
	tab_body.fit_content = true
	tab_body.scroll_active = false
	tab_body.add_theme_font_size_override("normal_font_size", 19)
	tab_body.add_theme_font_size_override("italics_font_size", 19)
	tab_body.add_theme_color_override("default_color", Color(0.78, 0.82, 0.9))
	body.add_child(tab_body)

	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 8)
	right.add_child(acts)
	var offer_b := _button("OFFRANDE", 20)
	offer_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	offer_b.pressed.connect(func(): _show_view(offer_view))
	acts.add_child(offer_b)
	var craft_b := _button("CRÉATION", 20)
	craft_btn = craft_b
	craft_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_b.pressed.connect(func(): _show_view(craft_view))
	acts.add_child(craft_b)
	launch_b = _button("⚔  LANCER LA DÉFENSE", 28, true)
	launch_b.custom_minimum_size = Vector2(0, 74)
	launch_b.pressed.connect(func(): launch_requested.emit())
	right.add_child(launch_b)
	right.add_child(_label("Protège la sphère contre les vagues de squelettes (mini-jeu).", 15, Color(0.6, 0.65, 0.75), true))
	var close := _button("FERMER", 18)
	close_btn = close
	close.pressed.connect(func(): close_requested.emit())
	right.add_child(close)


## OFFRANDE : vide pour l'instant (« À venir »).
func _build_offer(col: VBoxContainer) -> void:
	offer_view = VBoxContainer.new()
	offer_view.visible = false
	offer_view.custom_minimum_size = Vector2(1100, 470)
	offer_view.add_theme_constant_override("separation", 20)
	col.add_child(offer_view)
	offer_view.add_child(_label("OFFRANDE", 34, Color(1.0, 0.85, 0.5), true))
	var box := PanelContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", _inset())
	offer_view.add_child(box)
	var cc := CenterContainer.new()
	box.add_child(cc)
	var soon := _label("À venir", 30, Color(0.6, 0.7, 0.8), true)
	soon.autowrap_mode = TextServer.AUTOWRAP_OFF
	cc.add_child(soon)
	var back := _button("RETOUR", 20)
	offer_back_btn = back
	back.pressed.connect(func(): _show_view(main_view))
	offer_view.add_child(back)


## CRÉATION : liste des objets à gauche ; clic : grande fiche à droite (description, coût,
## quantité, FABRIQUER). Les objets créés vont directement dans l'inventaire.
func _build_craft(col: VBoxContainer) -> void:
	craft_view = VBoxContainer.new()
	craft_view.visible = false
	craft_view.custom_minimum_size = Vector2(1100, 470)
	craft_view.add_theme_constant_override("separation", 10)
	col.add_child(craft_view)
	craft_view.add_child(_label("CRÉATION", 34, Color(1.0, 0.85, 0.5), true))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 20)
	craft_view.add_child(row)
	var lp := PanelContainer.new()
	lp.custom_minimum_size = Vector2(360, 0)
	lp.add_theme_stylebox_override("panel", _inset())
	row.add_child(lp)
	craft_list = VBoxContainer.new()
	craft_list.add_theme_constant_override("separation", 8)
	lp.add_child(craft_list)
	for r in Items.RECIPES:
		var it: Dictionary = Items.LIST[r["id"]]
		var b := _button("  " + it["name"], 19)
		b.icon = load(it["icon"])
		b.add_theme_constant_override("icon_max_width", 48)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 62)
		b.pressed.connect(func(): _pick_recipe(r))
		craft_list.add_child(b)
	var rp := PanelContainer.new()
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rp.add_theme_stylebox_override("panel", _inset())
	row.add_child(rp)
	craft_detail = VBoxContainer.new()
	craft_detail.alignment = BoxContainer.ALIGNMENT_CENTER
	craft_detail.add_theme_constant_override("separation", 8)
	rp.add_child(craft_detail)
	craft_icon = TextureRect.new()
	craft_icon.custom_minimum_size = Vector2(130, 130)
	craft_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	craft_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	craft_detail.add_child(craft_icon)
	craft_name = _label("", 28, Color(1.0, 0.85, 0.5), true)
	craft_detail.add_child(craft_name)
	craft_desc = _label("", 18, Color(0.78, 0.82, 0.9), true)
	craft_detail.add_child(craft_desc)
	craft_cost = _label("", 18, RUNE, true)
	craft_detail.add_child(craft_cost)
	var qrow := HBoxContainer.new()
	qrow.alignment = BoxContainer.ALIGNMENT_CENTER
	qrow.add_theme_constant_override("separation", 12)
	craft_detail.add_child(qrow)
	var ql := _label("Quantité :", 18, Color(0.78, 0.82, 0.9), false)
	ql.autowrap_mode = TextServer.AUTOWRAP_OFF
	qrow.add_child(ql)
	craft_spin = QtyPicker.new(1, 99, 1)
	craft_spin.value_changed.connect(func(_v): _update_recipe())
	qrow.add_child(craft_spin)
	craft_make = _button("FABRIQUER", 22, true)
	craft_make.custom_minimum_size = Vector2(260, 56)
	craft_make.pressed.connect(_craft)
	var mc := CenterContainer.new()
	mc.add_child(craft_make)
	craft_detail.add_child(mc)
	craft_msg = _label("", 17, Color(0.6, 1.0, 0.7), true)
	craft_detail.add_child(craft_msg)
	var back := _button("RETOUR", 20)
	craft_back_btn = back
	back.pressed.connect(func(): _show_view(main_view))
	craft_view.add_child(back)


func _show_view(v: Control) -> void:
	for x in [main_view, offer_view, craft_view]:
		x.visible = x == v
	if v == main_view:
		launch_b.call_deferred("grab_focus")
		_refresh()
	elif v == craft_view:
		recipe = {}
		craft_msg.text = ""
		_update_recipe()
		if craft_list.get_child_count() > 0:
			(craft_list.get_child(0) as Button).call_deferred("grab_focus")
	else:
		(offer_view.get_child(offer_view.get_child_count() - 1) as Button).call_deferred("grab_focus")


func _pick_recipe(r: Dictionary) -> void:
	recipe = r
	craft_spin.value = 1
	craft_msg.text = ""
	_update_recipe()


func _update_recipe() -> void:
	for c in craft_detail.get_children():
		c.visible = not recipe.is_empty()
	if recipe.is_empty():
		craft_name.visible = true
		craft_name.text = "Choisis un objet à gauche"
		return
	var it: Dictionary = Items.LIST[recipe["id"]]
	craft_icon.texture = load(it["icon"])
	craft_name.text = it["name"]
	craft_desc.text = it["desc"] + "\nTu en as : %d" % Items.count(p, recipe["id"])
	craft_spin.set_range(1, maxi(1, Items.max_craft(p, recipe)))
	var n := int(craft_spin.value)
	var parts: Array[String] = []
	for k in recipe["cost"]:
		parts.append("%d × %s (tu en as %d)" % [int(recipe["cost"][k]) * n, Items.LIST[k]["name"].to_lower(), Items.count(p, k)])
	craft_cost.text = "Coût : " + ", ".join(parts)
	craft_make.disabled = Items.max_craft(p, recipe) < n
	var q := int(recipe.get("qty", 1))
	craft_make.text = "FABRIQUER ×%d" % n + ("  (%d %s)" % [n * q, it["name"].to_lower()] if q > 1 else "")


func _craft() -> void:
	var n := int(craft_spin.value)
	if Items.craft(p, recipe, n):
		craft_msg.text = "+%d %s · dans ton inventaire" % [n * int(recipe.get("qty", 1)), Items.LIST[recipe["id"]]["name"].to_lower()]
		Sfx.play("coin", -2.0, 1.1)
	else:
		craft_msg.text = "Pas assez de ressources."
	_update_recipe()


func _inset() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.07, 0.08, 0.12, 0.9)
	s.set_corner_radius_all(4)
	s.border_color = Color(0.25, 0.92, 0.86, 0.25)
	s.set_border_width_all(1)
	s.set_content_margin_all(16)
	return s


func _label(t: String, size: int, c: Color, center: bool) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _button(t: String, size: int, primary := false) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(0, 48)
	var base := Color(0.10, 0.30, 0.32) if primary else STONE_LIGHT
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = base.lightened(0.18) if state in ["hover", "focus"] else (base.darkened(0.2) if state == "pressed" else base)
		s.set_corner_radius_all(4)
		s.border_color = RUNE if state in ["hover", "focus"] or primary else RUNE_DIM
		s.set_border_width_all(2)
		s.set_content_margin_all(10)
		b.add_theme_stylebox_override(state, s)
	b.add_theme_color_override("font_color", Color(0.9, 1.0, 0.98) if primary else Color(0.82, 0.86, 0.95))
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	return b


## Niveau de réputation atteint (index dans LEVELS).
static func level_of(rep: int) -> int:
	var lv := 0
	for i in LEVELS.size():
		if rep >= LEVELS[i][1]:
			lv = i
	return mini(lv, int(AD.V["rep.rank_cap"]) - 1)   # rang maximum pour l'instant (classeur)


func _refresh() -> void:
	var rep: int = Settings.reputation
	var lv := level_of(rep)
	level_name.text = LEVELS[lv][0]
	level_num.text = "Niveau %d / %d" % [lv + 1, LEVELS.size()]
	if lv < LEVELS.size() - 1:
		var a: int = LEVELS[lv][1]
		var b: int = LEVELS[lv + 1][1]
		rep_bar.max_value = b - a
		rep_bar.value = rep - a
		rep_txt.text = "%d / %d réputation · prochain niveau : %s" % [rep, b, LEVELS[lv + 1][0]]
		if lv >= int(AD.V["rep.rank_cap"]) - 1 and rep >= b:
			rep_txt.text = "%d / %d réputation · %s : bientôt disponible" % [rep, b, LEVELS[lv + 1][0]]
	else:
		rep_bar.max_value = 1
		rep_bar.value = 1
		rep_txt.text = "%d réputation · niveau maximum" % rep
	for c in level_row.get_children():
		c.queue_free()
	for i in LEVELS.size():
		var l := Label.new()
		l.text = "◆" if i <= lv else "◇"
		l.tooltip_text = LEVELS[i][0]
		l.add_theme_font_size_override("font_size", 26)
		l.add_theme_color_override("font_color", RUNE if i <= lv else Color(0.4, 0.45, 0.55))
		level_row.add_child(l)
	_set_tab(tab)


func _set_tab(t: int) -> void:
	tab = t
	tab_quests.button_pressed = t == 0
	tab_challenges.button_pressed = t == 1
	tab_quests.modulate = Color.WHITE if t == 0 else Color(1, 1, 1, 0.55)
	tab_challenges.modulate = Color.WHITE if t == 1 else Color(1, 1, 1, 0.55)
	if t == 0:
		tab_body.text = "[i]Aucune quête pour l'instant.[/i]\n\nLes sphères te confieront bientôt des missions dans la forêt : retrouver des objets, explorer des lieux oubliés, aider ceux que tu croiseras."
	else:
		tab_body.text = "[i]Aucun défi pour l'instant.[/i]\n\nLes défis te demanderont de tenir la défense dans des conditions particulières, contre de la réputation et des récompenses."


func open(player) -> void:
	p = player
	visible = true
	view.reset_pose()
	_show_view(main_view)
	launch_b.call_deferred("grab_focus")


func next_page(dir: int) -> void:
	_set_tab(clampi(tab + dir, 0, 1))


## Échap / B dans un sous-menu (offrande, création) : retour au menu de la sphère.
func handle(ev: InputEvent) -> bool:
	if main_view.visible:
		return false
	if ev.is_action_pressed("ui_cancel") or (ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE) \
			or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_B):
		_show_view(main_view)
		return true
	return false
