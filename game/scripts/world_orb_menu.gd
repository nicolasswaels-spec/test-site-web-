extends ColorRect
## Menu de la sphère du monde ouvert : grand panneau de pierre runique (comme la stèle).
## À gauche le pistolet usé ; à droite la réputation (niveaux), les onglets QUÊTES / DÉFIS
## (vides pour l'instant) et LANCER LA DÉFENSE (mini-jeu). Même interface que les autres menus
## du HUD (open(), next_page(), visible).

const UI = preload("res://scripts/ui.gd")
const PistolView = preload("res://scripts/pistol_view.gd")
const Items = preload("res://scripts/items.gd")

signal close_requested
signal launch_requested
signal travel_requested         # VOYAGER : passer d'une zone à l'autre (zone 2 débloquée)
signal travel_echo_requested    # VOYAGER : Sphère des échos <-> sphère de la forêt (Le chant des sphères)

const STONE := Color(0.11, 0.12, 0.17)
const STONE_LIGHT := Color(0.19, 0.21, 0.28)
const RUNE := Color(0.25, 0.92, 0.86)
const RUNE_DIM := Color(0.25, 0.92, 0.86, 0.35)

## Niveaux de réputation (provisoires) : nom, réputation nécessaire.
const AD = preload("res://scripts/adventure_data.gd")
const LEVELS: Array = AD.REPUTATION   # classeur de l'aventure, onglet Réputation
const Prog = preload("res://scripts/progression.gd")
const Pets = preload("res://scripts/pets.gd")
const Chal = preload("res://scripts/challenges.gd")

var p
var view
var level_name: Label
var level_num: Label
var rep_bar: ProgressBar
var rep_txt: Label
var level_row: HBoxContainer
var tab_quests: Button
var tab_challenges: Button
var tab_body: RichTextLabel
var launch_b: Button
var travel_b: Button            # VOYAGER (caché tant que la zone 2 n'est pas débloquée)
var title_lbl: Label
var launch_note: Label
var tab := 0
var main_view: Control
var offer_view: VBoxContainer
var craft_view: VBoxContainer
var craft_list: VBoxContainer
var craft_detail: VBoxContainer
var craft_icon: TextureRect
var craft_name: Label
var craft_desc: Label
var craft_cost: Label
var craft_tiles: VBoxContainer   # ingrédients en grosses cases (cost_tiles.gd)
const CostTiles = preload("res://scripts/cost_tiles.gd")
var craft_spin   # qty_picker.gd (sélecteur − / + / MAX, souris et manette)
const QtyPicker = preload("res://scripts/qty_picker.gd")
var craft_make: Button
var craft_msg: Label
var recipe: Dictionary = {}
# boutons repérés par la quête (mise en surbrillance)
var craft_btn: Button
var close_btn: Button
var craft_back_btn: Button
var offer_back_btn: Button
var offer_btn: Button
var donate_btns := {}          # objet -> bouton DONNER
var donate_qty := {}           # objet -> sélecteur de quantité
var donate_have := {}          # objet -> texte « tu en as »
var rank_box: VBoxContainer    # passage de rang
var rankup_btn: Button = null
var offer_msg: Label
var chal_box: VBoxContainer    # cartes des défis (onglet DÉFIS)
var side_btns := {}             # boutons ACCEPTER / VALIDER des quêtes secondaires (onglet QUÊTES)
var chal_btns := {}            # défi -> bouton VALIDER
var chal_msg := ""
var upgrade_view: VBoxContainer
var upg_title: Label
var chal_view: VBoxContainer   # interface DÉFIS (permanents / hebdomadaires)
var quest_view: VBoxContainer  # interface QUÊTES (quêtes de la sphère : accepter, suivre, valider)
var quest_grid: GridContainer
var quest_scroll: ScrollContainer
var quest_main: RichTextLabel
var quest_view_msg: Label
var quest_back_btn: Button
var chal_cat := "permanent"
var chal_grid: GridContainer
var chal_scroll: ScrollContainer
var chal_perm_btn: Button
var chal_week_btn: Button
var chal_reset: Label
var chal_info: Label
var chal_view_msg: Label
var chal_back_btn: Button
var upg_btn: Button
var upg_cards := {}            # branche -> {panel, level, effect, cost, lock, buy}
var upg_msg: Label
var upg_back_btn: Button
var rifle_view: VBoxContainer   # sphère de la braise : FUSIL D'ASSAUT (création puis améliorations)
var rifle_craft_box: VBoxContainer
var rifle_craft_cost: VBoxContainer
var rifle_craft_btn: Button
var rifle_upg_box: GridContainer
var rifle_cards := {}           # branche r_* -> {panel, level, effect, cost, lock, buy}
var rifle_msg: Label
var rifle_back_btn: Button
var rifle_stats: Label
var view_rifle                   # fusil d'assaut 3D (menu principal, zone 2)
var left_name: Label
var left_note: Label
var shock_view: VBoxContainer   # sphère des échos : ONDE DE CHOC (création puis améliorations)
var shock_craft_box: VBoxContainer
var shock_craft_cost: VBoxContainer
var shock_craft_btn: Button
var shock_upg_box: GridContainer
var shock_cards := {}           # branche s_* -> {panel, level, effect, cost, lock, buy}
var shock_msg: Label
var shock_back_btn: Button
var shock_stats: Label
var view_shock                   # onde de choc 3D (menu principal, sphère des échos)
var travel_echo_b: Button
const EQ = preload("res://scripts/echo_quest.gd")


## Panneau de pierre avec un liseré de runes turquoise qui pulse.
class RuneFrame extends PanelContainer:
	func _process(_d: float) -> void:
		if is_visible_in_tree():
			queue_redraw()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size).grow(-10)
		var glow := 0.55 + 0.25 * sin(Time.get_ticks_msec() * 0.002)
		var c := Color(0.25, 0.92, 0.86, glow)
		draw_rect(r, c, false, 2.0)
		draw_rect(r.grow(-8), Color(c, glow * 0.4), false, 1.0)
		# losanges runiques le long du bord
		var step := 64.0
		var x := r.position.x + step
		while x < r.end.x - step * 0.5:
			_diamond(Vector2(x, r.position.y), 7.0, c)
			_diamond(Vector2(x, r.end.y), 7.0, c)
			x += step
		var y := r.position.y + step
		while y < r.end.y - step * 0.5:
			_diamond(Vector2(r.position.x, y), 7.0, c)
			_diamond(Vector2(r.end.x, y), 7.0, c)
			y += step
		for corner in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
			_diamond(corner, 13.0, c)
	func _diamond(at: Vector2, s: float, c: Color) -> void:
		var pts := PackedVector2Array([at + Vector2(0, -s), at + Vector2(s * 0.7, 0), at + Vector2(0, s), at + Vector2(-s * 0.7, 0)])
		draw_colored_polygon(pts, Color(0.11, 0.12, 0.17))
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), c, 2.0)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	material = UI.blur_material(Color(0.02, 0.03, 0.07, 0.7))
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var frame := RuneFrame.new()
	var st := StyleBoxFlat.new()
	st.bg_color = STONE
	st.set_corner_radius_all(6)
	st.border_color = Color(0.05, 0.05, 0.08)
	st.set_border_width_all(6)
	st.shadow_color = Color(0, 0, 0, 0.7)
	st.shadow_size = 30
	st.set_content_margin_all(36)
	frame.add_theme_stylebox_override("panel", st)
	cc.add_child(frame)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 20)
	frame.add_child(col)
	var title := Label.new()
	title.text = "◆  SPHÈRE DE LA FORÊT  ◆"
	title_lbl = title
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(title, 48, RUNE)
	col.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 36)
	col.add_child(row)
	main_view = row
	_build_offer(col)
	_build_craft(col)
	_build_upgrades(col)
	_build_rifle(col)
	_build_shock(col)
	_build_challenges(col)
	_build_quests(col)

	# --- gauche : le pistolet usé
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	row.add_child(left)
	var pv_frame := PanelContainer.new()
	pv_frame.add_theme_stylebox_override("panel", _inset())
	left.add_child(pv_frame)
	var pv_stack := Control.new()
	pv_stack.custom_minimum_size = Vector2(520, 420)
	pv_frame.add_child(pv_stack)
	view = PistolView.new(Vector2(520, 420))
	pv_stack.add_child(view)
	view_rifle = PistolView.new(Vector2(520, 420), "res://assets/weapons/rifle.glb", false)
	view_rifle.fit = 0.42
	view_rifle.visible = false
	pv_stack.add_child(view_rifle)
	view_shock = PistolView.new(Vector2(520, 420), "res://assets/weapons/shock.glb", false)
	view_shock.fit = 0.42
	view_shock.visible = false
	pv_stack.add_child(view_shock)
	left_name = _label("PISTOLET USÉ", 26, Color(0.85, 0.87, 0.92), true)
	left.add_child(left_name)
	left_note = _label("Cristal éteint · la sphère pourrait peut-être le rallumer", 17, Color(0.6, 0.65, 0.75), true)
	left.add_child(left_note)

	# --- droite : réputation, quêtes / défis, lancer la défense
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(600, 0)
	right.add_theme_constant_override("separation", 14)
	row.add_child(right)
	var rep := PanelContainer.new()
	rep.add_theme_stylebox_override("panel", _inset())
	right.add_child(rep)
	var rcol := VBoxContainer.new()
	rcol.add_theme_constant_override("separation", 8)
	rep.add_child(rcol)
	rcol.add_child(_label("RÉPUTATION", 20, RUNE_DIM.lightened(0.3), false))
	var nrow := HBoxContainer.new()
	rcol.add_child(nrow)
	level_name = _label("", 32, Color(1.0, 0.85, 0.5), false)
	level_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	level_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nrow.add_child(level_name)
	level_num = _label("", 20, Color(0.75, 0.8, 0.9), false)
	level_num.autowrap_mode = TextServer.AUTOWRAP_OFF
	nrow.add_child(level_num)
	rep_bar = ProgressBar.new()
	rep_bar.show_percentage = false
	rep_bar.custom_minimum_size = Vector2(0, 18)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.06, 0.09)
	bg.set_corner_radius_all(9)
	bg.border_color = RUNE_DIM
	bg.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = RUNE
	fill.set_corner_radius_all(9)
	rep_bar.add_theme_stylebox_override("background", bg)
	rep_bar.add_theme_stylebox_override("fill", fill)
	rcol.add_child(rep_bar)
	rep_txt = _label("", 16, Color(0.7, 0.75, 0.85), false)
	rcol.add_child(rep_txt)
	level_row = HBoxContainer.new()
	level_row.add_theme_constant_override("separation", 6)
	rcol.add_child(level_row)

	# onglets
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	right.add_child(tabs)
	tab_quests = _button("QUÊTES", 20)
	tab_quests.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_quests.pressed.connect(func(): _show_view(quest_view))
	tabs.add_child(tab_quests)
	tab_challenges = _button("DÉFIS", 20)
	tab_challenges.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_challenges.pressed.connect(func(): _show_view(chal_view))
	tabs.add_child(tab_challenges)
	var body := PanelContainer.new()
	body.custom_minimum_size = Vector2(0, 150)
	body.add_theme_stylebox_override("panel", _inset())
	right.add_child(body)
	tab_body = RichTextLabel.new()
	tab_body.bbcode_enabled = true
	tab_body.fit_content = true
	tab_body.scroll_active = false
	tab_body.add_theme_font_size_override("normal_font_size", 19)
	tab_body.add_theme_font_size_override("italics_font_size", 19)
	tab_body.add_theme_color_override("default_color", Color(0.78, 0.82, 0.9))
	var bcol := VBoxContainer.new()
	bcol.add_theme_constant_override("separation", 8)
	body.add_child(bcol)
	bcol.add_child(tab_body)
	chal_box = VBoxContainer.new()
	chal_box.add_theme_constant_override("separation", 8)
	bcol.add_child(chal_box)

	var acts := HBoxContainer.new()
	acts.add_theme_constant_override("separation", 8)
	right.add_child(acts)
	var offer_b := _button("OFFRANDE", 20)
	offer_btn = offer_b
	offer_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	offer_b.pressed.connect(func(): _show_view(offer_view))
	acts.add_child(offer_b)
	var craft_b := _button("CRÉATION", 20)
	craft_btn = craft_b
	craft_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_b.pressed.connect(func(): _show_view(craft_view))
	acts.add_child(craft_b)
	upg_btn = _button("AMÉLIORATIONS", 20)
	upg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upg_btn.pressed.connect(func(): _show_view(rifle_view if _in_z2() else (shock_view if _at_echo() else upgrade_view)))
	acts.add_child(upg_btn)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 8)
	right.add_child(trow)
	travel_b = _button("✦  VOYAGER", 20, true)
	travel_b.custom_minimum_size = Vector2(0, 56)
	travel_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	travel_b.pressed.connect(func(): travel_requested.emit())
	travel_b.visible = false
	trow.add_child(travel_b)
	travel_echo_b = _button("✦  VOYAGER", 20, true)
	travel_echo_b.custom_minimum_size = Vector2(0, 56)
	travel_echo_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	travel_echo_b.pressed.connect(func(): travel_echo_requested.emit())
	travel_echo_b.visible = false
	trow.add_child(travel_echo_b)
	launch_b = _button("⚔  LANCER LA DÉFENSE", 28, true)
	launch_b.custom_minimum_size = Vector2(0, 74)
	launch_b.pressed.connect(func():   # confirmation avant de lancer le mini-jeu
		if p != null and p.get("hud") != null:
			p.hud.confirm("LANCER LA DÉFENSE", "Lancer la défense de la sphère ?\nLes vagues de squelettes arrivent aussitôt.",
				func(): launch_requested.emit())
		else:
			launch_requested.emit())
	right.add_child(launch_b)
	launch_note = _label("Protège la sphère contre les vagues de squelettes (mini-jeu).", 15, Color(0.6, 0.65, 0.75), true)
	right.add_child(launch_note)
	var close := _button("FERMER", 18)
	close_btn = close
	close.pressed.connect(func(): close_requested.emit())
	right.add_child(close)


## OFFRANDE : à gauche les DONS (objets contre de la réputation, sans dépasser le maximum du rang) ;
## à droite le PASSAGE DE RANG (proposé quand la réputation est au maximum : offrande d'objets).
func _build_offer(col: VBoxContainer) -> void:
	offer_view = VBoxContainer.new()
	offer_view.visible = false
	offer_view.custom_minimum_size = Vector2(1100, 470)
	offer_view.add_theme_constant_override("separation", 14)
	col.add_child(offer_view)
	offer_view.add_child(_label("OFFRANDE", 34, Color(1.0, 0.85, 0.5), true))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 20)
	offer_view.add_child(row)
	# --- dons
	var lp := PanelContainer.new()
	lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lp.add_theme_stylebox_override("panel", _inset())
	row.add_child(lp)
	var lcol := VBoxContainer.new()
	lcol.add_theme_constant_override("separation", 10)
	lp.add_child(lcol)
	lcol.add_child(_label("DONS", 24, RUNE, false))
	lcol.add_child(_label("Offre des ressources à la sphère pour gagner de la réputation.", 16, Color(0.65, 0.7, 0.8), false))
	for id in AD.DONATIONS:
		var it: Dictionary = Items.LIST[id]
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		lcol.add_child(r)
		var ic := TextureRect.new()
		ic.texture = load(it["icon"])
		ic.custom_minimum_size = Vector2(54, 54)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.add_child(ic)
		var tcol := VBoxContainer.new()
		tcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(tcol)
		var nl := _label("%s  ·  +%d réputation" % [it["name"], int(AD.DONATIONS[id])], 17, Color(1.0, 0.88, 0.6), false)
		nl.autowrap_mode = TextServer.AUTOWRAP_OFF
		tcol.add_child(nl)
		var hl := _label("", 15, Color(0.65, 0.7, 0.8), false)
		tcol.add_child(hl)
		donate_have[id] = hl
		var q = QtyPicker.new(1, 1, 1)
		q.max_b.custom_minimum_size = Vector2(60, 40)
		q.value_changed.connect(func(_v): _refresh_offer())
		r.add_child(q)
		donate_qty[id] = q
		var b := _button("DONNER", 17)
		b.custom_minimum_size = Vector2(110, 44)
		b.pressed.connect(func(): _ask_donate(id))
		r.add_child(b)
		donate_btns[id] = b
	# --- passage de rang
	var rp := PanelContainer.new()
	rp.custom_minimum_size = Vector2(420, 0)
	rp.add_theme_stylebox_override("panel", _inset())
	row.add_child(rp)
	rank_box = VBoxContainer.new()
	rank_box.add_theme_constant_override("separation", 10)
	rp.add_child(rank_box)
	offer_msg = _label("", 17, Color(0.6, 1.0, 0.7), true)
	offer_view.add_child(offer_msg)
	var back := _button("RETOUR", 20)
	offer_back_btn = back
	back.pressed.connect(func(): _show_view(main_view))
	offer_view.add_child(back)


func _refresh_offer() -> void:
	var full := Prog.rank_full()
	for id in AD.DONATIONS:
		var n := Items.count(p, id)
		var per := int(AD.DONATIONS[id])
		var room := maxi(0, Prog.rep_max() - Settings.reputation)
		var useful := mini(n, int(ceil(float(room) / per)))   # pas de don perdu au-delà du maximum
		(donate_qty[id]).set_range(1, maxi(1, useful))
		var k := int(donate_qty[id].value)
		(donate_have[id] as Label).text = "Tu en as %d" % n
		var b: Button = donate_btns[id]
		b.disabled = useful <= 0
		b.text = "DONNER ×%d" % k if useful > 0 else "DONNER"
		b.tooltip_text = "Réputation au maximum : passe au rang suivant" if full else ""
	# passage de rang
	for c in rank_box.get_children():
		rank_box.remove_child(c)
		c.queue_free()
	rankup_btn = null
	rank_box.add_child(_label("PASSAGE DE RANG", 24, RUNE, false))
	var nxt := Prog.next_rank_name()
	if nxt == "":
		rank_box.add_child(_label("Rang maximum pour l'instant.", 18, Color(0.7, 0.75, 0.85), true))
		return
	if not full:
		rank_box.add_child(_label("Remplis ta réputation (%d / %d) pour passer au rang %s." % [Settings.reputation, Prog.rep_max(), nxt],
			18, Color(0.7, 0.75, 0.85), true))
		return
	rank_box.add_child(_label("Ta réputation est au maximum. Offre à la sphère :", 17, Color(0.8, 0.85, 0.92), true))
	var cost := Prog.rankup_cost()
	var ok := true
	for k in cost:
		ok = ok and Items.count(p, k) >= int(cost[k])
	rank_box.add_child(CostTiles.make(cost, p, 1, 56))
	rankup_btn = _button("PASSER AU RANG %s" % nxt, 20, true)
	rankup_btn.custom_minimum_size = Vector2(0, 58)
	rankup_btn.disabled = not ok
	rankup_btn.pressed.connect(_ask_rank_up)
	rank_box.add_child(rankup_btn)


## Double validation : les ressources ne partent qu'après CONFIRMER.
func _ask_donate(id: String) -> void:
	var k := int(donate_qty[id].value)
	var it: Dictionary = Items.LIST[id]
	var gain := mini(k * int(AD.DONATIONS[id]), Prog.rep_max() - Settings.reputation)
	p.hud.confirm("OFFRANDE", "Donner %d × %s à la sphère ?\n+%d réputation" % [k, String(it["name"]).to_lower(), gain],
		func(): _donate(id))


func _ask_rank_up() -> void:
	var parts: Array[String] = []
	var cost := Prog.rankup_cost()
	for k in cost:
		parts.append("%d × %s" % [int(cost[k]), String(Items.LIST[k]["name"]).to_lower()])
	var nxt := Prog.next_rank_name()
	var txt := "Offrir %s pour devenir %s ?" % [", ".join(parts), nxt]
	var rw := Prog.rank_rewards_text(nxt)
	if rw != "":
		txt += "\n\nRÉCOMPENSES\n" + rw
	p.hud.confirm("PASSAGE DE RANG", txt, _rank_up)


func _donate(id: String) -> void:
	var k := int(donate_qty[id].value)
	if Items.count(p, id) < k:
		return
	Items.add(p, id, -k)
	var got := Prog.add_rep(k * int(AD.DONATIONS[id]))
	offer_msg.text = "+%d réputation · merci pour ton offrande" % got
	Sfx.play("coin", -2.0, 0.9)
	donate_qty[id].value = 1
	_refresh_offer()
	_refresh()


func _rank_up() -> void:
	var nxt := Prog.next_rank_name()
	if Prog.rank_up(p):
		offer_msg.text = "Tu es désormais %s !" % nxt
		Sfx.play("coin", 0.0, 1.3)
		if p.hud:
			p.hud.show_center(nxt, "Nouveau rang de réputation", 3.0)
	_refresh_offer()
	_refresh()
	offer_back_btn.call_deferred("grab_focus")


## AMÉLIORATIONS : le pistolet usé au centre, des pointillés vers la pièce concernée (cristal : PUISSANCE
## MAGIQUE, chargeur : CHARGEUR, culasse : MANIABILITÉ) et, au bout, la fiche de l'amélioration (niveau,
## effet, coût, condition, AMÉLIORER avec confirmation). Données : AD.WEAPON_UPGRADES (onglet Armes).
const UPG_LAYOUT := {   # branche -> [position de la fiche, point visé sur l'image du pistolet (640 × 412)]
	"power": [Vector2(0, 0), Vector2(145, 190)],
	"mag": [Vector2(0, 292), Vector2(92, 388)],
	"handling": [Vector2(960, 0), Vector2(430, 42)],
	"flame": [Vector2(665, 262), Vector2(330, 120)],   # sous le canon, à droite de la crosse   # FLAMME RANIMÉE (rang 6, quête « Rallumer la flamme »)
}
const PISTOL_POS := Vector2(300, 60)

class UpgradeCanvas extends Control:
	var menu
	func _process(_d: float) -> void:
		if is_visible_in_tree():
			queue_redraw()
	func _draw() -> void:
		var t := Time.get_ticks_msec() * 0.001
		for b in menu.upg_cards:
			var card: Control = menu.upg_cards[b]["panel"]
			var target: Vector2 = menu.PISTOL_POS + menu.UPG_LAYOUT[b][1]
			var r := Rect2(card.position, card.size)
			var start := Vector2(r.end.x if target.x > r.get_center().x else r.position.x, r.get_center().y)
			var col := Color(0.25, 0.92, 0.86, 0.85)
			draw_dashed_line(start, target, col, 2.0, 9.0)
			draw_circle(target, 7.0 + sin(t * 4.0) * 1.5, Color(col, 0.35))
			draw_circle(target, 4.0, col)
			draw_circle(start, 4.0, col)


func _build_upgrades(col: VBoxContainer) -> void:
	upgrade_view = VBoxContainer.new()
	upgrade_view.visible = false
	upgrade_view.add_theme_constant_override("separation", 10)
	col.add_child(upgrade_view)
	upg_title = _label("AMÉLIORATIONS · PISTOLET USÉ", 34, Color(1.0, 0.85, 0.5), true)
	upgrade_view.add_child(upg_title)
	var canvas := UpgradeCanvas.new()
	canvas.menu = self
	canvas.custom_minimum_size = Vector2(1240, 560)
	upgrade_view.add_child(canvas)
	var pic := TextureRect.new()
	pic.texture = load("res://assets/ui/pistol_worn_big.png")
	pic.position = PISTOL_POS
	pic.size = Vector2(640, 412)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(pic)
	for b in UPG_LAYOUT:
		var pc := PanelContainer.new()
		pc.position = UPG_LAYOUT[b][0]
		pc.custom_minimum_size = Vector2(280, 0)
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.06, 0.07, 0.11, 0.95)
		st.border_color = RUNE_DIM
		st.set_border_width_all(2)
		st.set_corner_radius_all(6)
		st.set_content_margin_all(10)
		pc.add_theme_stylebox_override("panel", st)
		canvas.add_child(pc)
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 4)
		pc.add_child(c)
		var nm := _label("", 19, Color(1.0, 0.85, 0.5), false)
		c.add_child(nm)
		var lv := _label("", 14, Color(0.7, 0.75, 0.85), false)
		c.add_child(lv)
		var ef := _label("", 14, Color(0.6, 1.0, 0.75), false)
		ef.custom_minimum_size = Vector2(256, 0)
		c.add_child(ef)
		var cost := VBoxContainer.new()
		c.add_child(cost)
		var lock := _label("", 14, Color(1.0, 0.55, 0.45), false)
		lock.custom_minimum_size = Vector2(256, 0)
		c.add_child(lock)
		var buy := _button("AMÉLIORER", 17, true)
		buy.custom_minimum_size = Vector2(0, 40)
		var bid: String = b
		buy.pressed.connect(func(): _ask_upgrade(bid))
		c.add_child(buy)
		upg_cards[b] = {"panel": pc, "name": nm, "level": lv, "effect": ef, "cost": cost, "lock": lock, "buy": buy}
	upg_msg = _label("", 17, Color(0.6, 1.0, 0.7), true)
	upgrade_view.add_child(upg_msg)
	var back := _button("RETOUR", 20)
	upg_back_btn = back
	back.pressed.connect(func(): _show_view(main_view))
	upgrade_view.add_child(back)


## FUSIL D'ASSAUT (sphère de la braise, zone 2) : tant qu'il n'existe pas, sa CRÉATION (AD.RIFLE_CRAFT,
## confirmation) ; ensuite ses AMÉLIORATIONS (branches r_* de AD.WEAPON_UPGRADES, mêmes règles que le pistolet).
const RIFLE_BRANCHES := ["r_power", "r_mag", "r_handling", "r_rate"]

func _card(cards: Dictionary, b: String, parent: Control, border := Color(0.85, 0.42, 0.18), bg := Color(0.11, 0.06, 0.04, 0.95)) -> void:
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(300, 0)
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	st.set_content_margin_all(10)
	pc.add_theme_stylebox_override("panel", st)
	parent.add_child(pc)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 4)
	pc.add_child(c)
	var nm := _label("", 19, Color(1.0, 0.75, 0.4), false)
	c.add_child(nm)
	var lv := _label("", 14, Color(0.8, 0.75, 0.7), false)
	c.add_child(lv)
	var ef := _label("", 14, Color(0.6, 1.0, 0.75), false)
	ef.custom_minimum_size = Vector2(276, 0)
	c.add_child(ef)
	var cost := VBoxContainer.new()
	c.add_child(cost)
	var lock := _label("", 14, Color(1.0, 0.55, 0.45), false)
	lock.custom_minimum_size = Vector2(276, 0)
	c.add_child(lock)
	var buy := _button("AMÉLIORER", 17, true)
	buy.custom_minimum_size = Vector2(0, 40)
	buy.pressed.connect(func(): _ask_upgrade(b))
	c.add_child(buy)
	cards[b] = {"panel": pc, "name": nm, "level": lv, "effect": ef, "cost": cost, "lock": lock, "buy": buy}


func _build_rifle(col: VBoxContainer) -> void:
	rifle_view = VBoxContainer.new()
	rifle_view.visible = false
	rifle_view.add_theme_constant_override("separation", 10)
	col.add_child(rifle_view)
	rifle_view.add_child(_label("FUSIL D'ASSAUT", 34, Color(1.0, 0.7, 0.35), true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	rifle_view.add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	row.add_child(left)
	var fr := PanelContainer.new()
	fr.add_theme_stylebox_override("panel", _inset())
	left.add_child(fr)
	var rv = PistolView.new(Vector2(460, 360), "res://assets/weapons/rifle.glb", false)
	rv.fit = 0.42
	fr.add_child(rv)
	rifle_stats = _label("", 16, Color(0.85, 0.8, 0.75), false)
	rifle_stats.custom_minimum_size = Vector2(460, 0)
	left.add_child(rifle_stats)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.custom_minimum_size = Vector2(640, 0)
	row.add_child(right)
	# création
	rifle_craft_box = VBoxContainer.new()
	rifle_craft_box.add_theme_constant_override("separation", 10)
	right.add_child(rifle_craft_box)
	rifle_craft_box.add_child(_label("CRÉATION", 26, Color(1.0, 0.85, 0.5), false))
	var intro := _label("La sphère de la braise peut forger un fusil d'assaut : tir automatique, gros chargeur. "
		+ "Il se choisit ensuite en ARME 1 (inventaire, PERSONNAGE) à la place du pistolet usé.", 17, Color(0.78, 0.82, 0.9), false)
	intro.custom_minimum_size = Vector2(620, 0)
	rifle_craft_box.add_child(intro)
	var cp := PanelContainer.new()
	cp.add_theme_stylebox_override("panel", _inset())
	rifle_craft_box.add_child(cp)
	rifle_craft_cost = VBoxContainer.new()
	rifle_craft_cost.add_theme_constant_override("separation", 6)
	cp.add_child(rifle_craft_cost)
	rifle_craft_btn = _button("⚒  FORGER LE FUSIL D'ASSAUT", 24, true)
	rifle_craft_btn.custom_minimum_size = Vector2(0, 64)
	rifle_craft_btn.pressed.connect(_ask_rifle_craft)
	rifle_craft_box.add_child(rifle_craft_btn)
	# améliorations
	rifle_upg_box = GridContainer.new()
	rifle_upg_box.columns = 2
	rifle_upg_box.add_theme_constant_override("h_separation", 14)
	rifle_upg_box.add_theme_constant_override("v_separation", 14)
	right.add_child(rifle_upg_box)
	for b in RIFLE_BRANCHES:
		_card(rifle_cards, b, rifle_upg_box)
	rifle_msg = _label("", 17, Color(0.6, 1.0, 0.7), true)
	rifle_view.add_child(rifle_msg)
	rifle_back_btn = _button("RETOUR", 20)
	rifle_back_btn.pressed.connect(func(): _show_view(main_view))
	rifle_view.add_child(rifle_back_btn)


func rifle_affordable() -> bool:
	for k in AD.RIFLE_CRAFT:
		if Items.count(p, k) < int(AD.RIFLE_CRAFT[k]):
			return false
	return true


func _refresh_rifle() -> void:
	var owned: bool = Settings.rifle_owned
	rifle_craft_box.visible = not owned
	rifle_upg_box.visible = owned
	var mag := int(AD.V["weapon.rifle.mag"]) + int(Prog.upgrade_value("r_mag"))
	var iv := float(AD.V["weapon.rifle.interval"]) * (1.0 - Prog.upgrade_value("r_rate"))
	var rl := float(AD.V["weapon.rifle.reload"]) * (1.0 - Prog.upgrade_value("r_handling"))
	var dmg := (float(AD.V["weapon.rifle.damage"]) + Prog.upgrade_value("r_power")) * Prog.damage_mult()
	rifle_stats.text = "%s%s\nDégâts par balle : %d  ·  Cadence : %.1f tirs / s\nChargeur : %d balles  ·  Rechargement : %.2f s" % [
		String(AD.V["weapon.rifle.name"]), ("  ·  ÉQUIPÉ" if owned and (Settings.weapon1 == "rifle" or Settings.weapon2 == "rifle") else ("  ·  dans l'inventaire" if owned else "  ·  pas encore forgé")),
		int(dmg), 1.0 / iv, mag, rl]
	if owned:
		_refresh_cards(rifle_cards)
		return
	for k in rifle_craft_cost.get_children():
		k.queue_free()
	rifle_craft_cost.add_child(CostTiles.make(AD.RIFLE_CRAFT, p, 1, 60))
	rifle_craft_btn.disabled = not rifle_affordable()


func _ask_rifle_craft() -> void:
	if Settings.rifle_owned or not rifle_affordable():
		return
	var parts: Array[String] = []
	for k in AD.RIFLE_CRAFT:
		parts.append("%d × %s" % [int(AD.RIFLE_CRAFT[k]), String(Items.LIST[k]["name"]).to_lower()])
	p.hud.confirm("FORGER LE FUSIL D'ASSAUT", "Forger le fusil d'assaut ?\nIl sera équipé en ARME 1 (le pistolet usé reste dans l'inventaire).\n\nCoût : %s" % ", ".join(parts),
		func(): craft_rifle())


## Forge le fusil (ingrédients retirés) et l'équipe en ARME 1. Renvoie false si impossible.
func craft_rifle() -> bool:
	if Settings.rifle_owned or not rifle_affordable():
		return false
	for k in AD.RIFLE_CRAFT:
		Items.add(p, k, -int(AD.RIFLE_CRAFT[k]))
	Settings.rifle_owned = true
	p.equip_new_gun("rifle")
	p.refresh_explore_gun()
	Sfx.play("coin", 0.0, 0.8)
	rifle_msg.text = "Fusil d'assaut forgé et équipé en ARME 1 !"
	if p.hud:
		p.hud.show_center("FUSIL D'ASSAUT", "Forgé dans la braise · équipé en ARME 1", 3.0)
	if p.get("main") and p.main.has_method("save_now"):
		p.main.save_now()
	_refresh_rifle()
	rifle_back_btn.call_deferred("grab_focus")
	return true


## ONDE DE CHOC (sphère des échos, quête « Le chant des sphères ») : tant qu'elle n'existe pas, sa CRÉATION
## (AD.SHOCK_CRAFT, confirmation) ; ensuite ses AMÉLIORATIONS (branches s_* : portée, rechargement, puissance ;
## verrouillées par le rang de réputation, commun aux sphères).
const SHOCK_BRANCHES := ["s_range", "s_reload", "s_power"]
const SHOCK_COL := Color(1.0, 0.78, 0.38)

func _build_shock(col: VBoxContainer) -> void:
	shock_view = VBoxContainer.new()
	shock_view.visible = false
	shock_view.add_theme_constant_override("separation", 10)
	col.add_child(shock_view)
	shock_view.add_child(_label(String(AD.V["weapon.shock.name"]), 34, SHOCK_COL, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	shock_view.add_child(row)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	row.add_child(left)
	var fr := PanelContainer.new()
	fr.add_theme_stylebox_override("panel", _inset())
	left.add_child(fr)
	var sv = PistolView.new(Vector2(460, 360), "res://assets/weapons/shock.glb", false)
	sv.fit = 0.42
	fr.add_child(sv)
	shock_stats = _label("", 16, Color(0.9, 0.85, 0.75), false)
	shock_stats.custom_minimum_size = Vector2(460, 0)
	left.add_child(shock_stats)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.custom_minimum_size = Vector2(640, 0)
	row.add_child(right)
	shock_craft_box = VBoxContainer.new()
	shock_craft_box.add_theme_constant_override("separation", 10)
	right.add_child(shock_craft_box)
	shock_craft_box.add_child(_label("CRÉATION", 26, Color(1.0, 0.85, 0.5), false))
	var intro := _label("La Sphère des échos peut forger l'onde de choc des anciens gardiens : une vague en éventail devant toi "
		+ "frappe tous les monstres qu'elle touche, avec %d %% de chance de coup critique. Elle se choisit ensuite en ARME 1 (inventaire, PERSONNAGE)."
		% int(round(float(AD.V["weapon.shock.crit"]) * 100.0)), 17, Color(0.78, 0.82, 0.9), false)
	intro.custom_minimum_size = Vector2(620, 0)
	shock_craft_box.add_child(intro)
	var cp := PanelContainer.new()
	cp.add_theme_stylebox_override("panel", _inset())
	shock_craft_box.add_child(cp)
	shock_craft_cost = VBoxContainer.new()
	shock_craft_cost.add_theme_constant_override("separation", 6)
	cp.add_child(shock_craft_cost)
	shock_craft_btn = _button("⚒  FORGER L'ONDE DE CHOC", 24, true)
	shock_craft_btn.custom_minimum_size = Vector2(0, 64)
	shock_craft_btn.pressed.connect(_ask_shock_craft)
	shock_craft_box.add_child(shock_craft_btn)
	shock_upg_box = GridContainer.new()
	shock_upg_box.columns = 2
	shock_upg_box.add_theme_constant_override("h_separation", 14)
	shock_upg_box.add_theme_constant_override("v_separation", 14)
	right.add_child(shock_upg_box)
	for b in SHOCK_BRANCHES:
		_card(shock_cards, b, shock_upg_box, Color(0.95, 0.72, 0.3), Color(0.10, 0.08, 0.04, 0.95))
	shock_msg = _label("", 17, Color(0.6, 1.0, 0.7), true)
	shock_view.add_child(shock_msg)
	shock_back_btn = _button("RETOUR", 20)
	shock_back_btn.pressed.connect(func(): _show_view(main_view))
	shock_view.add_child(shock_back_btn)


func shock_affordable() -> bool:
	for k in AD.SHOCK_CRAFT:
		if Items.count(p, k) < int(AD.SHOCK_CRAFT[k]):
			return false
	return true


func _refresh_shock() -> void:
	var owned: bool = Settings.shock_owned
	shock_craft_box.visible = not owned
	shock_upg_box.visible = owned
	var dmg := (float(AD.V["weapon.shock.damage"]) + Prog.upgrade_value("s_power")) * Prog.damage_mult()
	var cd := float(AD.V["weapon.shock.cooldown"]) * (1.0 - Prog.upgrade_value("s_reload"))
	var rg := float(AD.V["weapon.shock.range"]) + Prog.upgrade_value("s_range")
	shock_stats.text = "%s%s\nDégâts par monstre touché : %d  ·  Portée : %.1f m\nRechargement : %.2f s  ·  Coup critique : %d %%" % [
		String(AD.V["weapon.shock.name"]), ("  ·  ÉQUIPÉE" if owned and (Settings.weapon1 == "shock" or Settings.weapon2 == "shock") else ("  ·  dans l'inventaire" if owned else "  ·  pas encore forgée")),
		int(dmg), rg, cd, int(round(float(AD.V["weapon.shock.crit"]) * 100.0))]
	if owned:
		_refresh_cards(shock_cards)
		return
	for k in shock_craft_cost.get_children():
		k.queue_free()
	shock_craft_cost.add_child(CostTiles.make(AD.SHOCK_CRAFT, p, 1, 60))
	shock_craft_btn.disabled = not shock_affordable()


func _ask_shock_craft() -> void:
	if Settings.shock_owned or not shock_affordable():
		return
	var parts: Array[String] = []
	for k in AD.SHOCK_CRAFT:
		parts.append("%d × %s" % [int(AD.SHOCK_CRAFT[k]), String(Items.LIST[k]["name"]).to_lower()])
	p.hud.confirm("FORGER L'ONDE DE CHOC", "Forger l'onde de choc ?\nElle sera équipée en ARME 1 (tes autres armes restent dans l'inventaire).\n\nCoût : %s" % ", ".join(parts),
		func(): craft_shock())


## Forge l'onde de choc (ingrédients retirés), l'équipe en ARME 1 et remplit l'objectif de la quête.
func craft_shock() -> bool:
	if Settings.shock_owned or not shock_affordable():
		return false
	for k in AD.SHOCK_CRAFT:
		Items.add(p, k, -int(AD.SHOCK_CRAFT[k]))
	Settings.shock_owned = true
	p.equip_new_gun("shock")
	EQ.on_shock_crafted()
	p.refresh_explore_gun()
	Sfx.play("coin", 0.0, 0.8)
	Sfx.play("orb_hit", -4.0, 0.6)
	shock_msg.text = "Onde de choc forgée et équipée en ARME 1 !" + ("  Quête remplie : VALIDE-la à une sphère (QUÊTES)." if EQ.state() == "done" else "")
	if p.hud:
		p.hud.show_center(String(AD.V["weapon.shock.name"]), "Forgée par la Sphère des échos · équipée en ARME 1", 3.5)
	if p.get("main") and p.main.has_method("save_now"):
		p.main.save_now()
	_refresh_shock()
	shock_back_btn.call_deferred("grab_focus")
	return true


func _upg_effect(u: Dictionary, b: String) -> String:
	var v := float(u["value"])
	match b:
		"mag":
			var m: int = p.gun_mag(p.W.PISTOL)
			return "+%d balles dans le chargeur (%d → %d)" % [int(v), m, m + int(v)]
		"handling":
			var base := float(AD.V["weapon.pistol.reload"])
			var now := base * (1.0 - Prog.upgrade_value("handling"))
			return "Rechargement %d %% plus rapide (%.2f s → %.2f s)" % [int(round(v * 100)), now, now - base * v]
		"power":
			var d: float = p.gun_damage(p.W.PISTOL)
			return "+%d dégâts par balle (%d → %d)" % [int(v), int(d), int(d + v * Prog.damage_mult())]
		"flame":
			var d: float = p.gun_damage(p.W.PISTOL)
			return "Cristal bleuté rallumé, +%d dégâts (%d → %d). + 1 chat mousse niv. %d+" % [
				int(v), int(d), int(d + v * Prog.damage_mult()), int(AD.V["flame.pet_lv"])]
		"r_mag":
			var m: int = p.gun_mag(p.W.RIFLE)
			return "+%d balles dans le chargeur (%d → %d)" % [int(v), m, m + int(v)]
		"r_handling":
			var base := float(AD.V["weapon.rifle.reload"])
			var now := base * (1.0 - Prog.upgrade_value("r_handling"))
			return "Rechargement %d %% plus rapide (%.2f s → %.2f s)" % [int(round(v * 100)), now, now - base * v]
		"r_power":
			var d: float = p.gun_damage(p.W.RIFLE)
			return "+%d dégâts par balle (%d → %d)" % [int(v), int(d), int(d + v * Prog.damage_mult())]
		"s_range":
			var now := float(AD.V["weapon.shock.range"]) + Prog.upgrade_value("s_range")
			return "Onde plus longue : +%.1f m (%.1f m → %.1f m)" % [v, now, now + v]
		"s_reload":
			var base := float(AD.V["weapon.shock.cooldown"])
			var now := base * (1.0 - Prog.upgrade_value("s_reload"))
			return "Rechargement %d %% plus rapide (%.2f s → %.2f s)" % [int(round(v * 100)), now, now - base * v]
		"s_power":
			var d := (float(AD.V["weapon.shock.damage"]) + Prog.upgrade_value("s_power")) * Prog.damage_mult()
			return "+%d dégâts par monstre touché (%d → %d)" % [int(v), int(d), int(d + v * Prog.damage_mult())]
		"r_rate":
			var base := float(AD.V["weapon.rifle.interval"])
			var now := base * (1.0 - Prog.upgrade_value("r_rate"))
			return "Cadence %d %% plus rapide (%.1f → %.1f tirs / s)" % [int(round(v * 100)), 1.0 / now, 1.0 / maxf(now - base * v, 0.01)]
		"ammo":
			for a in AD.AMMO:
				if String(a.get("upgrade", "")) == b:
					var t := "Débloque la fabrication des %s (+%d dégâts" % [String(a["name"]), int(a["bonus"])]
					if float(a.get("vs_mult", 1.0)) > 1.0:
						t += ", +%s contre les %s" % [String.num(float(a["bonus"]) * float(a["vs_mult"]), 1).replace(".", ",").trim_suffix(",0"), "loups-garous" if a["vs"] == "wolf" else String(a["vs"])]
					return t + ")"
	return ""


func _refresh_upgrades() -> void:
	upg_title.text = "AMÉLIORATIONS · " + ("PISTOLET RANIMÉ" if Settings.pistol_flame else "PISTOLET USÉ")
	_refresh_cards(upg_cards)


func _refresh_cards(cards: Dictionary) -> void:
	for b in cards:
		var c: Dictionary = cards[b]
		var u := Prog.upgrade_next(b)
		var cur := Prog.upgrade_level(b)
		var mx := 0
		var title: String = b
		for x in AD.WEAPON_UPGRADES:
			if x["id"] == b:
				mx = maxi(mx, int(x["level"]))
				title = x["name"]
		(c["name"] as Label).text = title
		(c["level"] as Label).text = "Niveau %d / %d" % [cur, mx]
		for k in (c["cost"] as Control).get_children():
			k.queue_free()
		if u.is_empty():
			(c["effect"] as Label).text = "Débloquées : à fabriquer à la sphère (CRÉATION)." if b == "ammo" else "Amélioration au maximum."
			(c["lock"] as Label).text = ""
			(c["buy"] as Button).visible = false
			continue
		(c["effect"] as Label).text = _upg_effect(u, b)
		(c["cost"] as Control).add_child(CostTiles.make(u["cost"], p, 1, 40))
		var lock := Prog.upgrade_lock(u)
		(c["lock"] as Label).text = ("VERROUILLÉ · " + lock) if lock != "" else ""
		(c["buy"] as Button).visible = true
		(c["buy"] as Button).disabled = lock != "" or not Prog.upgrade_affordable(p, u)


func _ask_upgrade(b: String) -> void:
	var u := Prog.upgrade_next(b)
	if u.is_empty():
		return
	var parts: Array[String] = []
	for k in u["cost"]:
		parts.append("%d × %s" % [int(u["cost"][k]), String(Items.LIST[k]["name"]).to_lower()])
	if b == "flame":
		var pt := Pets.get_pet(Prog.flame_pet())
		if not pt.is_empty():
			parts.append("%s (chat mousse niv. %d, il quitte ta collection)" % [Pets.display_name(pt), int(pt["lv"])])
	p.hud.confirm("AMÉLIORATION", "Améliorer %s au niveau %d ?\n%s\n\nCoût : %s" % [u["name"], int(u["level"]), _upg_effect(u, b), ", ".join(parts)],
		func():
			if Prog.buy_upgrade(p, u):
				upg_msg.text = "%s amélioré au niveau %d !" % [u["name"], int(u["level"])]
				Sfx.play("coin", 0.0, 1.2)
				if b == "mag" and p.weapon == p.W.PISTOL:
					p.ammo = mini(p.ammo + int(u["value"]), p.gun_mag(p.W.PISTOL))
				elif b == "r_mag" and p.weapon == p.W.RIFLE:
					p.ammo = mini(p.ammo + int(u["value"]), p.gun_mag(p.W.RIFLE))
				if b == "flame":
					upg_msg.text = "La flamme est ranimée : le cristal du pistolet brille de nouveau !"
					p.hud.show_center("FLAMME RANIMÉE", "Le cristal du pistolet brille de nouveau", 3.5)
					if p.get("main") and p.main.has_method("save_now"):
						p.main.save_now()
				if rifle_msg:
					rifle_msg.text = upg_msg.text
				if shock_msg:
					shock_msg.text = upg_msg.text
			_refresh_upgrades()
			_refresh_rifle()
			_refresh_shock())


## CRÉATION : liste des objets à gauche ; clic : grande fiche à droite (description, coût,
## quantité, FABRIQUER). Les objets créés vont directement dans l'inventaire.
func _build_craft(col: VBoxContainer) -> void:
	craft_view = VBoxContainer.new()
	craft_view.visible = false
	craft_view.custom_minimum_size = Vector2(1100, 470)
	craft_view.add_theme_constant_override("separation", 10)
	col.add_child(craft_view)
	craft_view.add_child(_label("CRÉATION", 34, Color(1.0, 0.85, 0.5), true))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 20)
	craft_view.add_child(row)
	var lp := PanelContainer.new()
	lp.custom_minimum_size = Vector2(360, 0)
	lp.add_theme_stylebox_override("panel", _inset())
	row.add_child(lp)
	var csc := ScrollContainer.new()   # liste défilante (recettes d'équipements en plus)
	csc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	csc.follow_focus = true
	lp.add_child(csc)
	craft_list = VBoxContainer.new()
	craft_list.add_theme_constant_override("separation", 8)
	craft_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	csc.add_child(craft_list)
	for r in Items.RECIPES:
		if Items.at_table(r):   # recettes de métier : table de création (craft_table.gd)
			continue
		var it: Dictionary = Items.LIST[r["id"]]
		var b := _button("  " + it["name"], 19)
		b.icon = load(it["icon"])
		b.add_theme_constant_override("icon_max_width", 48)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 62)
		b.pressed.connect(func(): _pick_recipe(r))
		b.set_meta("recipe", r)
		craft_list.add_child(b)
	var rp := PanelContainer.new()
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rp.add_theme_stylebox_override("panel", _inset())
	row.add_child(rp)
	craft_detail = VBoxContainer.new()
	craft_detail.alignment = BoxContainer.ALIGNMENT_CENTER
	craft_detail.add_theme_constant_override("separation", 8)
	rp.add_child(craft_detail)
	craft_icon = TextureRect.new()
	craft_icon.custom_minimum_size = Vector2(130, 130)
	craft_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	craft_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	craft_detail.add_child(craft_icon)
	craft_name = _label("", 28, Color(1.0, 0.85, 0.5), true)
	craft_detail.add_child(craft_name)
	craft_desc = _label("", 18, Color(0.78, 0.82, 0.9), true)
	craft_detail.add_child(craft_desc)
	craft_tiles = VBoxContainer.new()
	craft_detail.add_child(craft_tiles)
	craft_cost = _label("", 15, RUNE, true)
	craft_detail.add_child(craft_cost)
	var qrow := HBoxContainer.new()
	qrow.alignment = BoxContainer.ALIGNMENT_CENTER
	qrow.add_theme_constant_override("separation", 12)
	craft_detail.add_child(qrow)
	var ql := _label("Quantité :", 18, Color(0.78, 0.82, 0.9), false)
	ql.autowrap_mode = TextServer.AUTOWRAP_OFF
	qrow.add_child(ql)
	craft_spin = QtyPicker.new(1, 99, 1)
	craft_spin.value_changed.connect(func(_v): _update_recipe())
	qrow.add_child(craft_spin)
	craft_make = _button("FABRIQUER", 22, true)
	craft_make.custom_minimum_size = Vector2(260, 56)
	craft_make.pressed.connect(_craft)
	var mc := CenterContainer.new()
	mc.add_child(craft_make)
	craft_detail.add_child(mc)
	craft_msg = _label("", 17, Color(0.6, 1.0, 0.7), true)
	craft_detail.add_child(craft_msg)
	var back := _button("RETOUR", 20)
	craft_back_btn = back
	back.pressed.connect(func(): _show_view(main_view))
	craft_view.add_child(back)


func _show_view(v: Control) -> void:
	for x in [main_view, offer_view, craft_view, upgrade_view, chal_view, rifle_view, shock_view, quest_view]:
		x.visible = x == v
	if v == main_view:
		launch_b.call_deferred("grab_focus")
		_refresh()
	elif v == craft_view:
		recipe = {}
		craft_msg.text = ""
		# recettes débloquées par la quête : absentes avant
		for b in craft_list.get_children():
			var r: Dictionary = b.get_meta("recipe")
			b.visible = not r.has("unlock") or Settings.unlocks.has(r["unlock"])
			var lk: String = Items.Jobs.recipe_lock(r)
			b.text = "  " + Items.LIST[r["id"]]["name"] + ("\n  VERROUILLÉ · %s" % lk.to_lower() if lk != "" else "")
			b.modulate = Color(1, 1, 1, 0.6) if lk != "" else Color.WHITE
		_update_recipe()
		if craft_list.get_child_count() > 0:
			(craft_list.get_child(0) as Button).call_deferred("grab_focus")
	elif v == chal_view:
		chal_view_msg.text = ""
		_refresh_challenges(true)
	elif v == quest_view:
		quest_view_msg.text = ""
		_refresh_quests(true)
	elif v == upgrade_view:
		upg_msg.text = ""
		_refresh_upgrades()
		upg_back_btn.call_deferred("grab_focus")
	elif v == shock_view:
		shock_msg.text = ""
		_refresh_shock()
		(shock_craft_btn if not Settings.shock_owned and not shock_craft_btn.disabled else shock_back_btn).call_deferred("grab_focus")
	elif v == rifle_view:
		rifle_msg.text = ""
		_refresh_rifle()
		(rifle_craft_btn if not Settings.rifle_owned and not rifle_craft_btn.disabled else rifle_back_btn).call_deferred("grab_focus")
	else:
		offer_msg.text = ""
		_refresh_offer()
		offer_back_btn.call_deferred("grab_focus")


## Bouton d'une recette de la liste CRÉATION (surbrillance par la quête).
func recipe_button(id: String) -> Button:
	for b in craft_list.get_children():
		if (b.get_meta("recipe") as Dictionary)["id"] == id:
			return b
	return null


func _pick_recipe(r: Dictionary) -> void:
	recipe = r
	craft_spin.value = 1
	craft_msg.text = ""
	_update_recipe()


func _update_recipe() -> void:
	for c in craft_detail.get_children():
		c.visible = not recipe.is_empty()
	if recipe.is_empty():
		craft_name.visible = true
		craft_name.text = "Choisis un objet à gauche"
		return
	var it: Dictionary = Items.LIST[recipe["id"]]
	craft_icon.texture = load(it["icon"])
	craft_name.text = it["name"]
	craft_desc.text = it["desc"] + "\nTu en as : %d" % Items.count(p, recipe["id"])
	if it.get("equip", false):   # équipement : caractéristiques au niveau 1, panoplie, un seul exemplaire
		var E = load("res://scripts/equipment.gd")
		var d: Dictionary = E.def(recipe["id"])
		var v: Array = E.values(recipe["id"], 1)
		var st: String = E.fmt(d["stat1"], v[0]) + (("  ·  " + E.fmt(d["stat2"], v[1])) if d["stat2"] != "" and v[1] > 0.0 else "")
		craft_desc.text = "%s\n%s · %s\nNiveau 1 : %s%s" % [it["desc"], "Panoplie " + E.set_short(d["set"]),
			String(E.SLOT_NAMES.get(d["slot"], "")).capitalize(), st, ""]
	craft_spin.set_range(1, maxi(1, Items.max_craft(p, recipe)))
	var n := int(craft_spin.value)
	var rc := Items.cost(recipe)
	for c in craft_tiles.get_children():
		craft_tiles.remove_child(c)
		c.queue_free()
	craft_tiles.add_child(CostTiles.make(rc, p, n, 64))
	craft_cost.text = ""
	if rc != recipe["cost"]:
		craft_cost.text += "(herboriste niveau %d : coût réduit)" % Items.Jobs.level("herb")
	craft_make.disabled = Items.max_craft(p, recipe) < n
	var q := int(recipe.get("qty", 1))
	craft_make.text = "FABRIQUER ×%d" % n + ("  (%d %s)" % [n * q, it["name"].to_lower()] if q > 1 else "")
	var lock: String = Items.Jobs.recipe_lock(recipe)
	if lock != "":   # recette de métier pas encore ouverte (grande potion : herboriste niveau 20)
		craft_make.text = "VERROUILLÉ"
		craft_make.disabled = true
		craft_cost.text += "\nVERROUILLÉ · " + lock.to_lower().capitalize()


func _craft() -> void:
	var n := int(craft_spin.value)
	if Items.craft(p, recipe, n):   # (expérience d'herboriste : Items.craft)
		craft_msg.text = "+%d %s · dans ton inventaire" % [n * int(recipe.get("qty", 1)), Items.LIST[recipe["id"]]["name"].to_lower()]
		Sfx.play("coin", -2.0, 1.1)
	else:
		craft_msg.text = "Pas assez de ressources."
	_update_recipe()


func _inset() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.07, 0.08, 0.12, 0.9)
	s.set_corner_radius_all(4)
	s.border_color = Color(0.25, 0.92, 0.86, 0.25)
	s.set_border_width_all(1)
	s.set_content_margin_all(16)
	return s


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
	var base := Color(0.10, 0.30, 0.32) if primary else STONE_LIGHT
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = base.lightened(0.18) if state in ["hover", "focus"] else (base.darkened(0.2) if state == "pressed" else base)
		s.set_corner_radius_all(4)
		s.border_color = RUNE if state in ["hover", "focus"] or primary else RUNE_DIM
		s.set_border_width_all(2)
		s.set_content_margin_all(10)
		b.add_theme_stylebox_override(state, s)
	b.add_theme_color_override("font_color", Color(0.9, 1.0, 0.98) if primary else Color(0.82, 0.86, 0.95))
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	return b


## Niveau de réputation atteint (index dans LEVELS).
func _in_z2() -> bool:
	return p != null and p.get("main") != null and p.main.has_method("in_zone2") and p.main.in_zone2(p.global_position)


## Menu ouvert à la Sphère des échos (sphère courante de main.gd).
func _at_echo() -> bool:
	return p != null and p.get("main") != null and p.main.get("orb_echo") != null and p.main.orb == p.main.orb_echo


static func level_of(_rep: int) -> int:
	return Prog.rank()   # rang explicite (passage par offrande)


func _refresh() -> void:
	# zone 2 débloquée : bouton VOYAGER ; dans la zone 2, pas de défense (mini-jeu de la forêt)
	# Sphère des échos (Le chant des sphères) : tout est commun avec la sphère de la forêt sauf l'arme
	# (ONDE DE CHOC au lieu du pistolet) ; pas de défense non plus.
	var z2 := _in_z2()
	var ec := _at_echo()
	travel_b.visible = Settings.zone2_unlocked
	travel_b.text = "✦  VOYAGER : RETOUR À LA FORÊT" if z2 else "✦  VOYAGER : TERRES DE BRAISE"
	travel_echo_b.visible = Settings.echo_awake
	travel_echo_b.text = "✦  VOYAGER : SPHÈRE DE LA FORÊT" if ec else "✦  VOYAGER : SPHÈRE DES ÉCHOS"
	title_lbl.text = "◆  SPHÈRE DE LA BRAISE  ◆" if z2 else ("◆  SPHÈRE DES ÉCHOS  ◆" if ec else "◆  SPHÈRE DE LA FORÊT  ◆")
	launch_b.visible = not z2 and not ec
	launch_note.visible = not z2 and not ec
	upg_btn.text = "FUSIL D'ASSAUT" if z2 else (String(AD.V["weapon.shock.name"]) if ec else "AMÉLIORATIONS")
	view.visible = not z2 and not ec
	view_rifle.visible = z2
	view_shock.visible = ec
	left_name.text = String(AD.V["weapon.rifle.name"]) if z2 else (String(AD.V["weapon.shock.name"]) if ec else "PISTOLET USÉ")
	if z2:
		left_note.text = "Forgé dans la braise · AMÉLIORATIONS : bouton FUSIL D'ASSAUT" if Settings.rifle_owned \
			else "La sphère de la braise peut le forger (bouton FUSIL D'ASSAUT)"
	elif ec:
		left_note.text = ("Forgée par l'écho · AMÉLIORATIONS : bouton %s" if Settings.shock_owned
			else "La Sphère des échos peut la forger (bouton %s)") % String(AD.V["weapon.shock.name"])
	else:
		left_note.text = "Cristal éteint · la sphère pourrait peut-être le rallumer"
	var rep: int = Settings.reputation
	var lv := level_of(rep)
	level_name.text = LEVELS[lv][0]
	level_num.text = "Niveau %d / %d" % [lv + 1, LEVELS.size()]
	if lv < LEVELS.size() - 1:
		var a: int = LEVELS[lv][1]
		var b: int = LEVELS[lv + 1][1]
		rep_bar.max_value = b - a
		rep_bar.value = rep - a
		rep_txt.text = "%d / %d réputation · prochain niveau : %s" % [rep, b, LEVELS[lv + 1][0]]
		if rep >= b:
			if Prog.next_rank_name() != "":
				rep_txt.text = "%d / %d réputation · OFFRANDE : passer au rang %s" % [rep, b, LEVELS[lv + 1][0]]
			else:
				rep_txt.text = "%d / %d réputation · %s : bientôt disponible" % [rep, b, LEVELS[lv + 1][0]]
	else:
		rep_bar.max_value = 1
		rep_bar.value = 1
		rep_txt.text = "%d réputation · niveau maximum" % rep
	for c in level_row.get_children():
		c.queue_free()
	for i in LEVELS.size():
		var l := Label.new()
		l.text = "◆" if i <= lv else "◇"
		l.tooltip_text = LEVELS[i][0]
		l.add_theme_font_size_override("font_size", 26)
		l.add_theme_color_override("font_color", RUNE if i <= lv else Color(0.4, 0.45, 0.55))
		level_row.add_child(l)
	_set_tab(tab)


func _set_tab(_t: int) -> void:
	tab = 0   # le corps montre la quête principale ; QUÊTES et DÉFIS ouvrent leur interface
	var qr := 0
	var qa := 0
	for d in _sphere_quests():
		match Prog.side_state(d["id"]):
			"done":
				qr += 1
			"active":
				qa += 1
	tab_quests.text = "QUÊTES  ▸" + ("   (%d à valider)" % qr if qr > 0 else "")
	tab_quests.modulate = Color(1.0, 0.9, 0.55) if qr > 0 else Color.WHITE
	tab_quests.disabled = not quests_unlocked()
	var rc := Chal.ready_count()
	tab_challenges.text = "DÉFIS  ▸" + ("   (%d à valider)" % rc if rc > 0 else "")
	tab_challenges.modulate = Color(1.0, 0.9, 0.55) if rc > 0 else Color.WHITE
	for c in chal_box.get_children():
		chal_box.remove_child(c)
		c.queue_free()
	chal_btns.clear()
	var q = p.main.quest if p and p.get("main") else null
	var qt: String = q.tr_step.text if q and q.tr_step else ""
	tab_body.text = ("[color=#ffd98a]Chapitre 1 · Une stèle, une forêt[/color]\n" + qt) if qt != "" else "[i]Aucune quête pour l'instant.[/i]"
	if not quests_unlocked():
		tab_body.text += "\n\n[i]Les quêtes de la sphère se débloqueront plus tard.[/i]"
	else:
		tab_body.text += "\n\n[color=#ffd98a]Quêtes de la sphère[/color] : %d en cours%s · ouvre QUÊTES ▸" % [qa, (", %d à valider" % qr) if qr > 0 else ""]


# ------------------------------------------------------------------ interface DÉFIS

func _build_challenges(col: VBoxContainer) -> void:
	chal_view = VBoxContainer.new()
	chal_view.visible = false
	chal_view.add_theme_constant_override("separation", 10)
	chal_view.custom_minimum_size = Vector2(1240, 0)
	col.add_child(chal_view)
	chal_view.add_child(_label("DÉFIS DE LA SPHÈRE", 34, Color(1.0, 0.85, 0.5), true))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	chal_view.add_child(top)
	chal_perm_btn = _button("PERMANENTS", 20)
	chal_perm_btn.custom_minimum_size = Vector2(260, 48)
	chal_perm_btn.pressed.connect(func(): _set_chal_cat("permanent"))
	top.add_child(chal_perm_btn)
	chal_week_btn = _button("HEBDOMADAIRES", 20)
	chal_week_btn.custom_minimum_size = Vector2(260, 48)
	chal_week_btn.pressed.connect(func(): _set_chal_cat("hebdo"))
	top.add_child(chal_week_btn)
	chal_reset = _label("", 16, Color(0.7, 0.75, 0.85), false)
	chal_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chal_reset.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	chal_reset.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(chal_reset)
	chal_info = _label("", 16, Color(0.7, 0.75, 0.85), false)
	chal_view.add_child(chal_info)
	chal_scroll = ScrollContainer.new()
	chal_scroll.custom_minimum_size = Vector2(1240, 470)
	chal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chal_scroll.follow_focus = true
	chal_view.add_child(chal_scroll)
	chal_grid = GridContainer.new()
	chal_grid.columns = 2
	chal_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chal_grid.add_theme_constant_override("h_separation", 12)
	chal_grid.add_theme_constant_override("v_separation", 12)
	chal_scroll.add_child(chal_grid)
	chal_view_msg = _label("", 17, Color(0.6, 1.0, 0.7), true)
	chal_view.add_child(chal_view_msg)
	chal_back_btn = _button("RETOUR", 20)
	chal_back_btn.pressed.connect(func(): _show_view(main_view))
	chal_view.add_child(chal_back_btn)


func _set_chal_cat(cat: String) -> void:
	chal_cat = cat
	_refresh_challenges(true)


## Remplit la grille des défis de la catégorie choisie ; focus : 1er VALIDER disponible (sinon l'onglet).
func _refresh_challenges(focus := false) -> void:
	chal_perm_btn.modulate = Color.WHITE if chal_cat == "permanent" else Color(1, 1, 1, 0.55)
	chal_week_btn.modulate = Color.WHITE if chal_cat == "hebdo" else Color(1, 1, 1, 0.55)
	for cat_btn in [[chal_perm_btn, "permanent", "PERMANENTS"], [chal_week_btn, "hebdo", "HEBDOMADAIRES"]]:
		var n := 0
		for d in Chal.defs(cat_btn[1]):
			if Chal.done(d["id"]):
				n += 1
		(cat_btn[0] as Button).text = cat_btn[2] + ("  (%d)" % n if n > 0 else "")
	chal_reset.text = ("Renouvellement dans " + Chal.reset_text()) if chal_cat == "hebdo" else "LB / RB : changer de catégorie"
	for c in chal_grid.get_children():
		chal_grid.remove_child(c)
		c.queue_free()
	chal_btns.clear()
	if focus:   # nouvelle catégorie : en haut de la liste
		chal_scroll.scroll_vertical = 0
	if not Chal.unlocked():
		chal_info.text = "La sphère ne t'a encore lancé aucun défi. Continue l'aventure : elle te mettra bientôt à l'épreuve."
		if focus:
			_focus.call_deferred(chal_back_btn)
		return
	chal_info.text = "Chaque défi a plusieurs étapes : VALIDE une étape pour sa récompense, l'étape suivante demande plus et rapporte bien plus." \
		if chal_cat == "permanent" else "Défis du mini-jeu de défense (LANCER LA DÉFENSE), remis à zéro chaque lundi. Une seule étape chacun."
	var first: Button = null
	# à valider d'abord, puis en cours, puis terminés (ordre du classeur sinon)
	var lst: Array = Chal.defs(chal_cat)
	var order := {}
	for i in lst.size():
		var cid: String = lst[i]["id"]
		order[cid] = i + (0 if Chal.done(cid) else (1000 if not Chal.finished(cid) else 2000))
	lst.sort_custom(func(a, b): return order[a["id"]] < order[b["id"]])
	for d in lst:
		var card := _chal_card(d)
		chal_grid.add_child(card)
		var b: Button = chal_btns.get(d["id"])
		if first == null and b != null and not b.disabled:
			first = b
	if focus:
		_focus.call_deferred(first if first else (chal_perm_btn if chal_cat == "permanent" else chal_week_btn))


func _focus(b: Control) -> void:
	if is_instance_valid(b) and b.is_inside_tree() and b.is_visible_in_tree():
		b.grab_focus()


static func _fmt_sec(sec: int) -> String:
	return "%d:%02d" % [sec / 60, sec % 60]


func _chal_card(d: Dictionary) -> Control:
	var id: String = d["id"]
	var fin := Chal.finished(id)
	var ready := Chal.done(id)
	var pc := PanelContainer.new()
	pc.custom_minimum_size = Vector2(608, 0)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.07, 0.1, 0.92) if not fin else Color(0.04, 0.09, 0.07, 0.92)
	st.border_color = Color(1.0, 0.85, 0.5) if ready else (Color(0.4, 0.9, 0.55, 0.6) if fin else RUNE_DIM)
	st.set_border_width_all(2 if ready else 1)
	st.set_corner_radius_all(6)
	st.set_content_margin_all(12)
	pc.add_theme_stylebox_override("panel", st)
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 5)
	pc.add_child(c)
	var head := HBoxContainer.new()
	c.add_child(head)
	var nm := _label(String(d["name"]), 21, Color(1.0, 0.85, 0.5), false)
	nm.autowrap_mode = TextServer.AUTOWRAP_OFF
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(nm)
	var nt := Chal.n_tiers(id)
	var t := Chal.tier(id)
	if nt > 1:
		var pips := ""
		for i in nt:
			pips += "◆" if i < t else ("◈" if i == t else "◇")
		var pl := _label("%s   %s" % ["TERMINÉ" if fin else "ÉTAPE %d / %d" % [t + 1, nt], pips], 16, RUNE, false)
		pl.autowrap_mode = TextServer.AUTOWRAP_OFF
		head.add_child(pl)
	c.add_child(_label(Chal.desc(id), 17, Color(0.85, 0.88, 0.95), false))
	var pr := Chal.progress(id)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	bar.max_value = maxi(1, pr[1])
	bar.value = pr[0]
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.03, 0.04, 0.06)
	bg.set_corner_radius_all(7)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 0.8, 0.4) if ready else (Color(0.4, 0.9, 0.55) if fin else RUNE)
	fill.set_corner_radius_all(7)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	c.add_child(bar)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	c.add_child(foot)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(info)
	var ptxt := "%d / %d" % [pr[0], pr[1]]
	match String(d["type"]):
		"def_endless":
			ptxt = "%s / %s tenues" % [_fmt_sec(pr[0]), _fmt_sec(pr[1])]
		"def_speed":
			var best := float(Chal.week_log().get("speed", 0.0))
			ptxt = ("Meilleur temps de la semaine : %s · objectif : %d min" % [_fmt_sec(int(best)), pr[1]]) if best > 0.0 \
				else "Pas encore réussi cette semaine · objectif : %d min" % pr[1]
		"def_zone1", "def_zone2", "def_zone3", "def_sky":
			ptxt = "Réussi cette semaine" if pr[0] >= pr[1] else "Pas encore réussi cette semaine"
	info.add_child(_label(ptxt, 15, Color(0.7, 0.75, 0.85), false))
	var cur := Chal.cur(id)
	if not fin:
		info.add_child(_label("Récompense : +%d réputation · +%d XP" % [int(cur["rep"]), int(cur["xp"])], 15, Color(1.0, 0.85, 0.5), false))
	if fin:
		var ok := _label("TERMINÉ ✔" if nt > 1 else "RÉUSSI ✔", 18, Color(0.6, 1.0, 0.7), false)
		ok.autowrap_mode = TextServer.AUTOWRAP_OFF
		foot.add_child(ok)
	else:
		var b := _button("VALIDER" if ready else "EN COURS", 18, ready)
		b.custom_minimum_size = Vector2(140, 46)
		b.disabled = not ready
		if not ready:
			b.modulate = Color(1, 1, 1, 0.45)
		b.pressed.connect(func(): _claim(id))
		foot.add_child(b)
		chal_btns[id] = b
	return pc


# ------------------------------------------------------------------ interface QUÊTES

## Quêtes données par la sphère (les autres viennent d'un PNJ).
## Quêtes de la sphère ; celles d'un niveau minimum (Le chant des sphères : niveau 10) n'apparaissent pas avant.
func _sphere_quests() -> Array:
	return AD.SIDE_QUESTS.filter(func(d): return String(d.get("giver", "sphère")) == "sphère" \
		and (Prog.side_state(d["id"]) != "" or (Prog.level() >= int(d.get("min_lv", 0)) and Prog.main_gate(d["id"]) == "")))


func _build_quests(col: VBoxContainer) -> void:
	quest_view = VBoxContainer.new()
	quest_view.visible = false
	quest_view.add_theme_constant_override("separation", 10)
	quest_view.custom_minimum_size = Vector2(1240, 0)
	col.add_child(quest_view)
	quest_view.add_child(_label("QUÊTES DE LA SPHÈRE", 34, Color(1.0, 0.85, 0.5), true))
	var mp := PanelContainer.new()
	mp.add_theme_stylebox_override("panel", _inset())
	quest_view.add_child(mp)
	quest_main = RichTextLabel.new()
	quest_main.bbcode_enabled = true
	quest_main.fit_content = true
	quest_main.scroll_active = false
	quest_main.add_theme_font_size_override("normal_font_size", 17)
	quest_main.add_theme_color_override("default_color", Color(0.78, 0.82, 0.9))
	mp.add_child(quest_main)
	quest_scroll = ScrollContainer.new()
	quest_scroll.custom_minimum_size = Vector2(1240, 430)
	quest_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	quest_scroll.follow_focus = true
	quest_view.add_child(quest_scroll)
	quest_grid = GridContainer.new()
	quest_grid.columns = 2
	quest_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quest_grid.add_theme_constant_override("h_separation", 12)
	quest_grid.add_theme_constant_override("v_separation", 12)
	quest_scroll.add_child(quest_grid)
	quest_view_msg = _label("", 17, Color(0.6, 1.0, 0.7), true)
	quest_view.add_child(quest_view_msg)
	quest_back_btn = _button("RETOUR", 20)
	quest_back_btn.pressed.connect(func(): _show_view(main_view))
	quest_view.add_child(quest_back_btn)


## Cartes des quêtes de la sphère (à valider d'abord, puis à prendre, en cours, terminées).
func _refresh_quests(focus := false) -> void:
	var q = p.main.quest if p and p.get("main") else null
	var qt: String = q.tr_step.text if q and q.tr_step else ""
	quest_main.text = ("[color=#ffd98a]Quête principale · Chapitre 1[/color]\n" + qt) if qt != "" else "[i]Aucune quête principale en cours.[/i]"
	for c in quest_grid.get_children():
		quest_grid.remove_child(c)
		c.queue_free()
	side_btns.clear()
	var order := {"done": 0, "": 1, "active": 2, "claimed": 3}
	var list := _sphere_quests()
	list.sort_custom(func(a, b): return int(order.get(Prog.side_state(a["id"]), 4)) < int(order.get(Prog.side_state(b["id"]), 4)))
	for d in list:
		var card := _side_card(d)
		card.custom_minimum_size = Vector2(614, 0)
		quest_grid.add_child(card)
	if focus:
		quest_scroll.scroll_vertical = 0
		var first: Button = null
		for k in side_btns:
			if not side_btns[k].disabled:
				first = side_btns[k]
				break
		_focus.call_deferred(first if first != null else quest_back_btn)


## Onglet QUÊTES débloqué par la quête principale (étape 8) ou dès qu'une quête secondaire existe.
func quests_unlocked() -> bool:
	var q = p.main.quest if p and p.get("main") else null
	return not Settings.side_quests.is_empty() or (q != null and int(q.step) >= 13) or (EQ.min_level() > 0 and EQ.available())   # étape 13 : quête du donjon ; Le chant des sphères (niveau 10 + étape de la quête principale)


func _side_card(d: Dictionary) -> Control:
	var pc := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.08, 0.04, 0.05, 0.92)
	st.border_color = Color(0.9, 0.35, 0.25, 0.7)
	st.set_border_width_all(1)
	st.set_corner_radius_all(4)
	st.set_content_margin_all(10)
	pc.add_theme_stylebox_override("panel", st)
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	pc.add_child(r)
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(c)
	var id: String = d["id"]
	var state := Prog.side_state(id)
	var nm := _label(String(d["name"]) + "   ·   quête secondaire", 20, Color(1.0, 0.7, 0.55), false)
	nm.autowrap_mode = TextServer.AUTOWRAP_OFF
	c.add_child(nm)
	c.add_child(_label(String(d["desc"]) if state == "" else "▸ " + String(d["goal"]) + ("   ✔" if state in ["done", "claimed"] else ""), 16, Color(0.8, 0.8, 0.88), true))
	var rew := "Récompense : +%d réputation · +%d XP" % [int(d["rep"]), int(d["xp"])]
	for rw in d.get("rewards", []):
		rew += " · %s ×%d" % [Items.LIST[rw[0]]["name"], int(rw[1])]
	if state == "" and String(d.get("item", "")) != "":
		rew = "Reçu en acceptant : %s ×%d   ·   %s" % [Items.LIST[d["item"]]["name"], int(d["item_n"]), rew]
	c.add_child(_label(rew, 15, Color(1.0, 0.85, 0.5), true))
	if state == "claimed":
		var ok := _label("TERMINÉE ✔", 18, Color(0.6, 1.0, 0.7), false)
		ok.autowrap_mode = TextServer.AUTOWRAP_OFF
		r.add_child(ok)
	else:
		var b := _button("ACCEPTER" if state == "" else ("VALIDER" if state == "done" else "EN COURS"), 18, true)
		b.custom_minimum_size = Vector2(140, 48)
		b.disabled = state == "active"
		b.pressed.connect(func(): _side_action(id))
		r.add_child(b)
		side_btns[id] = b
	return pc


func _side_action(id: String) -> void:
	var d := Prog.side_def(id)
	match Prog.side_state(id):
		"":
			if Prog.accept_side(id, p):
				chal_msg = "Quête acceptée : %s." % d["name"]
				if String(d.get("item", "")) != "":
					chal_msg += "  Tu reçois : %s ×%d." % [Items.LIST[d["item"]]["name"], int(d["item_n"])]
				if p and p.hud:
					p.hud.show_center(String(d["name"]), String(d["goal"]), 3.0)
		"done":
			var res := Prog.claim_side(id, p)
			if res.is_empty():
				return
			chal_msg = "Quête terminée : +%d réputation · +%d XP" % [res[0] + res[1], res[2]]
			if res[1] > 0:
				chal_msg += " (%d gardés en réserve pour le rang suivant)" % res[1]
		_:
			return
	Sfx.play("coin", 0.0, 1.2)
	if p and p.main and p.main.has_method("save_now"):
		p.main.save_now()
	_refresh()
	_refresh_quests(false)
	quest_view_msg.text = chal_msg
	chal_msg = ""
	var nb: Button = side_btns.get(id)
	_focus.call_deferred(nb if nb != null and not nb.disabled else quest_back_btn)


## VALIDER : demande confirmation si plus de chal.xp_warn de l'XP de l'étape serait perdue (plafond du rang).
func _claim(id: String) -> void:
	var loss := Chal.xp_loss(id)
	if Chal.done(id) and loss[1] > 0 and float(loss[0]) > float(loss[1]) * float(AD.V.get("chal.xp_warn", 0.5)) and p and p.hud:
		p.hud.confirm("ATTENTION : XP PERDUE",
			"Ton rang plafonne l'expérience : %d XP sur %d seront perdus (%d %%).\nPasse au rang supérieur (OFFRANDE) pour les garder.\n\nVeux-tu tout de même valider ce défi ?"
			% [loss[0], loss[1], int(round(100.0 * loss[0] / loss[1]))], func(): _do_claim(id))
		return
	_do_claim(id)


func _do_claim(id: String) -> void:
	var d := Chal.def(id)
	var stage := Chal.tier(id) + 1
	var res := Prog.claim_challenge(id)
	if res.is_empty():
		return
	var msg := "%s%s réussi : +%d réputation · +%d XP" % [String(d["name"]), (" (étape %d)" % stage) if Chal.n_tiers(id) > 1 else "", res[0] + res[1], res[2]]
	if res[1] > 0:
		msg += " (%d gardés en réserve pour le rang suivant)" % res[1]
	Sfx.play("coin", 0.0, 1.2)
	if p and p.get("main") and p.main.has_method("save_now"):
		p.main.save_now()
	_refresh_challenges(false)
	chal_view_msg.text = msg
	var nb: Button = chal_btns.get(id)
	if nb == null or nb.disabled:
		for k in chal_btns:
			if not chal_btns[k].disabled:
				nb = chal_btns[k]
				break
	_focus.call_deferred(nb if nb != null and not nb.disabled else chal_back_btn)


func open(player) -> void:
	p = player
	visible = true
	view.reset_pose()
	view_rifle.reset_pose()
	view_shock.reset_pose()
	_show_view(main_view)
	launch_b.call_deferred("grab_focus")


func next_page(dir: int) -> void:
	if chal_view.visible:   # LB / RB : PERMANENTS / HEBDOMADAIRES
		_set_chal_cat("hebdo" if dir > 0 else "permanent")


## Échap / B dans un sous-menu (offrande, création) : retour au menu de la sphère.
func handle(ev: InputEvent) -> bool:
	if main_view.visible:
		return false
	if ev.is_action_pressed("ui_cancel") or (ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE) \
			or (ev is InputEventJoypadButton and ev.pressed and ev.button_index == JOY_BUTTON_B):
		_show_view(main_view)
		return true
	return false
