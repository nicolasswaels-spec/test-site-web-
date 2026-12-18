extends HBoxContainer
## Inventaire de l'aventure, onglet MÉTIERS : à gauche la liste des métiers (icône, niveau, barre d'expérience) ;
## un clic (ou A) ouvre à droite la page du métier : expérience en grand (ce qu'il manque), puis tout ce que le
## métier permet, trié par niveau, débloqué ou non, avec un filtre par catégorie :
##  - RÉCOLTE : chaque élément récoltable (arbre, rocher, plante) et les caresses d'animaux : niveau de
##    déblocage, taux d'obtention actuel (avec la CHANCE) et en fin de tranche ;
##  - AMI DES ANIMAUX : production de l'enclos et animaux qu'on peut élever ;
##  - BRICOLEUR / HERBORISTE : recettes de la table de création (catégories : amulettes, anneaux..., filets,
##    clés ; potions de vie, de résurrection...), coût réel (réductions d'herboriste), XP par fabrication.

const AD = preload("res://scripts/adventure_data.gd")
const UI = preload("res://scripts/ui.gd")
const Jobs = preload("res://scripts/jobs.gd")
const Items = preload("res://scripts/items.gd")
const Prog = preload("res://scripts/progression.gd")
const Equip = preload("res://scripts/equipment.gd")

const OK_COL := Color(0.55, 1.0, 0.7)
const LOCK_COL := Color(0.55, 0.58, 0.68)
const GOLD := Color(1.0, 0.85, 0.5)

var p
var sel := "harvest"
var filter := "all"
var job_btns := {}          # métier -> {btn, lv, bar}
var d_icon: TextureRect
var d_name: Label
var d_desc: Label
var d_lv: Label
var d_bar: ProgressBar
var d_xp: Label
var d_how: Label
var f_row: HFlowContainer
var f_btns := {}
var rows_box: VBoxContainer
var rows_scroll: ScrollContainer
var d_foot: Label


func _init() -> void:
	add_theme_constant_override("separation", 22)
	alignment = BoxContainer.ALIGNMENT_CENTER
	# ------------------------------------------------ liste des métiers
	var lp := PanelContainer.new()
	lp.add_theme_stylebox_override("panel", _panel_box(0.3))
	lp.custom_minimum_size = Vector2(350, 600)
	add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	lp.add_child(lv)
	var lt := Label.new()
	lt.text = "MÉTIERS"
	UI.style_title(lt, 26)
	lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_child(lt)
	for j in Jobs.JOBS:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(320, 104)
		var ic := TextureRect.new()
		ic.texture = load(j["icon"]) if ResourceLoader.exists(j["icon"]) else null
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.position = Vector2(22, 14)
		ic.size = Vector2(72, 72)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
		var nm := Label.new()
		nm.text = j["name"]
		nm.add_theme_font_override("font", UI.title_font())
		nm.add_theme_font_size_override("font_size", 18)
		nm.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
		nm.add_theme_constant_override("outline_size", 5)
		nm.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02))
		nm.position = Vector2(106, 12)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(nm)
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
		l.add_theme_constant_override("outline_size", 4)
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.08))
		l.position = Vector2(106, 40)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		var bar := _bar(10)
		bar.position = Vector2(106, 70)
		bar.size = Vector2(190, 10)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bar)
		var id: String = j["id"]
		b.pressed.connect(func(): select(id))
		b.focus_entered.connect(func(): select(id))
		lv.add_child(b)
		job_btns[id] = {"btn": b, "lv": l, "bar": bar}
	# ------------------------------------------------ page du métier
	var dp := PanelContainer.new()
	dp.add_theme_stylebox_override("panel", _panel_box(0.4))
	dp.custom_minimum_size = Vector2(820, 600)
	add_child(dp)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	dp.add_child(dv)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	dv.add_child(top)
	d_icon = TextureRect.new()
	d_icon.custom_minimum_size = Vector2(96, 96)
	d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(d_icon)
	var tc := VBoxContainer.new()
	tc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tc.add_theme_constant_override("separation", 2)
	top.add_child(tc)
	var hr := HBoxContainer.new()
	tc.add_child(hr)
	d_name = Label.new()
	UI.style_title(d_name, 30)
	d_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hr.add_child(d_name)
	d_lv = _lbl(hr, 26, GOLD)
	d_lv.autowrap_mode = TextServer.AUTOWRAP_OFF
	d_desc = _lbl(tc, 14, Color(0.72, 0.75, 0.85))
	d_bar = _bar(22)
	dv.add_child(d_bar)
	var xr := HBoxContainer.new()
	dv.add_child(xr)
	d_xp = _lbl(xr, 19, Color(1, 0.96, 0.88))
	d_xp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_how = _lbl(xr, 14, Color(0.6, 0.85, 0.8))
	d_how.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	d_how.custom_minimum_size = Vector2(340, 0)
	f_row = HFlowContainer.new()
	f_row.add_theme_constant_override("h_separation", 6)
	f_row.add_theme_constant_override("v_separation", 6)
	dv.add_child(f_row)
	rows_scroll = ScrollContainer.new()
	rows_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows_scroll.follow_focus = true
	rows_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(rows_scroll)
	rows_box = VBoxContainer.new()
	rows_box.add_theme_constant_override("separation", 6)
	rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows_scroll.add_child(rows_box)
	d_foot = _lbl(dv, 13, Color(0.6, 0.66, 0.78))


func _panel_box(a: float) -> StyleBoxFlat:
	var st := UI.box(Color(0.06, 0.05, 0.14, 0.9), 14, 16.0, 14.0)
	st.border_color = Color(1.0, 0.8, 0.42, a)
	st.set_border_width_all(2)
	return st


func _bar(h: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, h)
	bar.add_theme_stylebox_override("background", UI.box(Color(0.12, 0.1, 0.2, 0.9), 6, 0.0, 0.0))
	bar.add_theme_stylebox_override("fill", UI.box(Color(0.35, 0.85, 0.6, 0.95), 6, 0.0, 0.0))
	return bar


func _lbl(parent: Control, sz: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


func open(player) -> void:
	p = player
	refresh()


func focus_first() -> void:
	(job_btns[sel]["btn"] as Control).call_deferred("grab_focus")


func refresh() -> void:
	for id in job_btns:
		var lv := Jobs.level(id)
		var mx := Jobs.max_level(id)
		var c: Dictionary = job_btns[id]
		(c["lv"] as Label).text = "NIVEAU %d / %d" % [lv, mx]
		var bar: ProgressBar = c["bar"]
		bar.max_value = 1 if lv >= mx else Jobs.need(lv)
		bar.value = 1 if lv >= mx else Jobs.xp(id)
		(c["btn"] as Button).add_theme_stylebox_override("normal", UI.painted_button(id == sel))
	_fill()


func select(id: String) -> void:
	if id != sel:
		filter = "all"
	sel = id
	refresh()


# ---------------------------------------------------------------- page du métier

func _fill() -> void:
	var j := Jobs.jdef(sel)
	var lv := Jobs.level(sel)
	var mx := Jobs.max_level(sel)
	d_icon.texture = load(j["icon"]) if ResourceLoader.exists(j["icon"]) else null
	d_name.text = j["name"]
	d_desc.text = j["desc"]
	d_lv.text = "NIVEAU %d / %d" % [lv, mx]
	if lv >= mx:
		d_bar.max_value = 1
		d_bar.value = 1
		d_xp.text = "Niveau maximum atteint"
	else:
		var need := Jobs.need(lv)
		d_bar.max_value = need
		d_bar.value = Jobs.xp(sel)
		d_xp.text = "%d / %d XP   ·   encore %d XP pour le niveau %d" % [Jobs.xp(sel), need, maxi(0, need - Jobs.xp(sel)), lv + 1]
	d_how.text = _how(sel)
	var rows := _rows(sel)
	# filtres : catégories présentes dans les lignes
	for c in f_row.get_children():
		f_row.remove_child(c)
		c.queue_free()
	f_btns.clear()
	var cats: Array = []
	for r in rows:
		if not cats.has(r["cat"]):
			cats.append(r["cat"])
	if cats.size() > 1:
		for c in ["all"] + cats:
			var fb: Button = load("res://scripts/character_page.gd").chip("TOUT" if c == "all" else String(c))
			fb.modulate = Color.WHITE if c == filter else Color(0.68, 0.68, 0.78)
			var cc: String = c
			fb.pressed.connect(func():
				filter = cc
				_fill()
				if f_btns.has(cc):
					_focus_safe.call_deferred(f_btns[cc]))
			f_row.add_child(fb)
			f_btns[c] = fb
	if filter != "all" and not cats.has(filter):
		filter = "all"
	for c in rows_box.get_children():
		rows_box.remove_child(c)
		c.queue_free()
	for r in rows:
		if filter == "all" or r["cat"] == filter:
			rows_box.add_child(_row(r))
	d_foot.text = _foot(sel)


func _how(id: String) -> String:
	match id:
		"harvest":
			return "XP selon la ressource récoltée ou l'animal caressé (niveau de la ressource) ; ressource rare : ×%d" % int(AD.V["jobs.harvest.rare_xp_mult"])
		"pet":
			return "XP par capture et par ressource d'enclos : selon l'espèce (plus elle est rare, plus elle rapporte)"
		"craft":
			return "XP à chaque objet fabriqué (table de création)"
	return "XP à chaque potion fabriquée (table de création)"


func _foot(id: String) -> String:
	match id:
		"harvest":
			return "Récoltes : +%s de taux par niveau gagné au-delà du déblocage. Caresses : +%s par niveau au-delà du niveau de l'animal (on ne peut pas caresser avant). Au-delà de 100 %% : une obtention sûre + la chance d'une de plus. Taux affichés avec ta CHANCE." % [_pct(float(AD.V["jobs.harvest.bonus"])), _pct(float(AD.V["jobs.harvest.pet_bonus"]))]
		"pet":
			return "Capture n'importe quel animal ou monstre au filet (BRICOLEUR) ; l'enclos près de la sphère ne l'accepte qu'à partir du niveau indiqué. Ensuite, chaque niveau : + le bonus propre à l'espèce sur son taux de production (ex. chat mousse +%s), sans limite." % _pct(float(AD.PETS["moss"].get("pen_bonus", 0.0)))
		"herb":
			return "Tous les %d niveaux : −%s sur le coût des potions (jamais sous 1). Coûts affichés : coût actuel." % [int(AD.V["jobs.herb.every"]), _pct(float(AD.V["jobs.herb.cut"]))]
	return "Table de création près de la sphère. Un équipement demande un niveau de BRICOLEUR égal à son niveau requis."


static func _pct(x: float) -> String:
	var v := x * 100.0
	return ("%d %%" % int(round(v))) if absf(v - round(v)) < 0.05 else ("%.1f %%" % v).replace(".", ",")


static func _nice(n) -> String:
	var t := String(n).to_lower()
	return t.substr(0, 1).to_upper() + t.substr(1)


## Catégorie d'une recette (filtres).
static func recipe_cat(id: String) -> String:
	var it: Dictionary = Items.LIST.get(id, {})
	if it.get("equip", false):
		var sl := String(Equip.def(id).get("slot", ""))
		return {"amulet": "AMULETTES", "ring": "ANNEAUX", "belt": "CEINTURES", "boots": "BOTTES", "cape": "CAPES"}.get(sl, "ÉQUIPEMENTS")
	if it.get("net", false):
		return "FILETS"
	if id.begins_with("key_"):
		return "CLÉS"
	if id.ends_with("_bullet"):
		return "BALLES"
	if AD.V.has("items.%s.heal" % id):
		return "POTIONS DE VIE"
	if id == "potion_revive":
		return "RÉSURRECTION"
	if id == "potion_orb":
		return "TÉLÉPORTATION"
	if int(it.get("reset", 0)) > 0:
		return "RÉINITIALISATION"
	return "AUTRES"


## Lignes de la page : {lv, cat, icon, name, sub, value, open}. Triées par niveau.
func _rows(id: String) -> Array:
	var out: Array = []
	var lv := Jobs.level(id)
	if id == "harvest":
		for e in AD.JOB_HARVEST:
			var item: String = e["item"]
			var start := int(e["lv"])
			for h in AD.HARVEST:
				if h["item"] != item:
					continue
				var base := float(h["drop"])
				var bonus := Jobs.harvest_bonus(item)
				var fam: String = {"arbre": "ARBRES", "rocher": "ROCHERS", "fleur": "PLANTES"}.get(h["family"], "AUTRES")
				var step := float(AD.V["jobs.harvest.bonus"])
				out.append({"lv": start, "cat": fam, "icon": "res://assets/ui/res/node_%s.png" % h["id"], "name": String(h["name"]),
					"sub": "Donne : %s · %s · %d XP%s\nDès le niveau %d : %s, puis +%s par niveau, sans limite (niveau 30 : %s de base)" % [_nice(Items.LIST[item]["name"]), String(h["where"]), int(e.get("xp", 1)),
						(" · rare : %s (%s)" % [_nice(Items.LIST[e["rare"]]["name"]), _pct(Prog.drop_rate(float(e["rare_chance"]) * (1.0 + bonus)))]) if e.has("rare") else "", start, _pct(base), _pct(step), _pct(base + step * maxi(0, 30 - start))],
					"value": _pct(Prog.drop_rate(base + bonus)) if lv >= start else "", "open": lv >= start})
		for e in AD.JOB_PET:   # caresses : même présentation que les récoltes (taux de la ressource, +x % par niveau)
			var sp: String = e["id"]
			var d: Dictionary = AD.PET_HARVEST.get(sp, {})
			if d.is_empty():
				continue
			var from := int(e["from"])
			var base := float(d["chance1"])
			var step := float(AD.V["jobs.harvest.pet_bonus"])
			var rare := (" · rare : %s (%s)" % [_nice(Items.LIST[d["item2"]]["name"]), _pct(Jobs.pet_rate2(sp))]) if String(d.get("item2", "")) != "" else ""
			out.append({"lv": from, "cat": "ANIMAUX", "icon": "res://assets/ui/bestiary/%s.png" % sp, "name": "CARESSE · " + String(e["name"]),
				"sub": "Donne : %s · caresse · %d XP%s\nDès le niveau %d : %s, puis +%s par niveau, sans limite (niveau 30 : %s de base)" % [_nice(Items.LIST[d["item1"]]["name"]), int(e.get("xp", 1)), rare,
					from, _pct(base), _pct(step), _pct(base + step * maxi(0, 30 - from))],
				"value": _pct(Jobs.pet_rate1(sp)) if lv >= from else "", "open": lv >= from})
	elif id == "pet":
		var Pets = load("res://scripts/pets.gd")
		out.append({"lv": 1, "cat": "ENCLOS", "icon": "res://assets/ui/job_pet.png", "name": "ENCLOS",
			"sub": "Animaux capturés : %d / %d · dans l'enclos : %d / %d" % [Settings.pets.size(), int(AD.V["pets.slots"]), Pets.pen_count(), int(AD.V["pen.slots"])],
			"value": "", "open": true})
		for sp in AD.PETS:
			var pd: Dictionary = AD.PETS[sp]
			var plv := int(pd.get("pen_lv", 1))
			out.append({"lv": plv, "cat": "ANIMAUX", "icon": "res://assets/ui/bestiary/%s.png" % sp, "name": String(pd["name"]),
				"sub": "Enclos dès le niveau %d · %s toutes les %d s (+%d XP) · rare : %s · capture : +%d XP" % [plv,
					_nice(Items.LIST.get(pd["item"], {}).get("name", pd["item"])), int(pd["time"]), int(pd.get("xp_res", 1)),
					_nice(Items.LIST.get(pd["rare"], {}).get("name", pd["rare"])), int(pd.get("xp_cap", 5))],
				"value": ("+" + _pct(Jobs.pen_bonus(sp))) if lv >= plv else "", "open": lv >= plv})
	else:
		for r in AD.RECIPES:
			if r.get("job", "") != id:
				continue
			var rid: String = r["id"]
			var it: Dictionary = Items.LIST[rid]
			var cur := Jobs.cost(r)
			var parts: Array[String] = []
			for k in cur:
				var have := Items.count(p, k)
				parts.append("%d × %s (%d)" % [int(cur[k]), String(Items.LIST[k]["name"]).to_lower(), have])
			var sub := "Coût : " + ", ".join(parts)
			if it.get("equip", false):
				var d := Equip.def(rid)
				var v := Equip.values(rid, 1)
				sub = "Panoplie %s · niveau 1 : %s%s\n%s" % [Equip.set_short(d["set"]), Equip.fmt(d["stat1"], v[0]),
					("  ·  " + Equip.fmt(d["stat2"], v[1])) if d["stat2"] != "" and v[1] > 0.0 else "", sub]
			var q := int(r.get("qty", 1))
			out.append({"lv": int(r.get("job_lv", 1)), "cat": recipe_cat(rid), "icon": it["icon"],
				"name": String(it["name"]) + (" ×%d" % q if q > 1 else ""), "sub": sub, "value": "+%d XP" % int(r.get("job_xp", 1)), "open": Jobs.recipe_lock(r) == ""})
	out.sort_custom(func(a, b): return int(a["lv"]) < int(b["lv"]) or (int(a["lv"]) == int(b["lv"]) and String(a["name"]) < String(b["name"])))
	return out


func _row(r: Dictionary) -> Control:
	var pc := PanelContainer.new()
	pc.focus_mode = Control.FOCUS_ALL   # la manette fait défiler la liste en passant d'une ligne à l'autre
	var st := UI.box(Color(0.05, 0.05, 0.12, 0.92) if r["open"] else Color(0.05, 0.05, 0.08, 0.7), 10, 10.0, 8.0)
	st.border_color = Color(0.45, 0.95, 0.65, 0.5) if r["open"] else Color(0.5, 0.5, 0.6, 0.25)
	st.set_border_width_all(1)
	var fs := st.duplicate() as StyleBoxFlat
	fs.border_color = Color(0.3, 0.95, 0.88, 0.95)
	fs.set_border_width_all(3)
	pc.add_theme_stylebox_override("panel", st)
	pc.focus_entered.connect(func(): pc.add_theme_stylebox_override("panel", fs))
	pc.focus_exited.connect(func(): pc.add_theme_stylebox_override("panel", st))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	pc.add_child(h)
	var lvb := Label.new()   # pastille de niveau
	lvb.text = "NIV.\n%d" % int(r["lv"])
	lvb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lvb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lvb.custom_minimum_size = Vector2(54, 0)
	lvb.add_theme_font_size_override("font_size", 16)
	lvb.add_theme_color_override("font_color", GOLD if r["open"] else LOCK_COL)
	h.add_child(lvb)
	var ic := TextureRect.new()
	var path := String(r["icon"])
	ic.texture = load(path) if ResourceLoader.exists(path) else null
	ic.custom_minimum_size = Vector2(56, 56)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.modulate = Color.WHITE if r["open"] else Color(0.45, 0.45, 0.52, 0.8)
	h.add_child(ic)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 1)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(c)
	var nm := _lbl(c, 17, Color(1, 0.95, 0.85) if r["open"] else LOCK_COL)
	nm.text = String(r["name"]) + ("" if r["open"] else "   ·   VERROUILLÉ (niveau %d)" % int(r["lv"]))
	var sub := _lbl(c, 13, Color(0.7, 0.75, 0.86) if r["open"] else Color(0.5, 0.52, 0.6))
	sub.text = String(r["sub"])
	if String(r["value"]) != "":
		var v := _lbl(h, 22, OK_COL)
		v.text = String(r["value"])
		v.autowrap_mode = TextServer.AUTOWRAP_OFF
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return pc


## Focus différé sans erreur si le bouton a été retiré entre-temps (grille reconstruite).
func _focus_safe(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree() and c.is_visible_in_tree():
		c.grab_focus()
