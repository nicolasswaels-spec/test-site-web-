extends ColorRect
## Inventaire du monde ouvert : « INVENTAIRE », le pistolet usé en grand (3D, il tourne lentement),
## une grille de cases ; un clic (ou A) sur un objet ouvre sa FICHE en grand : grande icône, nom,
## quantité, description, provenance ; pour un objet utilisable (potion) : effet, nombre à utiliser
## d'un coup (sélecteur − / + / MAX) et bouton UTILISER. RETOUR (ou Échap / B) revient à la grille. Même interface que inventory_ui.gd
## (open(), next_page(), visible) pour que hud.gd puisse l'utiliser à sa place.

const UI = preload("res://scripts/ui.gd")
const AD = preload("res://scripts/adventure_data.gd")
const PistolView = preload("res://scripts/pistol_view.gd")
const COLS := 8
const ROWS := 3

var p
var view
var slots: Array[PanelContainer] = []
var items_l: Label
var use_b: Button
var selected := ""           # objet dont la fiche est ouverte ("" : grille)
var sel_k := 0              # équipement : exemplaire de la pile ouverte (indice dans equipment.copies)
var grid_box: Control
var detail: Control
var d_icon: TextureRect
var d_name: Label
var d_count: Label
var d_desc: Label
var d_how: Label
var d_use_row: Control
var d_effect: Label
var qty
var back_b: Button
const QtyPicker = preload("res://scripts/qty_picker.gd")
var slot_ids: Array[String] = []   # objet de chaque case remplie (repéré par la quête)
var grid: GridContainer
var grid_scroll: ScrollContainer
var filter := "all"
var filter_btns := {}
## Filtres de l'inventaire : id, libellé.
const FILTERS := [["all", "TOUT"], ["equip", "ÉQUIPEMENTS"], ["potion", "POTIONS"], ["res", "RESSOURCES"],
	["tool", "MUNITIONS & FILETS"], ["quest", "QUÊTE"]]
const Items = preload("res://scripts/items.gd")
const ProgR = preload("res://scripts/progression.gd")
const CharacterPage = preload("res://scripts/character_page.gd")
const CodexPage = preload("res://scripts/codex_page.gd")
const TABS := ["OBJETS", "PERSONNAGE", "MÉTIERS", "ANIMAUX", "BESTIAIRE", "RESSOURCES"]
const TAB_IMG := ["obj", "perso", "jobs", "pets", "beast", "res"]
const JobsPage = preload("res://scripts/jobs_page.gd")
const PetsPage = preload("res://scripts/pets_page.gd")
var pets_page
var jobs_page
var beast_page
var res_page
var tab_btns: Array[Button] = []
var obj_page: VBoxContainer
var char_page
var page := 0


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

	theme = UI.painted_theme()   # boutons peints (bois sculpté, liseré doré) au lieu des boutons jaunes
	var title := TextureRect.new()   # titre peint (OpenArt)
	title.texture = load("res://assets/ui/inv/title.png")
	title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title.custom_minimum_size = Vector2(460, 100)
	col.add_child(title)

	# --- onglets OBJETS / PERSONNAGE (LB / RB, ou clic)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	col.add_child(tabs)
	for i in TABS.size():
		var tb := Button.new()   # onglet peint (OpenArt) : assets/ui/inv/tab_<id>.png
		tb.toggle_mode = true
		tb.flat = true
		tb.tooltip_text = TABS[i]
		tb.custom_minimum_size = Vector2(205, 52)
		tb.focus_mode = Control.FOCUS_NONE
		var tt := TextureRect.new()
		tt.texture = load("res://assets/ui/inv/tab_%s.png" % TAB_IMG[i])
		tt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tb.add_child(tt)
		var k := i
		tb.pressed.connect(func(): _show_page(k))
		tabs.add_child(tb)
		tab_btns.append(tb)
	obj_page = VBoxContainer.new()
	obj_page.add_theme_constant_override("separation", 14)
	col.add_child(obj_page)
	char_page = CharacterPage.new()
	char_page.visible = false
	col.add_child(char_page)
	jobs_page = JobsPage.new()
	jobs_page.visible = false
	col.add_child(jobs_page)
	pets_page = PetsPage.new()
	pets_page.visible = false
	col.add_child(pets_page)
	beast_page = CodexPage.new("beasts")
	beast_page.visible = false
	col.add_child(beast_page)
	res_page = CodexPage.new("res")
	res_page.visible = false
	col.add_child(res_page)

	# --- le pistolet en gros plan
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.05, 0.14, 0.75), 18, 10.0, 10.0))
	obj_page.add_child(frame)
	view = PistolView.new(Vector2(900, 170))   # plus bas : place pour les filtres
	frame.add_child(view)

	var name_l := Label.new()
	name_l.text = "PISTOLET USÉ"
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.add_theme_font_size_override("font_size", 28)
	name_l.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	obj_page.add_child(name_l)
	var desc := Label.new()
	desc.text = "Trouvé à ton réveil, près de la sphère. Son cristal est gris et éteint."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 18)
	desc.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	obj_page.add_child(desc)

	# --- filtres + cases (objets ramassés) : autant de cases que d'objets, la grille défile
	var gc := VBoxContainer.new()
	gc.alignment = BoxContainer.ALIGNMENT_CENTER
	gc.custom_minimum_size = Vector2(900, 300)
	gc.add_theme_constant_override("separation", 10)
	obj_page.add_child(gc)
	grid_box = gc
	var frow := HBoxContainer.new()
	frow.alignment = BoxContainer.ALIGNMENT_CENTER
	frow.add_theme_constant_override("separation", 8)
	gc.add_child(frow)
	for f in FILTERS:
		var fb := Button.new()
		fb.toggle_mode = true
		fb.focus_mode = Control.FOCUS_ALL
		fb.custom_minimum_size = Vector2(0, 40)
		fb.add_theme_font_size_override("font_size", 15)
		var fid: String = f[0]
		fb.pressed.connect(func(): _set_filter(fid))
		frow.add_child(fb)
		filter_btns[fid] = fb
	grid_scroll = ScrollContainer.new()
	grid_scroll.custom_minimum_size = Vector2(COLS * 86 + 16, ROWS * 86)
	grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	grid_scroll.follow_focus = true
	grid_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gc.add_child(grid_scroll)
	grid = GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid_scroll.add_child(grid)
	items_l = Label.new()
	items_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	items_l.add_theme_font_size_override("font_size", 17)
	items_l.add_theme_color_override("font_color", Color(0.75, 0.85, 0.8))
	gc.add_child(items_l)

	# --- fiche d'un objet (remplace la grille)
	var dp := PanelContainer.new()
	dp.custom_minimum_size = Vector2(900, 300)
	var dst := UI.box(Color(0.07, 0.06, 0.15, 0.92), 14, 22.0, 16.0)
	dst.border_color = Color(1.0, 0.8, 0.42, 0.45)
	dst.set_border_width_all(2)
	dp.add_theme_stylebox_override("panel", dst)
	obj_page.add_child(dp)
	detail = dp
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 26)
	dp.add_child(dh)
	var ib := PanelContainer.new()
	var ist := UI.box(Color(0.03, 0.03, 0.08, 0.9), 14, 10.0, 10.0)
	ist.border_color = Color(0.3, 0.9, 0.85, 0.35)
	ist.set_border_width_all(2)
	ib.add_theme_stylebox_override("panel", ist)
	dh.add_child(ib)
	d_icon = TextureRect.new()
	d_icon.custom_minimum_size = Vector2(240, 240)
	d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ib.add_child(d_icon)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dh.add_child(dv)
	d_name = Label.new()
	UI.style_title(d_name, 34)
	dv.add_child(d_name)
	d_count = _lbl(dv, 20, Color(1.0, 0.9, 0.6))
	d_desc = _lbl(dv, 18, Color(0.82, 0.85, 0.92))
	d_how = _lbl(dv, 16, Color(0.6, 0.85, 0.8))
	d_effect = _lbl(dv, 18, Color(0.6, 1.0, 0.7))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(sp)
	var urow := HBoxContainer.new()
	urow.add_theme_constant_override("separation", 14)
	dv.add_child(urow)
	d_use_row = urow
	qty = QtyPicker.new(1, 1, 1)
	qty.value_changed.connect(func(_v): _refresh_use())
	urow.add_child(qty)
	use_b = Button.new()
	use_b.text = "UTILISER"
	use_b.custom_minimum_size = Vector2(190, 48)
	use_b.add_theme_font_size_override("font_size", 20)
	use_b.pressed.connect(_use)
	urow.add_child(use_b)
	back_b = Button.new()
	back_b.text = "RETOUR"
	back_b.custom_minimum_size = Vector2(150, 44)
	back_b.add_theme_font_size_override("font_size", 18)
	back_b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back_b.pressed.connect(func(): back())
	dv.add_child(back_b)
	detail.visible = false

	var hint := Label.new()
	hint.text = "Clic / A : choisir · LB / RB : onglet · I / Échap / Select : fermer"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	col.add_child(hint)


func open(player) -> void:
	p = player
	visible = true
	selected = ""
	view.reset_pose()
	_refresh()
	char_page.open(p)
	_show_page(0)
	if slot_ids.size() > 0 and slots[0].get_child_count() > 0:
		_focus_safe.call_deferred(slots[0].get_child(0))


## Remplit les cases avec les objets possédés (icône + quantité). Clic sur une case : sa fiche.
## Catégorie d'un objet (filtres) : equip / potion / tool (munitions, filets) / quest / res.
static func cat_of(id: String) -> String:
	var it: Dictionary = Items.LIST.get(id, {})
	if it.get("equip", false):
		return "equip"
	if id.begins_with("potion") or it.get("use", false):
		return "potion"
	if it.get("net", false) or id.ends_with("_bullet"):
		return "tool"
	if it.get("quest", false) or id.begins_with("key_"):
		return "quest"
	return "res"


func _set_filter(f: String) -> void:
	filter = f
	selected = ""
	_refresh()
	if not slot_ids.is_empty():
		_focus_safe.call_deferred(slots[0].get_child(0))
	elif filter_btns.has(f):
		_focus_safe.call_deferred(filter_btns[f])


func _new_slot() -> PanelContainer:
	var sl := PanelContainer.new()
	sl.custom_minimum_size = Vector2(76, 76)
	var st := UI.box(Color(0.08, 0.07, 0.18, 0.8), 10, 6.0, 6.0)
	st.border_color = Color(1.0, 0.8, 0.42, 0.22)
	st.set_border_width_all(2)
	sl.add_theme_stylebox_override("panel", st)
	grid.add_child(sl)
	slots.append(sl)
	return sl


## Remplit les cases avec les objets possédés du filtre choisi (icône + quantité), sans limite : au-delà de
## ROWS lignes, la grille défile. Clic sur une case : sa fiche.
func _refresh() -> void:
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	slots.clear()
	slot_ids.clear()
	var owned: Array[String] = []
	var counts := {}
	for id in Items.LIST:
		if Items.count(p, id) > 0:
			var ct := cat_of(id)
			counts[ct] = int(counts.get(ct, 0)) + 1
			counts["all"] = int(counts.get("all", 0)) + 1
	for f in FILTERS:
		var fb: Button = filter_btns[f[0]]
		fb.text = "%s  %d" % [f[1], int(counts.get(f[0], 0))]
		fb.button_pressed = f[0] == filter
		fb.modulate = Color.WHITE if f[0] == filter else Color(0.75, 0.75, 0.85)
	var EQ = load("res://scripts/equipment.gd")
	var shown := []   # [id, quantité, exemplaire, niveau] : un équipement = une case par pile (même stade de défi)
	for id in Items.LIST:
		var n0 := Items.count(p, id)
		if n0 <= 0 or (filter != "all" and cat_of(id) != filter):
			continue
		if Items.LIST[id].get("equip", false):
			for g in EQ.groups(p, id):
				shown.append([id, int(g["count"]), int(g["k"]), int(g["lv"])])
		else:
			shown.append([id, n0, 0, 0])
	for e in shown:
		var id: String = e[0]
		var it: Dictionary = Items.LIST[id]
		var n: int = e[1]
		var ek: int = e[2]
		if not owned.has(id):
			owned.append(id)
		slot_ids.append(id)
		var sl := _new_slot()
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_ALL
		b.tooltip_text = "%s × %d" % [it["name"], n] + (" · niveau %d" % int(e[3]) if int(e[3]) > 0 else "")
		b.pressed.connect(func(): _select(id, ek))
		sl.add_child(b)
		var ic := TextureRect.new()
		ic.texture = load(it["icon"])
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
		var q := Label.new()
		q.text = ("N%d " % int(e[3]) if int(e[3]) > 0 else "") + "×%d" % n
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
		if id == selected and ek == sel_k:
			sl.modulate = Color(1.3, 1.25, 1.0)
	# cases vides : la grille garde au moins ROWS lignes, et se termine sur une ligne complète
	var total := maxi(COLS * ROWS, int(ceil(owned.size() / float(COLS))) * COLS)
	while slots.size() < total:
		_new_slot()
	if owned.is_empty():
		items_l.text = "Rien pour l'instant. Caresse les chats mousse, récolte dans la forêt..." if filter == "all" else "Rien dans cette catégorie."
	else:
		items_l.text = "Choisis un objet pour voir sa fiche." + ("   ·   %d objets : fais défiler pour voir la suite" % owned.size() if owned.size() > COLS * ROWS else "")
	if selected != "" and not owned.has(selected):
		selected = ""
	grid_box.visible = selected == ""
	detail.visible = selected != ""
	for k in 3:   # pistolet en gros plan, nom, description : masqués quand une fiche est ouverte (place)
		obj_page.get_child(k).visible = selected == ""
	if selected != "":
		_fill_detail()


func _lbl(parent: Control, sz: int, c: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(560, 0)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", c)
	parent.add_child(l)
	return l


## Remplit la fiche de l'objet ouvert.
func _fill_detail() -> void:
	var it: Dictionary = Items.LIST[selected]
	var n := Items.count(p, selected)
	d_icon.texture = load(it["icon"])
	d_name.text = it["name"]
	d_count.text = "Tu en as : %d" % n
	d_desc.text = it["desc"]
	# provenance calculée (butin, récolte, caresse, enclos, recettes, marchand) ; texte du classeur en secours
	var srcs: Array = load("res://scripts/resource_sources.gd").sources(String(selected))
	var names: Array = []
	for sr in srcs:
		var nm := String(sr.get("name", ""))
		if nm != "" and not names.has(nm):
			names.append(nm)
	if names.size() > 4:
		names = names.slice(0, 4) + ["..."]
	if not names.is_empty():
		d_how.text = "Provenance : " + ", ".join(names)
	else:
		d_how.text = ("Provenance : " + it["how"]) if it.get("how", "") != "" else ""
	d_how.visible = d_how.text != ""
	d_use_row.visible = it["use"]
	d_effect.visible = it["use"]
	if it["use"]:
		qty.set_range(1, maxi(1, _max_use()))
		_refresh_use()


## Nombre d'exemplaires utiles d'un coup (potion : pas plus que ce qu'il faut pour être au maximum).
func _max_use() -> int:
	var n := Items.count(p, selected)
	if _heal(selected) > 0.0:
		var missing: float = p.max_hp() - p.hp
		return mini(n, int(ceil(missing / _heal(selected))))
	return n


## Niveau maximum d'une potion de réinitialisation (classeur : items.<id>.max_level).
func _reset_max(id: String) -> int:
	return int(AD.V.get("items.%s.max_level" % id, 0))


## Raison pour laquelle la potion de réinitialisation ne peut pas être bue ("" : elle peut).
func _reset_block(id: String) -> String:
	if int(ProgR.level_info()[0]) > _reset_max(id):
		return "Trop tard : réservée aux niveaux %d et moins." % _reset_max(id)
	if ProgR.points_spent() <= 0:
		return "Aucun point investi : rien à réinitialiser."
	return ""


## PV rendus par une potion de soin (AD.V « items.<id>.heal »), 0 sinon.
func _heal(id: String) -> float:
	return float(AD.V.get("items.%s.heal" % id, 0.0))


func _refresh_use() -> void:
	if selected == "" or not Items.LIST[selected]["use"]:
		return
	var k := int(qty.value)
	if _heal(selected) > 0.0:
		var gain := minf(k * _heal(selected), p.max_hp() - p.hp)
		d_effect.text = "Effet : +%d PV par potion · PV : %d / %d" % [int(_heal(selected)), int(ceil(p.hp)), int(p.max_hp())]
		if gain > 0.0:
			d_effect.text += "  →  %d / %d" % [int(ceil(p.hp + gain)), int(p.max_hp())]
		else:
			d_effect.text += "  (déjà au maximum)"
	if Items.LIST[selected].get("equip", false):
		qty.visible = false
		var E = load("res://scripts/equipment.gd")
		var d: Dictionary = E.def(selected)
		var cps: Array = E.copies(p, selected)
		if sel_k >= cps.size():
			sel_k = 0
		var lv: int = int(cps[sel_k].get("lv", 1)) if not cps.is_empty() else 1
		var worn_k: bool = E.is_equipped(selected) and sel_k == 0
		var v: Array = E.values(selected, lv)
		var sd: Dictionary = E.set_def(d["set"])
		var lines: Array[String] = ["%s · %s · NIVEAU %d / %d" % ["Panoplie " + E.set_short(d["set"]), String(E.SLOT_NAMES.get(d["slot"], "")).capitalize(), lv, E.MAX_LEVEL]]
		var st: String = E.fmt(d["stat1"], v[0])
		if d["stat2"] != "" and v[1] > 0.0:
			st += "  ·  " + E.fmt(d["stat2"], v[1])
		lines.append(st)
		var need: int = 0 if lv >= E.MAX_LEVEL else int(d["levels"][lv - 1]["next"])
		if need > 0:
			lines.append("Niveau suivant : %s %d / %d%s" % [String(sd["goal_name"]).to_lower(), int(cps[sel_k].get("n", 0)) if not cps.is_empty() else 0, need, "" if worn_k else "  (ne progresse que porté)"])
		else:
			lines.append("Niveau maximum atteint.")
		d_effect.text = "\n".join(lines)
		use_b.text = "RETIRER" if worn_k else "ÉQUIPER"
		use_b.disabled = false
		return
	if selected == "potion_revive":
		qty.visible = false
		d_effect.text = ("ACTIVÉE : si tu tombes, une potion est consommée et tu revis sur place avec %d %% de ta vie." if Settings.revive_on
			else "DÉSACTIVÉE : si tu tombes, tu te réveilles à la stèle (perte de réputation) et la potion est gardée.") % int(round(float(AD.V["items.potion_revive.hp"]) * 100))
		use_b.text = "DÉSACTIVER" if Settings.revive_on else "ACTIVER"
		use_b.disabled = false
		return
	if selected == "potion_orb":   # potion de sphère : téléportation devant la sphère
		qty.visible = false
		var why_o: String = p.main.orb_potion_block(p) if p.main else "Seulement dans l'aventure."
		d_effect.text = "Te ramène devant la sphère au bout de %s s (tes PV sont conservés ; depuis le donjon, ta progression est gardée : tu pourras REPRENDRE à la même salle)." % str(snappedf(float(AD.V["items.potion_orb.cast"]), 0.1)).replace(".", ",")
		if why_o != "":
			d_effect.text += "\n" + why_o
		use_b.text = "BOIRE"
		use_b.disabled = why_o != ""
		return
	if int(Items.LIST[selected].get("reset", 0)) > 0:   # potion de réinitialisation des caractéristiques
		qty.visible = false
		var why := _reset_block(selected)
		d_effect.text = "Rend les %d points investis (caractéristiques remises à 0) · ton niveau : %d · utilisable jusqu'au niveau %d" % [
			ProgR.points_spent(), int(ProgR.level_info()[0]), _reset_max(selected)]
		if why != "":
			d_effect.text += "\n" + why
		use_b.text = "BOIRE"
		use_b.disabled = why != ""
		return
	qty.visible = true
	use_b.text = "UTILISER ×%d" % k
	use_b.disabled = _max_use() <= 0


## Retour de la fiche à la grille. Vrai si une fiche était ouverte (Échap / B ne ferme pas l'inventaire).
func back() -> bool:
	if selected == "":
		return false
	var was := selected
	selected = ""
	_refresh()
	var sl := slot_of(was)
	if sl and sl.get_child_count() > 0:
		(sl.get_child(0) as Control).call_deferred("grab_focus")
	return true


## Case d'un objet (pour la mettre en surbrillance), ou null.
func slot_of(id: String) -> Control:
	var k := slot_ids.find(id)
	if k < 0 and filter != "all" and Items.count(p, id) > 0:   # caché par un filtre : son filtre
		return filter_btns.get(cat_of(id))
	return slots[k] if k >= 0 else null


func _select(id: String, k := 0) -> void:
	selected = id
	sel_k = k
	_refresh()
	(use_b if Items.LIST[id]["use"] and not use_b.disabled else back_b).call_deferred("grab_focus")


func _use() -> void:
	if Items.LIST.get(selected, {}).get("equip", false):
		var E = load("res://scripts/equipment.gd")
		if sel_k > 0:   # autre pile : son exemplaire devient l'actif, et il est porté
			E.select_copy(p, selected, sel_k)
			sel_k = 0
			E.equip(selected)
		elif E.is_equipped(selected):
			E.unequip(E.def(selected)["slot"])
		else:
			E.equip(selected)
		Sfx.play("equip", -4.0, 1.2)
		_refresh_use()
		return
	if selected == "potion_revive":
		Settings.revive_on = not Settings.revive_on
		Sfx.play("equip", -4.0, 1.3)
		_refresh_use()
		return
	if selected == "potion_orb":
		if p.main == null or p.main.orb_potion_block(p) != "":
			return
		var in_dg: bool = p.main.dungeon_ctl != null and p.main.dungeon_ctl.active
		p.hud.confirm(Items.LIST["potion_orb"]["name"], "Boire la potion et retourner devant la sphère ?" + ("\nTu quittes le Domaine de la ronce : ta progression est gardée, tu pourras reprendre à la même salle." if in_dg else "") + "\nLa potion est consommée.", func():
			if p.main.orb_potion_block(p) != "" or Items.count(p, "potion_orb") <= 0:
				return
			Items.add(p, "potion_orb", -1)
			selected = ""
			p.hud.close_inventory()
			p.main.orb_potion_teleport(p))
		return
	if int(Items.LIST.get(selected, {}).get("reset", 0)) > 0:
		var rid := selected
		if _reset_block(rid) != "":
			return
		p.hud.confirm(Items.LIST[rid]["name"], "Tous tes points de caractéristiques (%d) te seront rendus et tes caractéristiques remises à 0.\nLa potion est consommée." % ProgR.points_spent(), func():
			Settings.stat_points = {}
			Items.add(p, rid, -1)
			p.hp = minf(p.hp, p.max_hp())
			Sfx.play("coin", -2.0, 0.6)
			p.hud.flash_message("Caractéristiques réinitialisées : %d points à répartir (PERSONNAGE)" % ProgR.points_free())
			if Items.count(p, rid) <= 0:
				selected = ""
			_refresh())
		return
	if _heal(selected) > 0.0:
		var before: float = p.hp
		var used := 0
		for i in int(qty.value):
			if not p.drink(selected):
				break
			used += 1
		if used > 0 and p.hud:
			p.hud.flash_message("%d potion%s bue%s · +%d PV" % [used, "s" if used > 1 else "", "s" if used > 1 else "", int(round(p.hp - before))]
				+ ("  (en combat : une seule, la suivante dans %d s)" % int(ceil(p.potion_wait())) if used < int(qty.value) and p.potion_wait() > 0.0 else ""))
		elif used == 0 and p.hud and p.potion_wait() > 0.0:
			p.hud.flash_message("En combat : potion prête dans %d s" % int(ceil(p.potion_wait())))
	qty.value = 1
	_refresh()
	if selected != "" and not use_b.disabled:
		use_b.call_deferred("grab_focus")
	elif selected != "":
		back_b.call_deferred("grab_focus")


func next_page(dir: int) -> void:
	_show_page(posmod(page + dir, TABS.size()))


func _show_page(k: int) -> void:
	page = k
	for i in tab_btns.size():
		tab_btns[i].button_pressed = i == k
		# onglet actif : pleine lumière et un peu plus grand ; les autres assombris
		tab_btns[i].modulate = Color(1.12, 1.1, 1.05) if i == k else Color(0.5, 0.5, 0.6)
		tab_btns[i].pivot_offset = tab_btns[i].custom_minimum_size * 0.5
		tab_btns[i].scale = Vector2.ONE * (1.06 if i == k else 0.96)
	obj_page.visible = k == 0
	char_page.visible = k == 1
	jobs_page.visible = k == 2
	pets_page.visible = k == 3
	beast_page.visible = k == 4
	res_page.visible = k == 5
	if k != 0:
		selected = ""
		_refresh()
	match k:
		1:
			char_page.refresh()
			char_page.focus_first()
		2:
			jobs_page.open(p)
			jobs_page.focus_first()
		3:
			pets_page.open(p)
			pets_page.focus_first()
		4:
			beast_page.open(p)
			beast_page.focus_first()
		5:
			res_page.open(p)
			res_page.focus_first()
		_:
			if slot_ids.size() > 0 and slots[0].get_child_count() > 0:
				_focus_safe.call_deferred(slots[0].get_child(0))


## Focus différé sans erreur si le bouton a été retiré entre-temps (grille reconstruite).
func _focus_safe(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree() and c.is_visible_in_tree():
		c.grab_focus()
