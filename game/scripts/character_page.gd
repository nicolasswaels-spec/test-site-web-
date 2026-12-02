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
	["boots", "BOTTES", 1, 3, "slot_boots"]]
const SLOT := 90.0
const Equip = preload("res://scripts/equipment.gd")
const Items = preload("res://scripts/items.gd")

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


func _init() -> void:
	add_theme_constant_override("separation", 26)
	alignment = BoxContainer.ALIGNMENT_CENTER
	# ---------------------------------------------------------------- équipement
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	add_child(left)
	var eq := Control.new()
	eq.custom_minimum_size = Vector2(520, 452)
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
		b.position = Vector2(0.0 if s[2] == 0 else 520.0 - SLOT, 4.0 + s[3] * (SLOT + 22.0))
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
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	right.add_child(col)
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
	refresh()


func focus_first() -> void:
	(slot_btns["weapon1"] as Control).call_deferred("grab_focus")


## Objets possibles pour une case : [id, nom, icône]. ARME 1 : le pistolet usé ; sinon, les équipements possédés.
func _choices(id: String) -> Array:
	if id == "weapon1":
		return [["", "PISTOLET USÉ", "res://assets/ui/w_pistol_worn.png"]]
	var out: Array = []
	for iid in Items.LIST:
		var it: Dictionary = Items.LIST[iid]
		if it.get("equip", false) and Equip.def(iid).get("slot", "") == id and Items.count(p, iid) > 0:
			out.append([iid, it["name"], it["icon"]])
	return out


func _slot(id: String, sname: String) -> void:
	cur_slot = id
	cur_slot_name = sname
	for k in slot_btns:
		(slot_btns[k] as Control).modulate = Color(1.3, 1.25, 1.0) if k == id else Color.WHITE
	for c in pick_row.get_children():
		c.queue_free()
	var ch := _choices(id)
	if ch.is_empty():
		slot_info.text = "%s : aucun objet à équiper. Les équipements se fabriquent à la sphère (CRÉATION)." % sname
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
		if sid == "weapon1" or sid == "weapon2":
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
	var hp := float(AD.V["player.max_hp"]) + Equip.stat("hp") + Prog.stat_tiers("fire", Settings.stat_points.get("fire", 0) + pending.get("fire", 0)) * float(Prog.stat_def("fire")["value"])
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
