extends Node
## Quête guidée de l'aventure — CHAPITRE 1 : « Une stèle, une forêt ».
##  Étape 1 : consulter le livre aux abords de la stèle (validée en refermant le livre).
##  Étape 2 : récupérer 10 feuilles auprès des chats mousse (compteur ; le chat mousse le plus proche
##            est indiqué jusqu'à la première feuille).
##  Étape 3 : confectionner des potions de vie (2) à la stèle, puis en boire une depuis l'inventaire,
##            avec les boutons à utiliser mis en surbrillance.
##  Étape 4 : « Étape à venir ».
## Pendant les étapes 1 à 3 : un chemin lumineux au sol relie le joueur à la cible, et un losange
## flotte au-dessus d'elle. Progression sauvegardée (save_game.gd).

const UI = preload("res://scripts/ui.gd")
const Items = preload("res://scripts/items.gd")

const CHAPTER := "CHAPITRE 1"
const CHAPTER_NAME := "Une stèle, une forêt"
const LEAVES_GOAL := 10
const POTIONS_GOAL := 2
const PATH_STEP := 1.4          # écart entre deux lumières du chemin (m)
const PATH_MAX := 110           # nombre max de lumières

var main
var p                           # joueur suivi (le premier)
var hud
var step := 1
var leaves := 0                 # étape 2 : feuilles récupérées pendant l'étape
var first_leaf := false
var crafted := 0                # étape 3 : potions confectionnées pendant l'étape
var intro_done := false

var _last_leaves := 0
var _last_potions := 0
var _book_was_open := false
var _target_moss: Node3D = null
var _retarget_t := 0.0
var _t := 0.0

# --- 3D : chemin lumineux + losange
var path_mm: MultiMeshInstance3D
var marker: Node3D
# --- interface (dans l'interface du joueur, par-dessus les menus)
var tracker: PanelContainer
var tr_chapter: Label
var tr_name: Label
var tr_step: Label
var intro: VBoxContainer
var hint: Label
var frames: Array[Panel] = []
var frame_targets: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS     # les menus mettent le jeu en pause
	p = main.players[0]
	hud = p.hud
	_last_leaves = p.moss_leaves
	_last_potions = p.potions
	_build_3d()
	_build_ui()
	if intro_done:
		tracker.modulate.a = 1.0
		intro.visible = false
	else:
		_play_intro()
	_refresh_text()


# ------------------------------------------------------------------ construction

func _build_3d() -> void:
	path_mm = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sp := SphereMesh.new()
	sp.radius = 0.11
	sp.height = 0.22
	sp.radial_segments = 8
	sp.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sp.material = m
	mm.mesh = sp
	mm.instance_count = PATH_MAX
	mm.visible_instance_count = 0
	path_mm.multimesh = mm
	path_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(path_mm)
	path_mm.top_level = true
	marker = Node3D.new()
	main.add_child(marker)
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color = Color(1.0, 0.85, 0.35)
	for s in [1.0, -1.0]:
		var c := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0 if s > 0 else 0.32
		cm.bottom_radius = 0.32 if s > 0 else 0.0
		cm.height = 0.42
		cm.radial_segments = 4
		c.mesh = cm
		c.material_override = gold
		c.position.y = 0.21 * s
		marker.add_child(c)
	var li := OmniLight3D.new()
	li.light_color = Color(1.0, 0.85, 0.4)
	li.light_energy = 1.2
	li.omni_range = 4.0
	marker.add_child(li)
	marker.visible = false


func _build_ui() -> void:
	var root: Control = hud.root
	# suivi de quête, à droite (sous la mini-carte)
	tracker = PanelContainer.new()
	tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := UI.box(Color(0.05, 0.04, 0.12, 0.62), 12, 18.0, 12.0)
	st.border_color = Color(1.0, 0.82, 0.4, 0.35)
	st.set_border_width_all(1)
	tracker.add_theme_stylebox_override("panel", st)
	tracker.anchor_left = 1.0
	tracker.anchor_right = 1.0
	tracker.offset_left = -380
	tracker.offset_right = -16
	tracker.offset_top = 250
	tracker.modulate.a = 0.0
	root.add_child(tracker)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	tracker.add_child(col)
	tr_chapter = Label.new()
	tr_chapter.text = CHAPTER
	UI.style_title(tr_chapter, 26)
	col.add_child(tr_chapter)
	tr_name = Label.new()
	tr_name.text = CHAPTER_NAME
	tr_name.add_theme_font_size_override("font_size", 18)
	tr_name.add_theme_color_override("font_color", Color(1.0, 0.92, 0.75))
	col.add_child(tr_name)
	var sep := HSeparator.new()
	col.add_child(sep)
	tr_step = Label.new()
	tr_step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tr_step.custom_minimum_size = Vector2(340, 0)
	tr_step.add_theme_font_size_override("font_size", 17)
	tr_step.add_theme_color_override("font_color", Color(0.88, 0.92, 1.0))
	col.add_child(tr_step)
	# titre de chapitre (grand, au centre en haut) au début d'une nouvelle partie
	intro = VBoxContainer.new()
	intro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro.alignment = BoxContainer.ALIGNMENT_CENTER
	intro.anchor_left = 0.5
	intro.anchor_right = 0.5
	intro.anchor_top = 0.12
	intro.anchor_bottom = 0.12
	intro.offset_left = -500
	intro.offset_right = 500
	intro.modulate.a = 0.0
	root.add_child(intro)
	var big := Label.new()
	big.text = CHAPTER
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(big, 84)
	intro.add_child(big)
	var bname := Label.new()
	bname.text = CHAPTER_NAME
	bname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bname.add_theme_font_size_override("font_size", 36)
	bname.add_theme_color_override("font_color", Color(1.0, 0.92, 0.75))
	bname.add_theme_constant_override("outline_size", 8)
	bname.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.15, 0.8))
	intro.add_child(bname)
	# phrase d'aide (bas de l'écran) et cadres de surbrillance : par-dessus les menus
	hint = Label.new()
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.anchor_left = 0.5
	hint.anchor_right = 0.5
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = -480
	hint.offset_right = 480
	hint.offset_top = -150
	hint.offset_bottom = -100
	hint.add_theme_font_size_override("font_size", 24)
	hint.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	hint.add_theme_constant_override("outline_size", 10)
	hint.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1, 0.95))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hb := StyleBoxFlat.new()
	hb.bg_color = Color(0.04, 0.03, 0.1, 0.85)
	hb.set_corner_radius_all(10)
	hb.border_color = Color(1.0, 0.85, 0.35, 0.6)
	hb.set_border_width_all(2)
	hb.content_margin_left = 18
	hb.content_margin_right = 18
	hb.content_margin_top = 6
	hb.content_margin_bottom = 6
	hint.add_theme_stylebox_override("normal", hb)
	root.add_child(hint)
	for i in 2:
		var f := Panel.new()
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fs := StyleBoxFlat.new()
		fs.bg_color = Color(1.0, 0.85, 0.3, 0.08)
		fs.border_color = Color(1.0, 0.85, 0.3)
		fs.set_border_width_all(4)
		fs.set_corner_radius_all(8)
		fs.shadow_color = Color(1.0, 0.8, 0.3, 0.5)
		fs.shadow_size = 14
		f.add_theme_stylebox_override("panel", fs)
		f.visible = false
		root.add_child(f)
		frames.append(f)


func _play_intro() -> void:
	intro.visible = true
	var tw := create_tween()
	tw.tween_property(intro, "modulate:a", 1.0, 1.2)
	tw.tween_interval(3.0)
	tw.tween_property(intro, "modulate:a", 0.0, 1.0)
	tw.tween_callback(func():
		intro.visible = false
		intro_done = true)
	tw.tween_property(tracker, "modulate:a", 1.0, 0.8)


# ------------------------------------------------------------------ logique

func _process(delta: float) -> void:
	if not is_instance_valid(p):
		return
	_t += delta
	var target: Variant = null
	var guide_hint := ""
	var hl: Array = []
	match step:
		1:
			target = main.book.global_position + Vector3(0, 2.0, 0) if main.book else null
			var open: bool = hud.book_panel != null and hud.book_panel.visible
			if _book_was_open and not open:
				_next()
			_book_was_open = open
		2:
			var gained: int = p.moss_leaves - _last_leaves
			if gained > 0:
				leaves = mini(LEAVES_GOAL, leaves + gained)
				first_leaf = true
				_refresh_text()
			if leaves >= LEAVES_GOAL:
				_next()
			elif not first_leaf:
				_retarget_t -= delta
				if _retarget_t <= 0.0 or not is_instance_valid(_target_moss) or not _target_moss.is_in_group("creature_pet"):
					_retarget_t = 1.0
					_target_moss = _nearest_moss()
				if is_instance_valid(_target_moss):
					target = _target_moss.global_position + Vector3(0, 1.8, 0)
		3:
			var made: int = p.potions - _last_potions
			var om = hud.world_orb_panel
			var inv = hud.inventory_panel
			if made > 0:
				crafted += made
				_refresh_text()
			if om != null and om.visible:
				# guide dans le menu de la sphère
				if crafted < POTIONS_GOAL:
					if om.main_view.visible:
						guide_hint = "Ouvre CRÉATION"
						hl = [om.craft_btn]
					elif om.offer_view.visible:
						guide_hint = "Reviens en arrière"
						hl = [om.offer_back_btn]
					elif om.recipe.is_empty():
						guide_hint = "Choisis la POTION DE SOIN"
						hl = [om.craft_list.get_child(0)]
					else:
						guide_hint = "Règle la quantité sur %d, puis FABRIQUER" % (POTIONS_GOAL - crafted)
						hl = [om.craft_spin, om.craft_make]
				else:
					if om.craft_view.visible:
						guide_hint = "Potions prêtes ! Reviens en arrière"
						hl = [om.craft_back_btn]
					elif om.offer_view.visible:
						guide_hint = "Reviens en arrière"
						hl = [om.offer_back_btn]
					else:
						guide_hint = "Quitte la stèle"
						hl = [om.close_btn]
			elif crafted < POTIONS_GOAL:
				target = main.orb.global_position + Vector3(0, 3.4, 0)
			elif inv != null and inv.visible:
				if made < 0:
					_next()          # potion bue : étape validée
				elif p.hp >= p.max_hp() or p.potions <= 0:
					_next()          # santé déjà au maximum : rien à soigner, on ne bloque pas
				elif inv.selected != "potion_heal":
					guide_hint = "Choisis la POTION DE SOIN"
					hl = [inv.slot_of("potion_heal")]
				else:
					guide_hint = "Clique sur UTILISER pour boire la potion"
					hl = [inv.use_b]
			else:
				guide_hint = "Appuie sur %s pour ouvrir l'inventaire" % ("I" if p.kbm else "Select")
	_last_leaves = p.moss_leaves
	_last_potions = p.potions
	_update_path(target)
	_update_hint(guide_hint, hl)



func _next() -> void:
	step += 1
	_book_was_open = false
	_target_moss = null
	leaves = 0
	first_leaf = false
	crafted = 0
	Sfx.play("coin", -2.0, 1.4)
	if hud:
		hud.flash_message("Étape terminée !")
	_refresh_text()
	if main.has_method("save_now"):
		main.save_now()


func _refresh_text() -> void:
	if tr_step == null:
		return
	match step:
		1:
			tr_step.text = "Étape 1 : consulter le livre aux abords de la stèle"
		2:
			tr_step.text = "Étape 2 : récupérer des feuilles auprès des chats mousse   %d / %d" % [leaves, LEAVES_GOAL]
		3:
			tr_step.text = "Étape 3 : confectionner des potions de vie afin de récupérer votre santé   %d / %d" % [mini(crafted, POTIONS_GOAL), POTIONS_GOAL]
		_:
			tr_step.text = "Étape à venir"


func _nearest_moss() -> Node3D:
	var best: Node3D = null
	var bd := INF
	for c in get_tree().get_nodes_in_group("creature_pet"):
		var d: float = (c as Node3D).global_position.distance_to(p.global_position)
		if d < bd:
			bd = d
			best = c
	return best


## Chemin lumineux : des lumières posées au sol entre le joueur et la cible, avec une vague
## qui avance vers la cible ; le losange flotte au-dessus de la cible.
func _update_path(target: Variant) -> void:
	var mm := path_mm.multimesh
	if target == null:
		mm.visible_instance_count = 0
		marker.visible = false
		return
	var tgt: Vector3 = target
	marker.visible = true
	marker.global_position = tgt + Vector3(0, sin(_t * 2.5) * 0.15, 0)
	marker.rotation.y = _t * 1.5
	var a: Vector3 = p.global_position
	var flat := Vector2(tgt.x - a.x, tgt.z - a.z)
	var dist := flat.length()
	var n := mini(PATH_MAX, int(dist / PATH_STEP))
	var dir := flat.normalized()
	var k := 0
	for i in n:
		var d := 1.5 + i * PATH_STEP
		if d > dist - 1.0:
			break
		var x := a.x + dir.x * d
		var z := a.z + dir.y * d
		var y: float = main.stream.ground_y(x, z) + 0.18
		mm.set_instance_transform(k, Transform3D(Basis(), Vector3(x, y, z)))
		var wave := 0.5 + 0.5 * sin(i * 0.45 - _t * 6.0)
		mm.set_instance_color(k, Color(1.0, 0.85 + 0.1 * wave, 0.45, 0.35 + 0.6 * wave))
		k += 1
	mm.visible_instance_count = k


## Phrase d'aide + cadres dorés pulsants autour des éléments d'interface à utiliser.
func _update_hint(text: String, controls: Array) -> void:
	hint.text = text
	hint.visible = text != ""
	# dans un menu : suivi masqué, aide en haut de l'écran (le bas est occupé par les boutons)
	var in_menu: bool = hud.menu_open()
	tracker.visible = not in_menu
	if in_menu:
		hint.anchor_top = 0.0
		hint.anchor_bottom = 0.0
		hint.offset_top = 6
		hint.offset_bottom = 50
	else:
		hint.anchor_top = 1.0
		hint.anchor_bottom = 1.0
		hint.offset_top = -150
		hint.offset_bottom = -100
	for i in frames.size():
		var f := frames[i]
		var c: Control = controls[i] if i < controls.size() else null
		if c != null and is_instance_valid(c) and c.is_visible_in_tree():
			var r := c.get_global_rect().grow(6)
			f.global_position = r.position
			f.size = r.size
			f.visible = true
			f.modulate.a = 0.6 + 0.4 * sin(_t * 6.0)
		else:
			f.visible = false


# ------------------------------------------------------------------ sauvegarde

func to_dict() -> Dictionary:
	return {"step": step, "leaves": leaves, "first_leaf": first_leaf, "crafted": crafted, "intro": intro_done or step > 1}


func from_dict(d: Dictionary) -> void:
	step = int(d.get("step", 1))
	leaves = int(d.get("leaves", 0))
	first_leaf = bool(d.get("first_leaf", false))
	crafted = int(d.get("crafted", 0))
	intro_done = bool(d.get("intro", false))
