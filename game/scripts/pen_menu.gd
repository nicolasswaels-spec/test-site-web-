extends ColorRect
## Interface de l'ENCLOS (près de la sphère, E / X) : les pen.slots places (3) ; un clic sur une place occupée
## retire l'animal ; un clic sur un de TES ANIMAUX le place dans la première place libre (le compagnon y est
## accepté : il cesse d'être compagnon). COFFRE : ce que les animaux ont produit (pets.gd), RÉCUPÉRER le met
## dans l'inventaire. Même interface que les autres menus du HUD (open(), next_page(), handle(), close_requested).

const UI = preload("res://scripts/ui.gd")
const AD = preload("res://scripts/adventure_data.gd")
const Pets = preload("res://scripts/pets.gd")
const Items = preload("res://scripts/items.gd")
const Jobs = preload("res://scripts/jobs.gd")

signal close_requested

const WOOD := Color(0.14, 0.11, 0.07)
const WOOD_LIGHT := Color(0.25, 0.2, 0.12)
const GOLD := Color(1.0, 0.82, 0.45)
const LEAF := Color(0.55, 0.95, 0.6)

var p
var place_btns: Array[Button] = []
var list_box: HFlowContainer
var chest_txt: RichTextLabel
var take_btn: Button
var close_btn: Button
var info: Label
var msg: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	material = UI.blur_material(Color(0.02, 0.04, 0.02, 0.7))
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var frame := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = WOOD
	st.set_corner_radius_all(8)
	st.border_color = Color(0.4, 0.3, 0.15)
	st.set_border_width_all(6)
	st.set_content_margin_all(28)
	frame.add_theme_stylebox_override("panel", st)
	cc.add_child(frame)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.custom_minimum_size = Vector2(1100, 0)
	frame.add_child(col)
	var title := Label.new()
	title.text = "◆  ENCLOS  ◆"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(title, 44, GOLD)
	col.add_child(title)
	info = _label("", 16, Color(0.85, 0.85, 0.75), true)
	col.add_child(info)
	var places := HBoxContainer.new()
	places.alignment = BoxContainer.ALIGNMENT_CENTER
	places.add_theme_constant_override("separation", 18)
	col.add_child(places)
	for i in int(AD.V["pen.slots"]):
		var b := _button("", 17)
		b.custom_minimum_size = Vector2(300, 170)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 110)
		var k := i
		b.pressed.connect(func(): _press_place(k))
		places.add_child(b)
		place_btns.append(b)
	col.add_child(_label("TES ANIMAUX (clic : le placer dans l'enclos)", 18, GOLD, false))
	list_box = HFlowContainer.new()
	list_box.add_theme_constant_override("h_separation", 10)
	list_box.add_theme_constant_override("v_separation", 10)
	col.add_child(list_box)
	col.add_child(_label("COFFRE", 18, GOLD, false))
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 16)
	col.add_child(crow)
	chest_txt = RichTextLabel.new()
	chest_txt.bbcode_enabled = true
	chest_txt.fit_content = true
	chest_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chest_txt.add_theme_font_size_override("normal_font_size", 17)
	chest_txt.add_theme_color_override("default_color", Color(0.9, 0.9, 0.85))
	crow.add_child(chest_txt)
	take_btn = _button("RÉCUPÉRER", 20, true)
	take_btn.custom_minimum_size = Vector2(240, 54)
	take_btn.pressed.connect(_take)
	crow.add_child(take_btn)
	msg = _label("", 16, LEAF, true)
	col.add_child(msg)
	close_btn = _button("FERMER", 20)
	close_btn.custom_minimum_size = Vector2(240, 50)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func(): close_requested.emit())
	col.add_child(close_btn)


func open(player) -> void:
	p = player
	visible = true
	msg.text = ""
	refresh()
	place_btns[0].call_deferred("grab_focus")


func next_page(_dir: int) -> void:
	pass


func handle(_ev: InputEvent) -> bool:
	return false


func refresh() -> void:
	info.text = "Les animaux placés ici produisent leurs ressources pendant que tu joues (AMI DES ANIMAUX niveau %d : chaque niveau au-delà de celui requis par l'espèce ajoute +%d %% de production)." % [Jobs.level("pet"), int(round(float(AD.V["jobs.pet.pen_bonus"]) * 100))]
	for i in place_btns.size():
		var b := place_btns[i]
		if i < Settings.pen.size():
			var pt := Pets.get_pet(Settings.pen[i])
			var d: Dictionary = AD.PETS[pt["sp"]]
			b.icon = load(Pets.icon(pt["sp"]))
			var left := maxf(0.0, Pets.prod_time(pt) - float(pt.get("t", 0.0)))
			b.text = "%s\nniveau %d\n%s × %s / %d s\nprochaine : %d s\n(clic : retirer)" % [Pets.display_name(pt), int(pt["lv"]),
				String.num(1.0 + Jobs.pen_bonus(pt["sp"]), 2).trim_suffix("0").trim_suffix(".0").replace(".", ","),
				String(Items.LIST[d["item"]]["name"]).to_lower(), int(round(Pets.prod_time(pt))), int(ceil(left))]
			b.modulate = Color.WHITE
		else:
			b.icon = null
			b.text = "PLACE LIBRE"
			b.modulate = Color(1, 1, 1, 0.6)
	for c in list_box.get_children():
		list_box.remove_child(c)
		c.queue_free()
	var n := 0
	for pt in Settings.pets:
		if Pets.in_pen(int(pt["id"])):
			continue
		n += 1
		var lock := "" if Jobs.can_pen(pt["sp"]) else "  (enclos : AMI DES ANIMAUX niv. %d)" % Jobs.pen_unlock(pt["sp"])
		var b := _button(" %s niv. %d%s%s" % [Pets.display_name(pt), int(pt["lv"]), "  ★" if Settings.companion == int(pt["id"]) else "", lock], 15)
		if lock != "":
			b.modulate = Color(1, 1, 1, 0.55)
		b.icon = load(Pets.icon(pt["sp"]))
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 40)
		b.custom_minimum_size = Vector2(0, 50)
		var id := int(pt["id"])
		b.pressed.connect(func(): _put(id))
		list_box.add_child(b)
	if n == 0:
		list_box.add_child(_label("Aucun animal disponible. Capture-en au filet (ARME 2) ; filets : table de création (BRICOLEUR).", 15, Color(0.7, 0.7, 0.65), false))
	var lines: Array[String] = []
	for k in Settings.pen_chest:
		if int(Settings.pen_chest[k]) > 0:
			var rare: bool = Items.LIST.get(k, {}).get("rare", false)
			lines.append("%s%d × %s%s" % ["[color=#ffd36a]" if rare else "", int(Settings.pen_chest[k]), String(Items.LIST.get(k, {}).get("name", k)).to_lower(), "[/color]" if rare else ""])
	chest_txt.text = "  ·  ".join(lines) if not lines.is_empty() else "[i]Vide pour l'instant.[/i]"
	take_btn.disabled = lines.is_empty()


func _press_place(i: int) -> void:
	if i >= Settings.pen.size():
		msg.text = "Choisis un de tes animaux ci-dessous."
		if list_box.get_child_count() > 0 and list_box.get_child(0) is Button:
			(list_box.get_child(0) as Button).grab_focus()
		return
	var pt := Pets.get_pet(Settings.pen[i])
	Pets.pen_take(Settings.pen[i])
	msg.text = "%s niveau %d retiré de l'enclos." % [Pets.display_name(pt), int(pt["lv"])]
	Sfx.play("equip", -4.0, 1.0)
	refresh()
	place_btns[i].call_deferred("grab_focus")


func _put(id: int) -> void:
	var was_comp := Settings.companion == id
	var spp := String(Pets.get_pet(id).get("sp", "moss"))
	if not Jobs.can_pen(spp):
		msg.text = "%s : il faut AMI DES ANIMAUX niveau %d pour le mettre dans l'enclos (tu es niveau %d)." % [Pets.species_name(spp), Jobs.pen_unlock(spp), Jobs.level("pet")]
		return
	if not Pets.pen_put(id):
		msg.text = "L'enclos est plein (%d places) : retire d'abord un animal." % int(AD.V["pen.slots"])
		return
	var pt := Pets.get_pet(id)
	msg.text = "%s niveau %d placé dans l'enclos.%s" % [Pets.display_name(pt), int(pt["lv"]), " Ce n'est plus ton compagnon." if was_comp else ""]
	if p:
		p.hp = minf(p.hp, p.max_hp())
	Sfx.play("equip", -4.0, 1.3)
	refresh()
	place_btns[mini(Settings.pen.size() - 1, place_btns.size() - 1)].call_deferred("grab_focus")


func _take() -> void:
	if p == null:
		return
	var got := Pets.take_chest(p)
	var parts: Array[String] = []
	for k in got:
		parts.append("+%d %s" % [int(got[k]), String(Items.LIST.get(k, {}).get("name", k)).to_lower()])
	msg.text = "  ".join(parts) + " · dans ton inventaire"
	Sfx.play("coin", -2.0, 1.1)
	refresh()
	close_btn.call_deferred("grab_focus")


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
	b.custom_minimum_size = Vector2(0, 48)
	var base := Color(0.2, 0.32, 0.14) if primary else WOOD_LIGHT
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = base.lightened(0.18) if state in ["hover", "focus"] else (base.darkened(0.2) if state == "pressed" else base)
		s.set_corner_radius_all(4)
		s.border_color = GOLD if state in ["hover", "focus"] or primary else Color(1.0, 0.82, 0.45, 0.35)
		s.set_border_width_all(2)
		s.set_content_margin_all(10)
		b.add_theme_stylebox_override(state, s)
	b.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	return b
