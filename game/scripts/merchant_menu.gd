extends ColorRect
## Interface du MARCHAND (étal près de la sphère, E / X) : onglets VENDRE (tout ce que tu possèdes, sauf objets
## de quête) et ACHETER (ressources du jeu, débloquées avec ton niveau). Un clic sur un objet le sélectionne ;
## quantité (−, +, ×10, MAX), puis VENDRE / ACHETER (confirmation). Logique et prix : shop.gd (classeur, onglet
## « Marchand »). Même interface que les autres menus du HUD (open(), next_page(), handle(), close_requested).

const UI = preload("res://scripts/ui.gd")
const AD = preload("res://scripts/adventure_data.gd")
const Items = preload("res://scripts/items.gd")
const Shop = preload("res://scripts/shop.gd")
const Prog = preload("res://scripts/progression.gd")

signal close_requested

const WOOD := Color(0.14, 0.11, 0.07)
const WOOD_LIGHT := Color(0.25, 0.2, 0.12)
const GOLD := Color(1.0, 0.82, 0.45)
const LEAF := Color(0.55, 0.95, 0.6)
const RED := Color(1.0, 0.55, 0.5)

var p
var mode := "sell"          # sell / buy
var sel := ""
var qty := 1
var tab_sell: Button
var tab_buy: Button
var coins_lbl: Label
var grid: GridContainer
var d_icon: TextureRect
var d_name: Label
var d_info: Label
var qty_lbl: Label
var act_btn: Button
var msg: Label
var close_btn: Button
var item_btns := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	material = UI.blur_material(Color(0.03, 0.03, 0.02, 0.7))
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var frame := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = WOOD
	st.set_corner_radius_all(8)
	st.border_color = Color(0.55, 0.42, 0.18)
	st.set_border_width_all(6)
	st.set_content_margin_all(24)
	frame.add_theme_stylebox_override("panel", st)
	cc.add_child(frame)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.custom_minimum_size = Vector2(1240, 0)
	frame.add_child(col)
	var title := Label.new()
	title.text = "◆  MARCHAND  ◆"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(title, 44, GOLD)
	col.add_child(title)
	# onglets + bourse
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	col.add_child(top)
	tab_sell = _button("VENDRE", 20)
	tab_sell.custom_minimum_size = Vector2(200, 46)
	tab_sell.pressed.connect(func(): _set_mode("sell"))
	top.add_child(tab_sell)
	tab_buy = _button("ACHETER", 20)
	tab_buy.custom_minimum_size = Vector2(200, 46)
	tab_buy.pressed.connect(func(): _set_mode("buy"))
	top.add_child(tab_buy)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var ci := TextureRect.new()
	ci.texture = _tex(Items.LIST[Shop.MONEY]["icon"])
	ci.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ci.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ci.custom_minimum_size = Vector2(44, 44)
	top.add_child(ci)
	coins_lbl = _label("", 26, GOLD, false)
	coins_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	top.add_child(coins_lbl)
	# liste + détail
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	col.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(820, 470)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	var det := VBoxContainer.new()
	det.custom_minimum_size = Vector2(380, 0)
	det.add_theme_constant_override("separation", 10)
	body.add_child(det)
	d_icon = TextureRect.new()
	d_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	d_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	d_icon.custom_minimum_size = Vector2(0, 120)
	det.add_child(d_icon)
	d_name = _label("", 22, GOLD, true)
	det.add_child(d_name)
	d_info = _label("", 16, Color(0.88, 0.88, 0.8), true)
	det.add_child(d_info)
	var qrow := HBoxContainer.new()
	qrow.alignment = BoxContainer.ALIGNMENT_CENTER
	qrow.add_theme_constant_override("separation", 6)
	det.add_child(qrow)
	for t in ["−", "+", "×10", "MAX"]:
		var b := _button(t, 18)
		b.custom_minimum_size = Vector2(64, 44)
		var tt: String = t
		b.pressed.connect(func(): _qty(tt))
		qrow.add_child(b)
	qty_lbl = _label("", 20, Color.WHITE, true)
	det.add_child(qty_lbl)
	act_btn = _button("", 22, true)
	act_btn.custom_minimum_size = Vector2(0, 56)
	act_btn.pressed.connect(_act)
	det.add_child(act_btn)
	msg = _label("", 16, LEAF, true)
	det.add_child(msg)
	close_btn = _button("FERMER", 20)
	close_btn.custom_minimum_size = Vector2(240, 48)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(func(): close_requested.emit())
	col.add_child(close_btn)


func open(player) -> void:
	p = player
	visible = true
	msg.text = ""
	sel = ""
	_set_mode("sell")


## LB / RB : change d'onglet.
func next_page(_dir: int) -> void:
	_set_mode("buy" if mode == "sell" else "sell")


func handle(_ev: InputEvent) -> bool:
	return false


func _set_mode(m: String) -> void:
	mode = m
	sel = ""
	qty = 1
	refresh()
	var first: Control = grid.get_child(0) if grid.get_child_count() > 0 else (tab_buy if m == "buy" else tab_sell)
	first.call_deferred("grab_focus")


func _ids() -> Array:
	return Shop.sell_list(p) if mode == "sell" else Shop.buy_list()


func refresh() -> void:
	coins_lbl.text = "%d glandors" % Shop.coins(p)
	_style_tab(tab_sell, mode == "sell")
	_style_tab(tab_buy, mode == "buy")
	for c in grid.get_children():
		grid.remove_child(c)
		c.queue_free()
	item_btns.clear()
	var ids := _ids()
	if sel != "" and not ids.has(sel):
		sel = ""
	for id in ids:
		var it: Dictionary = Items.LIST[id]
		var b := _button("", 14)
		b.custom_minimum_size = Vector2(266, 64)
		b.icon = _tex(it["icon"])
		b.expand_icon = false
		b.add_theme_constant_override("icon_max_width", 48)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		var nm := String(it["name"]).to_lower()
		if mode == "sell":
			b.text = "%s\n×%d  ·  %d gl." % [nm.substr(0, 1).to_upper() + nm.substr(1), Shop.sell_count(p, id), Shop.value(id)]
		else:
			var ok := Shop.can_buy_level(id)
			b.text = "%s\n%s" % [nm.substr(0, 1).to_upper() + nm.substr(1),
				("%d gl.  ·  tu en as %d" % [Shop.buy_price(id), Items.count(p, id)]) if ok else "verrouillé : niveau %d" % Shop.buy_level(id)]
			if not ok:
				b.modulate = Color(1, 1, 1, 0.45)
		var k: String = id
		b.pressed.connect(func(): _select(k))
		b.focus_entered.connect(func(): _select(k, false))
		grid.add_child(b)
		item_btns[id] = b
	if ids.is_empty():
		var l := _label("Tu n'as rien à vendre." if mode == "sell" else "", 18, Color(0.8, 0.8, 0.7), false)
		grid.add_child(l)
	_show_detail()


func _select(id: String, _from_click := true) -> void:
	if sel != id:
		sel = id
		qty = 1
	_show_detail()


func _max_qty() -> int:
	if sel == "":
		return 0
	if mode == "sell":
		return Shop.sell_count(p, sel)
	if not Shop.can_buy_level(sel):
		return 0
	return mini(999, Shop.coins(p) / maxi(1, Shop.buy_price(sel)))


func _qty(t: String) -> void:
	var mx := _max_qty()
	match t:
		"−":
			qty -= 1
		"+":
			qty += 1
		"×10":
			qty += 10
		"MAX":
			qty = mx
	qty = clampi(qty, 1, maxi(1, mx))
	_show_detail()


func _show_detail() -> void:
	coins_lbl.text = "%d glandors" % Shop.coins(p)
	if sel == "":
		d_icon.texture = null
		d_name.text = ""
		d_info.text = "Choisis un objet à vendre." if mode == "sell" else "Choisis une ressource à acheter.\nDe nouvelles ressources se débloquent avec ton niveau (%d)." % Prog.level()
		qty_lbl.text = ""
		act_btn.visible = false
		return
	var it: Dictionary = Items.LIST[sel]
	d_icon.texture = _tex(it["icon"])
	d_name.text = String(it["name"])
	var mx := _max_qty()
	qty = clampi(qty, 1, maxi(1, mx))
	act_btn.visible = true
	if mode == "sell":
		var worn := Items.count(p, sel) - Shop.sell_count(p, sel)
		d_info.text = "Tu en as %d%s.\nPrix : %d glandors l'unité." % [Items.count(p, sel), " (dont 1 porté, non vendable)" if worn > 0 else "", Shop.value(sel)]
		qty_lbl.text = "Quantité : %d  →  +%d glandors" % [qty, qty * Shop.value(sel)]
		act_btn.text = "VENDRE"
		act_btn.disabled = mx <= 0
	else:
		var ok := Shop.can_buy_level(sel)
		d_info.text = ("Tu en as %d.\nPrix : %d glandors l'unité." % [Items.count(p, sel), Shop.buy_price(sel)]) if ok \
			else "Se débloque au niveau %d (tu es niveau %d)." % [Shop.buy_level(sel), Prog.level()]
		qty_lbl.text = ("Quantité : %d  →  −%d glandors" % [qty, qty * Shop.buy_price(sel)]) if ok else ""
		act_btn.text = "ACHETER" if ok else "VERROUILLÉ"
		act_btn.disabled = mx <= 0
		if ok and mx <= 0:
			d_info.text += "\nPas assez de glandors."


func _act() -> void:
	if sel == "" or p == null or _max_qty() <= 0:
		return
	var id := sel
	var n := qty
	var nm := String(Items.LIST[id]["name"]).to_lower()
	if mode == "sell":
		var gain := Shop.value(id) * n
		p.hud.confirm("VENDRE", "Vendre %d × %s pour %d glandors ?" % [n, nm, gain], func():
			var g := Shop.sell(p, id, n)
			if g > 0:
				msg.text = "Vendu : %d × %s  ·  +%d glandors" % [n, nm, g]
				Sfx.play("coin", -2.0, 1.1)
			refresh()
			_refocus(id))
	else:
		var cost := Shop.buy_price(id) * n
		p.hud.confirm("ACHETER", "Acheter %d × %s pour %d glandors ?" % [n, nm, cost], func():
			var c := Shop.buy(p, id, n)
			if c > 0:
				msg.text = "Acheté : %d × %s  ·  −%d glandors" % [n, nm, c]
				Sfx.play("coin", -2.0, 0.9)
			refresh()
			_refocus(id))


func _refocus(id: String) -> void:
	if item_btns.has(id):
		sel = id
		_show_detail()
		(item_btns[id] as Control).call_deferred("grab_focus")
	elif grid.get_child_count() > 0 and grid.get_child(0) is Control:
		(grid.get_child(0) as Control).call_deferred("grab_focus")
	else:
		close_btn.call_deferred("grab_focus")


func _style_tab(b: Button, on: bool) -> void:
	b.modulate = Color.WHITE if on else Color(1, 1, 1, 0.55)


func _tex(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null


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
	var base := Color(0.32, 0.26, 0.1) if primary else WOOD_LIGHT
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = base.lightened(0.18) if state in ["hover", "focus"] else (base.darkened(0.2) if state == "pressed" else base)
		s.set_corner_radius_all(4)
		s.border_color = GOLD if state in ["hover", "focus"] or primary else Color(1.0, 0.82, 0.45, 0.35)
		s.set_border_width_all(2)
		s.set_content_margin_all(8)
		b.add_theme_stylebox_override(state, s)
	b.add_theme_color_override("font_color", Color(1.0, 0.95, 0.85))
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	return b
