extends HBoxContainer
## Inventaire de l'aventure, onglet PERSONNAGE (façon Dofus) :
##  - à gauche, le héros (portrait peint, assets/ui/perso/hero.png) entouré de ses cases d'équipement :
##    ARME 1 (le pistolet usé), ARME 2, AMULETTE, ANNEAU, CEINTURE, CAPE, BOTTES ; un clic montre ce qu'on
##    peut y mettre (rien d'autre pour l'instant) ;
##  - à droite, les points de caractéristiques gagnés à chaque niveau (AD.V « stats.points_per_level »),
##    à répartir entre les quatre éléments (AD.STATS) : VITALITÉ (feu, PV), FORCE (terre, dégâts),
##    PRÉCISION (air, critique), CHANCE (eau, butin). Le coût d'un palier augmente par tranches
##    (AD.STAT_COSTS). Les points ajoutés sont d'abord « en attente » : VALIDER (avec confirmation) les
##    applique pour de bon, ANNULER les retire.

const AD = preload("res://scripts/adventure_data.gd")
const Prog = preload("res://scripts/progression.gd")
const UI = preload("res://scripts/ui.gd")
const DIR := "res://assets/ui/perso/"
const SLOTS := [  # id, nom, colonne (0 gauche / 1 droite), ligne, silhouette (case vide)
	["weapon1", "ARME 1", 0, 0, ""], ["weapon2", "ARME 2", 0, 1, "slot_weapon2"], ["amulet", "AMULETTE", 0, 2, "slot_amulet"],
	["ring", "ANNEAU", 1, 0, "slot_ring"], ["belt", "CEINTURE", 1, 1, "slot_belt"], ["cape", "CAPE", 1, 2, "slot_cape"],
	["boots", "BOTTES", 1, 3, "slot_boots"], ["quick", "RAPIDE", 0, 3, ""], ["pet", "COMPAGNON", 2, 4, ""]]
const QUICK_KEY := "[▶ / H]"   # emplacement rapide : croix droite (manette) ou H (clavier)
const SLOT := 90.0
const Equip = preload("res://scripts/equipment.gd")
const Items = preload("res://scripts/items.gd")
const Pets = preload("res://scripts/pets.gd")

var p
var pending := {}          # élément -> points ajoutés en attente
var slot_info: Label
var slot_btns := {}
var pick_row: HBoxContainer
var cur_slot := ""
var cur_slot_name := ""
var slot_icons := {}       # case -> TextureRect de l'objet
var slot_lv := {}          # case -> Label du niveau de l'objet porté
var set_l: Label           # BONUS PANOPLIE (sous le personnage)
var equip_l: Label         # effets de l'équipement (résumé à droite)
var head_l: Label
var rows := {}             # élément -> {tiers, bonus, cost, plus, minus}
var summary: Label
var validate_b: Button
var cancel_b: Button
var tab_stats: Button
var tab_equip: Button
var stats_box: VBoxContainer
var equip_box: VBoxContainer
var eq_grid: VBoxContainer   # une ligne par panoplie
var eq_btns := {}            # objet -> Button
var eq_filter := ""          # emplacement filtré ("" : tous)
var filter_l: Label
var filter_b: Button
var sel := ""                # objet sélectionné (fiche)
var d_icon: TextureRect
var d_name: Label
var d_info: Label
var d_desc: Label
var d_goal: Label
var d_bar: ProgressBar
var d_levels: GridContainer
var d_set: Label
var d_act: Button
var cur_tab := 0


func _init() -> void:
	add_theme_constant_override("separation", 26)
	alignment = BoxContainer.ALIGNMENT_CENTER
	# ---------------------------------------------------------------- équipement
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	add_child(left)
	var eq := Control.new()
	eq.custom_minimum_size = Vector2(520, 560)
	left.add_child(eq)
	var hero := TextureRect.new()
	hero.texture = load(DIR + "hero.png")
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.position = Vector2(140, 0)
	hero.size = Vector2(240, 452)
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eq.add_child(hero)
	for s in SLOTS:
		var b := Button.new()
		b.flat = true
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())   # la case s'éclaire (modulate) à la place
		b.focus_mode = Control.FOCUS_ALL
		b.tooltip_text = s[1]
		b.size = Vector2(SLOT, SLOT)
		b.position = Vector2([0.0, 520.0 - SLOT, (520.0 - SLOT) * 0.5][s[2]], 4.0 + s[3] * (SLOT + 22.0))
		var fr := TextureRect.new()
		fr.texture = load(DIR + "slot_frame.png")
		fr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(fr)
		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ic.offset_left = 14
		ic.offset_top = 14
		ic.offset_right = -14
		ic.offset_bottom = -14
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if s[4] != "":
			ic.texture = load(DIR + s[4] + ".png")
			ic.modulate = Color(1, 1, 1, 0.55)
		elif s[0] == "quick" or s[0] == "pet":
			ic.modulate = Color(1, 1, 1, 0.3)
		else:
			ic.texture = load("res://assets/ui/w_pistol_worn.png")
		b.add_child(ic)
		slot_icons[s[0]] = ic
		var lvl := Label.new()   # niveau de l'objet porté (coin)
		lvl.add_theme_font_size_override("font_size", 13)
		lvl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
		lvl.add_theme_constant_override("outline_size", 5)
		lvl.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
		lvl.position = Vector2(SLOT - 34, 6)
		lvl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lvl)
		slot_lv[s[0]] = lvl
		var lb := Label.new()
		lb.text = s[1]
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.add_theme_font_size_override("font_size", 12)
		lb.add_theme_color_override("font_color", Color(0.85, 0.8, 0.65))
		lb.position = Vector2(-20, SLOT - 2)
		lb.size = Vector2(SLOT + 40, 18)
		lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lb)
		var sid: String = s[0]
		var sname: String = s[1]
		b.pressed.connect(func(): _slot(sid, sname))
		eq.add_child(b)
		slot_btns[sid] = b
	# choix de l'objet d'une case
	var pk := PanelContainer.new()
	var pst := UI.box(Color(0.06, 0.05, 0.14, 0.9), 12, 14.0, 10.0)
	pst.border_color = Color(0.3, 0.9, 0.85, 0.35)
	pst.set_border_width_all(2)
	pk.add_theme_stylebox_override("panel", pst)
	pk.custom_minimum_size = Vector2(520, 150)
	left.add_child(pk)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	pk.add_child(pv)
	set_l = _lbl(pv, 14, Color(1.0, 0.85, 0.5))
	slot_info = _lbl(pv, 15, Color(0.8, 0.85, 0.9))
	slot_info.text = "Choisis une case pour voir ce qu'on peut y équiper."
	pick_row = HBoxContainer.new()
	pick_row.add_theme_constant_override("separation", 8)
	pv.add_child(pick_row)
	# ---------------------------------------------------------------- caractéristiques
	var right := PanelContainer.new()
	var st := UI.box(Color(0.06, 0.05, 0.14, 0.9), 14, 20.0, 16.0)
	st.border_color = Color(1.0, 0.8, 0.42, 0.4)
	st.set_border_width_all(2)
	right.add_theme_stylebox_override("panel", st)
	right.custom_minimum_size = Vector2(600, 0)
	add_child(right)
	var rcol := VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 10)
	right.add_child(rcol)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	rcol.add_child(tabs)
	tab_stats = _btn(tabs, "CARACTÉRISTIQUES")
	tab_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_stats.pressed.connect(func(): _set_tab(0))
	tab_equip = _btn(tabs, "ÉQUIPEMENTS")
	tab_equip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_equip.pressed.connect(func(): _set_tab(1))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	rcol.add_child(col)
	stats_box = col
	_build_equip_box(rcol)
	var t := Label.new()
	t.text = "CARACTÉRISTIQUES"
	UI.style_title(t, 30)
	col.add_child(t)
	head_l = _lbl(col, 18, Color(1.0, 0.9, 0.6))
	for d in AD.STATS:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		col.add_child(r)
		var ic := TextureRect.new()
		ic.texture = load(DIR + "el_%s.png" % d["id"]) if ResourceLoader.exists(DIR + "el_%s.png" % d["id"]) else null
		ic.custom_minimum_size = Vector2(58, 58)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.add_child(ic)
		var c := VBoxContainer.new()
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_constant_override("separation", 0)
		r.add_child(c)
		var nm := _lbl(c, 18, Color(1, 0.95, 0.85))
		nm.text = "%s  ·  %s" % [d["name"], String(d["element"]).to_upper()]
		var bonus := _lbl(c, 15, Color(0.6, 1.0, 0.75))
		var cost := _lbl(c, 13, Color(0.65, 0.7, 0.8))
		var minus := _square_btn(r, "−")
		var plus := _square_btn(r, "+")
		minus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var id: String = d["id"]
		minus.pressed.connect(func(): _change(id, -1))
		plus.pressed.connect(func(): _change(id, 1))
		rows[id] = {"bonus": bonus, "cost": cost, "plus": plus, "minus": minus}
	var sep := HSeparator.new()
	col.add_child(sep)
	summary = _lbl(col, 15, Color(0.8, 0.85, 0.95))
	equip_l = _lbl(col, 14, Color(0.6, 1.0, 0.75))
	var br := HBoxContainer.new()
	br.add_theme_constant_override("separation", 10)
	br.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(br)
	cancel_b = _btn(br, "ANNULER")
	cancel_b.custom_minimum_size = Vector2(170, 56)
	cancel_b.pressed.connect(func():
		pending.clear()
		refresh())
	validate_b = _btn(br, "VALIDER")
	validate_b.custom_minimum_size = Vector2(190, 56)
	validate_b.pressed.connect(_ask_validate)


func _lbl(parent: Control, sz: int, c: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", c)
	parent.add_child(l)
	return l


## Petit bouton carré (+ / −) : cadre sculpté des cases d'équipement (la plaque longue ne se réduit pas en carré).
func _square_btn(parent: Control, t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(56, 56)
	b.add_theme_font_size_override("font_size", 26)
	b.focus_mode = Control.FOCUS_ALL
	for st in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		var sb := StyleBoxTexture.new()
		sb.texture = load(DIR + "slot_frame.png")
		sb.set_texture_margin_all(0)   # cadre entier mis à l'échelle
		sb.set_content_margin_all(4)
		match st:
			"hover", "focus", "hover_pressed":
				sb.modulate_color = Color(1.35, 1.3, 1.1)
			"pressed":
				sb.modulate_color = Color(0.8, 0.8, 0.85)
			"disabled":
				sb.modulate_color = Color(0.5, 0.5, 0.58, 0.7)
		b.add_theme_stylebox_override(st, sb)
	parent.add_child(b)
	return b


func _btn(parent: Control, t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(76, 52)
	b.add_theme_font_size_override("font_size", 20)
	b.focus_mode = Control.FOCUS_ALL
	parent.add_child(b)
	return b


func open(player) -> void:
	p = player
	pending.clear()
	Equip.enforce_levels()
	refresh()
	_set_tab(cur_tab)


func focus_first() -> void:
	(slot_btns["weapon1"] as Control).call_deferred("grab_focus")


## Objets possibles pour une case : [id, nom, icône]. ARME 1 : le pistolet usé ; sinon, les équipements possédés.
func _choices(id: String) -> Array:
	if id == "weapon1":
		return [["", "PISTOLET USÉ", "res://assets/ui/w_pistol_worn.png"]]
	var out: Array = []
	if id == "weapon2":   # filets de capture
		for iid in Items.LIST:
			if Items.LIST[iid].get("net", false) and (Items.count(p, iid) > 0 or Settings.weapon2 == iid):
				out.append([iid, "%s ×%d" % [Items.LIST[iid]["name"], Items.count(p, iid)], Items.LIST[iid]["icon"]])
		return out
	if id == "pet":   # animaux capturés (hors enclos)
		for pt in Settings.pets:
			if not Pets.in_pen(int(pt["id"])):
				out.append([str(pt["id"]), "%s niv. %d" % [Pets.display_name(pt), int(pt["lv"])], Pets.icon(pt["sp"])])
		return out
	if id == "quick":   # consommables à boire (soin) ; la résurrection est automatique
		for iid in Items.LIST:
			if AD.V.has("items.%s.heal" % iid) and (Items.count(p, iid) > 0 or Settings.quick_slot == iid):
				out.append([iid, "%s ×%d" % [Items.LIST[iid]["name"], Items.count(p, iid)], Items.LIST[iid]["icon"]])
		return out
	for iid in Items.LIST:
		var it: Dictionary = Items.LIST[iid]
		if it.get("equip", false) and Equip.def(iid).get("slot", "") == id and Items.count(p, iid) > 0:
			out.append([iid, it["name"], it["icon"]])
	return out


func _slot(id: String, sname: String) -> void:
	if id == "quick":
		_quick_slot(sname)
		return
	if id == "weapon2" or id == "pet":
		_special_slot(id, sname)
		return
	if id != "weapon1" and id != "weapon2":
		eq_filter = id
		var worn := Equip.equipped(id)
		_set_tab(1)
		_fill_grid()
		if worn != "":
			_select(worn)
		var first := worn
		if first == "":
			for iid in eq_btns:
				first = iid
				break
		if first != "" and eq_btns.has(first):
			(eq_btns[first] as Control).call_deferred("grab_focus")
		cur_slot = id
		for k in slot_btns:
			(slot_btns[k] as Control).modulate = Color(1.3, 1.25, 1.0) if k == id else Color.WHITE
		for c in pick_row.get_children():
			c.queue_free()
		slot_info.text = "%s : choisis l'objet dans l'onglet ÉQUIPEMENTS à droite." % sname
		return
	cur_slot = id
	cur_slot_name = sname
	for k in slot_btns:
		(slot_btns[k] as Control).modulate = Color(1.3, 1.25, 1.0) if k == id else Color.WHITE
	for c in pick_row.get_children():
		c.queue_free()
	var ch := _choices(id)
	if ch.is_empty():
		slot_info.text = "%s : aucun objet à équiper. Les équipements se fabriquent à la table de création (BRICOLEUR), près de la sphère." % sname
		return
	slot_info.text = "%s : choisis l'objet à équiper." % sname
	for o in ch:
		var iid: String = o[0]
		var worn: bool = iid == "" or Equip.equipped(id) == iid
		var b := Button.new()
		b.text = " %s%s%s" % [o[1], ("  niv. %d" % Equip.level(iid)) if iid != "" else "", "  ✓" if worn else ""]
		b.icon = load(o[2])
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 34)
		b.custom_minimum_size = Vector2(0, 46)
		b.add_theme_font_size_override("font_size", 14)
		b.tooltip_text = _item_tip(iid)
		if iid == "":
			b.pressed.connect(func(): slot_info.text = "Le pistolet usé est déjà équipé.")
		else:
			b.pressed.connect(func():
				if Equip.equipped(id) == iid:
					Equip.unequip(id)
				else:
					Equip.equip(iid)
				Sfx.play("equip", -4.0, 1.2)
				refresh()
				_slot(id, sname))
		pick_row.add_child(b)
	if Equip.equipped(id) != "":
		slot_info.text += "  (re-choisir l'objet porté le retire)"


## ARME 2 (filet de capture) et COMPAGNON (animal capturé) : choix dans la rangée sous le héros.
func _special_slot(id: String, sname: String) -> void:
	cur_slot = id
	cur_slot_name = sname
	for k in slot_btns:
		(slot_btns[k] as Control).modulate = Color(1.3, 1.25, 1.0) if k == id else Color.WHITE
	for c in pick_row.get_children():
		c.queue_free()
	var ch := _choices(id)
	if ch.is_empty():
		slot_info.text = ("ARME 2 : aucun filet. Fabrique-en à la table de création (BRICOLEUR), près de la sphère." if id == "weapon2"
			else "COMPAGNON : aucun animal disponible. Capture-en au filet (ARME 2) ; ceux de l'enclos n'y sont pas proposés.")
		return
	slot_info.text = ("ARME 2 : le filet se prend en main avec Y / 2 et se lance avec le tir." if id == "weapon2"
		else "COMPAGNON : il te suit partout (ni PV, ni attaquable), gagne autant d'expérience que toi et te donne son bonus.") + "  (re-choisir le retire)"
	for o in ch:
		var key: String = o[0]
		var worn: bool = (Settings.weapon2 == key) if id == "weapon2" else (str(Settings.companion) == key)
		var b := Button.new()
		b.text = " %s%s" % [o[1], "  ✓" if worn else ""]
		b.icon = load(o[2])
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 34)
		b.custom_minimum_size = Vector2(0, 46)
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(func():
			if id == "weapon2":
				Settings.weapon2 = "" if Settings.weapon2 == key else key
				if p and Settings.weapon2 == "" and p.has_method("hold_net"):
					p.hold_net(false)
			else:
				Pets.set_companion(-1 if str(Settings.companion) == key else int(key))
				if p:
					p.hp = minf(p.hp, p.max_hp())
			Sfx.play("equip", -4.0, 1.2)
			refresh()
			_special_slot(id, sname))
		pick_row.add_child(b)


## Emplacement rapide : choisir la potion qu'on boit en jeu sans ouvrir l'inventaire.
func _quick_slot(sname: String) -> void:
	cur_slot = "quick"
	cur_slot_name = sname
	for k in slot_btns:
		(slot_btns[k] as Control).modulate = Color(1.3, 1.25, 1.0) if k == "quick" else Color.WHITE
	for c in pick_row.get_children():
		c.queue_free()
	var ch := _choices("quick")
	if ch.is_empty():
		slot_info.text = "RAPIDE : aucune potion. Fabrique-en à la table de création (HERBORISTE), puis place-la ici pour la boire en jeu avec %s." % QUICK_KEY
		return
	slot_info.text = "RAPIDE : la potion choisie se boit en jeu avec %s (pas aux PV max). Re-choisir la retire." % QUICK_KEY
	for o in ch:
		var iid: String = o[0]
		var b := Button.new()
		b.text = " %s%s" % [o[1], "  ✓" if Settings.quick_slot == iid else ""]
		b.icon = load(o[2])
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 34)
		b.custom_minimum_size = Vector2(0, 46)
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(func():
			Settings.quick_slot = "" if Settings.quick_slot == iid else iid
			Sfx.play("equip", -4.0, 1.2)
			refresh()
			_quick_slot(sname))
		pick_row.add_child(b)


## Bulle d'un équipement : caractéristiques à son niveau, objectif.
func _item_tip(iid: String) -> String:
	if iid == "":
		return ""
	var d := Equip.def(iid)
	var v := Equip.values(iid)
	var t: String = "%s (niv. %d)\n%s" % [d["name"], Equip.level(iid), Equip.fmt(d["stat1"], v[0])]
	if d["stat2"] != "" and v[1] > 0.0:
		t += "\n" + Equip.fmt(d["stat2"], v[1])
	return t


## Cases : icône de l'objet porté (sinon la silhouette), niveau ; BONUS PANOPLIE ; effets.
func _refresh_equipment() -> void:
	for sid in slot_icons:
		if sid == "quick":
			var qi: TextureRect = slot_icons[sid]
			var q: String = Settings.quick_slot
			if q != "" and Items.LIST.has(q):
				qi.texture = load(Items.LIST[q]["icon"])
				qi.modulate = Color.WHITE if Items.count(p, q) > 0 else Color(1, 1, 1, 0.45)
				(slot_lv[sid] as Label).text = "×%d" % Items.count(p, q)
			else:
				qi.texture = load("res://assets/ui/potion_heal.png")
				qi.modulate = Color(1, 1, 1, 0.22)
				(slot_lv[sid] as Label).text = ""
			continue
		if sid == "weapon2":   # filet de capture (Settings.weapon2) : icône et nombre
			var wi: TextureRect = slot_icons[sid]
			var w2: String = Settings.weapon2
			if w2 != "" and Items.LIST.has(w2):
				wi.texture = load(Items.LIST[w2]["icon"])
				wi.modulate = Color.WHITE if Items.count(p, w2) > 0 else Color(1, 1, 1, 0.45)
				(slot_lv[sid] as Label).text = "×%d" % Items.count(p, w2)
			else:
				wi.texture = load(DIR + "slot_weapon2.png")
				wi.modulate = Color(1, 1, 1, 0.55)
				(slot_lv[sid] as Label).text = ""
			continue
		if sid == "pet":   # compagnon (pets.gd)
			var pi: TextureRect = slot_icons[sid]
			var cp: Dictionary = Pets.companion()
			if not cp.is_empty():
				pi.texture = load(Pets.icon(cp["sp"]))
				pi.modulate = Color.WHITE
				(slot_lv[sid] as Label).text = "N%d" % int(cp["lv"])
			else:
				pi.texture = load(Pets.icon("moss"))
				pi.modulate = Color(1, 1, 1, 0.22)
				(slot_lv[sid] as Label).text = ""
			continue
		if sid == "weapon1":
			continue
		var ic: TextureRect = slot_icons[sid]
		var iid := Equip.equipped(sid)
		if iid != "" and Items.LIST.has(iid):
			ic.texture = load(Items.LIST[iid]["icon"])
			ic.modulate = Color.WHITE
			(slot_lv[sid] as Label).text = "N%d" % Equip.level(iid)
		else:
			for s in SLOTS:
				if s[0] == sid:
					ic.texture = load(DIR + s[4] + ".png")
			ic.modulate = Color(1, 1, 1, 0.55)
			(slot_lv[sid] as Label).text = ""
	var pts := Equip.set_points()
	var lines: Array[String] = []
	for sid in pts:
		var sd := Equip.set_def(sid)
		var b := Equip.set_bonus(sid, pts[sid])
		var parts: Array[String] = []
		for k in b:
			parts.append(Equip.fmt(k, b[k]))
		lines.append("%s · %d point%s : %s" % [Equip.set_short(sid).to_upper(), pts[sid], "s" if pts[sid] > 1 else "",
			", ".join(parts) if not parts.is_empty() else "bonus dès 2 points"])
	set_l.text = ("BONUS PANOPLIE\n" + "\n".join(lines)) if not lines.is_empty() else "BONUS PANOPLIE : aucun équipement porté."
	var eff: Array[String] = []
	for sd in AD.EQUIP_STATS:
		var v := Equip.stat(sd["id"])
		if v > 0.0:
			eff.append(Equip.fmt(sd["id"], v))
	equip_l.text = ("Équipement : " + " · ".join(eff)) if not eff.is_empty() else "Équipement : aucun effet."


## Points en attente (tous éléments).
func _pending_total() -> int:
	var n := 0
	for k in pending:
		n += int(pending[k])
	return n


## Ajoute (+1) ou retire (−1) un palier en attente : on paie le coût du palier suivant.
func _change(id: String, dir: int) -> void:
	var cur: int = Settings.stat_points.get(id, 0)
	var pend: int = pending.get(id, 0)
	if dir > 0:
		var t := Prog.stat_tiers(id, cur + pend)
		# points juste suffisants pour le palier suivant (les points « en trop » d'un palier ne comptent pas)
		var need := 0
		var acc := cur + pend
		while Prog.stat_tiers(id, acc + need) <= t:
			need += 1
		if Prog.points_free() - _pending_total() < need:
			return
		pending[id] = pend + need
		Sfx.play("equip", -8.0, 1.6)
	else:
		if pend <= 0:
			return
		var t2 := Prog.stat_tiers(id, cur + pend)
		var back := 0
		while back < pend and Prog.stat_tiers(id, cur + pend - back) >= t2:
			back += 1
		pending[id] = pend - back
	refresh()


func _fmt_bonus(id: String, tiers: int) -> String:
	var d := Prog.stat_def(id)
	var v := tiers * float(d["value"])
	match id:
		"fire":
			return "+%d PV maximum" % int(v)
		"earth":
			return "+%d %% de dégâts" % int(round(v * 100))
		"air":
			return "+%d %% de chance de critique" % int(round(v * 100))
		"water":
			return "+%d %% de butin" % int(round(v * 100))
	return ""


func refresh() -> void:
	if p == null:
		return
	var free := Prog.points_free() - _pending_total()
	var info := Prog.level_info()
	head_l.text = "Niveau %d  ·  points à répartir : %d%s" % [info[0], free,
		("   (%d en attente)" % _pending_total()) if _pending_total() > 0 else ""]
	for id in rows:
		var r: Dictionary = rows[id]
		var cur: int = Settings.stat_points.get(id, 0)
		var pend: int = pending.get(id, 0)
		var t_now := Prog.stat_tiers(id, cur)
		var t_new := Prog.stat_tiers(id, cur + pend)
		var txt := _fmt_bonus(id, t_now)
		if t_new > t_now:
			txt += "  →  %s" % _fmt_bonus(id, t_new).split(" ")[0]
		(r["bonus"] as Label).text = txt
		var c := Prog.stat_cost(id, t_new)
		(r["cost"] as Label).text = "%d point%s investi%s · palier suivant : %d point%s" % [cur + pend, "s" if cur + pend > 1 else "", "s" if cur + pend > 1 else "", c, "s" if c > 1 else ""]
		(r["plus"] as Button).disabled = free < c
		(r["minus"] as Button).disabled = pend <= 0
	# résumé (avec les points en attente)
	var hp := float(AD.V["player.max_hp"]) + Prog.level_hp() + Equip.stat("hp") + Pets.hp_bonus() + Prog.stat_tiers("fire", Settings.stat_points.get("fire", 0) + pending.get("fire", 0)) * float(Prog.stat_def("fire")["value"])
	var dmg := 1.0 + Prog.stat_tiers("earth", Settings.stat_points.get("earth", 0) + pending.get("earth", 0)) * float(Prog.stat_def("earth")["value"])
	var crit := float(AD.V["stats.crit_base"]) + Prog.stat_tiers("air", Settings.stat_points.get("air", 0) + pending.get("air", 0)) * float(Prog.stat_def("air")["value"])
	var loot := 1.0 + Equip.stat("loot") / 100.0 + Prog.stat_tiers("water", Settings.stat_points.get("water", 0) + pending.get("water", 0)) * float(Prog.stat_def("water")["value"])
	summary.text = "PV maximum : %d    ·    Dégâts : ×%.2f\nCoup critique : %d %% (dégâts ×%.1f)    ·    Butin : ×%.2f" % [
		int(hp), dmg, int(round(crit * 100)), float(AD.V["stats.crit_mult"]), loot]
	validate_b.disabled = _pending_total() <= 0
	cancel_b.disabled = _pending_total() <= 0
	_refresh_equipment()


func _ask_validate() -> void:
	if _pending_total() <= 0:
		return
	var parts: Array[String] = []
	for id in pending:
		if int(pending[id]) > 0:
			parts.append("%d en %s" % [int(pending[id]), Prog.stat_def(id)["name"]])
	p.hud.confirm("CARACTÉRISTIQUES", "Répartir %s ?\nLes points ne pourront plus être retirés." % ", ".join(parts), func():
		for id in pending:
			Settings.stat_points[id] = int(Settings.stat_points.get(id, 0)) + int(pending[id])
		pending.clear()
		Sfx.play("coin", -2.0, 1.2)
		refresh())


# ---------------------------------------------------------------- onglet ÉQUIPEMENTS
## Tous les équipements (possédés en clair, les autres grisés), rangés par panoplie ; fiche de l'objet choisi :
## niveau requis, défi et progression, aperçu des niveaux 1 à 5, aperçu du bonus de panoplie, ÉQUIPER / RETIRER.
func _build_equip_box(parent: Control) -> void:
	equip_box = VBoxContainer.new()
	equip_box.add_theme_constant_override("separation", 8)
	equip_box.visible = false
	parent.add_child(equip_box)
	var fr := HBoxContainer.new()
	fr.add_theme_constant_override("separation", 10)
	equip_box.add_child(fr)
	filter_l = _lbl(fr, 15, Color(0.8, 0.85, 0.95))
	filter_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_b = _btn(fr, "TOUT AFFICHER")
	filter_b.custom_minimum_size = Vector2(170, 40)
	filter_b.add_theme_font_size_override("font_size", 15)
	filter_b.pressed.connect(func():
		eq_filter = ""
		_fill_grid())
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(560, 214)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	equip_box.add_child(sc)
	eq_grid = VBoxContainer.new()
	eq_grid.add_theme_constant_override("separation", 6)
	eq_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(eq_grid)
	equip_box.add_child(HSeparator.new())
	# fiche
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	equip_box.add_child(top)
	d_icon = TextureRect.new()
	d_icon.custom_minimum_size = Vector2(60, 60)
	d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(d_icon)
	var tc := VBoxContainer.new()
	tc.add_theme_constant_override("separation", 2)
	tc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tc)
	d_name = _lbl(tc, 18, Color(1.0, 0.88, 0.55))
	d_info = _lbl(tc, 13, Color(0.8, 0.85, 0.95))
	d_desc = _lbl(tc, 12, Color(0.65, 0.68, 0.78))
	d_act = _btn(top, "ÉQUIPER")
	d_act.custom_minimum_size = Vector2(140, 48)
	d_act.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	d_act.pressed.connect(_toggle_sel)
	d_goal = _lbl(equip_box, 13, Color(0.6, 1.0, 0.75))
	d_bar = ProgressBar.new()
	d_bar.custom_minimum_size = Vector2(0, 10)
	d_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.12, 0.2)
	bg.set_corner_radius_all(4)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(0.35, 0.95, 0.7)
	fg.set_corner_radius_all(4)
	d_bar.add_theme_stylebox_override("background", bg)
	d_bar.add_theme_stylebox_override("fill", fg)
	equip_box.add_child(d_bar)
	var two := HBoxContainer.new()
	two.add_theme_constant_override("separation", 14)
	equip_box.add_child(two)
	var lc := VBoxContainer.new()
	lc.add_theme_constant_override("separation", 2)
	lc.custom_minimum_size = Vector2(270, 0)
	two.add_child(lc)
	var lt := _lbl(lc, 14, Color(1.0, 0.85, 0.5))
	lt.text = "APERÇU DES NIVEAUX"
	lt.add_theme_font_size_override("font_size", 13)
	d_levels = GridContainer.new()
	d_levels.columns = 4
	d_levels.add_theme_constant_override("h_separation", 10)
	d_levels.add_theme_constant_override("v_separation", 1)
	lc.add_child(d_levels)
	var rc := VBoxContainer.new()
	rc.add_theme_constant_override("separation", 2)
	rc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	two.add_child(rc)
	var st := _lbl(rc, 14, Color(1.0, 0.85, 0.5))
	st.text = "APERÇU DU BONUS DE PANOPLIE"
	st.add_theme_font_size_override("font_size", 13)
	d_set = _lbl(rc, 12, Color(0.8, 0.85, 0.95))


func _set_tab(t: int) -> void:
	cur_tab = t
	stats_box.visible = t == 0
	equip_box.visible = t == 1
	tab_stats.modulate = Color.WHITE if t == 0 else Color(1, 1, 1, 0.5)
	tab_equip.modulate = Color.WHITE if t == 1 else Color(1, 1, 1, 0.5)
	if t == 1:
		_fill_grid()


## Couleur d'une panoplie (bordure des cases).
static func _set_col(sid: String) -> Color:
	match sid:
		"ronce": return Color(0.95, 0.35, 0.3)
		"myc": return Color(0.75, 0.5, 1.0)
		"faon": return Color(0.6, 0.85, 1.0)
	return Color(0.8, 0.8, 0.8)


func _fill_grid() -> void:
	if p == null or eq_grid == null:
		return
	for c in eq_grid.get_children():
		c.queue_free()
	eq_btns.clear()
	var owned := 0
	var total := 0
	var lvl: int = Prog.level_info()[0]
	for sd in AD.EQUIP_SETS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		eq_grid.add_child(row)
		var nl := _lbl(row, 14, _set_col(sd["id"]))
		nl.text = Equip.set_short(sd["id"]).to_upper()
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nl.custom_minimum_size = Vector2(96, 0)
		nl.add_theme_font_size_override("font_size", 13)
		nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var n_in := 0
		for slot in Equip.SLOTS:
			for iid in AD.EQUIPMENT:
				var d: Dictionary = AD.EQUIPMENT[iid]
				if d["set"] != sd["id"] or d["slot"] != slot:
					continue
				if eq_filter != "" and slot != eq_filter:
					continue
				total += 1
				n_in += 1
				var have := Items.count(p, iid) > 0
				if have:
					owned += 1
				row.add_child(_eq_button(iid, have, lvl, sd["id"]))
		if n_in == 0:
			row.queue_free()
	filter_l.text = ("Emplacement : %s · %d possédé%s sur %d" % [Equip.SLOT_NAMES.get(eq_filter, eq_filter), owned, "s" if owned > 1 else "", total]) if eq_filter != "" \
		else "Tous les équipements · %d possédé%s sur %d" % [owned, "s" if owned > 1 else "", total]
	filter_b.visible = eq_filter != ""
	if sel == "" or not eq_btns.has(sel):
		sel = ""
		for iid in eq_btns:
			if Items.count(p, iid) > 0:
				sel = iid
				break
		if sel == "" and not eq_btns.is_empty():
			sel = eq_btns.keys()[0]
	_show_detail()


func _eq_button(iid: String, have: bool, lvl: int, sid: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(66, 66)
	b.focus_mode = Control.FOCUS_ALL
	b.tooltip_text = _item_tip(iid) if have else String(Equip.def(iid)["name"]) + "\n(non possédé)"
	var col := _set_col(sid)
	for stn in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.07, 0.16, 0.95) if stn in ["normal", "pressed"] else Color(0.18, 0.16, 0.3, 0.95)
		sb.border_color = col if stn in ["normal", "pressed"] else Color(1.0, 0.9, 0.55)
		sb.border_color.a = 0.75 if have else 0.3
		sb.set_border_width_all(2 if stn in ["normal", "pressed"] else 4)
		sb.set_corner_radius_all(8)
		b.add_theme_stylebox_override(stn, sb)
	var ic := TextureRect.new()
	ic.texture = load(Items.LIST[iid]["icon"])
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ic.offset_left = 6
	ic.offset_top = 6
	ic.offset_right = -6
	ic.offset_bottom = -6
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not have:
		ic.modulate = Color(0.35, 0.35, 0.42, 0.7)
	elif lvl < Equip.req(iid):
		ic.modulate = Color(1.0, 0.55, 0.5, 0.85)
	b.add_child(ic)
	var tl := Label.new()   # coin : niveau de l'objet / niveau requis
	tl.add_theme_font_size_override("font_size", 13)
	tl.add_theme_constant_override("outline_size", 5)
	tl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.position = Vector2(5, 2)
	if have:
		tl.text = "N%d" % Equip.level(iid)
		tl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.5))
	b.add_child(tl)
	var rl := Label.new()
	rl.add_theme_font_size_override("font_size", 12)
	rl.add_theme_constant_override("outline_size", 5)
	rl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
	rl.add_theme_color_override("font_color", Color(0.6, 1.0, 0.7) if lvl >= Equip.req(iid) else Color(1.0, 0.45, 0.4))
	rl.text = "niv.%d" % Equip.req(iid)
	rl.position = Vector2(26, 47)
	rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(rl)
	if have and Equip.is_equipped(iid):
		var ck := Label.new()
		ck.text = "✓"
		ck.add_theme_font_size_override("font_size", 22)
		ck.add_theme_color_override("font_color", Color(0.4, 1.0, 0.6))
		ck.add_theme_constant_override("outline_size", 6)
		ck.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
		ck.position = Vector2(44, -4)
		ck.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ck)
	b.focus_entered.connect(func(): _select(iid))
	b.mouse_entered.connect(func(): _select(iid))
	b.pressed.connect(func():
		_select(iid)
		if not d_act.disabled:
			d_act.grab_focus())
	eq_btns[iid] = b
	return b


func _select(iid: String) -> void:
	if sel == iid:
		return
	sel = iid
	_show_detail()


## Valeurs d'un objet à un niveau : « +3 dommages fixes, +1 renvoi de dommages ».
func _vals_text(iid: String, lv: int) -> String:
	var d := Equip.def(iid)
	var v := Equip.values(iid, lv)
	var parts: Array[String] = [Equip.fmt(d["stat1"], v[0])]
	if d["stat2"] != "" and v[1] > 0.0:
		parts.append(Equip.fmt(d["stat2"], v[1]))
	return ", ".join(parts)


## Bonus d'une panoplie à un nombre de points, en texte.
func _bonus_text(sid: String, pts: int) -> String:
	var b := Equip.set_bonus(sid, pts)
	if b.is_empty():
		return "aucun (dès 2 points)"
	var parts: Array[String] = []
	for k in b:
		parts.append(Equip.fmt(k, b[k]))
	return ", ".join(parts)


func _show_detail() -> void:
	if d_name == null:
		return
	for c in d_levels.get_children():
		c.queue_free()
	if sel == "":
		d_name.text = "Aucun équipement"
		d_info.text = ""
		d_desc.text = ""
		d_goal.text = ""
		d_set.text = ""
		d_bar.visible = false
		d_act.visible = false
		d_icon.texture = null
		return
	var d := Equip.def(sel)
	var sd := Equip.set_def(d["set"])
	var have := Items.count(p, sel) > 0
	var worn := Equip.is_equipped(sel)
	var lvl: int = Prog.level_info()[0]
	var ok := lvl >= Equip.req(sel)
	var cur := Equip.level(sel)
	d_icon.texture = load(Items.LIST[sel]["icon"])
	d_icon.modulate = Color.WHITE if have else Color(0.45, 0.45, 0.5)
	d_name.text = String(d["name"]) + ("   ✓ PORTÉ" if worn else "")
	d_info.text = "%s · %s · Niveau requis : %d%s" % [Equip.set_short(d["set"]), Equip.SLOT_NAMES.get(d["slot"], d["slot"]).to_lower().capitalize(),
		Equip.req(sel), "" if ok else "  (tu es niveau %d)" % lvl]
	d_info.add_theme_color_override("font_color", Color(0.8, 0.85, 0.95) if ok else Color(1.0, 0.5, 0.45))
	d_desc.text = String(d.get("desc", "")) if have else "Non possédé : se fabrique à la table de création (BRICOLEUR), près de la sphère."
	# défi
	var goal := Equip.next_goal(sel)
	if not have:
		d_goal.text = "DÉFI : %s (ne progresse que si l'objet est porté)" % String(sd.get("goal_name", "")).to_lower()
		d_bar.visible = false
	elif goal <= 0:
		d_goal.text = "Niveau %d / %d : niveau maximum atteint" % [cur, Equip.MAX_LEVEL]
		d_bar.visible = false
	else:
		d_goal.text = "Niveau %d / %d · DÉFI : %s  %d / %d vers le niveau %d%s" % [cur, Equip.MAX_LEVEL, String(sd.get("goal_name", "")).to_lower(),
			Equip.progress(sel), goal, cur + 1, "" if worn else "  (à porter pour progresser)"]
		d_bar.visible = true
		d_bar.max_value = goal
		d_bar.value = Equip.progress(sel)
	# aperçu des niveaux 1 à 5
	var heads := ["NIV.", _short(d["stat1"]), _short(d["stat2"]) if d["stat2"] != "" else "", "DÉFI"]
	for h in heads:
		var hl := _lbl(d_levels, 11, Color(0.6, 0.65, 0.78))
		hl.text = h
		hl.autowrap_mode = TextServer.AUTOWRAP_OFF
	for lv in range(1, Equip.MAX_LEVEL + 1):
		var now := have and lv == cur
		var col := Color(1.0, 0.9, 0.5) if now else (Color(0.75, 0.8, 0.9) if lv > cur or not have else Color(0.5, 0.55, 0.62))
		var v := Equip.values(sel, lv)
		var nx := int(d["levels"][lv - 1]["next"])
		var cells := [("▶ %d" if now else "   %d") % lv, _num(d["stat1"], v[0]), _num(d["stat2"], v[1]) if d["stat2"] != "" else "",
			(str(nx) + " " + String(sd.get("goal_name", "")).split(" ")[0].to_lower()) if nx > 0 else "max"]
		for t in cells:
			var l := _lbl(d_levels, 13, col)
			l.text = t
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
	# aperçu du bonus de panoplie
	var pts: int = int(Equip.set_points().get(d["set"], 0))
	var lines: Array[String] = []
	lines.append("Portée : %d pt%s → %s" % [pts, "s" if pts > 1 else "", _bonus_text(d["set"], pts)])
	if have and not worn:
		var other := Equip.equipped(d["slot"])
		var np := pts + cur
		if other != "" and Equip.def(other).get("set", "") == d["set"]:
			np -= Equip.level(other)
		lines.append("En l'équipant : %d pt%s → %s" % [np, "s" if np > 1 else "", _bonus_text(d["set"], np)])
		if other != "":
			lines.append("(remplace %s)" % String(Equip.def(other)["name"]).to_lower())
	lines.append("5 objets niv. 1 (5 pts) → %s" % _bonus_text(d["set"], 5))
	lines.append("5 objets niv. 3 (15 pts) → %s" % _bonus_text(d["set"], 15))
	lines.append("5 objets niv. 5 (25 pts) → %s" % _bonus_text(d["set"], 25))
	lines.append("(points = somme des niveaux des objets portés)")
	d_set.text = "\n".join(lines)
	# action
	d_act.visible = have
	d_act.text = "RETIRER" if worn else "ÉQUIPER"
	d_act.disabled = not worn and not ok
	d_act.tooltip_text = "" if ok or worn else "Niveau %d requis" % Equip.req(sel)


func _toggle_sel() -> void:
	if sel == "" or Items.count(p, sel) <= 0:
		return
	var d := Equip.def(sel)
	if Equip.is_equipped(sel):
		Equip.unequip(d["slot"])
	elif not Equip.equip(sel):
		Sfx.play("empty", -6.0)
		return
	Sfx.play("equip", -4.0, 1.2)
	var keep := sel
	refresh()
	_fill_grid()
	sel = ""
	_select(keep)
	d_act.call_deferred("grab_focus")


## En-tête court d'une caractéristique : « DOMMAGES FIXES » -> « DOMMAGES FIXES », « RENVOI DE DOMMAGES » -> « RENVOI ».
static func _short(key: String) -> String:
	var n := String(Equip.stat_def(key).get("name", key))
	match key:
		"thorns": return "RENVOI"
		"flat_res": return "RÉS. FIXE"
		"pct_res": return "RÉS. %"
		"poison": return "POISON %"
		"flat_dmg": return "DOMMAGES"
		"loot": return "BUTIN %"
	return n


static func _num(key: String, v: float) -> String:
	var t := ("%d" % int(v)) if absf(v - round(v)) < 0.05 else String.num(v, 1)
	return "+" + t + (" %" if Equip.stat_def(key).get("unit", "") == "%" else "")
