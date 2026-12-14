extends ColorRect
## Carte du monde ouvert (M au clavier, croix ▲ à la manette) : la carte calculée à partir du vrai
## relief (tools/bake_world_map.gd -> assets/ui/world_map.png), avec par-dessus : le joueur (flèche),
## la stèle, les lieux remarquables (dorés si découverts), la cible de la quête en cours, une échelle.
## Zoom : molette / LB RB (×1, ×2, ×4, centré sur le joueur).
## Repère : clic gauche (ou A, avec le curseur au stick gauche) pose un repère, à nouveau dessus
## ou clic droit (ou X) l'enlève. Il s'affiche ensuite sur la mini-carte avec un chemin lumineux (waypoint.gd).

const UI = preload("res://scripts/ui.gd")
const Pois = preload("res://scripts/pois.gd")
const MAP := "res://assets/ui/world_map.png"
const WORLD := 3600.0
const ZOOMS := [1.0, 2.0, 4.0]

var p
var main
var view: Control
var zoom_i := 0
var zoom_l: Label
var highlight := {}     # {zone: id ou "" (partout), label, color} : surbrillance (bestiaire / ressources)


class MapView extends Control:
	const PoisL = preload("res://scripts/pois.gd")
	const NQ = preload("res://scripts/npc_quests.gd")
	const Prog = preload("res://scripts/progression.gd")
	const RQ = preload("res://scripts/ronceux_quest.gd")
	const WaypointIcon = preload("res://scripts/waypoint.gd")
	var last_center := Vector2.ZERO
	var last_span := 3600.0
	var cursor := Vector2(-1, -1)   # curseur manette (coordonnées de la vue) ; -1 : inactif
	## point de la vue -> monde (x, z)
	func v2w(v: Vector2) -> Vector2:
		return (v / size - Vector2(0.5, 0.5)) * last_span + last_center
	const ZOOMS_L := [1.0, 2.0, 4.0]
	const WORLD_L := 3600.0
	const WS = preload("res://scripts/world_stream.gd")
	const ADL = preload("res://scripts/adventure_data.gd")
	const ZonesL = preload("res://scripts/zones.gd")
	## Donjons : [identifiant (couleurs de l'arche), préfixe du classeur]
	const DUNGEONS := [["ronce", "dungeon."], ["boar", "dg_boar."], ["champi", "dg_champi."], ["wolf", "dg_wolf."], ["sylvan", "dg_sylvan."], ["imp", "dg_imp."]]
	var ui
	var tex: Texture2D
	var tex_z2: Texture2D   # zone 2 : carte générée d'après le terrain (tools/make_z2_map.py)
	## Région affichée : [côté (m), centre (x, z), texture] — forêt, ou zone 2 si le joueur y est.
	func region() -> Array:
		if ui and ui.main and ui.main.has_method("in_zone2") and ui.p and ui.main.in_zone2(ui.p.global_position):
			return [WS.Z2_X1 - WS.Z2_X0, Vector2((WS.Z2_X0 + WS.Z2_X1) * 0.5, (WS.Z2_Z0 + WS.Z2_Z1) * 0.5), tex_z2]
		return [WORLD_L, Vector2.ZERO, tex]
	func _process(_d: float) -> void:
		if is_visible_in_tree():
			queue_redraw()
	## monde (x, z) -> point de la vue
	func w2v(x: float, z: float, center: Vector2, span: float) -> Vector2:
		return Vector2((x - center.x) / span + 0.5, (z - center.y) / span + 0.5) * size
	func _draw() -> void:
		if ui == null or ui.p == null:
			return
		var zoom: float = ZOOMS_L[ui.zoom_i]
		var reg := region()
		var wl: float = reg[0]
		var org: Vector2 = reg[1]
		var t: Texture2D = reg[2]
		var span: float = wl / zoom
		var pp: Vector3 = ui.p.global_position
		var half := wl * 0.5
		var cx := clampf(pp.x, org.x - half + span * 0.5, org.x + half - span * 0.5) if zoom > 1.0 else org.x
		var cz := clampf(pp.z, org.y - half + span * 0.5, org.y + half - span * 0.5) if zoom > 1.0 else org.y
		var center := Vector2(cx, cz)
		last_center = center
		last_span = span
		# portion de la carte affichée
		var u0 := (cx - span * 0.5 - (org.x - half)) / wl
		var v0 := (cz - span * 0.5 - (org.y - half)) / wl
		var ts := Vector2(t.get_width(), t.get_height())
		draw_texture_rect_region(t, Rect2(Vector2.ZERO, size), Rect2(Vector2(u0, v0) * ts, ts / zoom))
		var font := ThemeDB.fallback_font
		if reg[2] == tex:
			_draw_zones(center, span, font)
		_draw_highlight(center, span, font)
		# lieux remarquables
		for poi in PoisL.LIST:
			var c: Vector3 = poi["pos"]
			var at := w2v(c.x, c.z, center, span)
			if not Rect2(Vector2.ZERO, size).has_point(at):
				continue
			if poi.get("silent", false) or poi.get("kind", "") == "dg_gate":
				continue
			var known: bool = ui.main != null and ui.main.discovered.has(poi["id"])
			var col := Color(1.0, 0.82, 0.35) if known else Color(0.85, 0.85, 0.9, 0.75)
			_diamond(at, 9.0, col)
			var nm := String(poi["name"]).to_lower()
			nm = nm.substr(0, 1).to_upper() + nm.substr(1)
			if known:   # lieu pas encore découvert : losange gris seul (la carte reste lisible)
				_text(font, at + Vector2(0, -16), nm, col)
		# stèle de départ
		if ui.main and ui.main.orb:
			var o: Vector3 = ui.main.orb.global_position
			var at := w2v(o.x, o.z, center, span)
			_diamond(at, 11.0, Color(0.3, 1.0, 0.9))
			_text(font, at + Vector2(0, -18), "La sphère de la braise" if reg[2] == tex_z2 else "La stèle", Color(0.6, 1.0, 0.95))
		_draw_dungeons(center, span, font)
		_draw_npc_quests(center, span, font)
		# cible de la quête
		if ui.main and ui.main.quest and ui.main.quest.get("current_target") != null:
			var q: Vector3 = ui.main.quest.current_target
			var at := w2v(q.x, q.z, center, span)
			var r := 12.0 + 3.0 * sin(Time.get_ticks_msec() * 0.006)
			draw_arc(at, r, 0, TAU, 32, Color(1.0, 0.85, 0.3), 3.0)
		# repère du joueur
		if ui.main and ui.main.get("waypoint") != null:
			var wp: Vector3 = ui.main.waypoint
			WaypointIcon.draw_icon(self, w2v(wp.x, wp.z, center, span), 1.6)
		# SUIVI + : épingle dorée et nom de l'objectif
		var gn = ui.main.get("guide_node") if ui.main else null
		if gn and gn.beacon and gn.beacon.visible:
			var ga := w2v(gn.beacon.global_position.x, gn.beacon.global_position.z, center, span)
			WaypointIcon.draw_icon(self, ga, 1.6, Color(1.0, 0.8, 0.3))
			if gn.label != "":
				_banner(font, ga + Vector2(0, -34), "SUIVI + : " + gn.label, Color(1.0, 0.85, 0.4))
		# curseur de la manette
		if cursor.x >= 0.0:
			draw_arc(cursor, 10.0, 0, TAU, 24, Color(1, 1, 1, 0.9), 2.0)
			draw_line(cursor - Vector2(16, 0), cursor - Vector2(6, 0), Color.WHITE, 2.0)
			draw_line(cursor + Vector2(6, 0), cursor + Vector2(16, 0), Color.WHITE, 2.0)
			draw_line(cursor - Vector2(0, 16), cursor - Vector2(0, 6), Color.WHITE, 2.0)
			draw_line(cursor + Vector2(0, 6), cursor + Vector2(0, 16), Color.WHITE, 2.0)
		# joueur : flèche orientée
		var me := w2v(pp.x, pp.z, center, span)
		var yaw: float = ui.p.rotation.y
		var fwd := Vector2(-sin(yaw), -cos(yaw))
		var side := Vector2(-fwd.y, fwd.x)
		var pts := PackedVector2Array([me + fwd * 14.0, me - fwd * 9.0 + side * 9.0, me - fwd * 4.0, me - fwd * 9.0 - side * 9.0])
		draw_colored_polygon(pts, Color(0.35, 0.65, 1.0))
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color.WHITE, 2.0)
		# échelle (500 m) et nord
		var px500 := 500.0 / span * size.x
		var y := size.y - 24.0
		draw_line(Vector2(20, y), Vector2(20 + px500, y), Color(0.15, 0.1, 0.08), 4.0)
		draw_line(Vector2(20, y), Vector2(20 + px500, y), Color(1.0, 0.95, 0.85), 2.0)
		draw_string(font, Vector2(20, y - 8), "500 m", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.95, 0.85))
		draw_string(font, Vector2(size.x - 34, 34), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 0.9, 0.6))
	## Habitants qui donnent une quête : « ! » doré (à prendre), gris (rang insuffisant), « ? » (à rendre) ;
	## lieux à visiter des quêtes en cours (cercle pulsant + nom). Visibles même si le lieu n'est pas découvert.
	func _draw_npc_quests(center: Vector2, span: float, font: Font) -> void:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
		var marks: Array = []   # [position monde, texte, couleur, nom]
		for d in NQ.defs():
			var mk := NQ.marker(d, ui.p)
			if mk != "":
				var col := Color(0.62, 0.62, 0.68) if mk == "!rank" else Color(1.0, 0.82, 0.25)
				marks.append([NQ.npc_pos(d), "?" if mk == "?" else "!", col, NQ._cap(String(d["npc"])) + (("  (rang %s)" % String(d["rank"]).to_lower() if Prog.rank() < NQ.rank_index(d) else "  (quêtes à terminer avant)") if mk == "!rank" else "")])
		# Ronceux au cœur (ronceux_quest.gd)
		var st := RQ.step()
		var has_heart: bool = ui.p != null and load("res://scripts/items.gd").count(ui.p, RQ.HEART) > 0
		if st == 0 or (st == 1 and has_heart):
			marks.append([RQ.npc_pos(), "!" if st == 0 else "?", Color(1.0, 0.82, 0.25), "Ronceux au cœur"])
		for m in marks:
			var at := w2v(m[0].x, m[0].z, center, span)
			if not Rect2(Vector2.ZERO, size).has_point(at):
				continue
			var c: Color = m[2]
			draw_circle(at + Vector2(0, -2), 13.0, Color(0.08, 0.05, 0.02, 0.85))
			draw_arc(at + Vector2(0, -2), 13.0, 0, TAU, 24, c, 2.5)
			draw_string(font, at + Vector2(-5 if m[1] == "!" else -7, 7), m[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, c)
			_text(font, at + Vector2(0, 26), m[3], c)
		# lieux à visiter (quêtes en cours)
		var spots: Array = NQ.active_spots()
		if st == 2:
			spots.append({"pos": RQ.roncier_pos(), "name": "Le Grand Roncier"})
		for sp in spots:
			var at := w2v(sp["pos"].x, sp["pos"].z, center, span)
			if not Rect2(Vector2.ZERO, size).has_point(at):
				continue
			draw_arc(at, 11.0 + 4.0 * pulse, 0, TAU, 32, Color(1.0, 0.6, 0.2), 3.0)
			draw_circle(at, 4.0, Color(1.0, 0.6, 0.2))
			_text(font, at + Vector2(0, 30), NQ._cap(String(sp["name"])), Color(1.0, 0.75, 0.45))
	## Surbrillance demandée depuis le bestiaire / les ressources : une zone (contour lumineux, extérieur
	## assombri) ou toute la carte (« partout »).
	func _draw_highlight(center: Vector2, span: float, font: Font) -> void:
		var hl: Dictionary = ui.highlight
		if hl.is_empty():
			return
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
		var col: Color = hl.get("color", Color(0.75, 0.35, 1.0))
		var zids: Array = hl.get("zones", [])
		if hl.has("zone") and String(hl["zone"]) != "":
			zids = [hl["zone"]]
		var label: String = hl.get("label", "")
		if zids.is_empty():
			draw_rect(Rect2(Vector2.ZERO, size), Color(col.r, col.g, col.b, 0.12 + 0.06 * pulse))
			draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), Color(col.r, col.g, col.b, 0.8), false, 6.0)
			_banner(font, Vector2(size.x * 0.5, 40.0), label + " : partout dans la forêt", col)
			return
		var Z = load("res://scripts/zones.gd")
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35))
		for zid in zids:
			var pts := PackedVector2Array()
			for q in Z.poly(zid):
				pts.append(w2v(q.x, q.y, center, span))
			if pts.size() < 3:
				continue
			# intérieur teinté, contour lumineux qui pulse
			var tris := Geometry2D.triangulate_polygon(pts)
			if not tris.is_empty():
				var cols := PackedColorArray()
				cols.resize(pts.size())
				cols.fill(Color(col.r, col.g, col.b, 0.22 + 0.1 * pulse))
				RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tris, pts, cols)
			var closed := pts.duplicate()
			closed.append(pts[0])
			draw_polyline(closed, Color(0, 0, 0, 0.6), 7.0, true)
			draw_polyline(closed, Color(col.r, col.g, col.b, 0.75 + 0.25 * pulse), 4.0, true)
			var c := Vector2.ZERO
			for q in pts:
				c += q
			c /= pts.size()
			_banner(font, c, label + "  ·  " + String(Z.zone_name(zid)).to_lower(), col)
	func _banner(font: Font, at: Vector2, t: String, col: Color) -> void:
		var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		at.x = clampf(at.x, w * 0.5 + 16.0, size.x - w * 0.5 - 16.0)   # reste dans le cadre de la carte
		at.y = clampf(at.y, 34.0, size.y - 16.0)
		draw_rect(Rect2(at - Vector2(w * 0.5 + 12, 24), Vector2(w + 24, 34)), Color(0.05, 0.03, 0.1, 0.85))
		draw_rect(Rect2(at - Vector2(w * 0.5 + 12, 24), Vector2(w + 24, 34)), Color(col.r, col.g, col.b, 0.9), false, 2.0)
		draw_string(font, at + Vector2(-w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.95, 1))
	## Toutes les zones : contour discret + nom au centre (la surbrillance du bestiaire passe par-dessus).
	func _draw_zones(center: Vector2, span: float, font: Font) -> void:
		var here := ZonesL.zone_at(ui.p.global_position.x, ui.p.global_position.z)
		for zd in ADL.ZONES:
			var zid := String(zd["id"])
			var pts := PackedVector2Array()
			for q in ZonesL.poly(zid):
				pts.append(w2v(q.x, q.y, center, span))
			if pts.size() < 3:
				continue
			var mine := zid == here
			var closed := pts.duplicate()
			closed.append(pts[0])
			draw_polyline(closed, Color(0, 0, 0, 0.45), 4.0, true)
			draw_polyline(closed, Color(1.0, 0.95, 0.8, 0.85 if mine else 0.5), 2.5 if mine else 1.6, true)
			# nom en haut de la zone (le centre est souvent pris par un donjon ou un lieu)
			var top := pts[0]
			for q in pts:
				if q.y < top.y:
					top = q
			var c := Vector2(top.x, top.y + 22.0)
			var r := Rect2(Vector2.ZERO, size)
			if not r.has_point(c):
				continue
			var nm := String(ZonesL.zone_name(zid))
			var w := font.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			c.x = clampf(c.x, w * 0.5 + 8.0, size.x - w * 0.5 - 8.0)
			for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
				draw_string(font, c - Vector2(w * 0.5, 0) + o * 1.5, nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.08, 0.05, 0.1, 0.9))
			draw_string(font, c - Vector2(w * 0.5, 0), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.95, 0.8, 1.0 if mine else 0.75))
	## Entrées des donjons : logo d'arche aux couleurs du portail + nom.
	func _draw_dungeons(center: Vector2, span: float, font: Font) -> void:
		for d in DUNGEONS:
			var pre: String = d[1]
			if not ADL.V.has(pre + "entrance_x"):
				continue
			var at := w2v(float(ADL.V[pre + "entrance_x"]), float(ADL.V[pre + "entrance_z"]), center, span)
			if not Rect2(Vector2.ZERO, size).has_point(at):
				continue
			var col: Color = PoisL.GATE_COLORS.get(d[0], [Color.RED, Color.RED])[1]
			_gate_icon(at, 13.0, col)
			var nm := String(ADL.V.get(pre + "name", "Donjon")).to_lower()
			nm = nm.substr(0, 1).to_upper() + nm.substr(1)
			_text(font, at + Vector2(0, 30), nm, col.lerp(Color.WHITE, 0.35))
	## Logo de donjon : arche de pierre (pastille sombre) avec le portail coloré qui pulse.
	func _gate_icon(at: Vector2, s: float, col: Color) -> void:
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
		draw_circle(at, s + 4.0, Color(0.07, 0.05, 0.08, 0.9))
		draw_arc(at, s + 4.0, 0, TAU, 32, col, 2.0, true)
		# arche : deux piliers + voûte
		var w := s * 0.62
		var top := at.y - s * 0.15
		var bot := at.y + s * 0.75
		var arch := PackedVector2Array()
		arch.append(Vector2(at.x - w, bot))
		for i in 13:
			var a := PI + PI * float(i) / 12.0
			arch.append(Vector2(at.x + cos(a) * w, top + sin(a) * w))
		arch.append(Vector2(at.x + w, bot))
		draw_colored_polygon(arch, Color(col.r, col.g, col.b, 0.55 + 0.35 * pulse))
		draw_polyline(arch, Color(0.78, 0.74, 0.68), 3.0, true)
		draw_line(Vector2(at.x - w - 3, bot), Vector2(at.x + w + 3, bot), Color(0.78, 0.74, 0.68), 3.0)
	func _diamond(at: Vector2, s: float, c: Color) -> void:
		var d := PackedVector2Array([at + Vector2(0, -s), at + Vector2(s * 0.75, 0), at + Vector2(0, s), at + Vector2(-s * 0.75, 0)])
		draw_colored_polygon(d, c)
		draw_polyline(PackedVector2Array([d[0], d[1], d[2], d[3], d[0]]), Color(0.1, 0.06, 0.1), 2.0)
	func _text(font: Font, at: Vector2, t: String, c: Color) -> void:
		var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var pos := at - Vector2(w * 0.5, 0)
		for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			draw_string(font, pos + o * 1.5, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.08, 0.05, 0.1))
		draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	material = UI.blur_material(Color(0.03, 0.02, 0.06, 0.75))
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	cc.add_child(col)
	var title := Label.new()
	title.text = "CARTE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(title, 44)
	col.add_child(title)
	# cadre de bois
	var frame := PanelContainer.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color(0.30, 0.18, 0.10)
	fs.border_color = Color(0.55, 0.38, 0.18)
	fs.set_border_width_all(4)
	fs.set_corner_radius_all(10)
	fs.set_content_margin_all(10)
	fs.shadow_color = Color(0, 0, 0, 0.6)
	fs.shadow_size = 20
	frame.add_theme_stylebox_override("panel", fs)
	col.add_child(frame)
	var mv := MapView.new()
	mv.ui = self
	mv.tex = load(MAP)
	mv.tex_z2 = load("res://assets/ui/world_map_z2.png")
	mv.custom_minimum_size = Vector2(720, 720)
	mv.clip_contents = true
	frame.add_child(mv)
	view = mv
	zoom_l = Label.new()
	zoom_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zoom_l.add_theme_font_size_override("font_size", 16)
	zoom_l.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	col.add_child(zoom_l)


func open(player) -> void:
	highlight = {}
	p = player
	main = player.main
	visible = true
	# la carte tient dans la hauteur de l'écran
	var h := get_viewport_rect().size.y - 170.0
	view.custom_minimum_size = Vector2.ONE * clampf(h, 400.0, 900.0)
	_update_zoom()


## Ouvre la carte avec une zone en surbrillance (zoom ×1 : toute la carte).
func open_highlight(player, hl: Dictionary) -> void:
	open(player)
	highlight = hl
	zoom_i = 0
	_update_zoom()


func _update_zoom() -> void:
	zoom_l.text = "Clic / A : poser ou enlever un repère · clic droit / X : l'enlever · Zoom ×%d (molette / LB RB) · M / ▲ / Échap : fermer" % int(ZOOMS[zoom_i])


## Pose un repère au point de la vue v (ou l'enlève si on clique dessus).
func toggle_waypoint(v: Vector2) -> void:
	if main == null:
		return
	var w: Vector2 = view.v2w(v)
	var reg: Array = view.region()
	var half: float = float(reg[0]) * 0.5 - 40.0
	var org: Vector2 = reg[1]
	w = w.clamp(org - Vector2(half, half), org + Vector2(half, half))
	if main.waypoint != null:
		var old: Vector3 = main.waypoint
		# clic sur le repère existant (à 14 px près) : on l'enlève
		var px: float = Vector2(old.x - w.x, old.z - w.y).length() / view.last_span * view.size.x
		if px < 14.0:
			clear_waypoint()
			return
	main.waypoint = Vector3(w.x, 0.0, w.y)
	Sfx.play("equip", -6.0, 1.4)


func clear_waypoint() -> void:
	if main and main.waypoint != null:
		main.waypoint = null
		Sfx.play("equip", -6.0, 0.8)


func _process(delta: float) -> void:
	if not visible or view == null:
		return
	# curseur au stick gauche
	var st := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if st.length() > 0.2:
		if view.cursor.x < 0.0:
			view.cursor = view.size * 0.5
		view.cursor = (view.cursor + st * 420.0 * delta).clamp(Vector2.ZERO, view.size)


func next_page(dir: int) -> void:
	zoom_i = clampi(zoom_i + dir, 0, ZOOMS.size() - 1)
	_update_zoom()


func handle(ev: InputEvent) -> bool:
	if ev is InputEventMouseButton and ev.pressed and (ev.button_index == MOUSE_BUTTON_LEFT or ev.button_index == MOUSE_BUTTON_RIGHT):
		var v: Vector2 = view.get_global_transform_with_canvas().affine_inverse() * ev.position
		if Rect2(Vector2.ZERO, view.size).has_point(v):
			view.cursor = Vector2(-1, -1)
			if ev.button_index == MOUSE_BUTTON_LEFT:
				toggle_waypoint(v)
			else:
				clear_waypoint()
			return true
	if ev is InputEventJoypadButton and ev.pressed:
		if ev.button_index == JOY_BUTTON_A:
			toggle_waypoint(view.cursor if view.cursor.x >= 0.0 else view.size * 0.5)
			return true
		if ev.button_index == JOY_BUTTON_X:
			clear_waypoint()
			return true
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			next_page(1)
			return true
		if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			next_page(-1)
			return true
	return false
