extends ColorRect
## Page de DIALOGUE avec le RONCEUX AU CŒUR (npc_ronceux.gd, E / X : DISCUTER). Le Ronceux parle (portrait, nom,
## texte qui s'écrit) ; SUITE ▸ passe à la page suivante ; la dernière page propose des choix. Textes : classeur,
## onglet Quêtes, clés rc.say_* (pages séparées par « | »). Déroulé : ronceux_quest.gd.
##  - pas encore acceptée : présentation, puis VOLONTIERS (accepte) / UN RONCEUX RESTE UN RONCEUX (ferme ; on peut
##    lui reparler, il redit la même chose) ;
##  - étape 1 : sans cœur de ronce, il attend ; avec, DONNER LE CŒUR DE RONCE -> cœur de ronceux apaisé ;
##  - étape 2 : il indique le Grand Roncier ; terminée : il remercie.
## Même interface que les autres menus du HUD (open(), next_page(), handle(), close_requested).

const UI = preload("res://scripts/ui.gd")
const AD = preload("res://scripts/adventure_data.gd")
const RQ = preload("res://scripts/ronceux_quest.gd")
const Items = preload("res://scripts/items.gd")

signal close_requested

const BARK := Color(0.07, 0.11, 0.07)
const GOLD := Color(1.0, 0.82, 0.45)
const LEAF := Color(0.6, 1.0, 0.65)

var p
var npc: Node3D
var name_lbl: Label
var text: RichTextLabel
var btn_row: HBoxContainer
var pages: Array = []
var page := 0
var choices: Array = []      # [[texte, Callable], ...] sur la dernière page
var _tw: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	material = UI.blur_material(Color(0.01, 0.03, 0.01, 0.55))
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var box := MarginContainer.new()
	box.anchor_left = 0.5
	box.anchor_right = 0.5
	box.anchor_top = 1.0
	box.anchor_bottom = 1.0
	box.offset_left = -640
	box.offset_right = 640
	box.offset_top = -380
	box.offset_bottom = -40
	add_child(box)
	var frame := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = BARK
	st.set_corner_radius_all(10)
	st.border_color = Color(0.35, 0.55, 0.3)
	st.set_border_width_all(5)
	st.set_content_margin_all(24)
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 18
	frame.add_theme_stylebox_override("panel", st)
	box.add_child(frame)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	frame.add_child(row)
	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(250, 250)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var tex := "res://assets/ui/bestiary/bramble.png"
	if ResourceLoader.exists(tex):
		portrait.texture = load(tex)
	portrait.modulate = Color(String(AD.V["rc.npc_color"])).lerp(Color.WHITE, 0.35)
	row.add_child(portrait)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12)
	row.add_child(col)
	name_lbl = Label.new()
	UI.style_title(name_lbl, 34, LEAF)
	col.add_child(name_lbl)
	text = RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = false
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text.custom_minimum_size = Vector2(0, 150)
	text.add_theme_font_size_override("normal_font_size", 24)
	text.add_theme_font_size_override("bold_font_size", 24)
	text.add_theme_color_override("default_color", Color(0.95, 0.95, 0.88))
	col.add_child(text)
	btn_row = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 14)
	col.add_child(btn_row)


func open(player) -> void:
	p = player
	visible = true
	name_lbl.text = String(AD.V["rc.npc_name"])
	_start()


func next_page(_dir: int) -> void:
	pass


func handle(_ev: InputEvent) -> bool:
	return false


## Dialogue selon l'avancement de la quête.
func _start() -> void:
	match RQ.step():
		0:
			_say(RQ.pages("rc.say_intro"), [[String(AD.V["rc.opt_yes"]), _accept], [String(AD.V["rc.opt_no"]), _close]])
		1:
			if Items.count(p, RQ.HEART) > 0:
				_say(RQ.pages("rc.say_has"), [["DONNER LE CŒUR DE RONCE", _ask_give], ["PAS ENCORE", _close]])
			else:
				_say(RQ.pages("rc.say_wait"), [["AU REVOIR", _close]])
		2:
			_say(RQ.pages("rc.say_go"), [["AU REVOIR", _close]])
		_:
			_say(RQ.pages("rc.say_done"), [["AU REVOIR", _close]])


func _say(pg: Array, ch: Array) -> void:
	pages = pg
	choices = ch
	page = 0
	_show()


func _show() -> void:
	text.text = _fmt(String(pages[page]))
	text.visible_ratio = 0.0
	if _tw:
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(text, "visible_ratio", 1.0, clampf(text.get_parsed_text().length() / 70.0, 0.3, 2.2))
	for c in btn_row.get_children():
		btn_row.remove_child(c)
		c.queue_free()
	var btns: Array[Button] = []
	if page < pages.size() - 1:
		btns.append(_button("SUITE  ▸", true))
		btns[0].pressed.connect(_next)
	else:
		for i in choices.size():
			var b := _button(String(choices[i][0]), i == 0)
			b.pressed.connect(choices[i][1])
			btns.append(b)
	for b in btns:
		btn_row.add_child(b)
	_focus.call_deferred(btns[0])


func _focus(b: Button) -> void:
	if is_instance_valid(b) and b.is_inside_tree() and visible:
		b.grab_focus()


## Mots en MAJUSCULES (objets, lieux) mis en valeur.
func _fmt(t: String) -> String:
	var re := RegEx.new()
	re.compile("\\b([A-ZÀ-ÖØ-Þ][A-ZÀ-ÖØ-Þ' ]{3,}[A-ZÀ-ÖØ-Þ])\\b")
	return re.sub(t, "[color=#9dffa8]$1[/color]", true)


func _next() -> void:
	# un appui pendant que le texte s'écrit l'affiche en entier
	if text.visible_ratio < 1.0:
		if _tw:
			_tw.kill()
		text.visible_ratio = 1.0
		return
	page = mini(page + 1, pages.size() - 1)
	_show()


func _accept() -> void:
	if not RQ.accept(p):
		_close()
		return
	Sfx.play("coin", -2.0, 1.2)
	_save()
	var d: Dictionary = load("res://scripts/progression.gd").side_def(RQ.ID)
	_say(RQ.pages("rc.say_accept") + ["[b]Quête acceptée : %s[/b]\n%s" % [String(d.get("name", "")), String(d.get("goal", ""))]], [["EN ROUTE", _close]])


func _ask_give() -> void:
	if p and p.hud:
		p.hud.confirm("DONNER LE CŒUR DE RONCE", "Le Ronceux garde ton cœur de ronce (ressource rare) et te rend un cœur de ronceux apaisé.", _give)
	else:
		_give()


func _give() -> void:
	if not RQ.give_heart(p):
		_start()
		return
	Sfx.play("coin", 0.0, 0.9)
	if p and p.hud:
		p.hud.loot_toast(RQ.CALM, 1, "QUÊTE")
	_save()
	_say(RQ.pages("rc.say_give"), [["EN ROUTE", _close]])


func _close() -> void:
	close_requested.emit()


func _save() -> void:
	if p and p.get("main") and p.main.has_method("save_now"):
		p.main.save_now()


func _button(t: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", 20)
	b.custom_minimum_size = Vector2(180, 52)
	var base := Color(0.18, 0.34, 0.16) if primary else Color(0.16, 0.18, 0.13)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = base.lightened(0.18) if state in ["hover", "focus"] else (base.darkened(0.2) if state == "pressed" else base)
		s.set_corner_radius_all(5)
		s.border_color = GOLD if state in ["hover", "focus"] else Color(0.6, 0.9, 0.55, 0.4)
		s.set_border_width_all(2)
		s.set_content_margin_all(12)
		b.add_theme_stylebox_override(state, s)
	b.add_theme_color_override("font_color", Color(1.0, 0.97, 0.88))
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	return b
