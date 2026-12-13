extends ColorRect
## Table de création (près de la sphère, E / X) : toutes les recettes de métier, rangées par métier
## (onglets BRICOLEUR : filets, équipements, clé ; HERBORISTE : potions). Les munitions du pistolet restent
## à la sphère (CRÉATION). Recettes : classeur, onglet « Créations & ressources » (colonne Métier).
## Même interface que les autres menus du HUD (open(), next_page(), handle(), close_requested).

const UI = preload("res://scripts/ui.gd")
const Items = preload("res://scripts/items.gd")
const Jobs = preload("res://scripts/jobs.gd")
const QtyPicker = preload("res://scripts/qty_picker.gd")

signal close_requested

const WOOD := Color(0.16, 0.11, 0.07)
const WOOD_LIGHT := Color(0.27, 0.19, 0.12)
const GOLD := Color(1.0, 0.82, 0.45)
const GOLD_DIM := Color(1.0, 0.82, 0.45, 0.35)
const TABS := [["craft", "BRICOLEUR"], ["herb", "HERBORISTE"]]

var p
var tab := 0
var recipe := {}
var filt := ""                  # filtre de la liste : "" tout, "ok" fabricable, "net", "equip", "other"
var tab_btns: Array[Button] = []
var filt_btns := {}
var filt_row: HBoxContainer
var job_lbl: Label
var job_bar: ProgressBar
var job_xp_lbl: Label
var craft_xp: Label                # « +5 XP » à côté de FABRIQUER
var craft_list: GridContainer    # grille de cases (icône + nom) ; meta "recipe"
var craft_detail: VBoxContainer
var craft_icon: TextureRect
var craft_name: Label
var craft_desc: Label
var craft_tiles: VBoxContainer   # ingrédients en grosses cases (cost_tiles.gd)
var craft_cost: Label            # notes : coût réduit, XP, verrou
var craft_spin
var craft_make: Button
var craft_msg: Label
var craft_back_btn: Button

const CostTiles = preload("res://scripts/cost_tiles.gd")
const FILTERS := {"craft": [["", "TOUT"], ["ok", "FABRICABLE"], ["equip", "ÉQUIPEMENTS"], ["net", "FILETS"], ["other", "CLÉS ET AUTRES"]],
	"herb": [["", "TOUT"], ["ok", "FABRICABLE"]]}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	material = UI.blur_material(Color(0.03, 0.02, 0.01, 0.7))
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var frame := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = WOOD
	st.set_corner_radius_all(8)
	st.border_color = Color(0.45, 0.3, 0.16)
	st.set_border_width_all(6)
	st.shadow_color = Color(0, 0, 0, 0.7)
	st.shadow_size = 30
	st.set_content_margin_all(24)
	frame.add_theme_stylebox_override("panel", st)
	cc.add_child(frame)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	frame.add_child(col)
	var title := Label.new()
	title.text = "◆  TABLE DE CRÉATION  ◆"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(title, 38, GOLD)
	col.add_child(title)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 14)
	col.add_child(tabs)
	for i in TABS.size():
		var b := _button(TABS[i][1], 22)
		b.custom_minimum_size = Vector2(260, 50)
		b.toggle_mode = true
		var k := i
		b.pressed.connect(func(): _set_tab(k))
		tabs.add_child(b)
		tab_btns.append(b)
	filt_row = HBoxContainer.new()
	filt_row.alignment = BoxContainer.ALIGNMENT_CENTER
	filt_row.add_theme_constant_override("separation", 8)
	col.add_child(filt_row)
	# niveau du métier + barre d'expérience (sous les filtres)
	var jrow := HBoxContainer.new()
	jrow.alignment = BoxContainer.ALIGNMENT_CENTER
	jrow.add_theme_constant_override("separation", 14)
	col.add_child(jrow)
	job_lbl = _label("", 18, GOLD, false)
	job_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	jrow.add_child(job_lbl)
	job_bar = ProgressBar.new()
	job_bar.show_percentage = false
	job_bar.custom_minimum_size = Vector2(420, 18)
	job_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.04, 0.03)
	bg.border_color = GOLD_DIM
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(6)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(0.45, 0.85, 0.55)
	fg.set_corner_radius_all(6)
	job_bar.add_theme_stylebox_override("background", bg)
	job_bar.add_theme_stylebox_override("fill", fg)
	jrow.add_child(job_bar)
	job_xp_lbl = _label("", 15, Color(0.85, 0.8, 0.7), false)
	job_xp_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	jrow.add_child(job_xp_lbl)
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(1180, 500)
	row.add_theme_constant_override("separation", 18)
	col.add_child(row)
	var lp := PanelContainer.new()
	lp.custom_minimum_size = Vector2(500, 0)
	lp.add_theme_stylebox_override("panel", _inset())
	row.add_child(lp)
	var csc := ScrollContainer.new()
	csc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	csc.follow_focus = true
	lp.add_child(csc)
	craft_list = GridContainer.new()
	craft_list.columns = 4
	craft_list.add_theme_constant_override("h_separation", 8)
	craft_list.add_theme_constant_override("v_separation", 8)
	craft_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	csc.add_child(craft_list)
	var rp := PanelContainer.new()
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rp.add_theme_stylebox_override("panel", _inset())
	row.add_child(rp)
	craft_detail = VBoxContainer.new()
	craft_detail.add_theme_constant_override("separation", 8)
	rp.add_child(craft_detail)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	craft_detail.add_child(head)
	craft_icon = TextureRect.new()
	craft_icon.custom_minimum_size = Vector2(104, 104)
	craft_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	craft_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(craft_icon)
	var hc := VBoxContainer.new()
	hc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hc.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(hc)
	craft_name = _label("", 28, GOLD, false)
	hc.add_child(craft_name)
	craft_desc = _label("", 15, Color(0.85, 0.82, 0.78), false)
	hc.add_child(craft_desc)
	var il := _label("INGRÉDIENTS", 15, Color(0.9, 0.75, 0.5), true)
	craft_detail.add_child(il)
	craft_tiles = VBoxContainer.new()
	craft_detail.add_child(craft_tiles)
	craft_cost = _label("", 14, Color(0.7, 0.85, 0.8), true)
	craft_detail.add_child(craft_cost)
	var qrow := HBoxContainer.new()
	qrow.alignment = BoxContainer.ALIGNMENT_CENTER
	qrow.add_theme_constant_override("separation", 12)
	craft_detail.add_child(qrow)
	var ql := _label("Quantité :", 18, Color(0.85, 0.82, 0.78), false)
	ql.autowrap_mode = TextServer.AUTOWRAP_OFF
	qrow.add_child(ql)
	craft_spin = QtyPicker.new(1, 99, 1)
	craft_spin.value_changed.connect(func(_v): _update_recipe())
	qrow.add_child(craft_spin)
	craft_make = _button("FABRIQUER", 22, true)
	craft_make.custom_minimum_size = Vector2(320, 56)
	craft_make.pressed.connect(_craft)
	var mc := HBoxContainer.new()
	mc.alignment = BoxContainer.ALIGNMENT_CENTER
	mc.add_theme_constant_override("separation", 16)
	mc.add_child(craft_make)
	craft_xp = _label("", 22, Color(0.45, 0.95, 0.6), false)
	craft_xp.autowrap_mode = TextServer.AUTOWRAP_OFF
	craft_xp.add_theme_constant_override("outline_size", 5)
	craft_xp.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	mc.add_child(craft_xp)
	craft_detail.add_child(mc)
	craft_msg = _label("", 17, Color(0.6, 1.0, 0.7), true)
	craft_detail.add_child(craft_msg)
	var back := _button("FERMER", 20)
	back.custom_minimum_size = Vector2(260, 48)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func(): close_requested.emit())
	craft_back_btn = back
	col.add_child(back)
	var hint := _label("LB / RB : changer de métier · ✓ vert : tu peux le fabriquer", 14, Color(0.7, 0.66, 0.6), true)
	col.add_child(hint)


func open(player) -> void:
	p = player
	visible = true
	_set_tab(tab)


func next_page(dir: int) -> void:
	_set_tab(clampi(tab + dir, 0, TABS.size() - 1))


func handle(_ev: InputEvent) -> bool:
	return false


func job_id() -> String:
	return TABS[tab][0]


static func _cat(r: Dictionary) -> String:
	var it: Dictionary = Items.LIST[r["id"]]
	if it.get("net", false):
		return "net"
	if it.get("equip", false):
		return "equip"
	return "other"


func _set_tab(t: int) -> void:
	if t != tab:
		filt = ""
	tab = t
	for i in tab_btns.size():
		tab_btns[i].button_pressed = i == t
		tab_btns[i].modulate = Color.WHITE if i == t else Color(1, 1, 1, 0.55)
	var jid := job_id()
	_refresh_job()
	for c in filt_row.get_children():
		filt_row.remove_child(c)
		c.queue_free()
	filt_btns.clear()
	for f in FILTERS.get(jid, []):
		var fb := _button(f[1], 15)
		fb.custom_minimum_size = Vector2(0, 38)
		var key: String = f[0]
		fb.pressed.connect(func():
			filt = key
			_fill_list(true))
		filt_row.add_child(fb)
		filt_btns[key] = fb
	recipe = {}
	craft_msg.text = ""
	_fill_list(visible)


func _fill_list(focus: bool) -> void:
	var jid := job_id()
	for k in filt_btns:
		(filt_btns[k] as Button).modulate = Color(1.0, 0.95, 0.7) if k == filt else Color(1, 1, 1, 0.55)
	for c in craft_list.get_children():
		craft_list.remove_child(c)
		c.queue_free()
	var first: Button = null
	var recs: Array = Items.RECIPES.filter(func(x): return x.get("job", "") == jid)
	recs.sort_custom(func(a, b):   # par catégorie (équipements, filets, autres), puis par niveau de métier requis
		var ca: int = ["equip", "net", "other"].find(_cat(a))
		var cb: int = ["equip", "net", "other"].find(_cat(b))
		if ca != cb:
			return ca < cb
		return int(a.get("job_lv", 1)) < int(b.get("job_lv", 1)))
	var keep: Button = null
	for r in recs:
		if r.has("unlock") and not Settings.unlocks.has(r["unlock"]):
			continue
		if filt == "ok" and Items.max_craft(p, r) < 1:
			continue
		if filt in ["net", "equip", "other"] and _cat(r) != filt:
			continue
		var b := _tile(r)
		craft_list.add_child(b)
		if first == null:
			first = b
		if not recipe.is_empty() and recipe["id"] == r["id"]:
			keep = b
	if craft_list.get_child_count() == 0:
		var l := _label("Rien ici pour l'instant.", 16, Color(0.7, 0.66, 0.6), true)
		l.custom_minimum_size = Vector2(460, 0)
		craft_list.add_child(l)
	if keep == null:
		recipe = (first.get_meta("recipe") as Dictionary) if first else {}
	_update_recipe()
	var fb: Button = keep if keep else first
	if focus and fb:
		fb.call_deferred("grab_focus")


## Niveau du métier affiché et barre d'expérience vers le niveau suivant.
func _refresh_job() -> void:
	var jid := job_id()
	var lv := Jobs.level(jid)
	var mx := Jobs.max_level(jid)
	job_lbl.text = "%s · NIVEAU %d / %d" % [TABS[tab][1], lv, mx]
	if lv >= mx:
		job_bar.max_value = 1
		job_bar.value = 1
		job_xp_lbl.text = "niveau maximum"
	else:
		var nd := Jobs.need(lv)
		job_bar.max_value = nd
		job_bar.value = Jobs.xp(jid)
		job_xp_lbl.text = "%d / %d XP" % [Jobs.xp(jid), nd]


## Case d'une recette : grande icône, nom court, niveau requis à gauche (couleur selon l'écart), ✓ si fabricable.
func _tile(r: Dictionary) -> Button:
	var it: Dictionary = Items.LIST[r["id"]]
	var lk := Jobs.recipe_lock(r)
	var can := lk == "" and Items.max_craft(p, r) >= 1
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(112, 118)
	b.tooltip_text = String(it["name"])
	var col := GOLD_DIM
	if it.get("equip", false):
		col = _set_col(String(load("res://scripts/equipment.gd").def(r["id"]).get("set", "")))
	for stn in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.12, 0.08, 0.05, 0.95) if stn in ["normal", "pressed"] else Color(0.28, 0.2, 0.1, 0.95)
		sb.border_color = col if stn in ["normal", "pressed"] else GOLD
		sb.set_border_width_all(2 if stn in ["normal", "pressed"] else 4)
		sb.set_corner_radius_all(8)
		b.add_theme_stylebox_override(stn, sb)
	var ic := TextureRect.new()
	ic.texture = load(it["icon"]) if ResourceLoader.exists(it["icon"]) else null
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.position = Vector2(20, 6)
	ic.size = Vector2(72, 72)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if lk != "":
		ic.modulate = Color(0.4, 0.4, 0.45, 0.8)
	b.add_child(ic)
	var nl := Label.new()
	nl.text = String(it["name"])
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nl.max_lines_visible = 2
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nl.add_theme_font_size_override("font_size", 11)
	nl.add_theme_constant_override("line_spacing", -3)
	nl.add_theme_color_override("font_color", Color(1.0, 0.93, 0.8))
	nl.position = Vector2(3, 78)
	nl.custom_minimum_size = Vector2(106, 0)
	nl.size = Vector2(106, 38)
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(nl)
	# niveau de métier requis, à gauche : vert = atteint, orange = à 3 niveaux ou moins, rouge = plus loin
	var req := int(r.get("job_lv", 1))
	var gap := req - Jobs.level(String(r.get("job", job_id())))
	var lc := Color(0.5, 1.0, 0.6) if gap <= 0 else (Color(1.0, 0.75, 0.3) if gap <= 3 else Color(1.0, 0.45, 0.4))
	var ln := Label.new()
	ln.text = "NIV"
	ln.add_theme_font_size_override("font_size", 10)
	ln.add_theme_color_override("font_color", lc)
	ln.add_theme_constant_override("outline_size", 4)
	ln.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	ln.position = Vector2(5, 3)
	ln.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ln)
	var ll := Label.new()
	ll.text = str(req)
	ll.add_theme_font_size_override("font_size", 19)
	ll.add_theme_color_override("font_color", lc)
	ll.add_theme_constant_override("outline_size", 5)
	ll.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	ll.position = Vector2(4, 13)
	ll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(ll)
	if lk == "" and can:
		var ck := Label.new()
		ck.text = "✓"
		ck.add_theme_font_size_override("font_size", 22)
		ck.add_theme_color_override("font_color", Color(0.45, 1.0, 0.6))
		ck.add_theme_constant_override("outline_size", 5)
		ck.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		ck.position = Vector2(88, 0)
		ck.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ck)
	var q := int(r.get("qty", 1))
	if q > 1:
		var qlb := Label.new()
		qlb.text = "×%d" % q
		qlb.add_theme_font_size_override("font_size", 14)
		qlb.add_theme_constant_override("outline_size", 5)
		qlb.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		qlb.position = Vector2(80, 56)
		qlb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(qlb)
	var rr: Dictionary = r
	b.focus_entered.connect(func(): _pick_recipe(rr))
	b.pressed.connect(func():
		_pick_recipe(rr)
		if not craft_make.disabled:
			craft_make.grab_focus())
	b.set_meta("recipe", r)
	return b


static func _set_col(sid: String) -> Color:
	match sid:
		"ronce": return Color(0.95, 0.35, 0.3)
		"myc": return Color(0.75, 0.5, 1.0)
		"faon": return Color(0.6, 0.85, 1.0)
		"voyageur": return Color(0.55, 0.85, 0.45)
		"ermite": return Color(0.45, 0.7, 1.0)
		"chasseur": return Color(1.0, 0.6, 0.3)
		"crepu": return Color(0.72, 0.6, 1.0)
		"sylve": return Color(0.85, 0.62, 0.35)
		"diable": return Color(1.0, 0.3, 0.35)
		"brume": return Color(0.75, 0.88, 1.0)
	return Color(0.85, 0.85, 0.85)


## Bouton d'une recette (surbrillance par la quête) ; null si elle n'est pas affichée.
func recipe_button(id: String) -> Button:
	for b in craft_list.get_children():
		if b is Button and (b.get_meta("recipe") as Dictionary)["id"] == id:
			return b
	return null


## Onglet d'un métier (surbrillance par la quête).
func tab_button(jid: String) -> Button:
	for i in TABS.size():
		if TABS[i][0] == jid:
			return tab_btns[i]
	return null


func _pick_recipe(r: Dictionary) -> void:
	if not recipe.is_empty() and recipe["id"] == r["id"]:
		return
	recipe = r
	craft_spin.value = 1
	craft_msg.text = ""
	_update_recipe()


func _update_recipe() -> void:
	for c in craft_detail.get_children():
		c.visible = not recipe.is_empty()
	for c in craft_tiles.get_children():
		craft_tiles.remove_child(c)
		c.queue_free()
	if recipe.is_empty():
		return
	var it: Dictionary = Items.LIST[recipe["id"]]
	craft_icon.texture = load(it["icon"]) if ResourceLoader.exists(it["icon"]) else null
	craft_name.text = it["name"]
	craft_desc.text = it["desc"] + "\nTu en as : %d" % Items.count(p, recipe["id"])
	if it.get("equip", false):   # équipement : caractéristiques au niveau 1, panoplie
		var E = load("res://scripts/equipment.gd")
		var d: Dictionary = E.def(recipe["id"])
		var v: Array = E.values(recipe["id"], 1)
		var stt: String = E.fmt(d["stat1"], v[0]) + (("  ·  " + E.fmt(d["stat2"], v[1])) if d["stat2"] != "" and v[1] > 0.0 else "")
		craft_desc.text = "%s · %s · niveau requis %d\nNiveau 1 : %s\nTu en as : %d%s" % ["Panoplie " + E.set_short(d["set"]),
			String(E.SLOT_NAMES.get(d["slot"], "")).capitalize(), E.req(recipe["id"]), stt, Items.count(p, recipe["id"]),
			" (chaque exemplaire a son propre niveau)" if Items.count(p, recipe["id"]) > 0 else ""]
	craft_spin.set_range(1, maxi(1, Items.max_craft(p, recipe)))
	var n := int(craft_spin.value)
	var rc := Items.cost(recipe)
	craft_tiles.add_child(CostTiles.make(rc, p, n, 64))
	var notes: Array[String] = []
	if rc != recipe["cost"]:
		notes.append("Herboriste niveau %d : coût réduit" % Jobs.level("herb"))
	craft_make.disabled = Items.max_craft(p, recipe) < n
	var q := int(recipe.get("qty", 1))
	craft_make.text = "FABRIQUER ×%d" % n + ("  (%d %s)" % [n * q, String(it["name"]).to_lower()] if q > 1 else "")
	craft_xp.text = "+%d XP" % (n * int(recipe.get("job_xp", 1)))
	craft_xp.tooltip_text = "Expérience de %s pour cette fabrication" % String(Jobs.jdef(recipe["job"]).get("name", "")).to_lower()
	var lock := Jobs.recipe_lock(recipe)
	if lock != "":
		craft_make.text = "VERROUILLÉ"
		craft_make.disabled = true
		notes.append("VERROUILLÉ · " + lock.to_lower().capitalize())
	craft_cost.text = " · ".join(notes)


func _craft() -> void:
	var n := int(craft_spin.value)
	if Items.craft(p, recipe, n):   # (expérience du métier : Items.craft)
		craft_msg.text = "+%d %s · dans ton inventaire" % [n * int(recipe.get("qty", 1)), String(Items.LIST[recipe["id"]]["name"]).to_lower()]
		Sfx.play("coin", -2.0, 1.1)
		_refresh_job()
	else:
		craft_msg.text = "Pas assez de ressources."
	var msg := craft_msg.text
	# rafraîchit la grille (verrous, ✓) en gardant la recette choisie
	_fill_list(false)
	craft_msg.text = msg
	if not craft_make.disabled:
		craft_make.call_deferred("grab_focus")


func _inset() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.09, 0.06, 0.04, 0.9)
	s.set_corner_radius_all(4)
	s.border_color = GOLD_DIM
	s.set_border_width_all(1)
	s.set_content_margin_all(14)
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
	var base := Color(0.33, 0.22, 0.1) if primary else WOOD_LIGHT
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = base.lightened(0.18) if state in ["hover", "focus"] else (base.darkened(0.2) if state == "pressed" else base)
		s.set_corner_radius_all(4)
		s.border_color = GOLD if state in ["hover", "focus"] or primary else GOLD_DIM
		s.set_border_width_all(2)
		s.set_content_margin_all(10)
		b.add_theme_stylebox_override(state, s)
	b.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.9, 0.55))
	b.add_theme_color_override("font_hover_pressed_color", Color(1.0, 0.9, 0.55))
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	return b
