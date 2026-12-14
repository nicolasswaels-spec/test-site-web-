extends ColorRect
## Menu pause > TEST : outils pour tout tester dans l'aventure.
## Toutes les ressources du catalogue (items.gd, automatiquement : 154 objets), plus l'EXPÉRIENCE, la RÉPUTATION,
## les niveaux de MÉTIER et les ANIMAUX (capture / relâche). Filtres par catégorie, « POSSÉDÉS », +10 de tout le filtre.
## Clic : sélecteur de nombre + AJOUTER / RETIRER (directement dans l'inventaire / la progression ;
## expérience et réputation respectent les plafonds du jeu, comme en partie normale).

const UI = preload("res://scripts/ui.gd")
const Items = preload("res://scripts/items.gd")
const Prog = preload("res://scripts/progression.gd")
const Jobs = preload("res://scripts/jobs.gd")
const Pets = preload("res://scripts/pets.gd")
const AD = preload("res://scripts/adventure_data.gd")
const SPECIAL := {"xp": ["EXPÉRIENCE"], "rep": ["RÉPUTATION"], "rank": ["RANG DE RÉPUTATION"], "zone2": ["ZONE 2"], "flame": ["PISTOLET RANIMÉ"]}
## Filtres : [id, texte]. « prog » = expérience, réputation, métiers, animaux ; « own » = objets possédés.
const FILTERS := [["all", "TOUT"], ["prog", "PROGRESSION"], ["harvest", "RÉCOLTE"], ["loot", "BUTIN"],
	["equip", "ÉQUIPEMENTS"], ["potion", "POTIONS"], ["tool", "MUNITIONS & FILETS"], ["quest", "QUÊTE & CLÉS"], ["own", "POSSÉDÉS"]]

signal close_requested

var p
var list: GridContainer
var picker: HBoxContainer
var picker_l: Label
var spin   # qty_picker.gd
const QtyPicker = preload("res://scripts/qty_picker.gd")
var result_l: Label
var current := ""
var filter := "all"
var filter_btns := {}
var entries := []   # [id, bouton, catégorie]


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
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	var title := Label.new()
	title.text = "TEST"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(title, 48)
	col.add_child(title)
	var sub := Label.new()
	sub.text = "Ajouter ou retirer des objets, de l'expérience, de la réputation, des niveaux de métier et des animaux"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", Color(0.75, 0.78, 0.9))
	col.add_child(sub)
	# filtres (avec le nombre d'entrées de chacun)
	var frow := HFlowContainer.new()
	frow.alignment = FlowContainer.ALIGNMENT_CENTER
	frow.add_theme_constant_override("h_separation", 6)
	frow.add_theme_constant_override("v_separation", 6)
	col.add_child(frow)
	for f in FILTERS:
		var fb := Button.new()
		fb.toggle_mode = true
		fb.custom_minimum_size = Vector2(0, 38)
		fb.add_theme_font_size_override("font_size", 14)
		var fid: String = f[0]
		fb.pressed.connect(func(): _set_filter(fid))
		frow.add_child(fb)
		filter_btns[fid] = fb
	# liste défilante (beaucoup d'objets) ; suit le bouton sélectionné à la manette
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 430)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	col.add_child(sc)
	list = GridContainer.new()
	list.columns = 3
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("h_separation", 8)
	list.add_theme_constant_override("v_separation", 6)
	sc.add_child(list)
	# progression, métiers, animaux, puis tout le catalogue trié par catégorie et par nom
	_entry("xp", "✦ EXPÉRIENCE", null, "prog")
	_entry("rep", "◆ RÉPUTATION", null, "prog")
	_entry("rank", "◆ RANG (± n rangs)", null, "prog")
	_entry("zone2", "✦ ZONE 2 (ajouter : débloquer)", null, "prog")
	_entry("flame", "✦ PISTOLET RANIMÉ (ajouter : cristal bleuté)", null, "prog")
	for j in Jobs.JOBS:
		_entry("job:" + j["id"], "MÉTIER " + j["name"] + " (± n niveaux)", load(j["icon"]), "prog")
	for sp in AD.PETS:
		_entry("pet:" + sp, "ANIMAL : " + Pets.species_name(sp), load(Pets.icon(sp)) if ResourceLoader.exists(Pets.icon(sp)) else null, "prog")
	var order := ["harvest", "loot", "equip", "potion", "tool", "quest"]
	var ids := Items.LIST.keys()
	ids.sort_custom(func(a, b):
		var ca := order.find(_cat(a)); var cb := order.find(_cat(b))
		if ca != cb:
			return ca < cb
		return String(Items.LIST[a]["name"]) < String(Items.LIST[b]["name"]))
	for id in ids:
		_entry(id, Items.LIST[id]["name"], load(Items.LIST[id]["icon"]), _cat(id))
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
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	col.add_child(brow)
	var bulk := Button.new()
	bulk.text = "+10 DE CHAQUE OBJET DU FILTRE"
	bulk.custom_minimum_size = Vector2(0, 46)
	bulk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bulk.add_theme_font_size_override("font_size", 17)
	bulk.pressed.connect(_add_all)
	brow.add_child(bulk)
	var back := Button.new()
	back.text = "RETOUR"
	back.custom_minimum_size = Vector2(0, 46)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.add_theme_font_size_override("font_size", 18)
	back.pressed.connect(func(): close_requested.emit())
	brow.add_child(back)


## Catégorie d'un objet du catalogue (mêmes familles que l'inventaire, ressources séparées récolte / butin).
static func _cat(id: String) -> String:
	var it: Dictionary = Items.LIST.get(id, {})
	if it.get("equip", false):
		return "equip"
	if it.get("net", false) or id.ends_with("_bullet"):
		return "tool"
	if id.begins_with("potion") or it.get("use", false):
		return "potion"
	if it.get("quest", false) or id.begins_with("key_"):
		return "quest"
	if AD.ITEMS.get(id, {}).get("harvest", false) or id == "moss_leaf":
		return "harvest"
	return "loot"


func _entry(id: String, text: String, icon: Texture2D, cat: String) -> void:
	var b := Button.new()
	b.set_meta("label", ("  " if icon else "") + text)
	b.text = b.get_meta("label")
	b.icon = icon
	b.expand_icon = false
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.custom_minimum_size = Vector2(388, 48)
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_constant_override("icon_max_width", 40)
	b.tooltip_text = text
	b.pressed.connect(func(): _pick(id))
	list.add_child(b)
	entries.append([id, b, cat])


func _owned(id: String) -> int:
	if SPECIAL.has(id) or id.begins_with("job:") or id.begins_with("pet:"):
		return -1
	return Items.count(p, id)


func _visible_in(e: Array, f: String) -> bool:
	match f:
		"all":
			return true
		"own":
			return _owned(e[0]) > 0
	return e[2] == f


## Applique le filtre : boutons visibles, quantités possédées, compteurs des filtres.
func _refresh() -> void:
	var counts := {}
	for e in entries:
		var b: Button = e[1]
		var n := _owned(e[0])
		b.text = String(b.get_meta("label")) + ("   ×%d" % n if n > 0 else "")
		b.visible = _visible_in(e, filter)
		for f in FILTERS:
			if _visible_in(e, f[0]):
				counts[f[0]] = int(counts.get(f[0], 0)) + 1
	for f in FILTERS:
		var fb: Button = filter_btns[f[0]]
		fb.text = "%s  %d" % [f[1], int(counts.get(f[0], 0))]
		fb.button_pressed = f[0] == filter
		fb.modulate = Color.WHITE if f[0] == filter else Color(0.75, 0.75, 0.85)


func _set_filter(f: String) -> void:
	filter = f
	_refresh()
	for e in entries:
		if (e[1] as Button).visible:
			(e[1] as Button).call_deferred("grab_focus")
			return
	(filter_btns[f] as Button).call_deferred("grab_focus")


## +10 de chaque objet visible (pas la progression ni les animaux).
func _add_all() -> void:
	if p == null:
		return
	var k := 0
	for e in entries:
		if (e[1] as Button).visible and Items.LIST.has(e[0]):
			Items.add(p, e[0], 10)
			k += 1
	_refresh()
	result_l.text = "+10 de chacun des %d objets du filtre." % k


func _name(id: String) -> String:
	if id.begins_with("job:"):
		return "MÉTIER " + Jobs.jdef(id.substr(4))["name"]
	if id.begins_with("pet:"):
		return Pets.species_name(id.substr(4))
	return SPECIAL[id][0] if SPECIAL.has(id) else Items.LIST[id]["name"]


func _pets_of(sp: String) -> Array:
	return Settings.pets.filter(func(pt): return pt["sp"] == sp)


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
		"flame":
			return "Pistolet : %s" % ("ranimé (cristal bleuté)" if Settings.pistol_flame else "usé (cristal éteint)")
	if id.begins_with("job:"):
		var j := id.substr(4)
		return "Niveau %d / %d · %d XP" % [Jobs.level(j), Jobs.max_level(j), Jobs.xp(j)]
	if id.begins_with("pet:"):
		return "%d de cette espèce · %d / %d animaux au total" % [_pets_of(id.substr(4)).size(), Settings.pets.size(), Pets.slots()]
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
		"flame":
			Settings.pistol_flame = dir > 0
			if p.explore:
				p.set_explore()   # remet le pistolet usé ou ranimé (et les PV d'exploration)
		_ when current.begins_with("job:"):
			var j := current.substr(4)
			var lv0 := Jobs.level(j)
			Settings.jobs[j] = {"lv": clampi(lv0 + n, 1, Jobs.max_level(j)), "xp": 0}
			n = Jobs.level(j) - lv0
		_ when current.begins_with("pet:"):
			var sp := current.substr(4)
			var k := 0
			if n > 0:
				for i in n:
					if Pets.capture(sp).is_empty():
						break
					k += 1
			else:
				var mine := _pets_of(sp)
				mine.reverse()
				for pt in mine.slice(0, -n):
					Pets.release(int(pt["id"]))
					k -= 1
			n = k
		_:
			var before := Items.count(p, current)
			Items.add(p, current, n)
			n = Items.count(p, current) - before
	result_l.text = "%+d %s · %s" % [n, _name(current).to_lower(), _state(current)]
	_refresh()


func open(player) -> void:
	p = player
	visible = true
	picker.visible = false
	result_l.text = ""
	current = ""
	_set_filter(filter)


func next_page(_dir: int) -> void:
	pass


func handle(_ev: InputEvent) -> bool:
	return false
