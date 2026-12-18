extends VBoxContainer
## Inventaire de l'aventure, onglet PERSONNAGE (façon Dofus), deux sous-onglets :
##  - ÉQUIPEMENTS : à gauche le héros et ses cases ; à droite l'inventaire des équipements (filtre par
##    emplacement) et la fiche de l'objet survolé / choisi : BONUS en grand et en couleur (dégâts, résistances,
##    butin...), description en petit, défi, aperçus ;
##  - CARACTÉRISTIQUES : à gauche la répartition des points ; à droite le détail de TOUTES les caractéristiques
##    (vie, dégâts, critique, résistances, renvoi, butin...) avec ce qu'apporte chaque source (niveau, points,
##    objets, panoplies, compagnon, améliorations du pistolet).
## Détail des deux parties :
##  - à gauche, le héros (portrait peint, assets/ui/perso/hero.png) entouré de ses cases d'équipement :
##    ARME 1 (le pistolet usé), ARME 2, AMULETTE, ANNEAU, CEINTURE, CAPE, BOTTES ; un clic montre ce qu'on
##    peut y mettre (rien d'autre pour l'instant) ;
##  - à droite, les points de caractéristiques gagnés à chaque niveau (AD.V « stats.points_per_level »),
##    à répartir entre les quatre éléments (AD.STATS) : VITALITÉ (feu, PV), FORCE (terre, dégâts),
##    PRÉCISION (air, dégâts critiques), CHANCE (eau, butin). Le coût d'un palier augmente par tranches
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
var pick_row: GridContainer
const WICON := {"pistol": "res://assets/ui/w_pistol_worn.png", "rifle": "res://assets/ui/w_rifle.png", "shock": "res://assets/ui/w_shock.png"}
const PICK_W := 246   # largeur fixe des boutons de choix (2 par ligne, défilement vertical)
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
var eq_grid: GridContainer    # grille des équipements
var eq_btns := {}            # objet -> Button
var eq_filter := ""          # emplacement filtré ("" : tous)
var owned_only := false      # grille : seulement les objets possédés (ouverte depuis une case du héros)
var sel_locked := false      # objet choisi (A / clic) : survoler les autres ne change plus l'aperçu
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
var d_copy: Button          # exemplaire affiché (plusieurs exemplaires du même objet)
var sel_copy := 0           # exemplaire affiché : 0 = actif (porté)
var cur_tab := 0             # 0 : ÉQUIPEMENTS, 1 : CARACTÉRISTIQUES
var eq_left: Control
var eq_right: Control
var st_left: Control
var st_right: Control
var tot_box: VBoxContainer   # détail des caractéristiques
var tab_equip2: Button       # mêmes onglets, en tête du panneau des caractéristiques
var tab_stats2: Button
var f_btns := {}             # filtre d'emplacement -> bouton
var d_bonus: VBoxContainer   # bonus de l'objet, en grand


func _init() -> void:
	add_theme_constant_override("separation", 10)
	alignment = BoxContainer.ALIGNMENT_CENTER
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 26)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(body)
	# ---------------------------------------------------------------- équipement
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	body.add_child(left)
	eq_left = left
	var eq := Control.new()
	eq.custom_minimum_size = Vector2(520, 512)
	left.add_child(eq)
	var hero := TextureRect.new()
	hero.texture = load(DIR + "hero.png")
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.position = Vector2(140, 0)
	hero.size = Vector2(240, 420)
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eq.add_child(hero)
	for s in SLOTS:
		var b := Button.new()
		b.flat = true
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())   # la case s'éclaire (modulate) à la place
		b.focus_mode = Control.FOCUS_ALL
		b.tooltip_text = s[1]
		b.size = Vector2(SLOT, SLOT)
		b.position = Vector2([0.0, 520.0 - SLOT, (520.0 - SLOT) * 0.5][s[2]], 4.0 + s[3] * (SLOT + 14.0))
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
	pk.custom_minimum_size = Vector2(520, 110)
	left.add_child(pk)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	pk.add_child(pv)
	set_l = _lbl(pv, 14, Color(1.0, 0.85, 0.5))
	slot_info = _lbl(pv, 15, Color(0.8, 0.85, 0.9))
	slot_info.text = "Choisis une case pour voir ce qu'on peut y équiper."
	var psc := ScrollContainer.new()   # choix : grille de 2 colonnes qui défile (beaucoup d'animaux / filets)
	psc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	psc.custom_minimum_size = Vector2(0, 104)
	psc.follow_focus = true
	pv.add_child(psc)
	pick_row = GridContainer.new()
	pick_row.columns = 2
	pick_row.add_theme_constant_override("h_separation", 8)
	pick_row.add_theme_constant_override("v_separation", 6)
	psc.add_child(pick_row)
	# ---------------------------------------------------------------- inventaire des équipements (à droite)
	eq_right = _panel()
	eq_right.custom_minimum_size = Vector2(640, 0)
	body.add_child(eq_right)
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 8)
	eq_right.add_child(ev)
	var t1 := _tab_row(ev)
	tab_equip = t1[0]
	tab_stats = t1[1]
	_build_equip_box(ev)
	# ---------------------------------------------------------------- répartition des points (à gauche)
	st_left = _panel()
	st_left.custom_minimum_size = Vector2(560, 0)
	body.add_child(st_left)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	st_left.add_child(col)
	stats_box = col
	# ---------------------------------------------------------------- détail des caractéristiques (à droite)
	st_right = _panel()
	st_right.custom_minimum_size = Vector2(600, 0)
	body.add_child(st_right)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 8)
	st_right.add_child(sv)
	var t2 := _tab_row(sv)
	tab_equip2 = t2[0]
	tab_stats2 = t2[1]
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.follow_focus = true
	sv.add_child(sc)
	tot_box = VBoxContainer.new()
	tot_box.add_theme_constant_override("separation", 6)
	tot_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(tot_box)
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


## Onglets ÉQUIPEMENTS / CARACTÉRISTIQUES (en tête du panneau de droite) : [bouton équipements, bouton caractéristiques].
func _tab_row(parent: Control) -> Array:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	parent.add_child(r)
	var a := _btn(r, "ÉQUIPEMENTS")
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.pressed.connect(func(): _set_tab(0))
	var b := _btn(r, "CARACTÉRISTIQUES")
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func(): _set_tab(1))
	return [a, b]


func _panel() -> PanelContainer:
	var pc := PanelContainer.new()
	var st := UI.box(Color(0.06, 0.05, 0.14, 0.9), 14, 20.0, 16.0)
	st.border_color = Color(1.0, 0.8, 0.42, 0.4)
	st.set_border_width_all(2)
	pc.add_theme_stylebox_override("panel", st)
	return pc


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
	if cur_tab == 1:
		(rows["fire"]["plus"] as Control).call_deferred("grab_focus")
	else:
		(slot_btns["weapon1"] as Control).call_deferred("grab_focus")


## Objets possibles pour une case : [id, nom, icône]. ARME 1 : le pistolet usé ; sinon, les équipements possédés.
func _choices(id: String) -> Array:
	var out: Array = []
	if id == "weapon1" or id == "weapon2":   # n'importe quelle arme possédée ou n'importe quel filet
		var cur: String = Settings.weapon1 if id == "weapon1" else Settings.weapon2
		out.append(["pistol", "PISTOLET USÉ", "res://assets/ui/w_pistol_worn.png"])
		if Settings.rifle_owned:
			out.append(["rifle", String(AD.V["weapon.rifle.name"]), "res://assets/ui/w_rifle.png"])
		if Settings.shock_owned:   # onde de choc (sphère des échos)
			out.append(["shock", String(AD.V["weapon.shock.name"]), "res://assets/ui/w_shock.png"])
		for iid in Items.LIST:
			if Items.LIST[iid].get("net", false) and (Items.count(p, iid) > 0 or cur == iid):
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
	if id == "weapon2" or id == "pet" or id == "weapon1":
		_special_slot(id, sname)
		return
	if id != "weapon1" and id != "weapon2":
		eq_filter = id
		owned_only = true
		var worn := Equip.equipped(id)
		_set_tab(0)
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
		b.custom_minimum_size = Vector2(PICK_W, 46)
		b.clip_text = true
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


## ARME 1 / ARME 2 (arme ou filet, au choix dans chacune) et COMPAGNON : grille sous le héros.
func _special_slot(id: String, sname: String, focus_key := "") -> void:
	cur_slot = id
	cur_slot_name = sname
	for k in slot_btns:
		(slot_btns[k] as Control).modulate = Color(1.3, 1.25, 1.0) if k == id else Color.WHITE
	for c in pick_row.get_children():
		pick_row.remove_child(c)
		c.queue_free()
	var ch := _choices(id)
	var weap: bool = id == "weapon1" or id == "weapon2"
	if ch.is_empty():
		slot_info.text = "COMPAGNON : aucun animal disponible. Capture-en au filet ; ceux de l'enclos n'y sont pas proposés."
		return
	if weap:
		slot_info.text = "%s : une arme ou un filet, au choix (2 armes, 2 filets…). En jeu : %s. Re-choisir vide la case." % [sname, "1 / 2" if p and p.kbm else "Y"]
	else:
		slot_info.text = "COMPAGNON (%d animaux) : il te suit, gagne ton expérience et donne son bonus. Re-choisir le retire." % ch.size()
	var other_id := "weapon2" if id == "weapon1" else "weapon1"
	var focus_b: Button = null
	for o in ch:
		var key: String = o[0]
		var worn: bool = (Settings.get(id) == key) if weap else (str(Settings.companion) == key)
		var b := Button.new()
		var other: bool = weap and Settings.get(other_id) == key
		b.text = " %s%s" % [o[1], "  ✓" if worn else ("  (ARME %s)" % ("2" if id == "weapon1" else "1") if other else "")]
		b.tooltip_text = String(o[1])
		b.icon = load(o[2])
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 34)
		b.custom_minimum_size = Vector2(PICK_W, 46)
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 13)
		if worn:
			b.modulate = Color(1.15, 1.1, 0.85)
		b.pressed.connect(func():
			if weap:
				var mine: String = Settings.get(id)
				if mine == key:
					Settings.set(id, "")   # re-choisir : vide l'emplacement
				else:
					if Settings.get(other_id) == key:   # déjà dans l'autre : on échange
						Settings.set(other_id, mine)
					Settings.set(id, key)
				if p and p.has_method("refresh_explore_gun"):
					p.refresh_explore_gun()
			else:
				Pets.set_companion(-1 if str(Settings.companion) == key else int(key))
				if p:
					p.hp = minf(p.hp, p.max_hp())
			Sfx.play("equip", -4.0, 1.2)
			refresh()
			_special_slot(id, sname, key))
		pick_row.add_child(b)
		if key == focus_key:
			focus_b = b
	if focus_b:
		focus_b.call_deferred("grab_focus")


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
		b.custom_minimum_size = Vector2(PICK_W, 46)
		b.clip_text = true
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
		if sid == "weapon1" or sid == "weapon2":   # arme ou filet (×N) ; vide : silhouette
			var wi: TextureRect = slot_icons[sid]
			var wk: String = Settings.get(sid)
			(slot_lv[sid] as Label).text = ""
			wi.modulate = Color.WHITE
			if WICON.has(wk) and (wk != "rifle" or Settings.rifle_owned) and (wk != "shock" or Settings.shock_owned):
				wi.texture = load(WICON[wk])
			elif wk != "" and Items.LIST.has(wk):
				wi.texture = load(Items.LIST[wk]["icon"])
				wi.modulate = Color.WHITE if Items.count(p, wk) > 0 else Color(1, 1, 1, 0.45)
				(slot_lv[sid] as Label).text = "×%d" % Items.count(p, wk)
			else:
				wi.texture = load(DIR + "slot_weapon2.png")
				wi.modulate = Color(1, 1, 1, 0.4)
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
			return "+%d %% de dégâts critiques" % int(round(v * 100))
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
	var hp := float(AD.V["player.max_hp"]) + Prog.level_hp() + Equip.stat("hp") + Pets.hp_bonus() + _tiers("fire") * float(Prog.stat_def("fire")["value"])
	var dmg := 1.0 + _tiers("earth") * float(Prog.stat_def("earth")["value"])
	var crit := Prog.crit_chance()
	var cmult := float(AD.V["stats.crit_mult"]) * (1.0 + _tiers("air") * float(Prog.stat_def("air")["value"]) + Equip.stat("crit_dmg") / 100.0)
	var loot := 1.0 + Equip.stat("loot") / 100.0 + _tiers("water") * float(Prog.stat_def("water")["value"])
	summary.text = "PV maximum : %d    ·    Dégâts : ×%.2f\nCoup critique : %s %% (dégâts %d %%)    ·    Butin : ×%.2f" % [
		int(hp), dmg, _n(crit * 100.0, 1), int(round(cmult * 100.0)), loot]
	validate_b.disabled = _pending_total() <= 0
	cancel_b.disabled = _pending_total() <= 0
	_refresh_equipment()
	if cur_tab == 1:
		_fill_totals()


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
	parent.add_child(equip_box)
	# filtre par emplacement
	var fr := HFlowContainer.new()
	fr.add_theme_constant_override("h_separation", 6)
	fr.add_theme_constant_override("v_separation", 6)
	equip_box.add_child(fr)
	for f in [["", "TOUT"]] + _slot_filters():
		var fb := chip(f[1])
		fr.add_child(fb)
		var fid: String = f[0]
		fb.pressed.connect(func():
			eq_filter = fid
			owned_only = false
			_fill_grid()
			_focus_safe.call_deferred(f_btns[fid]))
		f_btns[f[0]] = fb
	filter_l = _lbl(equip_box, 13, Color(0.7, 0.75, 0.85))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(600, 150)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	equip_box.add_child(sc)
	var g := GridContainer.new()
	g.columns = 8
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	sc.add_child(g)
	eq_grid = g
	equip_box.add_child(HSeparator.new())
	# fiche de l'objet : bonus en grand
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	equip_box.add_child(top)
	var ib := PanelContainer.new()
	var ist := UI.box(Color(0.03, 0.03, 0.08, 0.9), 12, 6.0, 6.0)
	ist.border_color = Color(0.3, 0.9, 0.85, 0.35)
	ist.set_border_width_all(2)
	ib.add_theme_stylebox_override("panel", ist)
	var icol := VBoxContainer.new()
	icol.add_theme_constant_override("separation", 6)
	top.add_child(icol)
	icol.add_child(ib)
	d_icon = TextureRect.new()
	d_icon.custom_minimum_size = Vector2(96, 96)
	d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ib.add_child(d_icon)
	var tc := VBoxContainer.new()
	tc.add_theme_constant_override("separation", 2)
	tc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tc)
	d_name = Label.new()
	UI.style_title(d_name, 24)
	d_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tc.add_child(d_name)
	d_info = _lbl(tc, 14, Color(0.8, 0.85, 0.95))
	d_bonus = VBoxContainer.new()
	d_bonus.add_theme_constant_override("separation", 0)
	tc.add_child(d_bonus)
	d_act = _btn(icol, "ÉQUIPER")
	d_act.custom_minimum_size = Vector2(108, 44)
	d_act.add_theme_font_size_override("font_size", 16)
	d_act.pressed.connect(_toggle_sel)
	d_copy = _btn(icol, "EXEMPLAIRE 1/1")
	d_copy.custom_minimum_size = Vector2(108, 34)
	d_copy.add_theme_font_size_override("font_size", 12)
	d_copy.tooltip_text = "Exemplaires à des stades de défi différents : choisis la pile à voir ou à porter (les doublons se vendent au marchand)."
	d_copy.pressed.connect(func():
		var gs := Equip.groups(p, sel)
		if gs.size() > 1:
			sel_copy = int(gs[(int(_cur_group()[0]) + 1) % gs.size()]["k"])
			_show_detail())
	d_desc = _lbl(equip_box, 12, Color(0.55, 0.58, 0.68))   # description : discrète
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
	var lt := _lbl(lc, 13, Color(1.0, 0.85, 0.5))
	lt.text = "APERÇU DES NIVEAUX"
	d_levels = GridContainer.new()
	d_levels.columns = 4
	d_levels.add_theme_constant_override("h_separation", 10)
	d_levels.add_theme_constant_override("v_separation", 1)
	lc.add_child(d_levels)
	var rc := VBoxContainer.new()
	rc.add_theme_constant_override("separation", 2)
	rc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	two.add_child(rc)
	var st := _lbl(rc, 13, Color(1.0, 0.85, 0.5))
	st.text = "BONUS DE PANOPLIE (points = niveaux portés)"
	d_set = _lbl(rc, 12, Color(0.8, 0.85, 0.95))


## Petit bouton de filtre (pastille plate, plus compacte que les boutons peints).
static func chip(t: String) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, 34)
	b.add_theme_font_size_override("font_size", 14)
	for stn in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.16, 0.12, 0.08, 0.95) if stn in ["normal", "pressed"] else Color(0.3, 0.22, 0.12, 0.95)
		sb.border_color = Color(1.0, 0.8, 0.42, 0.5) if stn in ["normal", "pressed"] else Color(1.0, 0.9, 0.55)
		sb.set_border_width_all(1 if stn in ["normal", "pressed"] else 2)
		sb.set_corner_radius_all(14)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		b.add_theme_stylebox_override(stn, sb)
	b.add_theme_color_override("font_color", Color(1.0, 0.92, 0.75))
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	return b


func _slot_filters() -> Array:
	var out: Array = []
	for sl in Equip.SLOTS:
		out.append([sl, String(Equip.SLOT_NAMES.get(sl, sl))])
	return out


func _set_tab(t: int) -> void:
	cur_tab = t
	eq_left.visible = t == 0
	eq_right.visible = t == 0
	st_left.visible = t == 1
	st_right.visible = t == 1
	for b in [tab_equip, tab_equip2]:
		b.modulate = Color.WHITE if t == 0 else Color(1, 1, 1, 0.5)
	for b in [tab_stats, tab_stats2]:
		b.modulate = Color.WHITE if t == 1 else Color(1, 1, 1, 0.5)
	if t == 0:
		_fill_grid()
	else:
		_fill_totals()


# ---------------------------------------------------------------- détail des caractéristiques

## Part d'une caractéristique d'équipement : [objets portés, bonus de panoplie].
static func _eq_split(key: String) -> Array:
	var items := 0.0
	for slot in Settings.equipped:
		var id: String = Settings.equipped[slot]
		var d := Equip.def(id)
		if d.is_empty():
			continue
		var v := Equip.values(id)
		if d["stat1"] == key:
			items += v[0]
		if d["stat2"] == key:
			items += v[1]
	var st := 0.0
	var pts := Equip.set_points()
	for sid in pts:
		st += float(Equip.set_bonus(sid, pts[sid]).get(key, 0.0))
	return [items, st]


## Points (validés + en attente) d'un élément, en paliers.
func _tiers(id: String) -> int:   # + paliers apportés par l'équipement (st_fire...)
	return Prog.stat_tiers(id, int(Settings.stat_points.get(id, 0)) + int(pending.get(id, 0))) + Prog.equip_tiers(id)


static func _n(v: float, dec := 0) -> String:
	if dec == 0 or absf(v - round(v)) < 0.005:
		return "%d" % int(round(v))
	return String.num(v, dec).replace(".", ",")


## Ligne du détail : nom (couleur), total en grand, sources en petit (les sources à 0 sont omises).
func _tot_line(title: String, col: Color, total: String, parts: Array) -> void:
	var pc := PanelContainer.new()
	pc.focus_mode = Control.FOCUS_ALL   # défilement à la manette
	var st := UI.box(Color(0.04, 0.04, 0.1, 0.85), 8, 10.0, 6.0)
	st.border_color = Color(col.r, col.g, col.b, 0.35)
	st.set_border_width_all(1)
	pc.add_theme_stylebox_override("panel", st)
	tot_box.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	pc.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	var nl := _lbl(h, 18, col)
	nl.text = title
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tl := _lbl(h, 24, col.lerp(Color.WHITE, 0.25))
	tl.text = total
	tl.autowrap_mode = TextServer.AUTOWRAP_OFF
	var keep: Array[String] = []
	for pr in parts:
		if String(pr[1]) != "" and not String(pr[1]) in ["+0", "+0 %", "0", "×1"]:
			keep.append("%s %s" % [pr[0], pr[1]])
	var sl := _lbl(v, 13, Color(0.65, 0.7, 0.8))
	sl.text = " · ".join(keep) if not keep.is_empty() else "aucun bonus pour l'instant"


func _tot_head(t: String) -> void:
	var l := _lbl(tot_box, 15, Color(1.0, 0.85, 0.5))
	l.text = t


func _fill_totals() -> void:
	if p == null or tot_box == null:
		return
	for c in tot_box.get_children():
		tot_box.remove_child(c)
		c.queue_free()
	var t := Label.new()
	t.text = "TOUTES MES CARACTÉRISTIQUES"
	UI.style_title(t, 24)
	tot_box.add_child(t)
	var note := _lbl(tot_box, 12, Color(0.6, 0.65, 0.75))
	note.text = "Total et provenance de chaque bonus : niveau, points de caractéristiques%s, équipements, panoplies, compagnon, pistolet." % (" (points en attente compris)" if _pending_total() > 0 else "")
	# --- vie
	_tot_head("VIE")
	var hp_lv := Prog.level_hp()
	var hp_pts := _tiers("fire") * float(Prog.stat_def("fire")["value"])
	var hp_eq := _eq_split("hp")
	var hp_pet := Pets.hp_bonus()
	var hp_base := float(AD.V["player.max_hp"])
	_tot_line("PV MAXIMUM", stat_color("hp"), _n(hp_base + hp_lv + hp_pts + hp_eq[0] + hp_eq[1] + hp_pet),
		[["base", _n(hp_base)], ["niveau", "+" + _n(hp_lv)], ["VITALITÉ", "+" + _n(hp_pts)], ["objets", "+" + _n(hp_eq[0])], ["panoplies", "+" + _n(hp_eq[1])], ["compagnon", "+" + _n(hp_pet)]])
	# --- attaque
	var gk: String = stat_gun_key()
	var rf: bool = gk == "rifle"   # ARME 1 : fusil d'assaut ou pistolet usé
	var sk: bool = gk == "shock"  # ARME 1 : onde de choc (sphère des échos)
	var wk := "rifle" if rf else "pistol"
	var pre := "r_" if rf else ""
	if sk:
		_shock_totals()
	else:
		_tot_head("ATTAQUE (%s)" % ("fusil d'assaut" if rf else "pistolet usé"))
		var dbase := float(AD.V["weapon.%s.damage" % wk])
		var dpow := Prog.upgrade_value(pre + "power")
		var force := _tiers("earth") * float(Prog.stat_def("earth")["value"])
		var fd := _eq_split("flat_dmg")
		var ammo: float = p.ammo_bonus() if p.has_method("ammo_bonus") else 0.0
		var per_shot: float = (dbase + dpow + ammo) * (1.0 + force) + fd[0] + fd[1]   # munition × FORCE
		_tot_line("DÉGÂTS PAR BALLE", stat_color("flat_dmg"), _n(per_shot, 1),
			[["fusil" if rf else "pistolet", _n(dbase)], ["PUISSANCE", "+" + _n(dpow)], ["FORCE", "+%s %%" % _n(force * 100.0)], ["munition", "+" + _n(ammo)],
				["dommages fixes (objets)", "+" + _n(fd[0])], ["dommages fixes (panoplies)", "+" + _n(fd[1])]])
		var cr := _eq_split("crit")
		var crit: float = float(AD.V["stats.crit_base"]) + (cr[0] + cr[1]) / 100.0
		_tot_line("COUP CRITIQUE", Color(1.0, 0.75, 0.4), "%s %%" % _n(crit * 100.0, 1),
			[["base", "%s %%" % _n(float(AD.V["stats.crit_base"]) * 100.0, 1)], ["objets", "+%s %%" % _n(cr[0], 1)], ["panoplies", "+%s %%" % _n(cr[1], 1)]])
		var cd := _eq_split("crit_dmg")
		var air_cd := _tiers("air") * float(Prog.stat_def("air")["value"]) * 100.0
		_tot_line("DÉGÂTS CRITIQUES", Color(1.0, 0.6, 0.35), "%s %%" % _n(float(AD.V["stats.crit_mult"]) * (100.0 + air_cd + cd[0] + cd[1]), 1),
			[["base (× la somme)", "%s %%" % _n(float(AD.V["stats.crit_mult"]) * 100.0)], ["somme", "100 %"], ["PRÉCISION", "+%s %%" % _n(air_cd, 1)], ["objets", "+%s %%" % _n(cd[0], 1)], ["panoplies", "+%s %%" % _n(cd[1], 1)]])
		var ps := _eq_split("poison")
		_tot_line("EMPOISONNEMENT", stat_color("poison"), "%s %%" % _n(ps[0] + ps[1], 1), [["objets", "+%s %%" % _n(ps[0], 1)], ["panoplies", "+%s %%" % _n(ps[1], 1)]])
	# --- défense
	_tot_head("DÉFENSE")
	var pr := _eq_split("pct_res")
	var cap := float(AD.V["equip.pct_res_cap"])
	_tot_line("RÉSISTANCE", stat_color("pct_res"), "%s %%" % _n(minf(pr[0] + pr[1], cap), 1),
		[["objets", "+%s %%" % _n(pr[0], 1)], ["panoplies", "+%s %%" % _n(pr[1], 1)], ["plafond", "%s %%" % _n(cap)]])
	var fr := _eq_split("flat_res")
	_tot_line("RÉSISTANCE FIXE", stat_color("flat_res"), _n(fr[0] + fr[1]), [["objets", "+" + _n(fr[0])], ["panoplies", "+" + _n(fr[1])]])
	var th := _eq_split("thorns")
	_tot_line("RENVOI DE DOMMAGES", stat_color("thorns"), _n(th[0] + th[1]), [["objets", "+" + _n(th[0])], ["panoplies", "+" + _n(th[1])]])
	# --- butin
	_tot_head("BUTIN")
	var ch := _tiers("water") * float(Prog.stat_def("water")["value"]) * 100.0
	var lt := _eq_split("loot")
	var lpet := Pets.loot_bonus()
	_tot_line("CHANCE DE BUTIN", stat_color("loot"), "+%s %%" % _n(ch + lt[0] + lt[1] + lpet, 1),
		[["CHANCE", "+%s %%" % _n(ch, 1)], ["objets", "+%s %%" % _n(lt[0], 1)], ["panoplies", "+%s %%" % _n(lt[1], 1)], ["compagnon", "+%s %%" % _n(lpet, 1)]])
	if sk:
		_shock_onde()
		return
	# --- pistolet
	_tot_head("FUSIL D'ASSAUT" if rf else "PISTOLET")
	var rl := float(AD.V["weapon.%s.reload" % wk]) * (1.0 - Prog.upgrade_value(pre + "handling"))
	_tot_line("CHARGEUR", Color(0.8, 0.85, 1.0), "%d balles" % int(p.gun_mag(p.W.RIFLE if rf else p.W.PISTOL)), [["améliorations (CHARGEUR)", "+" + _n(Prog.upgrade_value(pre + "mag"))]])
	_tot_line("RECHARGEMENT", Color(0.8, 0.85, 1.0), "%s s" % _n(rl, 2), [["MANIEMENT", "−%s %%" % _n(Prog.upgrade_value(pre + "handling") * 100.0)]])
	if rf:
		var iv := float(AD.V["weapon.rifle.interval"]) * (1.0 - Prog.upgrade_value("r_rate"))
		_tot_line("CADENCE", Color(0.8, 0.85, 1.0), "%s tirs / s" % _n(1.0 / iv, 1), [["CADENCE", "−%s %% d'intervalle" % _n(Prog.upgrade_value("r_rate") * 100.0)]])


## CARACTÉRISTIQUES quand l'ARME 1 est l'onde de choc : attaque de l'onde (dégâts par monstre, critique 35 % de
## base, portée, rechargement) ; le reste (défense, butin) comme pour les autres armes.
func _shock_totals() -> void:
	_tot_head("ATTAQUE (onde de choc)")
	var dbase := float(AD.V["weapon.shock.damage"])
	var dpow := Prog.upgrade_value("s_power")
	var force := _tiers("earth") * float(Prog.stat_def("earth")["value"])
	var fd := _eq_split("flat_dmg")
	var ammo: float = p.shock_ammo_bonus() if p.has_method("shock_ammo_bonus") else 0.0
	_tot_line("DÉGÂTS PAR MONSTRE", stat_color("flat_dmg"), _n((dbase + dpow + ammo) * (1.0 + force) + fd[0] + fd[1], 1),
		[["onde", _n(dbase)], ["PUISSANCE", "+" + _n(dpow)], ["munition", "+" + _n(ammo)], ["FORCE", "+%s %%" % _n(force * 100.0)],
			["dommages fixes (objets)", "+" + _n(fd[0])], ["dommages fixes (panoplies)", "+" + _n(fd[1])]])
	var cr := _eq_split("crit")
	var cb := float(AD.V["weapon.shock.crit"])
	_tot_line("COUP CRITIQUE", Color(1.0, 0.75, 0.4), "%s %%" % _n((cb + (cr[0] + cr[1]) / 100.0) * 100.0, 1),
		[["onde de choc", "%s %%" % _n(cb * 100.0, 1)], ["objets", "+%s %%" % _n(cr[0], 1)], ["panoplies", "+%s %%" % _n(cr[1], 1)]])
	var cd := _eq_split("crit_dmg")
	var air_cd := _tiers("air") * float(Prog.stat_def("air")["value"]) * 100.0
	_tot_line("DÉGÂTS CRITIQUES", Color(1.0, 0.6, 0.35), "%s %%" % _n(float(AD.V["stats.crit_mult"]) * (100.0 + air_cd + cd[0] + cd[1]), 1),
		[["base (× la somme)", "%s %%" % _n(float(AD.V["stats.crit_mult"]) * 100.0)], ["somme", "100 %"], ["PRÉCISION", "+%s %%" % _n(air_cd, 1)], ["objets", "+%s %%" % _n(cd[0], 1)], ["panoplies", "+%s %%" % _n(cd[1], 1)]])
	var ps := _eq_split("poison")
	_tot_line("EMPOISONNEMENT", stat_color("poison"), "%s %%" % _n(ps[0] + ps[1], 1), [["objets", "+%s %%" % _n(ps[0], 1)], ["panoplies", "+%s %%" % _n(ps[1], 1)]])


func _shock_onde() -> void:
	_tot_head("ONDE DE CHOC")
	_tot_line("PORTÉE", Color(0.8, 0.85, 1.0), "%s m" % _n(float(AD.V["weapon.shock.range"]) + Prog.upgrade_value("s_range"), 1), [["PORTÉE", "+%s m" % _n(Prog.upgrade_value("s_range"), 1)]])
	_tot_line("RECHARGEMENT", Color(0.8, 0.85, 1.0), "%s s" % _n(float(AD.V["weapon.shock.cooldown"]) * (1.0 - Prog.upgrade_value("s_reload")), 2), [["RECHARGEMENT", "−%s %%" % _n(Prog.upgrade_value("s_reload") * 100.0)]])
	_tot_line("ÉVENTAIL", Color(0.8, 0.85, 1.0), "%s°" % _n(float(AD.V["weapon.shock.angle"]) * 2.0), [])


## Couleur d'une caractéristique d'équipement (bonus mis en évidence).
static func stat_color(key: String) -> Color:
	match key:
		"flat_dmg": return Color(1.0, 0.55, 0.3)       # dégâts : orange
		"poison": return Color(0.65, 1.0, 0.3)         # poison : vert acide
		"thorns": return Color(0.9, 0.55, 1.0)         # renvoi : violet
		"flat_res", "pct_res": return Color(0.45, 0.78, 1.0)   # résistances : bleu
		"hp": return Color(1.0, 0.45, 0.55)            # vie : rouge rosé
		"loot": return Color(1.0, 0.85, 0.3)           # butin : or
	return Color(0.9, 0.92, 1.0)


## Couleur d'une panoplie (bordure des cases).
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
	return Color(0.8, 0.8, 0.8)


func _fill_grid() -> void:
	if p == null or eq_grid == null:
		return
	for c in eq_grid.get_children():
		eq_grid.remove_child(c)
		c.queue_free()
	eq_btns.clear()
	sel_locked = false
	var owned := 0
	var total := 0
	var lvl: int = Prog.level_info()[0]
	var lst: Array = []   # possédés d'abord, puis par panoplie et emplacement
	for sd in AD.EQUIP_SETS:
		for slot in Equip.SLOTS:
			for iid in AD.EQUIPMENT:
				var d: Dictionary = AD.EQUIPMENT[iid]
				if d["set"] == sd["id"] and d["slot"] == slot and (eq_filter == "" or slot == eq_filter):
					lst.append(iid)
	var ordered: Array = []
	for iid in lst:
		if Items.count(p, iid) > 0:
			ordered.append(iid)
	for iid in lst:
		if Items.count(p, iid) <= 0:
			total += 1
			if not owned_only:
				ordered.append(iid)
	for iid in ordered:
		var have := Items.count(p, iid) > 0
		if have:
			total += 1
			owned += 1
			for g in Equip.groups(p, iid):   # une case par pile (exemplaires au même stade de défi)
				eq_grid.add_child(_eq_button(iid, have, lvl, Equip.def(iid)["set"], g))
		else:
			eq_grid.add_child(_eq_button(iid, have, lvl, Equip.def(iid)["set"]))
	for k in f_btns:
		(f_btns[k] as Button).modulate = Color.WHITE if k == eq_filter else Color(0.68, 0.68, 0.78)
	filter_l.text = "%s · %d possédé%s sur %d · %s" % [
		"Tous les équipements" if eq_filter == "" else String(Equip.SLOT_NAMES.get(eq_filter, eq_filter)).capitalize(), owned, "s" if owned > 1 else "", total,
		("seulement ceux que tu possèdes (filtre en haut : tous)" if owned > 0 else "aucun possédé : ils se fabriquent à la table de création (BRICOLEUR)") if owned_only
		else "survole un objet pour l'aperçu ; A / clic le choisit (puis ÉQUIPER)"]
	if sel == "" or not eq_btns.has(sel):
		sel = ordered[0] if not ordered.is_empty() else ""
	_show_detail()


func _eq_button(iid: String, have: bool, lvl: int, sid: String, g: Dictionary = {}) -> Button:
	var gk := int(g.get("k", 0))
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
		tl.text = "N%d" % int(g.get("lv", Equip.level(iid)))
		if int(g.get("count", 1)) > 1:   # pile : nombre d'exemplaires au même stade
			var cl := Label.new()
			cl.text = "×%d" % int(g["count"])
			cl.add_theme_font_size_override("font_size", 14)
			cl.add_theme_constant_override("outline_size", 5)
			cl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
			cl.position = Vector2(4, 44)
			cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(cl)
		if int(g.get("n", 0)) > 0 and int(g.get("lv", 1)) < Equip.MAX_LEVEL:
			b.tooltip_text += "\nDéfi en cours : %d" % int(g["n"])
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
	if have and Equip.is_equipped(iid) and (g.is_empty() or g.get("worn", false)):
		var ck := Label.new()
		ck.text = "✓"
		ck.add_theme_font_size_override("font_size", 22)
		ck.add_theme_color_override("font_color", Color(0.4, 1.0, 0.6))
		ck.add_theme_constant_override("outline_size", 6)
		ck.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05))
		ck.position = Vector2(44, -4)
		ck.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ck)
	b.focus_entered.connect(func(): _preview(iid, gk))
	b.mouse_entered.connect(func(): _preview(iid, gk))
	b.pressed.connect(func():
		sel_locked = false
		_select(iid, gk)
		sel_locked = true   # choisi : passer sur d'autres objets en allant vers ÉQUIPER ne change plus l'aperçu
		_mark_locked()
		if not d_act.disabled:
			d_act.grab_focus())
	eq_btns[iid if gk == 0 or not eq_btns.has(iid) else "%s#%d" % [iid, gk]] = b
	return b


## Survol / focus : aperçu, sauf si un objet a été choisi (A / clic).
func _preview(iid: String, k := 0) -> void:
	if not sel_locked:
		_select(iid, k)


## Case de l'objet choisi : cadre doré persistant ; les autres reprennent leur aspect.
func _mark_locked() -> void:
	for key in eq_btns:
		var b: Button = eq_btns[key]
		var me: bool = sel_locked and (key == sel if sel_copy == 0 else key == "%s#%d" % [sel, sel_copy])
		if not b.has_meta("st_normal"):
			b.set_meta("st_normal", b.get_theme_stylebox("normal"))
		if me:
			var sb: StyleBoxFlat = (b.get_meta("st_normal") as StyleBoxFlat).duplicate()
			sb.border_color = Color(1.0, 0.85, 0.3)
			sb.set_border_width_all(5)
			sb.bg_color = Color(0.3, 0.24, 0.08, 0.95)
			b.add_theme_stylebox_override("normal", sb)
		else:
			b.add_theme_stylebox_override("normal", b.get_meta("st_normal"))


func _select(iid: String, k := 0) -> void:
	if sel == iid and sel_copy == k:
		return
	sel = iid
	sel_copy = k
	_show_detail()


## Pile de l'exemplaire affiché (sel_copy) : indice dans Equip.groups, et la pile.
func _cur_group() -> Array:
	var gs := Equip.groups(p, sel)
	for i in gs.size():
		if int(gs[i]["k"]) == sel_copy:
			return [i, gs[i], gs.size()]
	return [0, gs[0] if not gs.is_empty() else {}, gs.size()]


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
		for c in d_bonus.get_children():
			c.queue_free()
		d_bar.visible = false
		d_act.visible = false
		d_copy.visible = false
		d_icon.texture = null
		return
	var d := Equip.def(sel)
	var sd := Equip.set_def(d["set"])
	var have := Items.count(p, sel) > 0
	var cps := Equip.copies(p, sel)
	if sel_copy >= cps.size():
		sel_copy = 0
	var worn_id := Equip.is_equipped(sel)
	var worn := worn_id and sel_copy == 0   # cet exemplaire-ci est porté
	var lvl: int = Prog.level_info()[0]
	var ok := lvl >= Equip.req(sel)
	var cur := int(cps[sel_copy].get("lv", 1)) if have else 1
	var prg := int(cps[sel_copy].get("n", 0)) if have else 0
	d_icon.texture = load(Items.LIST[sel]["icon"])
	d_icon.modulate = Color.WHITE if have else Color(0.45, 0.45, 0.5)
	var cg := _cur_group() if have else [0, {}, 0]
	var gcount := int((cg[1] as Dictionary).get("count", 1))
	d_name.text = String(d["name"]) + ("   ✓ PORTÉ" if worn else "") + ("   ×%d" % gcount if gcount > 1 else "")
	d_info.text = "%s · %s · Niveau requis : %d%s" % [Equip.set_short(d["set"]), Equip.SLOT_NAMES.get(d["slot"], d["slot"]).to_lower().capitalize(),
		Equip.req(sel), "" if ok else "  (tu es niveau %d)" % lvl]
	d_info.add_theme_color_override("font_color", Color(0.8, 0.85, 0.95) if ok else Color(1.0, 0.5, 0.45))
	d_desc.text = String(d.get("desc", "")) if have else "Non possédé : se fabrique à la table de création (BRICOLEUR), près de la sphère."
	# BONUS en grand, une couleur par type (au niveau actuel ; niveau 1 si non possédé)
	for c in d_bonus.get_children():
		d_bonus.remove_child(c)
		c.queue_free()
	var bv := Equip.values(sel, cur if have else 1)
	for i in [1, 2]:
		var key: String = d["stat%d" % i]
		if key == "" or bv[i - 1] <= 0.0:
			continue
		var bl := _lbl(d_bonus, 23, stat_color(key))
		bl.text = "◆ " + Equip.fmt(key, bv[i - 1]).to_upper()
		bl.add_theme_constant_override("outline_size", 4)
		bl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.05))
	if not have:
		var nl := _lbl(d_bonus, 12, Color(0.6, 0.63, 0.72))
		nl.text = "(bonus au niveau 1)"
	# défi
	var goal := 0 if cur >= Equip.MAX_LEVEL else int(d["levels"][cur - 1]["next"])
	if not have:
		d_goal.text = "DÉFI : %s (ne progresse que si l'objet est porté)" % String(sd.get("goal_name", "")).to_lower()
		d_bar.visible = false
	elif goal <= 0:
		d_goal.text = "Niveau %d / %d : niveau maximum atteint" % [cur, Equip.MAX_LEVEL]
		d_bar.visible = false
	else:
		d_goal.text = "Niveau %d / %d · DÉFI : %s  %d / %d vers le niveau %d%s" % [cur, Equip.MAX_LEVEL, String(sd.get("goal_name", "")).to_lower(),
			prg, goal, cur + 1, "" if worn else "  (à porter pour progresser)"]
		d_bar.visible = true
		d_bar.max_value = goal
		d_bar.value = prg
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
		if other == sel:
			other = ""
		lines.append("En l'équipant : %d pt%s → %s" % [np, "s" if np > 1 else "", _bonus_text(d["set"], np)])
		if other != "":
			lines.append("(remplace %s)" % String(Equip.def(other)["name"]).to_lower())
	lines.append("Maximum (5 objets niv. 5) → %s" % _bonus_text(d["set"], 25))
	d_set.text = "\n".join(lines)
	# action
	d_act.visible = have
	d_act.text = "RETIRER" if worn else ("PORTER CELUI-CI" if worn_id else "ÉQUIPER")
	d_act.disabled = not worn and not ok
	d_act.tooltip_text = "" if ok or worn else "Niveau %d requis" % Equip.req(sel)
	d_copy.visible = int(cg[2]) > 1
	d_copy.text = "PILE %d/%d ▸" % [int(cg[0]) + 1, int(cg[2])]


func _toggle_sel() -> void:
	if sel == "" or Items.count(p, sel) <= 0:
		return
	var d := Equip.def(sel)
	if sel_copy > 0:   # autre exemplaire : devient l'exemplaire actif (et porté)
		if not Equip.is_equipped(sel) and not Equip.can_equip(sel):
			Sfx.play("empty", -6.0)
			return
		Equip.select_copy(p, sel, sel_copy)
		sel_copy = 0
		if not Equip.is_equipped(sel):
			Equip.equip(sel)
	elif Equip.is_equipped(sel):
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


## Focus différé sans erreur si le bouton a été retiré entre-temps (grille reconstruite).
func _focus_safe(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree() and c.is_visible_in_tree():
		c.grab_focus()


## Caractéristiques : arme à feu affichée = celle de l'emplacement en main, sinon de l'autre (pistolet par défaut).
func stat_gun_key() -> String:
	var hs: int = int(p.get("hand_slot")) if p and p.get("hand_slot") != null else 1
	for k in ([Settings.weapon1, Settings.weapon2] if hs == 1 else [Settings.weapon2, Settings.weapon1]):
		if k == "pistol" or (k == "rifle" and Settings.rifle_owned) or (k == "shock" and Settings.shock_owned):
			return k
	return "pistol"
