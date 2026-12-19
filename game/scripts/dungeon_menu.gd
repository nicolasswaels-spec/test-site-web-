extends ColorRect
## Menu d'ENTRÉE d'un donjon (E / X devant chaque entrée à clé, dungeon.gd → hud.open_dungeon) :
## lieu, monstres et leurs niveaux, nombre par salle, maître, butin, clés possédées, progression gardée ;
## choix du mode NORMAL / ANCESTRAL (clé ancestrale, réglages <préfixe>anc_* du classeur : seul le Domaine de
## la ronce en a pour l'instant) ; ENTRER, REPRENDRE, RECOMMENCER (confirmation), FERMER.
## Même interface que les autres menus du HUD (open(), next_page(), handle(), close_requested).

const UI = preload("res://scripts/ui.gd")
const AD = preload("res://scripts/adventure_data.gd")
const Items = preload("res://scripts/items.gd")

signal close_requested

const BG := Color(0.07, 0.05, 0.06)
const PANEL := Color(0.16, 0.12, 0.12)
const GOLD := Color(1.0, 0.82, 0.45)
const ANC := Color(1.0, 0.62, 0.25)
const LEAF := Color(0.55, 0.95, 0.6)
const RED := Color(1.0, 0.55, 0.5)
const DIM := Color(0.8, 0.78, 0.72)

var p
var dg                        # main.dungeon_ctl
var id := "ronce"
var anc := false              # mode choisi
var frame: PanelContainer
var frame_style: StyleBoxFlat
var title: Label
var place: Label
var tab_norm: Button
var tab_anc: Button
var rows: GridContainer
var keys_box: HBoxContainer
var run_lbl: Label
var msg: Label
var btn_main: Button
var btn_alt: Button
var close_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	material = UI.blur_material(Color(0.03, 0.02, 0.02, 0.72))
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	frame = PanelContainer.new()
	frame_style = StyleBoxFlat.new()
	frame_style.bg_color = BG
	frame_style.set_corner_radius_all(10)
	frame_style.border_color = Color(0.55, 0.3, 0.2)
	frame_style.set_border_width_all(5)
	frame_style.set_content_margin_all(26)
	frame.add_theme_stylebox_override("panel", frame_style)
	cc.add_child(frame)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.custom_minimum_size = Vector2(860, 0)
	frame.add_child(col)
	title = _label("", 40, GOLD, true)
	UI.style_title(title, 40, GOLD)
	col.add_child(title)
	place = _label("", 18, DIM, true)
	col.add_child(place)
	# mode
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 12)
	col.add_child(tabs)
	tab_norm = _button("MODE NORMAL", 20)
	tab_norm.custom_minimum_size = Vector2(300, 50)
	tab_norm.pressed.connect(func(): _set_mode(false))
	tabs.add_child(tab_norm)
	tab_anc = _button("MODE ANCESTRAL", 20)
	tab_anc.custom_minimum_size = Vector2(300, 50)
	tab_anc.pressed.connect(func(): _set_mode(true))
	tabs.add_child(tab_anc)
	# fiche
	var card := PanelContainer.new()
	var cs := StyleBoxFlat.new()
	cs.bg_color = PANEL
	cs.set_corner_radius_all(6)
	cs.set_content_margin_all(16)
	card.add_theme_stylebox_override("panel", cs)
	col.add_child(card)
	rows = GridContainer.new()
	rows.columns = 2
	rows.add_theme_constant_override("h_separation", 22)
	rows.add_theme_constant_override("v_separation", 8)
	card.add_child(rows)
	# clés
	keys_box = HBoxContainer.new()
	keys_box.alignment = BoxContainer.ALIGNMENT_CENTER
	keys_box.add_theme_constant_override("separation", 26)
	col.add_child(keys_box)
	run_lbl = _label("", 18, LEAF, true)
	col.add_child(run_lbl)
	msg = _label("", 17, RED, true)
	col.add_child(msg)
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 14)
	col.add_child(brow)
	btn_main = _button("", 22, true)
	btn_main.custom_minimum_size = Vector2(330, 58)
	btn_main.pressed.connect(_on_main)
	brow.add_child(btn_main)
	btn_alt = _button("", 20)
	btn_alt.custom_minimum_size = Vector2(330, 58)
	btn_alt.pressed.connect(_on_alt)
	brow.add_child(btn_alt)
	close_btn = _button("FERMER", 20)
	close_btn.custom_minimum_size = Vector2(240, 48)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func(): close_requested.emit())
	col.add_child(close_btn)


## À appeler avant open() : contrôleur des donjons et donjon visé.
func setup(ctl, dungeon_id: String) -> void:
	dg = ctl
	id = dungeon_id


func open(player) -> void:
	p = player
	visible = true
	msg.text = ""
	# une course gardée en mode ancestral rouvre le menu sur ce mode
	_set_mode(dg.has_run(id) and bool(dg.run_of(id).get("anc", false)) and dg.anc_key(id) != "")
	UI.pop_in(frame)


## LB / RB : change de mode.
func next_page(_dir: int) -> void:
	_set_mode(not anc)


func handle(_ev: InputEvent) -> bool:
	return false


func _set_mode(a: bool) -> void:
	if a and dg.anc_key(id) == "":
		msg.text = "Ce donjon n'a pas encore de mode ancestral."
		a = false
	anc = a
	refresh()
	(btn_main if btn_main.visible and not btn_main.disabled else (tab_anc if anc else tab_norm)).call_deferred("grab_focus")


func _v(k: String) -> Variant:
	return dg.V(k, id)


func _av(k: String) -> Variant:
	return dg.AV(k, id)


func refresh() -> void:
	var d: Dictionary = dg.DEFS[id]
	var has_anc: bool = dg.anc_key(id) != ""
	title.text = dg.dname(id) + ("  ·  ANCESTRAL" if anc else "")
	place.text = String(d["place"])
	tab_anc.disabled = not has_anc
	tab_anc.text = "MODE ANCESTRAL" if has_anc else "MODE ANCESTRAL (indisponible)"
	tab_norm.modulate = Color.WHITE if not anc else Color(1, 1, 1, 0.55)
	tab_anc.modulate = Color.WHITE if anc else Color(1, 1, 1, 0.55)
	frame_style.border_color = ANC if anc else Color(0.55, 0.3, 0.2)
	# fiche
	for c in rows.get_children():
		rows.remove_child(c)
		c.queue_free()
	var n_rooms := 5   # salles de combat (PLAN : 1 à 5) + salle du maître
	var lv1 := int(_av("lv_first")) if anc else int(_v("lv_first"))
	var lv2 := int(_av("lv_last")) if anc else int(_v("lv_last"))
	var per := int(_v("per_room"))
	if anc:
		per = int(round(per * maxf(1.0, float(_av("mobs_mult")))))
	var gmax := int(_v("group_max"))
	var nboss := maxi(1, int(_av("boss_count"))) if anc else 1
	var blv := int(_av("boss_level")) if anc else (int(AD.V["alpha.level"]) if id == "ronce" else int(_v("boss_level")))
	var delay := float(_v("spawn_delay")) * (float(_av("spawn_mult")) if anc else 1.0)
	_row("Monstres", "%s · niveau %d → %d (de la 1re à la dernière salle)" % [d["mobs"], lv1, lv2])
	_row("Par salle", "%d %s%s, un nouveau toutes les %s s" % [per, String(d["mobs"]).to_lower(), (" (par groupes de %d au plus)" % gmax) if gmax > 1 else "", _num(delay)])
	_row("Salles", "%d salles fermées, puis la salle du maître" % n_rooms)
	_row("Maître", ("%d × " % nboss if nboss > 1 else "") + "%s · niveau %d" % [String(_v("boss_name")), blv])
	var adds := "aucun"
	if int(_v("adds_max")) > 0:
		var a1 := int(_av("add_lv")) if anc else maxi(1, int(_v("add_lv")))
		var a2 := blv if anc else maxi(1, int(_v("add_lv_max")))
		adds = "pendant le combat du maître, niveau %d → %d, jusqu'à %d en vie" % [a1, a2, int(_v("adds_max"))]
	_row("Renforts", adds)
	_row("Butin", ("chance de base ×%s (avant CHANCE et équipements)" % _num(float(_av("loot_mult")))) if anc else "normal")
	if anc:
		_row("Difficulté", "%s× plus de monstres, apparitions %s× plus rapides" % [_num(float(_av("mobs_mult"))), _num(1.0 / maxf(0.05, float(_av("spawn_mult"))))])
	# clés
	for c in keys_box.get_children():
		keys_box.remove_child(c)
		c.queue_free()
	var key: String = d["key"]
	_key_chip(key, String(d["key_name"]), Items.count(p, key), not anc)
	if has_anc:
		_key_chip(dg.anc_key(id), String(_av("key_name")), Items.count(p, dg.anc_key(id)), anc)
	# progression gardée
	var run: Dictionary = dg.run_of(id)
	var have_run: bool = dg.has_run(id)
	var run_anc := bool(run.get("anc", false))
	var cl := int(run.get("cleared", 0))
	run_lbl.text = ""
	if have_run:
		run_lbl.text = "Course gardée%s : %d salle%s libérée%s sur %d." % [" (ANCESTRALE)" if run_anc else "", cl, "s" if cl > 1 else "", "s" if cl > 1 else "", n_rooms + 1]
		run_lbl.add_theme_color_override("font_color", ANC if run_anc else LEAF)
	# boutons
	var kid := _key_id()
	var cost := maxi(1, int(_v("key_cost")))
	var have := Items.count(p, kid)
	var kname := _key_name()
	msg.text = "" if have >= cost else "Il te faut une %s (table de création%s)." % [kname.to_lower(), " : clé de ronce + écorce lunaire ascendante" if anc else ", ou quête de la sphère"]
	if have_run and run_anc == anc:
		btn_main.text = "REPRENDRE (SALLE %d)" % mini(cl + 1, 6)
		btn_main.disabled = false
		btn_alt.visible = true
		btn_alt.text = "RECOMMENCER (1 CLÉ)"
		btn_alt.disabled = have < cost
		if have < cost:
			msg.text = ""   # reprendre reste possible sans clé
	else:
		btn_main.text = "ENTRER (1 %s)" % ("CLÉ ANCESTRALE" if anc else "CLÉ")
		btn_main.disabled = have < cost
		btn_alt.visible = false
		if have_run:
			msg.text = ("Entrer dans ce mode efface la course gardée de l'autre mode.\n" if have >= cost else "") + msg.text
	msg.visible = msg.text != ""
	run_lbl.visible = run_lbl.text != ""


func _key_id() -> String:
	return dg.anc_key(id) if anc else String(dg.DEFS[id]["key"])


func _key_name() -> String:
	return String(_av("key_name")) if anc else String(dg.DEFS[id]["key_name"])


func _on_main() -> void:
	var have_run: bool = dg.has_run(id)
	var run_anc := bool(dg.run_of(id).get("anc", false))
	if have_run and run_anc == anc:
		_go(true)
		return
	if have_run:
		p.hud.confirm("NOUVELLE COURSE", "Ta course gardée (%s) sera perdue.\nEntrer en mode %s contre une %s ?" % ["ancestrale" if run_anc else "normale", "ancestral" if anc else "normal", _key_name().to_lower()], func(): _go(false))
		return
	_go(false)


func _on_alt() -> void:
	p.hud.confirm("RECOMMENCER", "Tout reprendre depuis la 1re salle%s contre une %s ?\nTa progression actuelle sera perdue." % [" (mode ancestral)" if anc else "", _key_name().to_lower()], func(): _go(false))


func _go(resume: bool) -> void:
	if not resume and Items.count(p, _key_id()) < maxi(1, int(_v("key_cost"))):
		msg.text = "Il te faut une %s." % _key_name().to_lower()
		return
	var player = p
	var ctl = dg
	var did: String = id
	var a := anc
	close_requested.emit()
	ctl.enter(player, resume, did, a)


func _row(k: String, v: String) -> void:
	var a := _label(k.to_upper(), 17, ANC if anc else GOLD, false)
	a.autowrap_mode = TextServer.AUTOWRAP_OFF
	rows.add_child(a)
	var b := _label(v, 17, Color(0.95, 0.93, 0.88), false)
	b.custom_minimum_size = Vector2(620, 0)
	rows.add_child(b)


func _key_chip(item: String, nm: String, n: int, on: bool) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.modulate = Color.WHITE if on else Color(1, 1, 1, 0.5)
	keys_box.add_child(h)
	var ic := TextureRect.new()
	var path := String(Items.LIST.get(item, {}).get("icon", ""))
	ic.texture = load(path) if path != "" and ResourceLoader.exists(path) else null
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(46, 46)
	h.add_child(ic)
	var l := _label("%s : %d" % [nm, n], 18, (LEAF if n > 0 else RED) if on else DIM, false)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)


func _num(x: float) -> String:
	var s := "%.1f" % x
	if s.ends_with(".0"):
		s = s.substr(0, s.length() - 2)
	return s.replace(".", ",")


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
	b.custom_minimum_size = Vector2(0, 44)
	var base := Color(0.36, 0.2, 0.12) if primary else Color(0.24, 0.17, 0.15)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = base.lightened(0.18) if state in ["hover", "focus"] else (base.darkened(0.2) if state == "pressed" else base)
		if state == "disabled":
			s.bg_color = base.darkened(0.45)
		s.set_corner_radius_all(4)
		s.border_color = GOLD if state in ["hover", "focus"] or primary else Color(1.0, 0.82, 0.45, 0.35)
		s.set_border_width_all(2)
		s.set_content_margin_all(8)
		b.add_theme_stylebox_override(state, s)
	b.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.6, 0.55, 0.5))
	return b
