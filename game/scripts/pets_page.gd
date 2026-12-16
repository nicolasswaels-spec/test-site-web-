extends HBoxContainer
## Inventaire de l'aventure, onglet ANIMAUX : les animaux capturés (pets.slots places, 15), leur niveau et leur
## expérience ; ÉQUIPER EN COMPAGNON (il gagne l'expérience du joueur et donne son bonus) ; RELÂCHER
## (confirmation). Les animaux de l'enclos sont marqués (à retirer de l'enclos, près de la sphère).

const TextEntry = preload("res://scripts/text_entry.gd")
const AD = preload("res://scripts/adventure_data.gd")
const UI = preload("res://scripts/ui.gd")
const Pets = preload("res://scripts/pets.gd")

var p
var grid: GridContainer
var cells: Array[Button] = []
var sel := -1        # id de l'animal choisi
var d_icon: TextureRect
var d_name: Label
var d_lv: Label
var d_bar: ProgressBar
var d_xp: Label
var d_info: RichTextLabel
var d_comp: Button
var d_name_edit: LineEdit
var d_name_row: HBoxContainer
var d_free: Button
var count_lbl: Label


func _init() -> void:
	add_theme_constant_override("separation", 24)
	alignment = BoxContainer.ALIGNMENT_CENTER
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	add_child(left)
	count_lbl = _lbl(left, 20, Color(1.0, 0.85, 0.55))
	grid = GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	left.add_child(grid)
	for i in int(AD.V["pets.slots"]):
		var b := Button.new()
		b.custom_minimum_size = Vector2(128, 150)
		b.focus_mode = Control.FOCUS_ALL
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.expand_icon = true
		b.add_theme_font_size_override("font_size", 14)
		var k := i
		b.pressed.connect(func(): _pick(k))
		b.focus_entered.connect(func(): _pick(k))
		grid.add_child(b)
		cells.append(b)
	var hint := _lbl(left, 14, Color(0.7, 0.75, 0.85))
	hint.text = "Capture des animaux au filet (ARME 2). Enclos près de la sphère : ils y produisent leurs ressources."
	hint.custom_minimum_size = Vector2(690, 0)
	# fiche
	var pc := PanelContainer.new()
	var st := UI.box(Color(0.06, 0.05, 0.14, 0.9), 14, 18.0, 14.0)
	st.border_color = Color(1.0, 0.8, 0.42, 0.35)
	st.set_border_width_all(2)
	pc.add_theme_stylebox_override("panel", st)
	pc.custom_minimum_size = Vector2(470, 560)
	add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pc.add_child(v)
	d_icon = TextureRect.new()
	d_icon.custom_minimum_size = Vector2(170, 170)
	d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	v.add_child(d_icon)
	d_name = Label.new()
	d_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(d_name, 28)
	v.add_child(d_name)
	# nom : clavier (champ) ou AU HASARD (manette)
	d_name_row = HBoxContainer.new()
	d_name_row.add_theme_constant_override("separation", 8)
	v.add_child(d_name_row)
	d_name_edit = LineEdit.new()
	d_name_edit.placeholder_text = "Donne-lui un nom"
	d_name_edit.max_length = Pets.NAME_MAX
	d_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_name_edit.custom_minimum_size = Vector2(0, 44)
	d_name_edit.focus_mode = Control.FOCUS_NONE   # affichage : on renomme avec RENOMMER (clavier ou clavier à l'écran)
	d_name_edit.editable = false
	d_name_edit.add_theme_font_size_override("font_size", 18)
	d_name_edit.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_rename())
	d_name_row.add_child(d_name_edit)
	var ren := Button.new()
	ren.text = "RENOMMER"
	ren.custom_minimum_size = Vector2(150, 44)
	ren.pressed.connect(_rename)
	d_name_row.add_child(ren)
	var rnd := Button.new()
	rnd.text = "AU HASARD"
	rnd.theme_type_variation = "SecondaryButton"
	rnd.custom_minimum_size = Vector2(150, 44)
	rnd.pressed.connect(func():
		var pt := Pets.get_pet(sel)
		if pt.is_empty():
			return
		var n := Pets.random_name(String(pt.get("name", "")))
		d_name_edit.text = n
		_set_name(n, true))
	d_name_row.add_child(rnd)
	d_lv = _lbl(v, 19, Color(1.0, 0.9, 0.6))
	d_lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d_bar = ProgressBar.new()
	d_bar.show_percentage = false
	d_bar.custom_minimum_size = Vector2(0, 14)
	d_bar.add_theme_stylebox_override("background", UI.box(Color(0.12, 0.1, 0.2, 0.9), 6, 0.0, 0.0))
	d_bar.add_theme_stylebox_override("fill", UI.box(Color(0.35, 0.85, 0.6, 0.95), 6, 0.0, 0.0))
	v.add_child(d_bar)
	d_xp = _lbl(v, 14, Color(0.7, 0.8, 0.9))
	d_xp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d_info = RichTextLabel.new()
	d_info.bbcode_enabled = true
	d_info.fit_content = true
	d_info.custom_minimum_size = Vector2(0, 120)
	d_info.add_theme_font_size_override("normal_font_size", 16)
	d_info.add_theme_color_override("default_color", Color(0.88, 0.9, 0.95))
	v.add_child(d_info)
	d_comp = Button.new()
	d_comp.custom_minimum_size = Vector2(0, 54)
	d_comp.pressed.connect(_toggle_companion)
	v.add_child(d_comp)
	d_free = Button.new()
	d_free.text = "RELÂCHER"
	d_free.theme_type_variation = "SecondaryButton"
	d_free.custom_minimum_size = Vector2(0, 46)
	d_free.pressed.connect(_ask_release)
	v.add_child(d_free)


func _lbl(parent: Control, sz: int, c: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


func open(player) -> void:
	p = player
	if Pets.get_pet(sel).is_empty():
		sel = int(Settings.pets[0]["id"]) if not Settings.pets.is_empty() else -1
	refresh()


func focus_first() -> void:
	cells[0].call_deferred("grab_focus")


func refresh() -> void:
	count_lbl.text = "TES ANIMAUX  %d / %d" % [Settings.pets.size(), cells.size()]
	for i in cells.size():
		var b := cells[i]
		if i < Settings.pets.size():
			var pt: Dictionary = Settings.pets[i]
			b.icon = load(Pets.icon(pt["sp"]))
			var tag := ""
			if Settings.companion == int(pt["id"]):
				tag = "\n★ COMPAGNON"
			elif Pets.in_pen(int(pt["id"])):
				tag = "\nENCLOS"
			var nm := String(pt.get("name", "")).strip_edges()
			b.text = "%sniv. %d%s" % [(nm.left(11) + "\n") if nm != "" else "", int(pt["lv"]), tag]
			b.modulate = Color(1.15, 1.1, 0.95) if int(pt["id"]) == sel else Color.WHITE
		else:
			b.icon = null
			b.text = "libre"
			b.modulate = Color(1, 1, 1, 0.45)
	_detail()


func _pick(i: int) -> void:
	if i >= Settings.pets.size():
		return
	if sel == int(Settings.pets[i]["id"]):
		return
	sel = int(Settings.pets[i]["id"])
	refresh()


func _detail() -> void:
	var pt := Pets.get_pet(sel)
	var has := not pt.is_empty()
	for c in [d_icon, d_lv, d_bar, d_xp, d_comp, d_free, d_name_row]:
		c.visible = has
	if not has:
		d_name.text = "Aucun animal"
		d_info.text = "Fabrique un FILET à la table de création (près de la sphère), équipe-le en ARME 2 dans l'onglet PERSONNAGE, puis lance-le (tir) sur un chat mousse ou un faon lunaire."
		return
	var lv := int(pt["lv"])
	d_icon.texture = load(Pets.icon(pt["sp"]))
	d_name.text = Pets.display_name(pt)
	if not d_name_edit.has_focus():
		d_name_edit.text = String(pt.get("name", ""))
	d_lv.text = "%s · NIVEAU %d / %d" % [Pets.species_name(pt["sp"]), lv, Pets.max_level()]
	if lv >= Pets.max_level():
		d_bar.max_value = 1
		d_bar.value = 1
		d_xp.text = "Niveau maximum"
	else:
		d_bar.max_value = Pets.need(lv)
		d_bar.value = int(pt["xp"])
		d_xp.text = "Expérience %d / %d (équipé : autant que toi)" % [int(pt["xp"]), Pets.need(lv)]
	var d: Dictionary = AD.PETS[pt["sp"]]
	var Items = load("res://scripts/items.gd")
	var t := "[color=#ffd98a]COMPAGNON[/color] : %s\n" % (Pets.bonus_text(pt) if lv > 1 or pt["sp"] == "fawn" or (pt["sp"] == "bramble" and Pets.bramble_pts(lv) > 0) else "aucun bonus au niveau 1 (%s au niveau 2)" % Pets.bonus_text(pt, 2))
	t += "[color=#ffd98a]ENCLOS[/color] : 1 %s toutes les %d s, rare : %s (%s %%)" % [String(Items.LIST[d["item"]]["name"]).to_lower(), int(round(Pets.prod_time(pt))),
		String(Items.LIST[d["rare"]]["name"]).to_lower(), String.num(Pets.rare_chance(pt) * 100.0, 2)]
	if Pets.in_pen(sel):
		t += "\n[color=#8cf0b0]Dans l'enclos : retire-le de l'enclos (près de la sphère) pour l'équiper.[/color]"
	d_info.text = t
	var is_comp := Settings.companion == sel
	d_comp.text = "RETIRER LE COMPAGNON" if is_comp else "ÉQUIPER EN COMPAGNON"
	d_comp.disabled = Pets.in_pen(sel)


## Nom propre : saisie au clavier ou au clavier à l'écran (manette), « au hasard » possible (Y).
func _rename() -> void:
	var pt := Pets.get_pet(sel)
	if pt.is_empty():
		return
	var back := get_viewport().gui_get_focus_owner()
	var id := sel
	TextEntry.open(self, "NOM DE L'ANIMAL", String(pt.get("name", "")), Pets.NAME_MAX, func(t: String):
		if Pets.get_pet(id).is_empty():
			return
		sel = id
		d_name_edit.text = t
		_set_name(t, true)
		if is_instance_valid(back) and back.is_visible_in_tree():
			back.grab_focus(), func():
			if is_instance_valid(back) and back.is_visible_in_tree():
				back.grab_focus(), func(): return Pets.random_name(String(Pets.get_pet(id).get("name", ""))))


func _set_name(t: String, sound: bool) -> void:
	if Pets.get_pet(sel).is_empty():
		return
	Pets.rename(sel, t)
	d_name.text = Pets.display_name(Pets.get_pet(sel))
	if sound:
		Sfx.play("equip", -6.0, 1.4)
		refresh()


func _toggle_companion() -> void:
	if Settings.companion == sel:
		Pets.set_companion(-1)
	elif not Pets.set_companion(sel):
		return
	Sfx.play("equip", -4.0, 1.2)
	if p:   # PV maximum du chat mousse : les PV actuels restent sous le maximum
		p.hp = minf(p.hp, p.max_hp())
	refresh()


func _ask_release() -> void:
	var pt := Pets.get_pet(sel)
	if pt.is_empty() or p == null:
		return
	var id := sel
	p.hud.confirm("RELÂCHER", "Relâcher %s (%s niveau %d) ?\nIl retourne à la forêt : tu le perds définitivement." % [Pets.display_name(pt), Pets.species_name(pt["sp"]).to_lower(), int(pt["lv"])], func():
		Pets.release(id)
		sel = int(Settings.pets[0]["id"]) if not Settings.pets.is_empty() else -1
		p.hp = minf(p.hp, p.max_hp())
		refresh())
