extends ColorRect
## Menu PAUSE de l'aventure, dans le style de l'inventaire (titre et onglets peints, boutons bois sculpté) :
##  - QUÊTES : la quête principale et les quêtes secondaires acceptées (en cours), puis les ARCHIVES (quêtes
##    terminées). Un clic sur une quête affiche sa fiche (objectifs, récompenses) et SUIVRE / NE PLUS SUIVRE :
##    les quêtes suivies s'affichent dans le panneau de suivi à droite de l'écran (quest.gd, quest_log.gd).
##  - OPTIONS : SON (volumes général, musique, armes, créatures, interface : audio_prefs.gd, enregistrés dans
##    user://options.cfg) puis les boutons d'avant (TEST, MENU PRINCIPAL) ; REPRENDRE est toujours en bas.
## LB / RB (ou clic) : onglet. Échap / B / Start : reprendre (hud.gd). Interface attendue par hud.gd :
## visible, meta « first » (bouton à focaliser), next_page().

const UI = preload("res://scripts/ui.gd")
const AD = preload("res://scripts/adventure_data.gd")
const Prog = preload("res://scripts/progression.gd")
const QL = preload("res://scripts/quest_log.gd")
const AudioPrefs = preload("res://scripts/audio_prefs.gd")
const Items = preload("res://scripts/items.gd")

const TABS := ["QUÊTES", "COMMANDES", "OPTIONS"]
const TAB_IMG := ["quests", "controls", "options"]
const GOLD := Color(1.0, 0.85, 0.5)
const SIDE_C := Color(0.7, 1.0, 0.75)

var hud
var buttons: Array = []     # [texte, Callable] des OPTIONS
var page := 0
var tab_btns: Array[Button] = []
var quest_page: Control
var opt_page: Control
var ctl_page: Control
var list_box: VBoxContainer
var d_title: Label
var d_kind: Label
var d_body: RichTextLabel
var track_btn: Button
var guide_btn: Button
var resume_btn: Button
var sel := "main"


func _init(h, opts: Array) -> void:
	hud = h
	buttons = opts


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	material = UI.blur_material(Color(0.04, 0.03, 0.11, 0.7))
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = UI.painted_theme()
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	cc.add_child(col)
	var title := TextureRect.new()
	var tpath := "res://assets/ui/inv/title_pause.png"
	if ResourceLoader.exists(tpath):
		title.texture = load(tpath)
		title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		title.custom_minimum_size = Vector2(440, 120)
		col.add_child(title)
	else:
		var tl := Label.new()
		tl.text = "PAUSE"
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UI.style_title(tl, 64)
		col.add_child(tl)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 16)
	col.add_child(tabs)
	for i in TABS.size():
		var tb := Button.new()
		tb.toggle_mode = true
		tb.focus_mode = Control.FOCUS_NONE
		tb.custom_minimum_size = Vector2(230, 58)
		var ip := "res://assets/ui/inv/tab_%s.png" % TAB_IMG[i]
		if ResourceLoader.exists(ip):
			tb.flat = true
			var tt := TextureRect.new()
			tt.texture = load(ip)
			tt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			tt.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tb.add_child(tt)
		else:
			tb.text = TABS[i]
		var k := i
		tb.pressed.connect(func(): _show_page(k))
		tabs.add_child(tb)
		tab_btns.append(tb)
	# --- QUÊTES : liste à gauche, fiche à droite
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.05, 0.14, 0.78), 16, 20.0, 18.0))
	frame.custom_minimum_size = Vector2(1240, 520)
	col.add_child(frame)
	var holder := Control.new()
	frame.add_child(holder)
	quest_page = HBoxContainer.new()
	quest_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quest_page.add_theme_constant_override("separation", 22)
	holder.add_child(quest_page)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(440, 0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	quest_page.add_child(sc)
	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 8)
	sc.add_child(list_box)
	var sep := VSeparator.new()
	quest_page.add_child(sep)
	var det := VBoxContainer.new()
	det.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	det.add_theme_constant_override("separation", 10)
	quest_page.add_child(det)
	d_kind = _label(det, 16, Color(0.75, 0.75, 0.9))
	d_title = _label(det, 30, GOLD)
	UI.style_title(d_title, 30, GOLD)
	d_body = RichTextLabel.new()
	d_body.bbcode_enabled = true
	d_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d_body.add_theme_font_size_override("normal_font_size", 19)
	d_body.add_theme_font_size_override("bold_font_size", 19)
	d_body.add_theme_color_override("default_color", Color(0.9, 0.92, 1.0))
	det.add_child(d_body)
	track_btn = Button.new()
	track_btn.custom_minimum_size = Vector2(300, 56)
	track_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	track_btn.add_theme_font_size_override("font_size", 20)
	track_btn.pressed.connect(_toggle_track)
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_END
	brow.add_theme_constant_override("separation", 12)
	det.add_child(brow)
	guide_btn = Button.new()   # SUIVI + : chemin doré jusqu'à l'objectif (une seule quête à la fois)
	guide_btn.custom_minimum_size = Vector2(300, 56)
	guide_btn.add_theme_font_size_override("font_size", 20)
	guide_btn.pressed.connect(_toggle_guide)
	brow.add_child(guide_btn)
	track_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	brow.add_child(track_btn)
	# --- COMMANDES : manette et clavier / souris
	ctl_page = _build_controls()
	holder.add_child(ctl_page)
	# --- OPTIONS : les boutons d'avant
	opt_page = VBoxContainer.new()
	opt_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	opt_page.alignment = BoxContainer.ALIGNMENT_CENTER
	opt_page.add_theme_constant_override("separation", 16)
	holder.add_child(opt_page)
	_build_audio(opt_page)
	for i in buttons.size():
		var b := Button.new()
		b.text = String(buttons[i][0])
		b.custom_minimum_size = Vector2(420, 62)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(buttons[i][1])
		opt_page.add_child(b)
	# --- REPRENDRE, toujours en bas
	resume_btn = Button.new()
	resume_btn.text = "REPRENDRE"
	resume_btn.custom_minimum_size = Vector2(320, 58)
	resume_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	resume_btn.add_theme_font_size_override("font_size", 24)
	resume_btn.pressed.connect(func(): hud.set_paused(false))
	col.add_child(resume_btn)
	set_meta("first", resume_btn)
	visibility_changed.connect(func():
		if visible:
			_show_page(page))


func _player():
	if hud == null:
		return null
	if hud.player:
		return hud.player
	if hud.main and not hud.main.players.is_empty():
		return hud.main.players[0]
	return null


func next_page(dir: int) -> void:
	_show_page(posmod(page + dir, TABS.size()))


func _show_page(k: int) -> void:
	page = k
	for i in tab_btns.size():
		tab_btns[i].button_pressed = i == k
		tab_btns[i].modulate = Color(1.12, 1.1, 1.05) if i == k else Color(0.5, 0.5, 0.6)
		tab_btns[i].pivot_offset = tab_btns[i].custom_minimum_size * 0.5
		tab_btns[i].scale = Vector2.ONE * (1.06 if i == k else 0.96)
	quest_page.visible = k == 0
	ctl_page.visible = k == 1
	opt_page.visible = k == 2
	if k == 0:
		_fill_list()
		_fill_detail()
	elif k == 1:
		resume_btn.call_deferred("grab_focus")
	else:
		var first: Control = opt_page.get_meta("first_focus", resume_btn)   # premier curseur de volume
		first.call_deferred("grab_focus")


# ------------------------------------------------------------------ COMMANDES

## [action, manette, clavier / souris] ; une ligne « # TITRE » ouvre une section. Dans les touches,
## « · » sépare deux touches possibles (une pastille chacune).
const CONTROLS := [
	["# EXPLORATION"],
	["Se déplacer", "Stick gauche", "Z Q S D · Flèches"],
	["Regarder", "Stick droit", "Souris"],
	["Sauter", "A", "Espace"],
	["Courir", "Clic stick gauche", "Maj"],
	["Tirer / lancer le filet", "RT", "Clic gauche"],
	["Viser", "LT", "Clic droit"],
	["Recharger (maintenir : munitions)", "X", "R"],
	["Interagir : parler, récolter, ouvrir", "X", "E"],
	["Pistolet ↔ filet", "Y · LB · RB", "1 · 2"],
	["Potion rapide", "Croix ▶", "H"],
	["Carte", "Croix ▲", "M"],
	["Inventaire", "Vue", "I · Tab"],
	["Pause", "Menu", "Échap"],
	["# MENUS"],
	["Naviguer", "Croix · Stick gauche", "Flèches · Souris"],
	["Valider / retour", "A · B", "Entrée · Échap"],
	["Onglet précédent / suivant", "LB · RB", "Clic sur l'onglet"],
	["# CARTE"],
	["Poser / enlever un repère", "A", "Clic gauche"],
	["Enlever le repère", "X", "Clic droit"],
	["Déplacer le curseur", "Stick gauche", "Souris"],
	["Zoom", "LB · RB", "Molette"],
	["Filtre : choisir / afficher", "Croix ◀ ▶ · Y", "Clic"],
	["# DÉFENSE DE LA SPHÈRE"],
	["Mode construction", "B", "4"],
	["Poser mur / sol / rampe", "RT · LT · RB", "F1 · F2 · F3"],
	["Changer de pièce", "Croix ◀", "F"],
	["Réparer", "Croix ▼", "G"],
	["Améliorer", "Croix ▲", "T"],
	["Éditer une pièce", "Croix ▶", "X"],
	["Barbelés", "Clic stick droit", "B"],
	["Changer de matériau", "—", "V"],
	["Compétence (boule de feu)", "Croix ◀", "C"],
]
## Boutons de face de la manette (couleurs Xbox).
const PAD_COLORS := {"A": Color(0.35, 0.75, 0.25), "B": Color(0.85, 0.25, 0.2), "X": Color(0.2, 0.45, 0.9), "Y": Color(0.95, 0.75, 0.15)}


func _build_controls() -> Control:
	# deux tableaux côte à côte (tout tient sans défiler, même à la manette)
	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.add_theme_constant_override("separation", 30)
	var cut := 0
	for i in CONTROLS.size():
		if String(CONTROLS[i][0]) == "# CARTE":
			cut = i
	hb.add_child(_ctl_table(CONTROLS.slice(0, cut)))
	hb.add_child(VSeparator.new())
	hb.add_child(_ctl_table(CONTROLS.slice(cut)))
	return hb


func _ctl_table(rows: Array) -> Control:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 2)
	grid.add_child(Control.new())
	grid.add_child(_ctl_head("ctl_pad", "MANETTE"))
	grid.add_child(_ctl_head("ctl_kbm", "CLAVIER / SOURIS"))
	for row in rows:
		if String(row[0]).begins_with("# "):
			var t := _tl(17, SIDE_C, String(row[0]).substr(2))
			t.custom_minimum_size = Vector2(0, 26)
			t.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			grid.add_child(t)
			grid.add_child(Control.new())
			grid.add_child(Control.new())
			continue
		var a := _tl(15, Color(0.92, 0.92, 1.0), String(row[0]))
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(a)
		grid.add_child(_caps(String(row[1]), true))
		grid.add_child(_caps(String(row[2]), false))
	return grid


func _ctl_head(icon: String, t: String) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var tr := TextureRect.new()
	tr.texture = UI.texture("res://assets/ui/inv/%s.png" % icon)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(36, 36)
	hb.add_child(tr)
	var l := _tl(14, GOLD, t)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(l)
	return hb


## Une pastille par touche : boutons A B X Y ronds et colorés, les autres en touche de clavier.
func _caps(keys: String, pad: bool) -> Control:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	for k in keys.split(" · "):
		var l := Label.new()
		l.text = k
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 13)
		var sb := StyleBoxFlat.new()
		var face: bool = pad and PAD_COLORS.has(k)
		if face:
			sb.bg_color = PAD_COLORS[k]
			sb.set_corner_radius_all(11)
			l.custom_minimum_size = Vector2(22, 22)
			l.add_theme_color_override("font_color", Color.WHITE)
		elif k == "—":
			l.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
			hb.add_child(l)
			continue
		else:
			sb.bg_color = Color(0.16, 0.12, 0.2) if pad else Color(0.22, 0.17, 0.12)
			sb.border_color = Color(0.45, 0.85, 0.85, 0.7) if pad else Color(0.85, 0.68, 0.38, 0.8)
			sb.set_border_width_all(1)
			sb.border_width_bottom = 3
			sb.set_corner_radius_all(10 if pad else 5)
			sb.content_margin_left = 7
			sb.content_margin_right = 7
			l.custom_minimum_size = Vector2(22, 22)
			l.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
		l.add_theme_stylebox_override("normal", sb)
		hb.add_child(l)
	return hb


# ------------------------------------------------------------------ QUÊTES

func _fill_list() -> void:
	for c in list_box.get_children():
		list_box.remove_child(c)
		c.queue_free()
	_section("EN COURS")
	_entry("main", "Chapitre 1 · Une stèle, une forêt", "QUÊTE PRINCIPALE", false)
	for e in QL.side_list(false):
		_entry(e["id"], QL._cap(String(e["name"])), "quête secondaire" + ("  ·  à valider" if e["state"] == "done" else ""), false)
	var arch := QL.side_list(true)
	_section("ARCHIVES  (%d)" % arch.size())
	if arch.is_empty():
		_label(list_box, 16, Color(0.6, 0.6, 0.7)).text = "Aucune quête terminée pour l'instant."
	for e in arch:
		_entry(e["id"], QL._cap(String(e["name"])), "terminée", true)
	if sel != "main" and Prog.side_state(sel) == "":
		sel = "main"


func _section(t: String) -> void:
	var l := _label(list_box, 18, GOLD)
	l.text = t


func _entry(id: String, name: String, sub: String, archived: bool) -> void:
	var b := Button.new()
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.text = "%s %s\n      %s" % ["✦" if (not archived and Settings.quest_guide == id) else ("◉" if (not archived and QL.tracked(id)) else ("✔" if archived else "○")), name, sub + ("  ·  SUIVI +" if Settings.quest_guide == id and not archived else "")]
	b.custom_minimum_size = Vector2(420, 66)
	b.add_theme_font_size_override("font_size", 17)
	b.modulate = Color(0.75, 0.75, 0.8) if archived else Color.WHITE
	if id == sel:
		b.modulate = Color(1.15, 1.12, 1.0)
	b.pressed.connect(func():
		sel = id
		_fill_list()
		_fill_detail()
		track_btn.call_deferred("grab_focus"))
	b.focus_entered.connect(func():
		if sel != id:
			sel = id
			_fill_detail())
	list_box.add_child(b)


func _fill_detail() -> void:
	var p = _player()
	if sel == "main":
		d_kind.text = "QUÊTE PRINCIPALE"
		d_title.text = "Une stèle, une forêt"
		var q = hud.main.get("quest") if hud and hud.main else null
		var t: String = q.tr_step.text if q and q.tr_step else ""
		d_body.text = "[color=#ffd98a]Chapitre 1[/color]\n\n" + (t if t != "" else "[i]Rien à faire pour l'instant.[/i]")
		track_btn.visible = true
	else:
		var d := Prog.side_def(sel)
		var st := Prog.side_state(sel)
		d_kind.text = "QUÊTE SECONDAIRE  ·  " + ("TERMINÉE" if st == "claimed" else ("À VALIDER" if st == "done" else "EN COURS"))
		d_title.text = QL._cap(String(d.get("name", "")))
		var giver := "le Ronceux au cœur" if String(d.get("giver", "sphère")) == "ronceux" else "la sphère"
		var rew := []
		if int(d.get("rep", 0)) > 0:
			rew.append("+%d réputation" % int(d["rep"]))
		if int(d.get("xp", 0)) > 0:
			rew.append("+%d XP" % int(d["xp"]))
		for rw in d.get("rewards", []):
			rew.append("%s ×%d" % [String(Items.LIST.get(rw[0], {}).get("name", rw[0])), int(rw[1])])
		d_body.text = "%s\n\n[color=#9dffa8]%s[/color]\n\n[color=#ffd36a]Récompenses : %s[/color]\n[color=#a0a0c0]Donnée par %s.[/color]" % [
			String(d.get("desc", "")), QL.side_text(sel, p), " · ".join(rew), giver]
		track_btn.visible = st != "claimed"
	track_btn.text = "NE PLUS SUIVRE" if QL.tracked(sel) else "SUIVRE"
	guide_btn.visible = sel != "main" and Prog.side_state(sel) in ["active", "done"]
	guide_btn.text = "✦ ARRÊTER LE SUIVI +" if Settings.quest_guide == sel else "✦ SUIVI +  (chemin)"
	guide_btn.tooltip_text = "Un chemin doré mène à l'objectif en cours de cette quête (une seule à la fois)."


func _toggle_guide() -> void:
	if Settings.quest_guide == sel:
		Settings.quest_guide = ""
	else:
		Settings.quest_guide = sel
		QL.set_tracked(sel, true)   # suivie à l'écran aussi
	Sfx.play("equip", -4.0, 1.35)
	_fill_list()
	_fill_detail()
	guide_btn.call_deferred("grab_focus")


func _toggle_track() -> void:
	QL.set_tracked(sel, not QL.tracked(sel))
	Sfx.play("equip", -4.0, 1.2)
	_fill_list()
	_fill_detail()
	var q = hud.main.get("quest") if hud and hud.main else null
	if q and q.has_method("_refresh_text"):
		q._refresh_text()


func _tl(size: int, c: Color, t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	return l


func _label(parent: Control, size: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


## Curseurs de volume (manette : haut / bas pour choisir, gauche / droite pour régler).
func _build_audio(parent: Control) -> void:
	var t := Label.new()
	t.text = "SON"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 26)
	t.add_theme_color_override("font_color", GOLD)
	parent.add_child(t)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 10)
	parent.add_child(grid)
	for b in AudioPrefs.BUSES:
		var bname: String = b[0]
		var l := Label.new()
		l.text = String(b[1])
		l.custom_minimum_size = Vector2(260, 0)
		l.add_theme_font_size_override("font_size", 20)
		grid.add_child(l)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.custom_minimum_size = Vector2(320, 32)
		sl.focus_mode = Control.FOCUS_ALL
		sl.value = AudioPrefs.get_vol(bname)
		grid.add_child(sl)
		if not parent.has_meta("first_focus"):
			parent.set_meta("first_focus", sl)
		var pc := Label.new()
		pc.custom_minimum_size = Vector2(70, 0)
		pc.add_theme_font_size_override("font_size", 20)
		pc.text = "%d %%" % roundi(sl.value * 100.0)
		grid.add_child(pc)
		sl.value_changed.connect(func(v: float):
			AudioPrefs.set_vol(bname, v)
			pc.text = "%d %%" % roundi(v * 100.0)
			if bname != "Musique":
				Sfx.play({"Interface": "coin", "Monde": "groan", "Armes": "hit"}.get(bname, "hit"), -6.0, 1.0, bname if bname != "Master" else "Armes"))
	# Choix du son du pistolet : chaque cran rejoue le tir pour comparer les candidats.
	var pl := Label.new()
	pl.text = "SON DU PISTOLET"
	pl.add_theme_font_size_override("font_size", 20)
	pl.add_theme_color_override("font_color", GOLD)
	grid.add_child(pl)
	var ps := HSlider.new()
	ps.min_value = 0
	ps.max_value = Sfx.PISTOL_CANDIDATES
	ps.step = 1
	ps.tick_count = Sfx.PISTOL_CANDIDATES + 1
	ps.ticks_on_borders = true
	ps.custom_minimum_size = Vector2(320, 32)
	ps.focus_mode = Control.FOCUS_ALL
	ps.value = Sfx.pistol
	grid.add_child(ps)
	var pv := Label.new()
	pv.custom_minimum_size = Vector2(70, 0)
	pv.add_theme_font_size_override("font_size", 20)
	var ptxt := func(n: int) -> String: return "ANCIEN" if n == 0 else "N° %d" % n
	pv.text = ptxt.call(int(ps.value))
	grid.add_child(pv)
	ps.value_changed.connect(func(v: float):
		Sfx.set_pistol(int(v))
		AudioPrefs.set_pistol(int(v))
		pv.text = ptxt.call(int(v))
		Sfx.play("shot", -3.0))
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 16)
	parent.add_child(sp)
