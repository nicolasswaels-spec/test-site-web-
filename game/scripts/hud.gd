extends CanvasLayer
## Interface en jeu : vie, munitions, bois, vagues, sphère, menus pause / fin.

const UI = preload("res://scripts/ui.gd")
const ItemsQ = preload("res://scripts/items.gd")
const HpBar = preload("res://scripts/hp_bar.gd")
## intérieur du verre de la fiole (fraction de la hauteur de l'image), mesuré par tools/key_vial.py
const VIAL_Y_TOP := 0.2204
const VIAL_Y_BOT := 0.8616
const Upg = preload("res://scripts/upgrades.gd")
const InventoryUI = preload("res://scripts/inventory_ui.gd")
const WorldInventory = preload("res://scripts/world_inventory.gd")
const BookUI = preload("res://scripts/book_ui.gd")
const TestPanel = preload("res://scripts/test_panel.gd")
const WorldMapUI = preload("res://scripts/world_map_ui.gd")
const WorldOrbMenu = preload("res://scripts/world_orb_menu.gd")
const CraftTable = preload("res://scripts/craft_table.gd")
const PenMenu = preload("res://scripts/pen_menu.gd")
const MerchantMenu = preload("res://scripts/merchant_menu.gd")
const DungeonMenu = preload("res://scripts/dungeon_menu.gd")
const DialogueUI = preload("res://scripts/dialogue_ui.gd")
const PauseMenu = preload("res://scripts/pause_menu.gd")
var craft_table_panel
var pen_panel
var merchant_panel
var dungeon_panel
var dialogue_panel   # dialogue avec un PNJ (Ronceux au cœur)

signal menu_pressed
signal retry_pressed

const VIGNETTE_SHADER := """
shader_type canvas_item;
uniform float strength = 0.0;
void fragment() {
	float d = length(UV - vec2(0.5));
	COLOR = vec4(0.9, 0.05, 0.05, smoothstep(0.25, 0.75, d) * strength);
}
"""


class Crosshair extends Control:
	var gap := 7.0
	var mode := 0
	func _draw() -> void:
		var c := size * 0.5
		if mode == 2:
			draw_arc(c, 10.0, 0.0, TAU, 24, Color(0, 0, 0, 0.6), 4.0)
			draw_arc(c, 10.0, 0.0, TAU, 24, Color(1, 1, 1, 0.9), 2.0)
			return
		if mode == 3:
			# point de visée discret quand on épaule
			draw_circle(c, 2.6, Color(0, 0, 0, 0.7))
			draw_circle(c, 1.6, Color(0.4, 1.0, 0.95, 0.95))
			return
		if mode == 1:
			draw_circle(c, 4.0, Color(0, 0, 0, 0.6))
			draw_circle(c, 2.5, Color.WHITE)
			return
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(c + d * gap, c + d * (gap + 9.0), Color(0, 0, 0, 0.6), 4.0)
			draw_line(c + d * gap, c + d * (gap + 9.0), Color.WHITE, 2.0)
		draw_circle(c, 1.6, Color.WHITE)


class HitMarker extends Control:
	## Croix de touche : blanche, dorée (tête), rouge et plus grande (coup qui tue). Petit « pop » à l'impact.
	const DUR := 0.32
	var t := 0.0
	var head := false
	var kill := false
	func _process(delta: float) -> void:
		if t > 0.0:
			t -= delta
			queue_redraw()
	func _draw() -> void:
		if t <= 0.0:
			return
		var k := t / DUR                       # 1 -> 0
		var c := size * 0.5
		var col := Color(1.0, 0.25, 0.2) if kill else (Color(1.0, 0.82, 0.2) if head else Color(1, 1, 1))
		col.a = clampf(k * 1.6, 0.0, 1.0)
		var pop := 1.0 + 0.35 * maxf(k - 0.6, 0.0) / 0.4   # légèrement plus grand au début
		var r0 := (9.0 if not kill else 11.0) * pop
		var r1 := (21.0 if not kill else 27.0) * pop
		var w := 3.5 if not kill else 4.5
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var dn: Vector2 = d.normalized()
			draw_line(c + dn * r0, c + dn * r1, Color(0, 0, 0, col.a * 0.7), w + 3.0)
			draw_line(c + dn * r0, c + dn * r1, col, w)


## Chiffres de dégâts (aventure) : partent du point touché, montent et s'effacent. Trois jeux de chiffres
## peints (OpenArt, assets/ui/dmg/<style>_<chiffre>.png) : normal (blanc), head (doré), crit (rouge).
class DamageNumbers extends Control:
	const DIR := "res://assets/ui/dmg/"
	const LIFE := 0.9
	const SIZES := {"normal": 34.0, "head": 42.0, "crit": 50.0, "poison": 26.0}
	const TINT := {"poison": Color(0.6, 1.0, 0.45)}   # poison : chiffres ordinaires teintés en vert
	var cam_of: Callable          # renvoie la caméra du joueur
	var items: Array = []         # {pos, n, style, t, dx}
	var tex := {}
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for st in SIZES:
			var arr: Array = []
			for d in 10:
				var pth := DIR + "%s_%d.png" % [("normal" if st == "poison" else st), d]
				arr.append(load(pth) if ResourceLoader.exists(pth) else null)
			tex[st] = arr
	func add(pos: Vector3, value: float, style: String) -> void:
		items.append({"pos": pos, "n": maxi(1, int(round(value))), "style": style, "t": 0.0, "dx": randf_range(-18.0, 18.0)})
		while items.size() > 14:
			items.pop_front()
	func _process(delta: float) -> void:
		if items.is_empty():
			return
		for it in items:
			it["t"] += delta
		items = items.filter(func(it): return it["t"] < LIFE)
		queue_redraw()
	func _draw() -> void:
		var cam: Camera3D = cam_of.call() if cam_of.is_valid() else null
		if cam == null:
			return
		for it in items:
			var p: Vector3 = it["pos"]
			if cam.is_position_behind(p):
				continue
			var sp := cam.unproject_position(p)
			var t: float = it["t"]
			var k := t / LIFE
			var st: String = it["style"]
			# pop au départ (plus marqué pour le critique), montée, fondu sur la fin
			var pop := 1.0 + (0.6 if st == "crit" else 0.35) * maxf(0.0, 1.0 - t / 0.12)
			var h: float = SIZES[st] * pop
			var a := 1.0 - clampf((k - 0.65) / 0.35, 0.0, 1.0)
			sp += Vector2(it["dx"] * k, -60.0 * k - 20.0)
			var digits := str(it["n"])
			var arr: Array = tex[st]
			var widths: Array[float] = []
			var total := 0.0
			for ch in digits:
				var tx: Texture2D = arr[int(ch)]
				var w := (h * tx.get_width() / tx.get_height()) if tx else h * 0.6
				widths.append(w)
				total += w * 0.86
			var x := sp.x - total * 0.5
			for i in digits.length():
				var tx: Texture2D = arr[int(digits[i])]
				if tx:
					var tc: Color = TINT.get(st, Color.WHITE)
					draw_texture_rect(tx, Rect2(Vector2(x, sp.y - h * 0.5), Vector2(widths[i], h)), false, Color(tc.r, tc.g, tc.b, a))
				x += widths[i] * 0.86


## Mini-carte tournante : la flèche du joueur pointe toujours vers le haut, c'est la carte qui tourne
## (le « N » suit le nord). Squelettes en rouge, sphère défendue en vert.
## Monde ouvert : remplacée par la vraie mini-carte (minimap_world.gd, carte peinte nord en haut).
class Minimap extends Control:
	const WaypointIcon = preload("res://scripts/waypoint.gd")
	var main
	var player
	const SCALE := 1.5          # pixels par mètre
	func _process(_d: float) -> void:
		queue_redraw()
	## Cercle tracé seulement à l'intérieur du radar (rayon lim autour de c).
	func _clipped_circle(c: Vector2, lim: float, center: Vector2, radius: float, col: Color) -> void:
		var n := 128
		var prev := center + Vector2(radius, 0)
		for i in range(1, n + 1):
			var a := TAU * i / n
			var pt := center + Vector2(cos(a), sin(a)) * radius
			if prev.distance_to(c) < lim and pt.distance_to(c) < lim:
				draw_line(prev, pt, col, 2.0)
			prev = pt

	var yaw := 0.0
	var world_view: Control = null   # monde ouvert : vraie mini-carte (minimap_world.gd) à la place du radar
	## Monde ouvert : la mini-carte peinte, sous le cadre en bois de la grande carte.
	func _world_view() -> void:
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(holder)
		world_view = load("res://scripts/minimap_world.gd").new()
		world_view.main = main
		world_view.p = player
		world_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		holder.add_child(world_view)
		load("res://scripts/ui.gd").add_frame(holder, "wood", 0.42)
	func _w2m(c: Vector2, origin: Vector3, w: Vector3) -> Vector2:
		return c + Vector2(w.x - origin.x, w.z - origin.z).rotated(yaw) * SCALE
	func _draw() -> void:
		if main == null or player == null:
			return
		if main.get("world"):
			if world_view == null:
				_world_view()
			world_view.p = player
			return
		var c := size * 0.5
		var r := size.x * 0.5
		draw_circle(c, r, Color(0.05, 0.04, 0.12, 0.72))
		var o: Vector3 = player.global_position
		yaw = player.rotation.y
		# limite de la zone en cours uniquement, coupée au bord du radar
		var zc: Vector3 = main.zone_center(main.zone)
		var zr: float = main.zone_radius(main.zone)
		_clipped_circle(c, r - 2.0, _w2m(c, o, zc), zr * SCALE, Color(0.45, 0.5, 1.0, 0.7))
		# constructions
		for st in main.structures.values():
			if is_instance_valid(st):
				var sp := _w2m(c, o, st.global_position)
				if sp.distance_to(c) < r - 3:
					draw_rect(Rect2(sp - Vector2(2, 2), Vector2(4, 4)), Color(0.85, 0.65, 0.4, 0.8))
		# squelettes
		for z in main.zombie_cache:
			if is_instance_valid(z):
				var zp := _w2m(c, o, z.global_position)
				if zp.distance_to(c) < r - 3:
					draw_circle(zp, 5.0 if z.is_boss else 3.0, Color(1.0, 0.2, 0.15))
		# monde ouvert : repère posé sur la grande carte (épingle dorée, épinglée au bord)
		if main.get("world") and main.get("waypoint") != null:
			var pp := _w2m(c, o, main.waypoint)
			if pp.distance_to(c) > r - 9:
				pp = c + (pp - c).normalized() * (r - 9)
			WaypointIcon.draw_icon(self, pp, 1.0)
		# SUIVI + : épingle dorée sur l'objectif de la quête guidée (épinglée au bord)
		var gn = main.get("guide_node")
		if main.get("world") and gn and gn.beacon and gn.beacon.visible:
			var gp := _w2m(c, o, gn.beacon.global_position)
			if gp.distance_to(c) > r - 9:
				gp = c + (gp - c).normalized() * (r - 9)
			WaypointIcon.draw_icon(self, gp, 1.0, Color(1.0, 0.8, 0.3))
		# sphère défendue (épinglée au bord si hors de portée)
		var op := _w2m(c, o, main.objective_pos())
		if op.distance_to(c) > r - 7:
			op = c + (op - c).normalized() * (r - 7)
		draw_circle(op, 6.0, Color(0, 0, 0, 0.7))
		draw_circle(op, 4.5, Color(1.0, 0.45, 0.1) if main.zone == 3 else Color(0.3, 1.0, 0.4))
		# joueur : flèche bleue orientée
		# alliés (autres joueurs) : points bleus
		for other in main.players:
			if other != player and is_instance_valid(other):
				var ap := _w2m(c, o, other.global_position)
				if ap.distance_to(c) > r - 7:
					ap = c + (ap - c).normalized() * (r - 7)
				draw_circle(ap, 5.5, Color(0, 0, 0, 0.7))
				draw_circle(ap, 4.0, Color(0.35, 0.65, 1.0))
		var fwd := Vector2(0, -1)
		var side := Vector2(1, 0)
		var pts := PackedVector2Array([c + fwd * 9.0, c - fwd * 6.0 + side * 6.0, c - fwd * 3.0, c - fwd * 6.0 - side * 6.0])
		draw_colored_polygon(pts, Color(0.35, 0.65, 1.0))
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color.WHITE, 1.5)
		draw_arc(c, r, 0, TAU, 64, Color(1, 1, 1, 0.5), 2.0)
		# « N » sur le bord, dans la direction du nord
		var npos := c + Vector2(0, -1).rotated(yaw) * (r - 11.0)
		draw_circle(npos, 9.0, Color(0.05, 0.04, 0.12, 0.85))
		draw_string(ThemeDB.fallback_font, npos + Vector2(-5, 5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.85, 0.4))


var root: Control
var top_box: VBoxContainer
var narrow := false
var main
var player          # joueur auquel appartient cette interface
var minimap: Minimap
var enemy_box: VBoxContainer
const XpBar = preload("res://scripts/xp_bar.gd")
var xp_bar: Control
var enemy_name: Label
var enemy_bar: ColorRect
var enemy_bar_mat: ShaderMaterial
var enemy_ref = null
var enemy_lag := 1.0
var confirm_panel: Control
var confirm_btns: Array[Button] = []   # CONFIRMER, 2e choix (caché sauf choice()), ANNULER
var confirm_alt_cb := Callable()
var confirm_title: Label
var confirm_text: Label
var confirm_cb: Callable
var inventory_panel
var progress_bar: ProgressBar
var book_panel = null          # monde ouvert : le Livre des Sphères
var test_panel = null          # aventure : menu pause > TEST
var map_panel = null           # aventure : carte (M / croix ▲)
var world_orb_panel = null     # monde ouvert : menu runique de la sphère
var inv_res: Label
var inv_weapons: VBoxContainer
var inv_player
var crosshair: Crosshair
var hit: HitMarker
var dmg_numbers: DamageNumbers
var vignette_mat: ShaderMaterial
var vignette_strength := 0.0
var wave_title: Label
var wave_sub: Label
var orb_bar: ColorRect
var orb_bar_mat: ShaderMaterial
var orb_lag := 1.0
var orb_title := ""
var orb_label: Label
var alert_label: Label
var hp_bar: Control
var hp_vial: ShaderMaterial
var hp_num: Label
var shield_bar: Control
var shield_vial: ShaderMaterial
var shield_num: Label
var vial_state := {"hp": [1.0, 1.0, 0.0, -1.0], "sh": [1.0, 1.0, 0.0, -1.0]}   # niveau, traîne, agitation, dernière valeur
var hp_label: Label
var skill_label: Label   # bouclier / boule de feu (au-dessus de la vie)
var scope: ColorRect     # vue à travers la lunette du fusil de précision
const SCOPE_SHADER := """
shader_type canvas_item;
void fragment() {
	vec2 px = SCREEN_UV * (1.0 / SCREEN_PIXEL_SIZE);
	vec2 c = (1.0 / SCREEN_PIXEL_SIZE) * 0.5;
	float r = min(c.x, c.y) * 0.86;
	float d = distance(px, c);
	float lens = smoothstep(r, r - 3.0, d);
	vec2 o = abs(px - c);
	float cross = (step(o.x, 1.2) + step(o.y, 1.2)) * step(26.0, max(o.x, o.y)) * step(max(o.x, o.y), r * 0.9);
	float dot = step(d, 2.5);
	float rim = smoothstep(r - 10.0, r, d) * lens;
	vec4 col = vec4(0.0, 0.0, 0.0, 1.0 - lens);
	col = mix(col, vec4(0.0, 0.0, 0.0, 0.85), clamp(cross + dot, 0.0, 1.0) * lens);
	col = mix(col, vec4(0.0, 0.0, 0.0, 0.6), rim);
	COLOR = col;
}
"""
var ammo_label: Label
var info_label: Label
const RES_KINDS := ["wood", "magic_wood", "stone", "magic_stone", "cloud", "magic_cloud", "coins"]
var res_rows := {}     # type de ressource -> {row, label, pop}
var build_prompt: Label
var notice_label: Label
var notice_t := 0.0
var slots: Array[PanelContainer] = []
var ammo_icon: TextureRect
const BUILD_ICON := "res://assets/ui/w_build.png"
const WORN_ICON := "res://assets/ui/w_pistol_worn.png"
const W_ICONS := {0: "res://assets/ui/w_pistol.png", 1: "res://assets/ui/w_rifle.png", 4: "res://assets/ui/w_cryo.png",
	5: "res://assets/ui/w_shock.png", 6: "res://assets/ui/w_sniper.png", 7: "res://assets/ui/w_zeus.png"}
var _slot_tex := {}
const AmmoWheel = preload("res://scripts/ammo_wheel.gd")
var ammo_wheel: Control
var slot_on: StyleBoxFlat
var slot_off: StyleBoxFlat
var center_box: VBoxContainer
var center_title: Label
var center_sub: Label
var center_tween: Tween
var prompt_label: Label
var message_label: Label
var message_t := 0.0
var pause_panel: Control
var orb_panel: Control      # menu de la sphère (lancer, création d'arme)
var orb_launch_btn: Button
var orb_craft_btn: Button
var craft_panel: Control    # création d'arme
var craft_row: GridContainer
var menu_player
var end_panel: Control
var end_title: Label
var end_sub: Label
var game_over := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UI.make_theme()
	add_child(root)

	var vig := ColorRect.new()
	_full(vig)
	vignette_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = VIGNETTE_SHADER
	vignette_mat.shader = sh
	vig.material = vignette_mat
	root.add_child(vig)

	scope = ColorRect.new()
	_full(scope)
	var smat := ShaderMaterial.new()
	var ssh := Shader.new()
	ssh.code = SCOPE_SHADER
	smat.shader = ssh
	scope.material = smat
	scope.visible = false
	root.add_child(scope)
	crosshair = Crosshair.new()
	_full(crosshair)
	root.add_child(crosshair)
	hit = HitMarker.new()
	_full(hit)
	root.add_child(hit)
	if Settings.world_mode:
		dmg_numbers = DamageNumbers.new()
		dmg_numbers.cam_of = func(): return player.cam if player and is_instance_valid(player) else null
		_full(dmg_numbers)
		root.add_child(dmg_numbers)

	# --- haut : vague + sphère
	var top := VBoxContainer.new()
	top_box = top
	_place(top, 0.5, 0.0, 0.5, 0.0, -300, 10, 300, 150)
	top.add_theme_constant_override("separation", 2)
	root.add_child(top)
	wave_title = _label(top, "PRÉPARATION", 34, UI.YELLOW)
	UI.style_title(wave_title, 38)
	wave_sub = _label(top, "", 18)
	var orb_row := HBoxContainer.new()
	orb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	orb_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(orb_row)
	orb_label = _label(orb_row, "SPHÈRE", 16, Color(0.75, 0.9, 1.0))
	# barre stylisée (même dessin que celles des murs et des monstres) : sphère et boss
	orb_bar = ColorRect.new()
	orb_bar.custom_minimum_size = Vector2(340, 26)
	orb_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orb_bar_mat = HpBar.canvas_material()
	orb_bar_mat.set_shader_parameter("aspect", 340.0 / 26.0)
	orb_bar.material = orb_bar_mat
	orb_row.add_child(orb_bar)
	alert_label = _label(top, "", 20, Color(1, 0.3, 0.25))

	# --- bas gauche : vie
	var hp_panel := PanelContainer.new()
	hp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(hp_panel, 0.0, 1.0, 0.0, 1.0, 20, -70, 300 if Settings.world_mode else 200, -20)
	root.add_child(hp_panel)
	var hp_vb := VBoxContainer.new()
	hp_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_panel.add_child(hp_vb)
	hp_label = _label(hp_vb, "100 PV", 22, Color(0.6, 1.0, 0.5))
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	skill_label = _label(root, "", 18, Color(1.0, 0.8, 0.55))
	skill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_place(skill_label, 0.0, 1.0, 0.0, 1.0, 24, -128, 560, -100)
	# fioles illustrées (OpenArt) le long du bord gauche : vie (rouge) et bouclier (bleu, si débloqué).
	# Le liquide animé est dessiné sous l'image, dans l'intérieur du verre (masque).
	var hpv := _vial(Color(0.86, 0.07, 0.12), Vector2(18, -200), 92.0)
	hp_bar = hpv[0]
	hp_vial = hpv[1]
	hp_num = _label(root, "100", 20, Color(1.0, 0.78, 0.75))
	_place(hp_num, 0.0, 0.5, 0.0, 0.5, 18, 140, 110, 166)
	var shv := _vial(Color(0.2, 0.6, 1.0), Vector2(108, -130), 66.0)
	shield_bar = shv[0]
	shield_vial = shv[1]
	shield_num = _label(root, "0", 16, Color(0.72, 0.87, 1.0))
	_place(shield_num, 0.0, 0.5, 0.0, 0.5, 106, 116, 176, 140)
	# aventure : emplacement rapide (potion choisie dans PERSONNAGE), bu avec croix droite / H ; sous la barre de vie
	quick_box = Control.new()
	quick_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(quick_box, 0.0, 0.5, 0.0, 0.5, 26, 176, 98, 248)   # sous la fiole de vie et son nombre
	root.add_child(quick_box)
	var qfr := TextureRect.new()
	qfr.texture = load("res://assets/ui/perso/slot_frame.png")
	qfr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	qfr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	qfr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quick_box.add_child(qfr)
	quick_icon = TextureRect.new()
	quick_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	quick_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	quick_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quick_icon.offset_left = 10
	quick_icon.offset_top = 10
	quick_icon.offset_right = -10
	quick_icon.offset_bottom = -10
	quick_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quick_box.add_child(quick_icon)
	quick_num = _label(quick_box, "", 16, Color(1.0, 0.92, 0.7))
	quick_num.position = Vector2(36, 44)
	quick_num.size = Vector2(34, 22)
	quick_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# décompte avant la prochaine potion (en combat) : gros chiffre par-dessus l'icône assombrie
	quick_cd = _label(quick_box, "", 34, Color(1.0, 0.95, 0.8))
	quick_cd.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	quick_cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quick_cd.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quick_cd.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	quick_cd.add_theme_constant_override("outline_size", 8)
	var qk := _label(quick_box, "▶ / H", 13, Color(0.8, 0.85, 0.95))
	qk.position = Vector2(-10, 68)
	qk.size = Vector2(88, 18)
	qk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quick_box.visible = false

	# --- bas droite : armes, munitions, bois
	var br := VBoxContainer.new()
	br.alignment = BoxContainer.ALIGNMENT_END
	br.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(br, 1.0, 1.0, 1.0, 1.0, -480, -250, -20, -20)
	br.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	br.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(br)
	# --- droite, sous la mini-carte : ressources (icône + quantité, une par ligne)
	var res_col := VBoxContainer.new()
	res_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_col.add_theme_constant_override("separation", 0)
	_place(res_col, 1.0, 0.0, 1.0, 0.0, -260, 238, -16, 440)
	root.add_child(res_col)
	var colors := {"wood": Color(0.95, 0.78, 0.55), "magic_wood": Color(0.55, 1.0, 0.7), "stone": Color(0.8, 0.8, 0.95),
		"magic_stone": Color(0.8, 0.65, 1.0), "cloud": Color(0.92, 0.95, 1.0), "magic_cloud": Color(1.0, 0.9, 0.6),
		"coins": Color(0.75, 0.9, 1.0)}
	for kind in RES_KINDS:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_END
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 6)
		res_col.add_child(row)
		var pop := _label(row, "", 20, Color(0.6, 1.0, 0.5))
		var lab := _label(row, "0", 26, colors[kind])
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var icon := TextureRect.new()
		icon.texture = load_icon(kind)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(40, 40)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		res_rows[kind] = {"row": row, "label": lab, "pop": pop}
	# compteur de balles, précédé de l'icône de la munition chargée (aventure)
	var arow := HBoxContainer.new()
	arow.alignment = BoxContainer.ALIGNMENT_END
	arow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arow.add_theme_constant_override("separation", 8)
	br.add_child(arow)
	ammo_icon = TextureRect.new()
	ammo_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ammo_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ammo_icon.custom_minimum_size = Vector2(44, 44)
	ammo_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ammo_icon.visible = false
	arow.add_child(ammo_icon)
	ammo_label = _label(arow, "30 / ∞", 36)
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info_label = _label(br, "", 15, Color(0.85, 0.9, 1.0))
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.custom_minimum_size = Vector2(440, 0)
	var slot_row := HBoxContainer.new()
	slot_row.alignment = BoxContainer.ALIGNMENT_END
	slot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_row.add_theme_constant_override("separation", 8)
	br.add_child(slot_row)
	slot_on = UI.box(Color(0.42, 0.26, 0.10, 0.9), 10, 14.0, 8.0)
	slot_on.border_color = Color(1.0, 0.8, 0.4)
	slot_on.set_border_width_all(3)
	slot_on.shadow_color = Color(1.0, 0.7, 0.3, 0.35)
	slot_on.shadow_size = 10
	slot_off = UI.box(Color(0.07, 0.06, 0.16, 0.72), 10, 14.0, 8.0)
	slot_off.border_color = Color(1.0, 0.8, 0.42, 0.25)
	slot_off.set_border_width_all(1)
	# cases d'armes : icône de l'arme (et son numéro en petit), plus de nom
	for i in 4:
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.custom_minimum_size = Vector2(100, 70)
		p.add_theme_stylebox_override("panel", slot_off)
		var ic := TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(72, 54)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(ic)
		var num := Label.new()
		num.text = str(i + 1)
		num.add_theme_font_size_override("font_size", 13)
		num.add_theme_constant_override("outline_size", 5)
		num.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		num.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		num.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(num)
		slot_row.add_child(p)
		slots.append(p)
	(slots[2].get_child(0) as TextureRect).texture = load("res://assets/ui/w_axe.png")
	(slots[3].get_child(0) as TextureRect).texture = load(BUILD_ICON) if ResourceLoader.exists(BUILD_ICON) else load("res://assets/ui/wood.png")

	# --- centre : grands messages
	center_box = VBoxContainer.new()
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(center_box, 0.5, 0.22, 0.5, 0.22, -500, 0, 500, 160)
	root.add_child(center_box)
	center_title = _label(center_box, "", 72, UI.YELLOW)
	UI.style_title(center_title, 80)
	center_sub = _label(center_box, "", 24)
	center_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # longs textes (quêtes) : retour à la ligne
	center_sub.custom_minimum_size = Vector2(1000, 0)
	center_box.modulate.a = 0.0

	prompt_label = _label(root, "", 26)
	_place(prompt_label, 0.5, 0.6, 0.5, 0.6, -400, 0, 400, 40)
	# petite barre de progression (ex. caresser un chat mousse : 2 s)
	progress_bar = ProgressBar.new()
	progress_bar.show_percentage = false
	progress_bar.max_value = 1.0
	progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.05, 0.04, 0.12, 0.8)
	pb_bg.set_corner_radius_all(6)
	pb_bg.border_color = Color(1, 1, 1, 0.35)
	pb_bg.set_border_width_all(1)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = Color(0.45, 0.85, 0.5)
	pb_fill.set_corner_radius_all(6)
	progress_bar.add_theme_stylebox_override("background", pb_bg)
	progress_bar.add_theme_stylebox_override("fill", pb_fill)
	_place(progress_bar, 0.5, 0.6, 0.5, 0.6, -110, 44, 110, 58)
	progress_bar.visible = false
	root.add_child(progress_bar)
	message_label = _label(root, "", 22, Color(1, 0.6, 0.4))
	_place(message_label, 0.5, 0.645, 0.5, 0.645, -400, 0, 400, 40)
	build_prompt = _label(root, "", 20, Color(0.85, 0.95, 1.0))
	_place(build_prompt, 0.5, 0.56, 0.5, 0.56, -500, 0, 500, 60)
	# messages d'information : en bas de l'écran (au-dessus de la barre d'armes), pas au milieu de la vue
	notice_label = _label(root, "", 18, Color(0.85, 0.85, 1.0))
	_place(notice_label, 0.5, 0.71, 0.5, 0.71, -560, 0, 560, 100)
	notice_label.add_theme_stylebox_override("normal", UI.box(Color(0.06, 0.04, 0.16, 0.8), 12, 24.0, 14.0))
	notice_label.visible = false

	# mini-carte en haut à droite
	minimap = Minimap.new()
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(minimap, 1.0, 0.0, 1.0, 0.0, -230, 14, -14, 230)
	root.add_child(minimap)

	# aventure : barre d'expérience stylisée, en bas au centre
	xp_bar = XpBar.new()
	_place(xp_bar, 0.5, 1.0, 0.5, 1.0, -330, -104, 330, -8)
	root.add_child(xp_bar)
	xp_bar.visible = false

	# barre de vie de l'ennemi visé (au-dessus du viseur)
	enemy_box = VBoxContainer.new()
	enemy_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(enemy_box, 0.5, 0.5, 0.5, 0.5, -90, -64, 90, -30)
	root.add_child(enemy_box)
	enemy_name = _label(enemy_box, "", 12, Color(1, 0.8, 0.75))
	# barre stylisée (même dessin que celle des murs)
	enemy_bar = ColorRect.new()
	enemy_bar.custom_minimum_size = Vector2(150, 13)
	enemy_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	enemy_bar_mat = HpBar.canvas_material()
	enemy_bar_mat.set_shader_parameter("aspect", 150.0 / 13.0)
	enemy_bar.material = enemy_bar_mat
	enemy_box.add_child(enemy_bar)
	enemy_box.visible = false

	if Settings.test_mode:
		# mode test : passer directement à l'étape suivante (zone 1 → 2 → titan → zone volcanique)
		pause_panel = _overlay("PAUSE", "MODE TEST", ["REPRENDRE", "ZONE SUIVANTE (TEST)", "MENU PRINCIPAL"],
			[func(): set_paused(false), _test_skip_zone, func(): menu_pressed.emit()])
	elif Settings.world_mode:
		# aventure : onglet TEST (outils pour tout tester)
		# aventure : menu pause à onglets (QUÊTES : journal et suivi ; OPTIONS : test, menu principal)
		pause_panel = PauseMenu.new(self, [["TEST", _open_test], ["MENU PRINCIPAL", func(): menu_pressed.emit()]])
		root.add_child(pause_panel)
		test_panel = TestPanel.new()
		root.add_child(test_panel)
		test_panel.close_requested.connect(_close_test)
	else:
		pause_panel = _overlay("PAUSE", "", ["REPRENDRE", "MENU PRINCIPAL"], [func(): set_paused(false), func(): menu_pressed.emit()])
	orb_panel = _overlay("SPHÈRE", "", ["LANCER", "CRÉATION D'ARME", "FERMER"],
		[_orb_launch, open_craft_menu, close_orb_menu])
	var obtns := orb_panel.find_children("*", "Button", true, false)
	orb_launch_btn = obtns[0]
	orb_craft_btn = obtns[1]
	_build_craft_panel()
	var end := _overlay("", "", ["REJOUER", "MENU PRINCIPAL"], [func(): retry_pressed.emit(), func(): menu_pressed.emit()])
	end_panel = end
	end_title = end.get_meta("title")
	end_sub = end.get_meta("sub")
	confirm_panel = _overlay("", "", ["CONFIRMER", "AUTRE", "ANNULER"], [func(): _close_confirm(true), func(): _close_confirm_alt(), func(): _close_confirm(false)])
	confirm_btns.assign(confirm_panel.find_children("*", "Button", true, false))
	confirm_btns[1].visible = false
	confirm_title = confirm_panel.get_meta("title")
	confirm_text = confirm_panel.get_meta("sub")
	confirm_title.add_theme_font_size_override("font_size", 52)
	_build_inventory()


func _test_skip_zone() -> void:
	set_paused(false)
	if main:
		main.skip_zone()


# ------------------------------------------------------------------ helpers UI

func _full(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _place(c: Control, al: float, at: float, ar: float, ab: float, ol: float, ot: float, o_r: float, ob: float) -> void:
	c.anchor_left = al
	c.anchor_top = at
	c.anchor_right = ar
	c.anchor_bottom = ab
	c.offset_left = ol
	c.offset_top = ot
	c.offset_right = o_r
	c.offset_bottom = ob


func _label(parent: Node, txt: String, size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _bar(color: Color, min_size: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = min_size
	b.max_value = 100.0
	b.value = 100.0
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := UI.box(Color(0, 0, 0, 0.55), 6, 0.0, 0.0)
	var fg := UI.box(color, 6, 0.0, 0.0)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	return b


func _overlay(title: String, sub: String, buttons: Array, callbacks: Array) -> Control:
	# fond : la scène floutée et assombrie ; au centre, un panneau de verre liseré d'or
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.material = UI.blur_material()
	dim.visible = false
	root.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)
	var t := _label(vb, title, 64, UI.YELLOW)
	UI.style_title(t, 64)
	var line := ColorRect.new()
	line.color = UI.GOLD_LINE
	line.custom_minimum_size = Vector2(260, 2)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(line)
	var s := _label(vb, sub, 20)
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.custom_minimum_size = Vector2(460, 0)
	for i in buttons.size():
		var b := Button.new()
		if i == 0:
			dim.set_meta("first", b)
		else:
			b.theme_type_variation = "SecondaryButton"
			b.add_theme_font_size_override("font_size", 24)
		b.text = buttons[i]
		b.custom_minimum_size = Vector2(400, 60 if i == 0 else 52)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(callbacks[i])
		vb.add_child(b)
	dim.set_meta("title", t)
	dim.set_meta("sub", s)
	dim.visibility_changed.connect(func():
		if dim.visible:
			UI.pop_in(panel))
	return dim


# ------------------------------------------------------------------ API utilisée par le jeu

var _stick_dir := Vector2.ZERO
var _stick_t := 0.0

## Navigation des menus au stick gauche : un pas quand on pousse, puis répétition si on maintient
## (les évènements bruts du stick arrivent en rafale : on ne s'en sert pas directement).
func _stick_nav(delta: float) -> void:
	if player == null or player.pad == -1 or not menu_open() or (map_panel != null and map_panel.visible):
		_stick_dir = Vector2.ZERO
		return
	var dev: int = player.pad
	if dev == -2:
		var pads := Input.get_connected_joypads()
		if pads.is_empty():
			return
		dev = pads[0]
	var v := Vector2(Input.get_joy_axis(dev, JOY_AXIS_LEFT_X), Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y))
	var d := Vector2.ZERO
	if v.length() > 0.55:
		d = Vector2(signf(v.x), 0) if absf(v.x) > absf(v.y) else Vector2(0, signf(v.y))
	if d == Vector2.ZERO:
		_stick_dir = Vector2.ZERO
		return
	if d != _stick_dir:
		_stick_dir = d
		_stick_t = 0.38
		_nav_dir(d)
		return
	_stick_t -= delta
	if _stick_t <= 0.0:
		_stick_t = 0.13
		_nav_dir(d)


func _process(delta: float) -> void:
	_stick_nav(delta)
	# jeu en pause sous un menu : le bandeau d'action et l'invite ne sont plus remis à jour -> masqués ici
	var mo := menu_open()
	if action_box and action_box.visible and mo:
		action_box.visible = false
	if prompt_label:
		prompt_label.visible = not mo
	# écran scindé : bandeau du haut resserré pour ne pas passer sous la mini-carte
	var w := get_viewport().get_visible_rect().size.x
	if (w < 1300.0) != narrow:
		narrow = w < 1300.0
		top_box.offset_left = -300.0 if not narrow else -330.0
		top_box.offset_right = 300.0 if not narrow else 210.0
		top_box.anchor_left = 0.5 if not narrow else 0.45
		top_box.anchor_right = 0.5 if not narrow else 0.45
		wave_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if narrow else TextServer.AUTOWRAP_OFF
	vignette_strength = maxf(vignette_strength - delta * 1.5, 0.0)
	vignette_mat.set_shader_parameter("strength", vignette_strength)
	if message_t > 0.0:
		message_t -= delta
		message_label.modulate.a = clampf(message_t, 0.0, 1.0)
	if notice_t > 0.0:
		notice_t -= delta
		notice_label.modulate.a = clampf(notice_t, 0.0, 1.0)
		notice_label.visible = notice_t > 0.0


## Fiole illustrée : liquide (shader + masque de l'intérieur du verre) sous l'image de la fiole.
## pos : coin haut gauche (ancré au milieu du bord gauche), w : largeur affichée.
func _vial(color: Color, pos: Vector2, w: float) -> Array:
	var frame: Texture2D = load("res://assets/ui/vial/vial_frame.png")
	var mask: Texture2D = load("res://assets/ui/vial/vial_mask.png")
	var h := w * frame.get_height() / frame.get_width()
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(box, 0.0, 0.5, 0.0, 0.5, pos.x, pos.y, pos.x + w, pos.y + h)
	root.add_child(box)
	var liquid := ColorRect.new()
	liquid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(liquid)
	var m := HpBar.vial_liquid_material(color, mask, VIAL_Y_TOP, VIAL_Y_BOT, h / w)
	liquid.material = m
	box.add_child(liquid)
	var tr := TextureRect.new()
	tr.texture = frame
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full(tr)
	box.add_child(tr)
	return [box, m]


## Fiole : niveau, traîne qui rattrape les pertes, agitation du liquide quand la valeur change.
func _update_vial(k: String, m: ShaderMaterial, v: float, mx: float) -> void:
	var st: Array = vial_state[k]
	var dt := get_process_delta_time()
	var lv := clampf(v / maxf(mx, 1.0), 0.0, 1.0)
	if st[3] >= 0.0 and absf(v - st[3]) > 0.5:
		st[2] = minf(1.0, st[2] + absf(v - st[3]) / maxf(mx, 1.0) * 4.0 + 0.3)
	st[3] = v
	st[0] = lv
	st[1] = maxf(lv, move_toward(st[1], lv, dt * 0.35))
	st[2] = maxf(0.0, st[2] - dt * 0.8)
	m.set_shader_parameter("level", lv)
	m.set_shader_parameter("lag", st[1])
	m.set_shader_parameter("slosh", st[2])


func update_player(p) -> void:
	_update_vial("hp", hp_vial, p.hp, p.max_hp())
	hp_num.text = str(int(ceil(p.hp)))
	var has_shield: bool = p.shield_max() > 0.0
	shield_bar.visible = has_shield
	shield_num.visible = has_shield
	if has_shield:
		_update_vial("sh", shield_vial, p.shield, p.shield_max())
		shield_num.text = str(int(ceil(p.shield)))
	# ébullition : commence sous 55 % de vie, à fond sous 10 %
	hp_vial.set_shader_parameter("boil", 0.0 if p.dead else clampf((0.55 - p.hp / p.max_hp()) / 0.45, 0.0, 1.0))
	var extra := ""
	if p.has_skill("A7"):
		extra += "   FEU %s" % ("PRÊT (C / ◀)" if p.fireball_cd <= 0.0 else "%d s" % int(ceil(p.fireball_cd)))
	if quick_box:
		var q: String = Settings.quick_slot
		quick_box.visible = Settings.world_mode and q != "" and ItemsQ.LIST.has(q)
		if quick_box.visible:
			var nq: int = ItemsQ.count(p, q)
			quick_icon.texture = load(ItemsQ.LIST[q]["icon"])
			var wait: float = p.potion_wait() if p.has_method("potion_wait") else 0.0
			quick_icon.modulate = Color(0.45, 0.45, 0.5, 0.8) if wait > 0.0 else (Color.WHITE if nq > 0 and p.hp < p.max_hp() else Color(1, 1, 1, 0.4))
			quick_num.text = "×%d" % nq
			quick_cd.text = str(int(ceil(wait))) if wait > 0.0 else ""
	if Settings.world_mode:
		# aventure : pas de vies ; l'encadré montre la potion de résurrection si on en a
		var nrv: int = int(p.loot.get("potion_revive", 0))
		hp_label.get_parent().get_parent().visible = nrv > 0
		hp_label.text = "RÉSURRECTION ×%d%s" % [nrv, "" if Settings.revive_on else "  (désactivée)"]
		hp_label.add_theme_font_size_override("font_size", 17)
		hp_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45) if Settings.revive_on else Color(0.6, 0.6, 0.68))
	else:
		hp_label.text = "VIES %d" % p.lives
	skill_label.text = extra.strip_edges()
	var counts := {"wood": p.wood, "magic_wood": p.magic_wood, "stone": p.stone, "magic_stone": p.magic_stone,
		"cloud": p.clouds, "magic_cloud": p.magic_clouds, "coins": p.coins}
	var shown := {"wood": true, "magic_wood": p.magic_wood > 0, "stone": p.stone > 0 or p.can_mine_stone(),
		"magic_stone": p.magic_stone > 0, "cloud": p.clouds > 0 or (p.main != null and p.main.sky_unlocked),
		"magic_cloud": p.magic_clouds > 0, "coins": p.coins > 0 or not p.first_coin}
	for kind in RES_KINDS:
		var r: Dictionary = res_rows[kind]
		r["row"].visible = shown[kind] and not p.explore   # exploration : pas encore de ressources
		r["label"].text = str(counts[kind])
	# Construction visée : réparer / améliorer
	var bt = p.build_target
	if bt and is_instance_valid(bt) and not p.dead:
		var mname: String = p.MAT_NAMES[bt.repair_material()].to_lower()
		var parts: Array[String] = [bt.describe() + "  %d / %d PV" % [int(ceil(bt.hp)), int(bt.max_hp)]]
		var rc: int = p.repair_price(bt)
		if rc > 0:
			parts.append("[G / ↓] Réparer (%d %s)" % [rc, mname])
		elif bt.is_repairing():
			parts.append("Réparation en cours...")
		if bt.can_upgrade():
			parts.append("[T / ↑] Améliorer : PV ×%d (%d %s)" % [int(bt.next_upgrade_mult()), bt.upgrade_cost(), mname])
		else:
			parts.append("Niveau maximum")
		parts.append("[X / →] Modifier : %s" % bt.next_edit_label())
		if bt.can_have_trap():
			parts.append("[B / clic stick droit] Poser des barbelés (%d pièces)" % bt.TRAP_COST)
		elif bt.trap:
			parts.append("Barbelés posés")
		build_prompt.text = "\n".join(parts)
	else:
		build_prompt.text = ""
	var si: int = (p.hand_slot - 1) if p.explore else p.slot_index()
	for i in slots.size():
		slots[i].add_theme_stylebox_override("panel", slot_on if i == si else slot_off)
		if i < 2:
			var path: String = ""
			var used := false
			if p.explore:   # aventure : contenu des emplacements ARME 1 / ARME 2 (arme ou filet ×N)
				var key: String = p.slot_key(i + 1)
				var g: int = p.gun_for(key)
				var cnt_t := ""
				if g >= 0:
					path = WORN_ICON if (g == 0 and ResourceLoader.exists(WORN_ICON)) else W_ICONS.get(g, "")
					used = true
				elif p.is_net_key(key):
					path = ItemsQ.LIST[key]["icon"]
					var n: int = ItemsQ.count(p, key)
					cnt_t = " ×%d" % n
					used = n > 0
				(slots[i].get_child(1) as Label).text = str(i + 1) + cnt_t
			else:
				var w: int = p.loadout[i]
				if w >= 0:
					path = W_ICONS.get(w, "")
					used = true
			if _slot_tex.get(i, "?") != path:
				_slot_tex[i] = path
				(slots[i].get_child(0) as TextureRect).texture = load(path) if path != "" else null
			slots[i].modulate.a = 1.0 if used else 0.35
		slots[i].visible = i < 2 or not p.explore   # exploration : les deux emplacements d'arme
	xp_bar.visible = p.explore
	var mode := 0
	match (0 if p.get("net_held") else p.weapon):   # filet en main : affichage du filet, quelle que soit l'arme gardée
		0, 1, 4:
			ammo_label.add_theme_color_override("font_color", Color.WHITE if p.weapon != 4 else Color(0.6, 0.95, 1.0))
			if p.weapon == 4:
				ammo_label.text = "RAYON ∞"
				info_label.text = "Rayon de glace : ajoute des statuts de glace (1 à 10) ; plus il y en a, plus la cible est lente et vulnérable"
			elif p.get("net_held"):   # filet en main (ARME 1 ou ARME 2)
				var nid: String = p.held_net
				ammo_label.text = "FILET ×%d" % (ItemsQ.count(p, nid) if nid != "" else 0)
				info_label.text = "Clic G / RT : lancer le filet · %s : autre emplacement" % ("1 / 2" if p.kbm else "Y")
				ammo_icon.visible = false
			else:
				var stock: int = p.ammo_stock(p.mag_type) if p.explore else -1
				ammo_label.text = "RECHARGE..." if p.reloading else "%d / %s" % [p.ammo, "∞" if stock < 0 else str(stock)]
				info_label.text = ("Coup par coup · " if p.weapon == 0 else "") + "Clic G / RT : tirer · Clic D / LT : viser · R / X : recharger" \
					+ (" (maintenir : munitions)" if p.explore else "")
				ammo_icon.visible = p.explore
				if p.explore:
					var ic: String = AmmoWheel.ICONS.get(p.mag_type, "")
					if ammo_icon.get_meta("path", "") != ic:
						ammo_icon.set_meta("path", ic)
						ammo_icon.texture = load(ic) if ResourceLoader.exists(ic) else null
			mode = 0
			if p.aiming:
				mode = 3
			crosshair.visible = true
		7:
			var zready: bool = p.zeus_cd <= 0.0
			ammo_label.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0) if zready else Color(0.7, 0.7, 0.75))
			ammo_label.text = ("PRÊT" if zready else "%.1f s" % p.zeus_cd) + "  ·  NUAGES MAGIQUES %s" % ("∞" if p.test_mode else str(p.magic_clouds))
			info_label.text = "Éclair de Zeus : 1 nuage magique · %d ennemis au hasard sur la carte · %d dégâts chacun" % [p.Upg.zeus_targets(p.zeus_level("targets")), int(p.Upg.zeus_damage(p.zeus_level("damage")))]
			mode = 0
			crosshair.visible = true
		6:
			var sready: bool = p.sniper_cd <= 0.0
			ammo_label.add_theme_color_override("font_color", Color.WHITE if sready else Color(0.7, 0.7, 0.75))
			ammo_label.text = ("PRÊT" if sready else "%.1f s" % p.sniper_cd) + "  ·  OS %s" % ("∞" if p.test_mode else str(p.bones))
			info_label.text = "Fusil de précision : 1 os par balle · %d dégâts · tête ×%.2f · Clic D / LT : lunette" % [int(p.sniper_damage()), p.sniper_headshot()]
			mode = 3 if p.aiming else 0
			crosshair.visible = true
		5:
			var ready: bool = p.shock_cd <= 0.0
			ammo_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.6) if ready else Color(0.7, 0.7, 0.75))
			if p.explore:   # aventure : pas d'os, seulement le rechargement
				var sstock: int = p.ammo_stock(p.mag_type)
				ammo_label.text = ("PRÊT" if ready else "%.1f s" % p.shock_cd) + ("" if sstock < 0 else "  ·  %d (−%d)" % [sstock, int(p.AD.V["weapon.shock.ammo_cost"])])
				info_label.text = "Onde de choc : éventail devant toi (%.1f m) · %d dégâts par monstre · critique %d %% · R / X maintenu : munitions" % [p.shock_range(), int(p.shock_damage() + p.Equip.stat("flat_dmg")), int(round(p.shock_crit_chance() * 100.0))]
				ammo_icon.visible = true
				var sic: String = AmmoWheel.ICONS.get(p.mag_type, "")
				if ammo_icon.get_meta("path", "") != sic:
					ammo_icon.set_meta("path", sic)
					ammo_icon.texture = load(sic) if ResourceLoader.exists(sic) else null
			else:
				ammo_icon.visible = false
				var os_txt := "∞" if p.test_mode else str(p.bones)
				ammo_label.text = ("PRÊT" if ready else "%.1f s" % p.shock_cd) + "  ·  OS %s" % os_txt
				info_label.text = "Onde de choc : 1 os par tir · cône large devant toi (%d m) · %d dégâts" % [int(p.shock_range()), int(p.shock_damage())]
			mode = 0
			crosshair.visible = true
		2:
			ammo_label.add_theme_color_override("font_color", Color.WHITE)
			ammo_label.text = "HACHE"
			info_label.text = "Clic G / RT : couper un arbre (bois) ou un rocher (pierre)"
			mode = 1
			crosshair.visible = true
		3:
			var have: int = p._material_count(p.build_mat)
			ammo_label.text = "%s · %s %d" % [p.PIECE_NAMES[p.build_piece], p.MAT_NAMES[p.build_mat], have]
			ammo_label.add_theme_color_override("font_color", Color.WHITE if have >= p.build_cost() else Color(1, 0.4, 0.35))
			info_label.text = "Clic G construire · F pièce · V matériau · X modifier\nManette : RT mur · LT sol · RB rampe · Y matériau · → modifier"
			mode = 2
			crosshair.visible = true
	# lunette du fusil de précision
	var scoped: bool = p.weapon == 6 and p.aiming and p.ads_t > 0.7 and not p.dead
	scope.visible = scoped
	if scoped:
		crosshair.visible = false
	if p.dead:
		crosshair.visible = false
	if crosshair.mode != mode:
		crosshair.mode = mode
		crosshair.queue_redraw()


func set_wave(title: String, sub: String) -> void:
	wave_title.text = title
	wave_sub.text = sub


func set_orb(hp: float, max_hp: float, title := "SPHÈRE") -> void:
	var ratio := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	if title != orb_title:
		orb_title = title
		orb_lag = ratio
	orb_lag = maxf(ratio, move_toward(orb_lag, ratio, get_process_delta_time() * 0.4))
	orb_label.text = "%s %d  " % [title, int(ceil(hp))]
	orb_bar_mat.set_shader_parameter("ratio", ratio)
	orb_bar_mat.set_shader_parameter("lag", orb_lag)
	orb_bar_mat.set_shader_parameter("tint", Color(0.3, 0.82, 1.0, 1.0) if title == "SPHÈRE" else Color(1.0, 0.38, 0.1, 1.0))


func set_alert(text: String) -> void:
	alert_label.text = text


## Barre de progression sous le message d'action ; ratio < 0 : cachée.
func set_progress(ratio: float) -> void:
	progress_bar.visible = ratio >= 0.0
	if ratio >= 0.0:
		progress_bar.value = clampf(ratio, 0.0, 1.0)


## Butin reçu (aventure) : notification à droite (icône, nom, quantité) ; rare : cadre doré.
var loot_feed: VBoxContainer

func loot_toast(id: String, n: int, tag := "BUTIN") -> void:
	var Items = load("res://scripts/items.gd")
	if not Items.LIST.has(id):
		return
	var it: Dictionary = Items.LIST[id]
	var rare: bool = it.get("rare", false) or it.get("equip", false)
	if loot_feed == null:
		loot_feed = VBoxContainer.new()
		loot_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
		loot_feed.alignment = BoxContainer.ALIGNMENT_BEGIN
		loot_feed.add_theme_constant_override("separation", 8)
		_place(loot_feed, 1.0, 0.0, 1.0, 0.0, -330, 470, -16, 700)
		prompt_label.get_parent().add_child(loot_feed)
	while loot_feed.get_child_count() >= 3:   # 3 au plus : on ne recouvre pas le compteur de balles
		loot_feed.get_child(0).free()
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.04, 0.1, 0.8)
	st.border_color = Color(1.0, 0.8, 0.35, 0.95) if rare else Color(0.6, 0.75, 0.8, 0.45)
	st.set_border_width_all(3 if rare else 1)
	st.set_corner_radius_all(10)
	st.content_margin_left = 8
	st.content_margin_right = 14
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	if rare:
		st.shadow_color = Color(1.0, 0.75, 0.3, 0.45)
		st.shadow_size = 10
	pc.add_theme_stylebox_override("panel", st)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	pc.add_child(hb)
	var ic := TextureRect.new()
	ic.texture = load(it["icon"])
	ic.custom_minimum_size = Vector2(56, 56)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(ic)
	if n > 1:   # quantité bien visible, en gros sur l'icône (×3 feuilles)
		var qn := Label.new()
		qn.text = "×%d" % n
		qn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		qn.offset_left = -50
		qn.offset_top = -30
		qn.offset_right = 6
		qn.offset_bottom = 4
		qn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		qn.add_theme_font_size_override("font_size", 28)
		qn.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
		qn.add_theme_constant_override("outline_size", 6)
		qn.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		ic.add_child(qn)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	hb.add_child(col)
	var top := Label.new()
	top.text = ("ÉQUIPEMENT !" if it.get("equip", false) else "OBJET RARE !") if rare else tag
	top.add_theme_font_size_override("font_size", 13)
	top.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35) if rare else Color(0.6, 0.8, 0.85))
	col.add_child(top)
	var nm := Label.new()
	nm.text = String(it["name"])
	nm.add_theme_font_size_override("font_size", 19)
	nm.add_theme_color_override("font_color", Color(1, 0.95, 0.85))
	nm.add_theme_constant_override("outline_size", 4)
	nm.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	col.add_child(nm)
	loot_feed.add_child(pc)
	pc.modulate.a = 0.0
	var tw := pc.create_tween()
	tw.tween_property(pc, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.5 if not rare else 5.0)
	tw.tween_property(pc, "modulate:a", 0.0, 0.6)
	tw.tween_callback(pc.queue_free)
	Sfx.play("coin", -3.0 if rare else -6.0, 1.5 if rare else 1.15)


## « CRITIQUE ! » au-dessus du viseur (coup critique).
var _crit_l: Label

func crit_popup() -> void:
	if _crit_l == null:
		_crit_l = Label.new()
		_crit_l.text = "CRITIQUE !"
		_crit_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_crit_l.add_theme_font_size_override("font_size", 26)
		_crit_l.add_theme_color_override("font_color", Color(1.0, 0.8, 0.25))
		_crit_l.add_theme_constant_override("outline_size", 8)
		_crit_l.add_theme_color_override("font_outline_color", Color(0.25, 0.08, 0.0))
		_crit_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(_crit_l, 0.5, 0.5, 0.5, 0.5, -120, -120, 120, -86)
		prompt_label.get_parent().add_child(_crit_l)
	_crit_l.modulate.a = 1.0
	_crit_l.scale = Vector2.ONE * 1.3
	_crit_l.pivot_offset = Vector2(120, 17)
	var tw := _crit_l.create_tween()
	tw.tween_property(_crit_l, "scale", Vector2.ONE, 0.15)
	tw.tween_interval(0.4)
	tw.tween_property(_crit_l, "modulate:a", 0.0, 0.4)
	Sfx.play("headshot", -6.0, 1.3)


## Roue des munitions (aventure).
func ammo_wheel_open() -> bool:
	return ammo_wheel != null and ammo_wheel.visible


func open_ammo_wheel(p) -> void:
	if ammo_wheel == null:
		ammo_wheel = AmmoWheel.new()
		_place(ammo_wheel, 0.5, 0.5, 0.5, 0.5, -380, -380, 380, 380)
		prompt_label.get_parent().add_child(ammo_wheel)
	ammo_wheel.open(p)
	_refresh_mouse()


func close_ammo_wheel(confirm: bool) -> String:
	if ammo_wheel == null:
		return ""
	var id: String = ammo_wheel.close(confirm)
	_refresh_mouse()
	return id


## Bandeau « touche d'action » (aventure) : touche dessinée + action ; "" le cache.
func set_action(text: String, key: String) -> void:
	if action_box == null:
		_build_action_box()
	action_box.visible = text != "" and not menu_open()
	if text != "" and (action_text.text != text or action_key.text != key):
		action_text.text = text
		action_key.text = key
		_fit_action_box()


var action_box: Control
var quick_box: Control
var quick_icon: TextureRect
var quick_num: Label
var quick_cd: Label   # décompte avant la prochaine potion (en combat)
var action_key: Label
var action_text: Label

const ACTION_BANNER := "res://assets/ui/action_banner.png"   # bandeau peint (OpenArt), 72 px de haut
const AB_LEFT := 70        # marge gauche du bandeau (alvéole de la touche), étirée seulement au milieu
const AB_RIGHT := 34
const AB_SOCKET := Vector2(44, 35.5)   # centre de l'alvéole ronde
const AB_TEXT_X := 74      # début de la zone de texte

func _build_action_box() -> void:
	action_box = Control.new()
	action_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(action_box, 0.5, 0.6, 0.5, 0.6, -150, 0, 150, 72)
	prompt_label.get_parent().add_child(action_box)
	var bg := NinePatchRect.new()
	bg.texture = load(ACTION_BANNER)
	bg.patch_margin_left = AB_LEFT
	bg.patch_margin_right = AB_RIGHT
	bg.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_STRETCH
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	action_box.add_child(bg)
	# touche (E / X) dans l'alvéole : lettre dorée sur fond sombre
	action_key = Label.new()
	action_key.size = Vector2(34, 34)
	action_key.position = AB_SOCKET - Vector2(17, 17)
	action_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	action_key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	action_key.add_theme_font_size_override("font_size", 24)
	action_key.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	action_key.add_theme_constant_override("outline_size", 6)
	action_key.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.02))
	action_box.add_child(action_key)
	action_text = Label.new()
	action_text.position = Vector2(AB_TEXT_X + 8, 0)
	action_text.size = Vector2(200, 72)
	action_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	action_text.add_theme_font_size_override("font_size", 20)
	action_text.add_theme_color_override("font_color", Color(1.0, 0.95, 0.84))
	action_text.add_theme_constant_override("outline_size", 5)
	action_text.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.02, 0.9))
	action_box.add_child(action_text)
	action_box.visible = false


## Largeur du bandeau selon le texte (le milieu s'étire, les bouts restent intacts).
func _fit_action_box() -> void:
	var tw := action_text.get_theme_font("font").get_string_size(action_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	var w := AB_TEXT_X + 8 + tw + AB_RIGHT + 18
	action_text.size.x = tw + 4
	action_box.offset_left = -w * 0.5
	action_box.offset_right = w * 0.5


func set_prompt(text: String) -> void:
	prompt_label.text = text


func flash_message(text: String) -> void:
	message_label.text = text
	message_t = 2.0


func show_center(title: String, sub: String, duration := 2.5) -> void:
	center_title.text = title
	center_title.add_theme_font_size_override("font_size", 80 if title.length() <= 16 else (64 if title.length() <= 22 else 50))   # titres longs : plus petits
	center_sub.text = sub
	if center_tween:
		center_tween.kill()
	center_box.modulate.a = 0.0
	center_box.scale = Vector2.ONE
	center_tween = create_tween()
	center_tween.tween_property(center_box, "modulate:a", 1.0, 0.25)
	center_tween.tween_interval(duration)
	center_tween.tween_property(center_box, "modulate:a", 0.0, 0.5)


func hitmarker(head: bool, kill := false) -> void:
	hit.t = HitMarker.DUR
	hit.head = head
	hit.kill = kill
	hit.queue_redraw()


## Chiffre de dégâts au point touché (style : normal / head / crit).
func damage_number(pos: Vector3, value: float, style := "normal") -> void:
	if dmg_numbers:
		dmg_numbers.add(pos, value, style)


static func load_icon(kind: String) -> Texture2D:
	return UI.icon(kind)


## Petit « +N » à gauche de la quantité qui vient d'augmenter.
func res_gain(kind: String, amount: int) -> void:
	var pop: Label = res_rows[kind]["pop"]
	pop.text = "+%d" % amount
	pop.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(pop, "modulate:a", 0.0, 0.5)


func stone_gain(amount: int) -> void:
	res_gain("stone", amount)


func coin_gain(amount: int) -> void:
	res_gain("coins", amount)


func show_notice(text: String, duration := 6.0) -> void:
	notice_label.text = text
	notice_t = duration
	notice_label.modulate.a = 1.0
	notice_label.visible = true


func wood_gain(amount: int) -> void:
	res_gain("wood", amount)


func damage_flash() -> void:
	vignette_strength = minf(vignette_strength + 0.6, 1.0)


## Un menu (pause, fin, confirmation, inventaire) de ce joueur est ouvert.
func menu_open() -> bool:
	return ammo_wheel_open() or confirm_panel.visible or inventory_panel.visible or pause_panel.visible or end_panel.visible \
		or orb_panel.visible or craft_panel.visible or _extra_open() != null or (test_panel != null and test_panel.visible)


func _solo() -> bool:
	return main == null or main.players.size() < 2


func _act(ev: InputEvent, name: String) -> bool:
	return player != null and ev.is_action_pressed(player.a(name))


## Entrées de ce joueur quand un de ses menus est ouvert (appelé par le routeur d'entrées).
## Renvoie vrai si l'évènement a été utilisé.
func handle_input(ev: InputEvent) -> bool:
	if not menu_open():
		if _act(ev, "pause") and not game_over:
			set_paused(true)
			return true
		return false
	if ammo_wheel_open():
		if _act(ev, "nav_back") or _act(ev, "pause"):
			close_ammo_wheel(false)
		return not (ev is InputEventMouseMotion)
	if confirm_panel.visible:
		if _act(ev, "nav_back") or _act(ev, "pause"):
			_close_confirm(false)
			return true
	elif test_panel != null and test_panel.visible:
		if _act(ev, "nav_back") or _act(ev, "pause"):
			_close_test()
			return true
	elif _extra_open() != null:
		var x = _extra_open()
		if x.handle(ev):      # sous-menus (ex. création de la sphère) : Échap revient en arrière
			return true
		if _act(ev, "nav_back") or _act(ev, "pause") or (x == map_panel and _act(ev, "map")):
			close_extra()
			return true
		if _act(ev, "weapon_next"):
			x.next_page(1)
			return true
		if _act(ev, "weapon_prev"):
			x.next_page(-1)
			return true
	elif inventory_panel.visible:
		# fiche d'un objet ouverte (inventaire de l'aventure) : Échap / B revient à la grille
		if (_act(ev, "nav_back") or _act(ev, "pause")) and inventory_panel.has_method("back") and inventory_panel.back():
			return true
		if _act(ev, "nav_back") or _act(ev, "pause") or _act(ev, "inventory"):
			close_inventory()
			return true
		if _act(ev, "weapon_next"):
			inventory_panel.next_page(1)
			return true
		if _act(ev, "weapon_prev"):
			inventory_panel.next_page(-1)
			return true
	elif craft_panel.visible:
		if _act(ev, "nav_back") or _act(ev, "pause"):
			_close_craft()
			return true
	elif orb_panel.visible:
		if _act(ev, "nav_back") or _act(ev, "pause") or _act(ev, "interact"):
			close_orb_menu()
			return true
	elif pause_panel.visible:
		if _act(ev, "pause") or _act(ev, "nav_back"):
			set_paused(false)
			return true
		if pause_panel.has_method("next_page"):
			if _act(ev, "weapon_next"):
				pause_panel.next_page(1)
				return true
			if _act(ev, "weapon_prev"):
				pause_panel.next_page(-1)
				return true
	# navigation dans le menu ouvert (le stick est lu dans _stick_nav)
	if ev is InputEventJoypadMotion:
		return true
	if _act(ev, "nav_up"):
		_nav_dir(Vector2.UP)
		return true
	if _act(ev, "nav_down"):
		_nav_dir(Vector2.DOWN)
		return true
	if _act(ev, "nav_left"):
		_nav_dir(Vector2.LEFT)
		return true
	if _act(ev, "nav_right"):
		_nav_dir(Vector2.RIGHT)
		return true
	if _act(ev, "nav_accept"):
		var f := get_viewport().gui_get_focus_owner()
		if f is Button and not (f as Button).disabled and f.is_visible_in_tree():
			(f as Button).pressed.emit()
		return true
	# tout autre évènement de ce joueur est absorbé tant que le menu est ouvert
	return not (ev is InputEventMouseButton or ev is InputEventMouseMotion)


func _current_menu() -> Control:
	if confirm_panel.visible:
		return confirm_panel
	if inventory_panel.visible:
		return inventory_panel
	if _extra_open() != null:
		return _extra_open()
	if test_panel != null and test_panel.visible:
		return test_panel
	if craft_panel.visible:
		return craft_panel
	if orb_panel.visible:
		return orb_panel
	if end_panel.visible:
		return end_panel
	return pause_panel


func _nav_buttons() -> Array:
	var out := []
	for b in _current_menu().find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and b.focus_mode != Control.FOCUS_NONE:
			out.append(b)
	return out


## Navigation spatiale : va au bouton le plus proche dans la direction demandée
## (haut/bas restent dans la colonne, gauche/droite passent d'une colonne à l'autre).
func _nav_dir(d: Vector2) -> void:
	var btns := _nav_buttons()
	if btns.is_empty():
		return
	var cur = get_viewport().gui_get_focus_owner()
	if not btns.has(cur):
		(btns[0] as Button).grab_focus()
		return
	var cr: Rect2 = (cur as Control).get_global_rect()
	var cc := cr.get_center()
	var best = null
	# 1er passage : haut / bas dans la même colonne ; 2e passage (si rien trouvé) : la case la
	# plus proche dans cette direction, même décalée (ex. racine d'un arbre de compétences)
	for strict in [true, false]:
		best = _nav_pick(btns, cur, cr, cc, d, strict)
		if best:
			break
	if best:
		(best as Button).grab_focus()


func _nav_pick(btns: Array, cur, cr: Rect2, cc: Vector2, d: Vector2, strict: bool):
	var best = null
	var best_score := INF
	for b in btns:
		if b == cur:
			continue
		var r: Rect2 = (b as Control).get_global_rect()
		var v := r.get_center() - cc
		var along := v.dot(d)
		if along <= 4.0:
			continue
		var perp := absf(v.dot(Vector2(-d.y, d.x)))
		if d.y != 0.0:
			# vers le haut / le bas : on reste de préférence dans la même colonne
			var overlap := minf(cr.end.x, r.end.x) - maxf(cr.position.x, r.position.x)
			if overlap <= 0.0:
				if strict:
					continue
				perp *= 1.5
			else:
				perp = 0.0
		else:
			# vers la gauche / la droite : on reste de préférence sur la même ligne
			var overlap_y := minf(cr.end.y, r.end.y) - maxf(cr.position.y, r.position.y)
			if overlap_y > 0.0:
				perp = 0.0
			perp *= 1.5
		var score := along + perp
		if score < best_score:
			best_score = score
			best = b
	return best


func _nav_move(dir: int) -> void:
	var btns := _nav_buttons()
	if btns.is_empty():
		return
	var i := btns.find(get_viewport().gui_get_focus_owner())
	i = 0 if i < 0 else (i + dir + btns.size()) % btns.size()
	(btns[i] as Button).grab_focus()


func focus_first() -> void:
	var btns := _nav_buttons()
	if not btns.is_empty():
		(btns[0] as Button).grab_focus()


func _refresh_mouse() -> void:
	if main and main.has_method("refresh_mouse"):
		main.refresh_mouse()


func set_paused(p: bool) -> void:
	get_tree().paused = p
	pause_panel.visible = p
	if p:
		(pause_panel.get_meta("first") as Button).grab_focus()
	if main:
		main.on_pause_changed(self, p)
	_refresh_mouse()


func show_end(title: String, sub: String) -> void:
	game_over = true
	end_title.text = title
	end_sub.text = sub
	end_panel.visible = true
	(end_panel.get_meta("first") as Button).grab_focus()
	pause_panel.visible = false
	_refresh_mouse()


# ------------------------------------------------------------------ ennemi visé

func set_enemy(z) -> void:
	if z == null or not is_instance_valid(z) or z.dead:
		enemy_box.visible = false
		return
	enemy_box.visible = true
	var names := {"minion": "SQUELETTE", "rogue": "SQUELETTE À CAPUCHE", "boss": "BOSS", "titan": "TITAN DE LAVE", "sky_titan": "COLOSSE DES NUÉES", "archer": "SQUELETTE ARCHER", "angel": "ANGE SQUELETTE"}
	var lv: String = ("  NIV %d" % z.level) if z.get("level") != null and not z.is_in_group("titan") else ""
	enemy_name.add_theme_color_override("font_color", Color(1, 0.8, 0.75))
	enemy_name.text = "%s%s  %d / %d" % [names.get(z.kind, "SQUELETTE"), lv, int(ceil(maxf(z.hp, 0.0))), int(z.max_hp)]
	if z.is_frozen():
		enemy_name.text += "   GLACE %d" % z.frost_level()
	var ratio := clampf(z.hp / z.max_hp, 0.0, 1.0)
	if z != enemy_ref:
		enemy_ref = z
		enemy_lag = ratio
	enemy_lag = maxf(ratio, move_toward(enemy_lag, ratio, get_process_delta_time() * 0.6))
	enemy_bar_mat.set_shader_parameter("ratio", ratio)
	enemy_bar_mat.set_shader_parameter("lag", enemy_lag)
	enemy_bar_mat.set_shader_parameter("tint", Color(1.0, 0.72, 0.15, 1.0) if z.kind == "boss" or z.is_in_group("titan") else Color(0.92, 0.2, 0.16, 1.0))


## Aventure : créature visée au pistolet. Hostile : nom, niveau, barre ROUGE ;
## pacifique (chat mousse, faon lunaire) : nom sans niveau, barre BLEUE.
func set_creature(c) -> void:
	if c == null or not is_instance_valid(c) or c.get("dead") or c.get("max_hp") == null:
		enemy_box.visible = false
		return
	enemy_box.visible = true
	var hostile: bool = c.hostile
	var lv: int = c.level
	var lv_txt: String = ("  NIV %d" % lv) if hostile and lv > 0 else ""
	enemy_name.text = "%s%s  %d / %d" % [c.display_name, lv_txt, int(ceil(maxf(c.hp, 0.0))), int(c.max_hp)]
	enemy_name.add_theme_color_override("font_color", Color(1, 0.8, 0.75) if hostile else Color(0.75, 0.88, 1.0))
	var ratio := clampf(c.hp / c.max_hp, 0.0, 1.0)
	if c != enemy_ref:
		enemy_ref = c
		enemy_lag = ratio
	enemy_lag = maxf(ratio, move_toward(enemy_lag, ratio, get_process_delta_time() * 0.6))
	enemy_bar_mat.set_shader_parameter("ratio", ratio)
	enemy_bar_mat.set_shader_parameter("lag", enemy_lag)
	enemy_bar_mat.set_shader_parameter("tint", Color(0.92, 0.2, 0.16, 1.0) if hostile else Color(0.22, 0.55, 1.0, 1.0))


# ------------------------------------------------------------------ fenêtre de confirmation

var _confirm_was_paused := false
var _confirm_focus: Control = null

var _confirm_bb: BackBufferCopy


## Choix à deux options (+ ANNULER) : boîte de confirmation avec un 2e bouton.
func choice(title: String, text: String, label_a: String, label_b: String, on_a: Callable, on_b: Callable) -> void:
	confirm(title, text, on_a)
	confirm_btns[0].text = label_a
	confirm_btns[1].text = label_b
	confirm_btns[1].visible = true
	confirm_alt_cb = on_b


func _close_confirm_alt() -> void:
	var cb := confirm_alt_cb
	_close_confirm(false)
	if cb.is_valid():
		cb.call()


func confirm(title: String, text: String, on_yes: Callable) -> void:
	confirm_btns[0].text = "CONFIRMER"
	confirm_btns[1].visible = false
	confirm_alt_cb = Callable()
	confirm_title.text = title
	confirm_text.text = text
	confirm_cb = on_yes
	_confirm_was_paused = get_tree().paused
	_confirm_focus = get_viewport().gui_get_focus_owner()
	confirm_panel.get_parent().move_child(confirm_panel, -1)   # au-dessus des menus ouverts après coup
	# le flou de la boîte relit l'écran : nouvelle copie juste avant, pour y voir le menu ouvert dessous
	if _confirm_bb == null:
		_confirm_bb = BackBufferCopy.new()
		_confirm_bb.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
		confirm_panel.get_parent().add_child(_confirm_bb)
	confirm_panel.get_parent().move_child(_confirm_bb, confirm_panel.get_index())
	confirm_panel.visible = true
	if _solo():
		get_tree().paused = true
	(confirm_panel.get_meta("first") as Button).grab_focus()
	_refresh_mouse()


func _close_confirm(yes: bool) -> void:
	confirm_panel.visible = false
	if _solo():
		get_tree().paused = _confirm_was_paused   # un menu déjà ouvert (sphère...) reste en pause
	if is_instance_valid(_confirm_focus) and _confirm_focus.is_visible_in_tree():
		_confirm_focus.grab_focus()
	_refresh_mouse()
	if yes and confirm_cb.is_valid():
		confirm_cb.call()


# ------------------------------------------------------------------ inventaire

func _build_inventory() -> void:
	# monde ouvert : inventaire provisoire (pistolet usé en grand + cases vides)
	inventory_panel = WorldInventory.new() if Settings.world_mode else InventoryUI.new()
	root.add_child(inventory_panel)
	if Settings.world_mode:
		book_panel = BookUI.new()
		root.add_child(book_panel)
		book_panel.close_requested.connect(close_extra)
		world_orb_panel = WorldOrbMenu.new()
		root.add_child(world_orb_panel)
		world_orb_panel.close_requested.connect(close_extra)
		world_orb_panel.launch_requested.connect(_world_launch)
		world_orb_panel.travel_requested.connect(_world_travel)
		world_orb_panel.travel_echo_requested.connect(_world_travel_echo)
		map_panel = WorldMapUI.new()
		root.add_child(map_panel)
		craft_table_panel = CraftTable.new()
		root.add_child(craft_table_panel)
		craft_table_panel.close_requested.connect(close_extra)
		pen_panel = PenMenu.new()
		root.add_child(pen_panel)
		pen_panel.close_requested.connect(close_extra)
		merchant_panel = MerchantMenu.new()
		root.add_child(merchant_panel)
		merchant_panel.close_requested.connect(close_extra)
		dungeon_panel = DungeonMenu.new()
		root.add_child(dungeon_panel)
		dungeon_panel.close_requested.connect(close_extra)
		dialogue_panel = DialogueUI.new()
		root.add_child(dialogue_panel)
		dialogue_panel.close_requested.connect(close_extra)


func _open_test() -> void:
	pause_panel.visible = false
	test_panel.open(player if player else (main.players[0] if main and not main.players.is_empty() else null))


func _close_test() -> void:
	test_panel.visible = false
	pause_panel.visible = true
	(pause_panel.get_meta("first") as Button).grab_focus()


## Panneau du monde ouvert (livre ou sphère) actuellement ouvert, ou null.
func _extra_open():
	for x in [book_panel, world_orb_panel, map_panel, craft_table_panel, pen_panel, merchant_panel, dungeon_panel, dialogue_panel]:
		if x != null and x.visible:
			return x
	return null


func open_book(p) -> void:
	_open_extra(book_panel, p)


func _open_extra(panel, p) -> void:
	if panel == null or menu_open():
		return
	menu_player = p
	panel.open(p)
	if _solo():
		get_tree().paused = true
	_refresh_mouse()


## Table de création (près de la sphère) : recettes de métier.
func open_craft_table(p) -> void:
	_open_extra(craft_table_panel, p)


## Enclos (près de la sphère) : places, animaux, coffre.
func open_pen(p) -> void:
	_open_extra(pen_panel, p)


## Marchand (près de la sphère) : vendre / acheter contre des glandors (merchant_menu.gd, shop.gd).
func open_merchant(p) -> void:
	_open_extra(merchant_panel, p)


## Menu d'entrée d'un donjon (dungeon.gd) : infos, clés, mode normal / ancestral.
func open_dungeon(p, ctl, id: String) -> void:
	if dungeon_panel == null:
		return
	dungeon_panel.setup(ctl, id)
	_open_extra(dungeon_panel, p)


## Dialogue avec un PNJ (npc_ronceux.gd : DISCUTER).
func open_dialogue(p, npc) -> void:
	if dialogue_panel == null:
		return
	dialogue_panel.npc = npc
	_open_extra(dialogue_panel, p)


func open_map(p) -> void:
	_open_extra(map_panel, p)


## Bestiaire / ressources : « VOIR SUR LA CARTE » -> ferme l'inventaire et montre la zone sur la carte.
func show_on_map(p, hl: Dictionary) -> void:
	if map_panel == null:
		return
	close_inventory()
	menu_player = p
	map_panel.open_highlight(p, hl)
	if _solo():
		get_tree().paused = true
	_refresh_mouse()


# ------------------------------------------------------------------ titre de zone
## En entrant dans une zone (zones.gd) : son titre peint (assets/ui/zones/<id>.png, sinon son nom en texte)
## s'affiche en grand au centre, puis se range en haut à gauche, où il reste tant qu'on est dans la zone.
var zone_title: TextureRect
var zone_label: Label
var cur_zone := ""
var _zone_check := 0.0

func update_zone(pos: Vector3, delta: float) -> void:
	_zone_check -= delta
	if _zone_check > 0.0:
		return
	_zone_check = 0.4
	var Z = load("res://scripts/zones.gd")
	var z: String = Z.zone_at(pos.x, pos.z)
	var zkey := z
	if z == "bramble_domain":   # un titre par donjon (dungeon.gd did)
		var sc0 = get_tree().current_scene
		if sc0 and sc0.get("dungeon_ctl") and sc0.dungeon_ctl.active:
			zkey = z + ":" + String(sc0.dungeon_ctl.did)
	if zkey == cur_zone:
		return
	cur_zone = zkey
	if zone_title == null:
		zone_title = TextureRect.new()
		zone_title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		zone_title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		zone_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prompt_label.get_parent().add_child(zone_title)
		zone_label = Label.new()
		zone_label.add_theme_font_override("font", UI.title_font())
		zone_label.add_theme_font_size_override("font_size", 40)
		zone_label.add_theme_color_override("font_color", Color(0.85, 0.6, 1.0))
		zone_label.add_theme_constant_override("outline_size", 8)
		zone_label.add_theme_color_override("font_outline_color", Color(0.1, 0.03, 0.12))
		zone_title.add_child(zone_label)
	var vs := get_viewport().get_visible_rect().size
	if z == "":
		var tw0 := zone_title.create_tween()
		tw0.tween_property(zone_title, "modulate:a", 0.0, 0.6)
		return
	var path := "res://assets/ui/zones/%s.png" % z
	if z == "bramble_domain":   # donjon actif : titre peint du donjon (assets/ui/zones/dg_<id>.png, ronce : bramble_domain)
		var sc = get_tree().current_scene
		if sc and sc.get("dungeon_ctl") and sc.dungeon_ctl.active and sc.dungeon_ctl.did != "ronce":
			path = "res://assets/ui/zones/dg_%s.png" % sc.dungeon_ctl.did
	zone_title.texture = load(path) if ResourceLoader.exists(path) else null
	zone_label.text = "" if zone_title.texture else String(Z.zone_name(z))
	# grand, en haut au centre...
	var big := Vector2(760, 268)
	zone_title.size = big
	zone_title.position = Vector2((vs.x - big.x) * 0.5, vs.y * 0.16)
	zone_title.modulate.a = 0.0
	var small := Vector2(300, 106)
	var tw := zone_title.create_tween()
	tw.tween_property(zone_title, "modulate:a", 1.0, 0.5)
	tw.tween_interval(2.6)
	# ... puis rangé en haut à gauche
	tw.tween_property(zone_title, "position", Vector2(18, 14), 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(zone_title, "size", small, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(zone_title, "modulate:a", 0.92, 0.7)
	Sfx.play("coin", -8.0, 0.6)


func close_extra() -> void:
	for x in [book_panel, world_orb_panel, map_panel, craft_table_panel, pen_panel, merchant_panel, dungeon_panel, dialogue_panel]:
		if x != null:
			x.visible = false
	if _solo():
		get_tree().paused = false
	_refresh_mouse()


## VOYAGER (menu de la sphère) : forêt <-> zone 2.
func _world_travel() -> void:
	var p = menu_player
	close_extra()
	if main and p:
		main.travel_zone(1 if main.in_zone2(p.global_position) else 2, p, false)


## VOYAGER entre la Sphère des échos et la sphère de la forêt (Le chant des sphères).
func _world_travel_echo() -> void:
	var p = menu_player
	close_extra()
	if main and p and Settings.echo_awake:
		main.travel_zone(1 if main.orb == main.get("orb_echo") else 3, p, false)


func _world_launch() -> void:
	close_extra()
	if main:
		main.orb_launch()


# ------------------------------------------------------------------ menu de la sphère

func open_orb_menu(p) -> void:
	if menu_open() or main == null:
		return
	if world_orb_panel != null:
		_open_extra(world_orb_panel, p)   # monde ouvert : menu runique (réputation, quêtes, défis, défense)
		return
	menu_player = p
	var txt: String = main.orb_launch_text()
	orb_launch_btn.text = txt if txt != "" else "VAGUE EN COURS"
	orb_launch_btn.disabled = txt == ""
	var unlocked: bool = main.crafting_unlocked()
	orb_craft_btn.text = "CRÉATION D'ARME" if unlocked else "CRÉATION D'ARME  (dès la 2e sphère)"
	orb_craft_btn.disabled = not unlocked
	(orb_panel.get_meta("sub") as Label).text = "Lancer en avance reporte 50 % du temps restant sur la pause suivante." if txt != "" else ""
	orb_panel.visible = true
	if _solo():
		get_tree().paused = true
	var first: Button = orb_launch_btn if not orb_launch_btn.disabled else (orb_craft_btn if unlocked else orb_panel.find_children("*", "Button", true, false)[2])
	first.call_deferred("grab_focus")
	_refresh_mouse()


func close_orb_menu() -> void:
	orb_panel.visible = false
	craft_panel.visible = false
	if _solo():
		get_tree().paused = false
	_refresh_mouse()


func _orb_launch() -> void:
	close_orb_menu()
	if main:
		main.orb_launch()


func _build_craft_panel() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.material = UI.blur_material()
	dim.visible = false
	root.add_child(dim)
	craft_panel = dim
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)
	var panel := PanelContainer.new()
	cc.add_child(panel)
	dim.visibility_changed.connect(func():
		if dim.visible:
			UI.pop_in(panel))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)
	var t := _label(vb, "CRÉATION D'ARME", 44, UI.YELLOW)
	UI.style_title(t, 50)
	_label(vb, "L'arme fabriquée est rangée dans l'inventaire (à équiper en emplacement 1 ou 2).", 16, Color(0.75, 0.78, 0.9))
	craft_row = GridContainer.new()
	craft_row.columns = 2
	craft_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	craft_row.add_theme_constant_override("h_separation", 16)
	craft_row.add_theme_constant_override("v_separation", 12)
	vb.add_child(craft_row)
	var back := Button.new()
	back.text = "RETOUR"
	back.theme_type_variation = "SecondaryButton"
	back.custom_minimum_size = Vector2(260, 52)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_close_craft)
	vb.add_child(back)


func open_craft_menu() -> void:
	if main == null or not main.crafting_unlocked():
		return
	orb_panel.visible = false
	craft_panel.visible = true
	_refresh_craft()


func _close_craft() -> void:
	craft_panel.visible = false
	if menu_player:
		orb_panel.visible = true
		orb_craft_btn.call_deferred("grab_focus")
	else:
		close_orb_menu()


func _refresh_craft(focus_id := "") -> void:
	for c in craft_row.get_children():
		craft_row.remove_child(c)
		c.queue_free()
	var p = menu_player if menu_player else player
	var first: Button = null
	for r in Upg.CRAFTS:
		var id: String = r["id"]
		# arme réservée à la sphère des nuages : visible seulement là-bas (ou si déjà possédée)
		if r.get("sky_only", false) and not (main.zone == 5 and main.orb4 != null) and not p.owns_craft(id):
			continue
		var owned: bool = p.owns_craft(id)
		var card := PanelContainer.new()
		var ccol: Color = {"cryo": Color(0.85, 0.55, 0.12, 0.95), "shock": Color(0.70, 0.36, 0.20, 0.95),
			"sniper": Color(0.2, 0.45, 0.5, 0.95), "zeus": Color(0.35, 0.5, 0.85, 0.95)}.get(id, Color(0.4, 0.4, 0.5, 0.95))
		var cs := UI.box(ccol, 6, 16.0, 12.0)
		cs.border_color = Color(1, 1, 1, 0.25)
		cs.set_border_width_all(2)
		card.add_theme_stylebox_override("panel", cs)
		card.custom_minimum_size = Vector2(420, 0)
		craft_row.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 8)
		card.add_child(cv)
		var ic := TextureRect.new()
		ic.texture = UI.icon(r["icon"])
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(0, 80)
		cv.add_child(ic)
		_label(cv, r["name"], 24)
		var d := _label(cv, r["desc"], 15, Color(1, 1, 1, 0.9))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(340, 0)
		var cost_row := HBoxContainer.new()
		cost_row.alignment = BoxContainer.ALIGNMENT_CENTER
		cost_row.add_theme_constant_override("separation", 6)
		cv.add_child(cost_row)
		for k in ["wood", "stone", "magic_wood", "magic_stone", "magic_cloud", "coins", "bone", "arrow_bone", "big_bone"]:
			if not r["cost"].has(k):
				continue
			var t := TextureRect.new()
			t.texture = UI.icon(k)
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t.custom_minimum_size = Vector2(34, 34)
			cost_row.add_child(t)
			var enough: bool = p.test_mode or p.res_count(k) >= r["cost"][k]
			_label(cost_row, str(r["cost"][k]) + "  ", 20, Color.WHITE if enough else Color(1, 0.5, 0.45))
		var b := Button.new()
		b.custom_minimum_size = Vector2(300, 54)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		b.add_theme_font_size_override("font_size", 22)
		if owned:
			b.text = "DÉJÀ POSSÉDÉE"
			b.disabled = true
		else:
			b.text = "FABRIQUER"
			b.disabled = not p.can_afford(r["cost"])
			b.pressed.connect(func():
				if p.craft_weapon(id):
					show_center(r["name"], "Fabriquée ! Équipe-la depuis l'inventaire.", 2.5)
					_refresh_craft())
		cv.add_child(b)
		if first == null and not b.disabled:
			first = b
	if first == null:
		first = craft_panel.find_children("*", "Button", true, false).back()
	first.call_deferred("grab_focus")


func toggle_inventory(p) -> void:
	if inventory_panel.visible:
		close_inventory()
	else:
		open_inventory(p)


func open_inventory(p) -> void:
	inv_player = p
	inventory_panel.open(p)
	# en solo l'inventaire met le jeu en pause ; à deux, non
	if _solo():
		get_tree().paused = true
	_refresh_mouse()


func close_inventory() -> void:
	inventory_panel.visible = false
	if _solo():
		get_tree().paused = false
	_refresh_mouse()
