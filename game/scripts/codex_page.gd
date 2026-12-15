extends HBoxContainer
## Inventaire de l'aventure : onglets BESTIAIRE et RESSOURCES (même mise en page : liste à gauche, fiche à droite).
##  - BESTIAIRE : créatures présentes (CORROMPU / NATIF), niveaux, PV min / max, butin avec le taux
##    d'obtention réel (taux du classeur × CHANCE, points d'eau).
##  - RESSOURCES : chaque ressource (objet) et TOUTES ses provenances (resource_sources.gd) : monstres et variantes,
##    récolte, animaux, coffres, quêtes, fabrication ; filtre par provenance. (Les éléments récoltables et leurs
##    taux sont dans MÉTIERS, RÉCOLTE.)
## Au-delà de 100 % : obtention sûre + chance d'une de plus (Prog.roll_drops).

const AD = preload("res://scripts/adventure_data.gd")
const Prog = preload("res://scripts/progression.gd")
const UI = preload("res://scripts/ui.gd")
const Items = preload("res://scripts/items.gd")
const Variants = preload("res://scripts/variants.gd")
const Src = preload("res://scripts/resource_sources.gd")
## Attaques de chaque variante (bestiaire) : type -> [v1, v2, v3].
const VARIANT_ATTACKS := {
	"bramble": ["griffe, caillou lancé, bond", "griffe, volée d'épines, épines surgissantes", "griffe (souvent double), onde de ronces"],
	"champi": ["coup de chapeau, spore, nuage toxique, ronde", "coup de chapeau, gerbe de spores, bond écrasant", "coup de chapeau, pluie de spores, ronde"],
	"boar": ["boutoir, charge, sillon de racines", "boutoir, double charge, piétinement", "boutoir, triple sillon (pas de charge)"],
	"lavaslime": ["coup au contact, bond", "coup au contact, bond"],
	"limule": ["pince, ruée rasante", "pince, ruée rasante"],
	"charred": ["griffes, ruée", "griffes, ruée"],
	"magmadrake": ["morsure, ruée", "morsure, ruée"],
	"sylvan": ["morsure, ruée", "morsure, ruée"],
	"imp": ["morsure, ruée rapide", "morsure, ruée rapide"],
	"wraith": ["morsure, longue ruée flottante", "morsure, longue ruée flottante"],
}
const KIND_OF := {"bramble": "bramble", "champignard": "champi", "boar": "boar",
	"lavaslime": "lavaslime", "limule": "limule", "charred": "charred", "magmadrake": "magmadrake",
	"sylvan": "sylvan", "imp": "imp", "wraith": "wraith"}

## Créatures présentes dans la forêt (les autres viendront avec leurs zones).
const BEASTS := [
	{"id": "bramble", "corrupt": true, "desc": "Un amas de ronces noires animé par la corruption. Il lance des rochers, griffe et bondit sur sa proie. Plus on s'éloigne de la stèle, plus il est fort.",
		"where": "Forêt dense, loin de l'eau, à plus de %d m de la stèle ; deux fois moins nombreux dans la zone aux champignons. Il s'attaque aussi aux chats mousse."},
	{"id": "champi", "corrupt": true, "desc": "Un champignon corrompu sur pattes de racines, toujours en bande. Au repos, à moitié enterré, on le prend pour un champignon. Coup de chapeau, spores lancées, nuage toxique... et en groupe, la ronde mycélienne : un anneau qui grandit sous vos pieds et explose, d'autant plus fort qu'ils sont nombreux.",
		"where": "Zone aux champignons (niveaux 1 à 20 : petits et vifs à l'entrée, énormes près du sanctuaire de la Sphère Rouge) et Bois tortueux (niveaux 15 à 40)."},
	{"id": "wolf", "corrupt": true, "desc": "Un loup dressé sur ses pattes arrière, l'échine hérissée d'écorce et de cristaux rouges. Énormément de vie, corps à corps seulement. Il court un peu moins vite que toi, mais quand il s'accroupit, il va bondir : écarte-toi de sa trajectoire.",
		"where": "Toujours seul. La Combe des loups (sud-ouest) et le Bois tortueux (nord-ouest)."},
	{"id": "boar", "corrupt": true, "desc": "Un sanglier couvert de racines, des cristaux rouges sur le dos. Un peu moins de vie que le loup-garou. Tête baissée, il gratte le sol : la charge arrive, tout droit.",
		"where": "Seul ou à deux. La Bauge des sangliers (autour du moulin) et le Bois tortueux (nord-ouest)."},
	{"id": "lavaslime", "corrupt": true, "z2": true, "desc": "Une goutte de lave vivante qui avance en tremblotant. Lente et pleine de vie ; quand elle se tasse, elle va bondir sur toi. (Modèle gratuit CC0.)",
		"where": "Terres de braise (zone 2), souvent à plusieurs. Niveau selon la distance à la sphère de la braise."},
	{"id": "limule", "corrupt": true, "z2": true, "desc": "Une limule à carapace brûlante qui file au ras du sol. Rapide ; elle se ramasse avant de foncer droit devant. (Modèle gratuit CC0.)",
		"where": "Terres de braise (zone 2), seule ou à deux."},
	{"id": "charred", "corrupt": true, "z2": true, "desc": "Un géant de bois calciné, un arbre mort sur la tête. Beaucoup de vie, longues griffes ; accroupi, il va se ruer sur toi. (Modèle gratuit CC0.)",
		"where": "Terres de braise (zone 2), toujours seul."},
	{"id": "magmadrake", "corrupt": true, "z2": true, "desc": "Un jeune dragon aux écailles de magma. Le plus dangereux des terres de braise : morsure puissante et ruée rapide. (Modèle gratuit CC0.)",
		"where": "Terres de braise (zone 2), toujours seul ; plus fort loin de la sphère."},
	{"id": "sylvan", "corrupt": true, "desc": "Une vieille souche réveillée par la corruption, des branches tordues en guise de bois sur la tête. Lente mais énorme et très résistante ; elle mord fort et, quand elle se tasse, va se ruer sur toi. (Modèle gratuit CC0, Quaternius.)",
		"where": "Lisière des Anciens (bord nord, niveaux 30 à 45) et Confins maudits (coin sud-est, niveaux 45 à 60). Toujours seul."},
	{"id": "imp", "corrupt": true, "desc": "Un petit diable cornu, vert ou écarlate, qui ricane en te fonçant dessus. Moins de vie que l'arbre ancien, mais rapide et mordant ; ses ruées sont courtes et vives. (Modèle gratuit CC0, Quaternius.)",
		"where": "Crêtes du soufre (bord est, niveaux 32 à 47) et Confins maudits (coin sud-est, niveaux 45 à 60). Seul ou à deux."},
	{"id": "wraith", "corrupt": true, "desc": "Un drap de brume qui flotte au ras du sol... ou un crâne qui erre tout seul. Il te repère de loin et se jette sur toi sur une longue distance. (Modèle gratuit CC0, Quaternius.)",
		"where": "Val des brumes (bord sud, niveaux 35 à 50) et Confins maudits (coin sud-est, niveaux 45 à 60). Seul ou à deux."},
	{"id": "moss", "corrupt": false, "desc": "Une boule de mousse tiède et curieuse. Caressé, il offre une feuille et suit le voyageur un moment. Le tuer coûte de la réputation.",
		"where": "Partout, surtout dans la Prairie des chats autour de la stèle. Ronceux et champignards le chassent : s'il est attaqué, il s'enfuit en bondissant."},
	{"id": "fawn", "corrupt": false, "desc": "Un faon pâle aux bois couverts de petits champignons lumineux. Craintif : il fuit qui court vers lui ou le bruit d'un tir. En s'approchant en marchant, on peut le caresser (une fois par faon).",
		"where": "Rare ; plus souvent au bord de l'eau, loin de la stèle."},
	{"id": "bunny", "corrupt": false, "desc": "Une boule de duvet crème aux longues oreilles, avec deux antennes de luciole qui brillent au crépuscule. Caressé, il laisse un peu de duvet. Le tuer coûte de la réputation.",
		"where": "Plaines et berges, un peu loin de la stèle ; souvent à deux."},
	{"id": "owl", "corrupt": false, "desc": "Un petit hibou tout rond, plumes indigo et jabot lilas, qui se dandine plus qu'il ne vole. Caressé, il offre une plume. Le tuer coûte de la réputation.",
		"where": "Plus rare, toujours seul, loin de la stèle."},
]
const FAMILY := {"arbre": "ARBRE", "fleur": "PLANTE", "rocher": "ROCHER"}

var mode := "beasts"          # « beasts » ou « res »
var p
var list_box: VBoxContainer
var entries: Array = []       # ids dans l'ordre de la liste
var buttons := {}
var sel := ""
# fiche
var d_img: TextureRect
var d_name: Label
var d_tag: Label
var d_desc: Label
var d_stats: Label
var d_drops: VBoxContainer
var d_note: Label
var map_b: Button
var drops_title: Label
var res_filter := "all"
var res_btns := {}


func _init(m := "beasts") -> void:
	mode = m
	add_theme_constant_override("separation", 22)
	alignment = BoxContainer.ALIGNMENT_CENTER
	# ------------------------------------------------ liste
	var lp := PanelContainer.new()
	var lst := UI.box(Color(0.06, 0.05, 0.14, 0.85), 14, 10.0, 10.0)
	lst.border_color = Color(1.0, 0.8, 0.42, 0.3)
	lst.set_border_width_all(2)
	lp.add_theme_stylebox_override("panel", lst)
	lp.custom_minimum_size = Vector2(360, 600)
	add_child(lp)
	var lcol := VBoxContainer.new()
	lcol.add_theme_constant_override("separation", 8)
	lp.add_child(lcol)
	if mode == "res":   # filtre par provenance
		var fl := HFlowContainer.new()
		fl.add_theme_constant_override("h_separation", 6)
		fl.add_theme_constant_override("v_separation", 6)
		lcol.add_child(fl)
		for f in [["all", "TOUT"]] + _kinds():
			var fb: Button = load("res://scripts/character_page.gd").chip(f[1])
			fb.add_theme_font_size_override("font_size", 13)
			var fid: String = f[0]
			fb.pressed.connect(func(): _set_res_filter(fid))
			fl.add_child(fb)
			res_btns[fid] = fb
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lcol.add_child(sc)
	list_box = VBoxContainer.new()
	list_box.add_theme_constant_override("separation", 6)
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list_box)
	# ------------------------------------------------ fiche
	var dp := PanelContainer.new()
	var dst := UI.box(Color(0.06, 0.05, 0.14, 0.9), 14, 22.0, 16.0)
	dst.border_color = Color(1.0, 0.8, 0.42, 0.4)
	dst.set_border_width_all(2)
	dp.add_theme_stylebox_override("panel", dst)
	dp.custom_minimum_size = Vector2(780, 600)
	add_child(dp)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 22)
	dp.add_child(dh)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	dh.add_child(left)
	var ib := PanelContainer.new()
	var ist := UI.box(Color(0.03, 0.03, 0.08, 0.9), 14, 8.0, 8.0)
	ist.border_color = Color(0.3, 0.9, 0.85, 0.35)
	ist.set_border_width_all(2)
	ib.add_theme_stylebox_override("panel", ist)
	left.add_child(ib)
	d_img = TextureRect.new()
	d_img.custom_minimum_size = Vector2(250, 250)
	d_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	d_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ib.add_child(d_img)
	d_stats = _lbl(left, 16, Color(0.85, 0.88, 0.95))
	d_stats.custom_minimum_size = Vector2(250, 0)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dh.add_child(right)
	d_name = Label.new()
	UI.style_title(d_name, 32)
	right.add_child(d_name)
	d_tag = _lbl(right, 17, Color.WHITE)
	d_desc = _lbl(right, 16, Color(0.8, 0.83, 0.9))
	var t := _lbl(right, 19, Color(1.0, 0.85, 0.5))
	t.text = "BUTIN" if mode == "beasts" else "OÙ L'OBTENIR"
	drops_title = t
	d_drops = VBoxContainer.new()
	d_drops.add_theme_constant_override("separation", 6)
	if mode == "res":   # beaucoup de provenances possibles : la liste défile
		var dsc := ScrollContainer.new()
		dsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		dsc.custom_minimum_size = Vector2(0, 300)
		dsc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		d_drops.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dsc.add_child(d_drops)
		right.add_child(dsc)
	else:
		right.add_child(d_drops)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(sp)
	map_b = Button.new()
	map_b.text = "VOIR SUR LA CARTE"
	map_b.custom_minimum_size = Vector2(300, 54)
	map_b.add_theme_font_size_override("font_size", 19)
	map_b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	map_b.pressed.connect(_show_map)
	right.add_child(map_b)
	d_note = _lbl(right, 13, Color(0.6, 0.66, 0.78))
	map_b.visible = mode == "beasts"
	_build_list()


func _lbl(parent: Control, sz: int, c: Color) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", c)
	parent.add_child(l)
	return l


func _kinds() -> Array:
	var out: Array = []
	for k in Src.KINDS:
		out.append([k, Src.KINDS[k]])
	return out


## Ressources de l'onglet RESSOURCES : objets de catégorie « ressource » ou « quête » de l'inventaire.
static func res_ids() -> Array:
	var WI = load("res://scripts/world_inventory.gd")
	var out: Array = []
	for id in Items.LIST:
		if WI.cat_of(id) in ["res", "quest"]:
			out.append(id)
	return out


func _set_res_filter(f: String) -> void:
	res_filter = f
	var first := ""
	for id in entries:
		var vis: bool = f == "all" or Src.kinds_of(id).has(f)
		(buttons[id] as Control).visible = vis
		if vis and first == "":
			first = id
	for k in res_btns:
		(res_btns[k] as Button).modulate = Color.WHITE if k == f else Color(0.7, 0.7, 0.8)
	if first != "" and (sel == "" or not (buttons[sel] as Control).visible):
		select(first)


func _build_list() -> void:
	entries.clear()
	if mode == "beasts":
		for b in BEASTS:
			if b.get("z2", false) and not Settings.zone2_unlocked:
				continue   # monstres de la zone 2 : seulement une fois la zone débloquée
			entries.append(b["id"])
	else:
		entries = res_ids()
	for id in entries:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_ALL
		b.custom_minimum_size = Vector2(330, 80)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 17)
		var ic := TextureRect.new()
		ic.texture = load(_image(id))
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.position = Vector2(30, 6)
		ic.size = Vector2(66, 66)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
		var nm := Label.new()   # nom (posé à la main : le portrait occupe la gauche de la plaque)
		nm.text = _title(id)
		nm.add_theme_font_override("font", UI.title_font())
		nm.add_theme_font_size_override("font_size", 19 if mode == "beasts" or _title(id).length() <= 18 else 15)
		nm.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55))
		nm.add_theme_constant_override("outline_size", 5)
		nm.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02))
		nm.position = Vector2(108, 14)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(nm)
		var tag := Label.new()
		tag.text = _tag(id)[0]
		tag.add_theme_font_size_override("font_size", 12)
		tag.add_theme_color_override("font_color", (_tag(id)[1] as Color).lightened(0.2))
		tag.add_theme_constant_override("outline_size", 6)
		tag.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.1))
		tag.position = Vector2(108, 48)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tag)
		var sid: String = id
		b.pressed.connect(func(): select(sid))
		b.focus_entered.connect(func(): select(sid))
		list_box.add_child(b)
		buttons[id] = b


func _beast(id: String) -> Dictionary:
	for b in BEASTS:
		if b["id"] == id:
			return b
	return {}


func _harv(id: String) -> Dictionary:
	for h in AD.HARVEST:
		if h["id"] == id:
			return h
	return {}


func _title(id: String) -> String:
	if mode == "beasts":
		return String(AD.V["%s.name" % id])   # bramble.name, champi.name, moss.name, fawn.name
	return String(Items.LIST[id]["name"])


func _image(id: String) -> String:
	return "res://assets/ui/bestiary/%s.png" % id if mode == "beasts" else String(Items.LIST[id]["icon"])


func _tag(id: String) -> Array:
	if mode == "beasts":
		return ["CORROMPU", Color(1.0, 0.4, 0.35)] if _beast(id)["corrupt"] else ["NATIF", Color(0.5, 1.0, 0.65)]
	var it: Dictionary = Items.LIST[id]
	var kinds: Array[String] = []
	for k in Src.kinds_of(id):
		kinds.append(String(Src.KINDS[k]).to_lower())
	var t := ("OBJET DE QUÊTE" if it.get("quest", false) or id.begins_with("key_") else ("RARE" if it.get("rare", false) else "RESSOURCE")) + ("  ·  " + ", ".join(kinds) if not kinds.is_empty() else "")
	return [t, Color(1.0, 0.82, 0.4) if it.get("rare", false) else Color(0.6, 0.85, 1.0)]


func open(player) -> void:
	p = player
	if mode == "res":
		_set_res_filter(res_filter)
	if sel == "" and not entries.is_empty():
		sel = entries[0]
	select(sel)


func focus_first() -> void:
	if buttons.has(sel):
		(buttons[sel] as Control).call_deferred("grab_focus")


## Zone où trouver l'entrée choisie ("" : partout).
const MONSTER_OF := {"champi": "champignard", "wolf": "wolf", "boar": "boar", "sylvan": "sylvan", "imp": "imp", "wraith": "wraith"}

## Zones où trouver l'entrée choisie ([] : partout).
func _zones_of(id: String) -> Array:
	var out: Array = []
	if mode == "beasts":
		for sp in AD.ZONE_SPAWNS:
			if sp["monster"] == MONSTER_OF.get(id, "") and not out.has(sp["zone"]):
				out.append(sp["zone"])
		return out
	var z := String(_harv(id).get("zone", ""))
	return [z] if z != "" else []


## Niveaux possibles d'un monstre des zones : [min, max] (d'après le tableau « Qui apparaît où »).
func _level_range(id: String) -> Array:
	var lo := 999
	var hi := 0
	for sp in AD.ZONE_SPAWNS:
		if sp["monster"] == MONSTER_OF.get(id, ""):
			lo = mini(lo, int(sp["lv_min"]))
			hi = maxi(hi, int(sp["lv_max"]))
	return [lo, hi] if hi > 0 else [1, 1]


func _show_map() -> void:
	if p == null or sel == "":
		return
	var col := Color(1.0, 0.35, 0.3) if mode == "beasts" and _beast(sel)["corrupt"] else (Color(0.4, 1.0, 0.6) if mode == "beasts" else Color(0.45, 0.8, 1.0))
	p.hud.show_on_map(p, {"zones": _zones_of(sel), "label": _title(sel), "color": col})


## Ligne groupée des équipements que lâche une créature : icônes + taux réel de chacun.
## Variantes du monstre : nom (couleur de sa teinte), attaques ; équipements propres à chacune.
func _variant_rows(kind: String) -> void:
	if not Variants.has(kind):
		return
	var h := _lbl(d_drops, 15, Color(1.0, 0.82, 0.45))
	h.text = "VARIANTES"
	for v in range(1, Variants.count(kind) + 1):
		var l := _lbl(d_drops, 14, Variants.color(kind, v).lerp(Color.WHITE, 0.35))
		l.text = "• %s : %s" % [Variants.vname(kind, v), VARIANT_ATTACKS.get(kind, ["", "", ""])[v - 1]]


func _equip_row(monster: String) -> void:
	var kind: String = KIND_OF.get(monster, "")
	if kind != "" and Variants.has(kind):
		for v in range(1, Variants.count(kind) + 1):
			_equip_line(Variants.loot(kind, v), Variants.vname(kind, v) + " : ")
		return
	_equip_line(AD.LOOT.get(monster, []), "")


## Ressource commune propre à chaque variante (la rare est commune à la famille : AD.LOOT[monstre]).
func _variant_res_rows(kind: String) -> void:
	if kind == "" or not Variants.has(kind):
		return
	for v in range(1, Variants.count(kind) + 1):
		for e in Variants.loot(kind, v):
			if not Items.LIST.get(e["item"], {}).get("equip", false):
				_drop_row(e["item"], float(e["chance"]), "×%d · %s seulement" % [int(e["min"]), Variants.vname(kind, v).to_lower()])


func _equip_line(loot: Array, prefix: String) -> void:
	var ids: Array = []
	var base := 0.0
	for e in loot:
		if Items.LIST.get(e["item"], {}).get("equip", false):
			ids.append(e["item"])
			base = float(e["chance"])
	if ids.is_empty():
		return
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	d_drops.add_child(r)
	var l := _lbl(r, 15, Color(1.0, 0.82, 0.45))
	l.text = "%sÉQUIPEMENTS  %s chacun" % [prefix, pct(Prog.drop_rate(base))]
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	for id in ids:
		var ic := TextureRect.new()
		ic.texture = load(Items.LIST[id]["icon"])
		ic.custom_minimum_size = Vector2(40, 40)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.tooltip_text = Items.LIST[id]["name"] + ("  (possédé)" if p and Items.count(p, id) > 0 else "")
		ic.modulate = Color(1, 1, 1, 0.45) if p and Items.count(p, id) > 0 else Color.WHITE
		r.add_child(ic)


static func pct(x: float) -> String:
	var v := x * 100.0
	return ("%d %%" % int(round(v))) if absf(v - round(v)) < 0.05 else ("%.1f %%" % v).replace(".", ",")


## Ligne de butin : icône, nom, quantité, taux du classeur -> taux réel (avec CHANCE).
func _drop_row(item: String, base: float, qty: String, note := "") -> void:
	var it: Dictionary = Items.LIST.get(item, {})
	if it.get("equip", false):
		return   # équipements : ligne groupée (_equip_row)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	d_drops.add_child(r)
	var ic := TextureRect.new()
	ic.texture = load(it.get("icon", "")) if it.has("icon") else null
	ic.custom_minimum_size = Vector2(52, 52)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.add_child(ic)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 0)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(c)
	var rare: bool = it.get("rare", false)
	var nm := _lbl(c, 17, Color(1.0, 0.85, 0.4) if rare else Color(1, 0.96, 0.88))
	nm.text = "%s%s" % [it.get("name", item), "   (rare)" if rare else ""]
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	var sub := _lbl(c, 13, Color(0.65, 0.7, 0.82))
	sub.text = qty + (("  ·  " + note) if note != "" else "")
	var real := Prog.drop_rate(base)
	var rc := VBoxContainer.new()
	rc.add_theme_constant_override("separation", 0)
	rc.custom_minimum_size = Vector2(150, 0)
	rc.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(rc)
	var rate := Label.new()
	rate.add_theme_font_size_override("font_size", 24)
	rate.add_theme_color_override("font_color", Color(0.55, 1.0, 0.7) if real > base + 0.0001 else Color(0.92, 0.94, 1.0))
	rate.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rate.text = pct(real)
	rc.add_child(rate)
	var bl := Label.new()
	bl.add_theme_font_size_override("font_size", 13)
	bl.add_theme_color_override("font_color", Color(0.6, 0.65, 0.75))
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bl.text = ("de base : %s" % pct(base)) if real > base + 0.0001 else "taux d'obtention"
	rc.add_child(bl)


## Ligne d'une provenance (onglet RESSOURCES) : portrait, nom, détail, taux réel (avec la CHANCE).
func _src_row(sr: Dictionary) -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	d_drops.add_child(r)
	var ic := TextureRect.new()
	var path := String(sr["icon"])
	ic.texture = load(path) if path != "" and ResourceLoader.exists(path) else null
	ic.custom_minimum_size = Vector2(52, 52)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.add_child(ic)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 0)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(c)
	var kt := _lbl(c, 12, Color(0.55, 0.85, 1.0))
	kt.text = String(Src.KINDS.get(sr["kind"], ""))
	var nm := _lbl(c, 17, Color(1, 0.96, 0.88))
	nm.text = String(sr["name"])
	var sub := _lbl(c, 13, Color(0.65, 0.7, 0.82))
	sub.text = String(sr["text"])
	var base := float(sr["rate"])
	if base >= 0.0:
		var real := Prog.drop_rate(base) if sr["kind"] != "animal" or base < 1.0 else base
		var rc := VBoxContainer.new()
		rc.custom_minimum_size = Vector2(120, 0)
		rc.alignment = BoxContainer.ALIGNMENT_CENTER
		r.add_child(rc)
		var rate := Label.new()
		rate.add_theme_font_size_override("font_size", 22)
		rate.add_theme_color_override("font_color", Color(0.55, 1.0, 0.7) if real > base + 0.0001 else Color(0.92, 0.94, 1.0))
		rate.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rate.text = pct(real)
		rc.add_child(rate)
		var bl := Label.new()
		bl.add_theme_font_size_override("font_size", 12)
		bl.add_theme_color_override("font_color", Color(0.6, 0.65, 0.75))
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		bl.text = ("de base : %s" % pct(base)) if real > base + 0.0001 else "taux"
		rc.add_child(bl)


func select(id: String) -> void:
	if id == "" or not entries.has(id):
		return
	sel = id
	for k in buttons:
		var bt: Button = buttons[k]
		if k == id:   # entrée choisie : plaque à lueur turquoise
			bt.add_theme_stylebox_override("normal", UI.painted_button(true))
		else:
			bt.remove_theme_stylebox_override("normal")
	d_img.texture = load(_image(id))
	d_name.text = _title(id)
	var tg := _tag(id)
	d_tag.text = tg[0]
	d_tag.add_theme_color_override("font_color", tg[1])
	for c in d_drops.get_children():
		c.queue_free()
	var luck := Prog.loot_mult() - 1.0
	if mode == "beasts":
		var b := _beast(id)
		d_desc.text = String(b["desc"]) + "\n" + (String(b["where"]) % int(AD.V["bramble.safe_r"]) if id == "bramble" else String(b["where"]))
		match id:
			"bramble":
				var hp_min := INF
				var hp_max := 0.0
				var wmax := int(AD.V["bramble.world_max_level"])
				for lv in AD.BRAMBLE_LEVELS.slice(0, wmax):
					hp_min = minf(hp_min, float(lv["hp"]))
					hp_max = maxf(hp_max, float(lv["hp"]))
				var alv: Dictionary = AD.BRAMBLE_LEVELS[int(AD.V["alpha.level"]) - 1]
				d_stats.text = "Niveaux : 1 à %d\nPV : %d à %d\n%s (Domaine de la ronce) : niveau %d, %d PV" % [wmax, int(hp_min), int(hp_max),
					String(AD.V["alpha.name"]).capitalize(), int(AD.V["alpha.level"]), int(float(alv["hp"]) * float(AD.V["alpha.hp_mult"]))]
				for e in AD.LOOT.get("bramble", []):
					var q := "×%d" % int(e["min"]) if int(e["min"]) == int(e["max"]) else "×%d à %d" % [int(e["min"]), int(e["max"])]
					_drop_row(e["item"], float(e["chance"]), q + " par obtention")
				_variant_res_rows("bramble")
				for e in AD.LOOT.get("bramble_alpha", []):
					_drop_row(e["item"], float(e["chance"]), "×%d · Ronceux alpha seulement" % int(e["min"]))
				_equip_row("bramble")
				_variant_rows("bramble")
			"champi", "wolf", "boar", "sylvan", "imp", "wraith":
				var rg := _level_range(id)
				var tab: Array = AD.CHAMPI_LEVELS if id == "champi" else AD.BEAST_LEVELS[id]
				var lo: Dictionary = tab[int(rg[0]) - 1]
				var hi: Dictionary = tab[int(rg[1]) - 1]
				d_stats.text = "Niveaux : %d à %d\nPV : %d à %d\nTaille : %s à %s m" % [rg[0], rg[1], int(lo["hp"]), int(hi["hp"]),
					String.num(float(lo["size"]), 2), String.num(float(hi["size"]), 1)]
				var mon: String = MONSTER_OF[id]
				for e in AD.LOOT.get(mon, []):
					var q2 := "×%d" % int(e["min"]) if int(e["min"]) == int(e["max"]) else "×%d à %d" % [int(e["min"]), int(e["max"])]
					_drop_row(e["item"], float(e["chance"]), q2 + " par obtention")
				_variant_res_rows(KIND_OF.get(mon, ""))
				_equip_row(mon)
				_variant_rows(KIND_OF.get(mon, ""))
			"lavaslime", "limule", "charred", "magmadrake":
				var lo_l := int(AD.V["z2.lv_min"])
				var hi_l := int(AD.V["z2.lv_max"])
				var tab2: Array = AD.BEAST_LEVELS[id]
				var lo2: Dictionary = tab2[lo_l - 1]
				var hi2: Dictionary = tab2[hi_l - 1]
				d_stats.text = "Niveaux : %d à %d\nPV : %d à %d\nTaille : %s à %s m" % [lo_l, hi_l, int(lo2["hp"]), int(hi2["hp"]),
					String.num(float(lo2["size"]), 2), String.num(float(hi2["size"]), 1)]
				for e in AD.LOOT.get(id, []):
					var q3 := "×%d" % int(e["min"]) if int(e["min"]) == int(e["max"]) else "×%d à %d" % [int(e["min"]), int(e["max"])]
					_drop_row(e["item"], float(e["chance"]), q3 + " par obtention")
				_variant_res_rows(id)
				_variant_rows(id)
			"moss":
				d_stats.text = "Niveau : —\nPV : %d" % int(AD.V["moss.hp"])
				_drop_row("moss_leaf", 1.0, "×%d" % int(AD.V["moss.leaves_death"]), "s'il est tué (−réputation)")
				var it: Dictionary = Items.LIST["moss_leaf"]
				var r := _lbl(d_drops, 14, Color(0.7, 0.85, 0.75))
				r.text = "Caresse : ×%d %s à chaque chat (taux fixe)." % [int(AD.V["moss.leaves_pet"]), String(it["name"]).to_lower()]
			"fawn":
				d_stats.text = "Niveau : —\nPV : %d" % int(AD.V["fawn.hp"])
				var rc := _lbl(d_drops, 14, Color(0.7, 0.85, 0.75))
				rc.text = "Caresse : ×%d velours lunaire, et %s de chance d'un bois de lune." % [int(AD.V["fawn.pet_velvet"]), pct(Prog.drop_rate(float(AD.V["fawn.pet_antler"])))]
				for e in AD.LOOT.get("fawn", []):
					_drop_row(e["item"], float(e["chance"]), "×%d par obtention" % int(e["min"]), "s'il est tué")
				_equip_row("fawn")
			"bunny", "owl":
				d_stats.text = "Niveau : —\nPV : %d" % int(AD.V["%s.hp" % id])
				var pd: Dictionary = AD.PETS[id]
				var rb := _lbl(d_drops, 14, Color(0.7, 0.85, 0.75))
				var pq := float(AD.V["%s.pet_qty" % id])
				rb.text = "Caresse : %s %s, et %s de chance d'un(e) %s." % [("×%d" % int(pq)) if pq >= 1.0 else ("%d %% de chance d'un(e)" % int(round(pq * 100))), String(Items.LIST[pd["item"]]["name"]).to_lower(),
					pct(Prog.drop_rate(float(AD.V["%s.pet_rare" % id]))), String(Items.LIST[pd["rare"]]["name"]).to_lower()]
				for e in AD.LOOT.get(id, []):
					_drop_row(e["item"], float(e["chance"]), "×%d par obtention" % int(e["min"]), "s'il est tué (−réputation)")
	else:
		var it: Dictionary = Items.LIST[id]
		d_desc.text = String(it.get("desc", ""))
		var have := Items.count(p, id) if p else 0
		var srcs := Src.sources(id)
		d_stats.text = "Tu en as : %d\n%d provenance%s" % [have, srcs.size(), "s" if srcs.size() > 1 else ""]
		for sr in srcs:
			if res_filter == "all" or sr["kind"] == res_filter:
				_src_row(sr)
		if srcs.is_empty():
			var l := _lbl(d_drops, 15, Color(0.7, 0.75, 0.85))
			l.text = String(it.get("how", "")) if String(it.get("how", "")) != "" else "Provenance inconnue pour l'instant."
	d_note.text = ("CHANCE (eau) : +%s au butin.  " % pct(luck) if luck > 0.0 else "Sans point en CHANCE (eau).  ") + \
		"Au-delà de 100 % : une obtention sûre + la chance d'une de plus (150 % = 1 sûre + 50 % d'une 2e)."
