extends "res://scripts/world_map_ui.gd".MapView
## Mini-carte du monde ouvert (HUD, en haut à droite) : un morceau de la vraie carte (world_map.png,
## ou la carte de la zone 2) centré sur le joueur, nord en haut, sous le cadre en bois de la grande carte.
## Mêmes informations que la grande carte (mêmes filtres, Settings.map_filters) : sphère, donjons,
## habitants et quêtes (! / ?), objectifs, lieux connus / inconnus, repère, épingle SUIVI +.
## Bordures des zones visibles, mais pas leurs titres. Sphère, objectif principal, repère et SUIVI +
## restent épinglés au bord quand ils sont hors du cadre. Réglage : SPAN (mètres visibles d'un bord à l'autre).

const SPAN := 500.0

# ce que MapView lit sur « ui » (la grande carte) : la mini-carte joue ce rôle elle-même
var p
var main
var zoom_i := 0
var highlight := {}
var hover_zone := ""


func _ready() -> void:
	ui = self
	tex = load("res://assets/ui/world_map.png")
	tex_z2 = load("res://assets/ui/world_map_z2.png")
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Point hors du cadre -> ramené sur le bord (même direction depuis le centre).
func _edge(at: Vector2, m: float) -> Vector2:
	var c := size * 0.5
	var d := at - c
	var f := maxf(absf(d.x) / maxf(1.0, c.x - m), absf(d.y) / maxf(1.0, c.y - m))
	return c + d / f if f > 1.0 else at


func _draw() -> void:
	if p == null or main == null or not is_instance_valid(p):
		return
	var reg := region()
	var wl: float = reg[0]
	var org: Vector2 = reg[1]
	var t: Texture2D = reg[2]
	var pp: Vector3 = p.global_position
	var center := Vector2(pp.x, pp.z)
	var span := SPAN
	last_center = center
	last_span = span
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.12, 0.14, 0.1))
	var half := wl * 0.5
	var a := w2v(org.x - half, org.y - half, center, span)
	var b := w2v(org.x + half, org.y + half, center, span)
	if t:
		draw_texture_rect(t, Rect2(a, b - a), false)
	icons.clear()
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
	if t == tex:
		_mini_zones(center, span)
	# lieux remarquables
	for poi in PoisL.LIST:
		if poi.get("silent", false) or poi.get("kind", "") in ["dg_gate", "npc_quest"]:
			continue
		var c: Vector3 = poi["pos"]
		var at := w2v(c.x, c.z, center, span)
		if main.discovered.has(poi["id"]):
			if on("place"):
				_icon("place", at, 20.0, "", Color.WHITE)
		elif on("unknown"):
			_icon("unknown", at, 15.0, "", Color.WHITE, Color(1, 1, 1, 0.85))
	if on("dungeon"):
		_draw_dungeons(center, span, 0.6)
	_draw_npc_quests(center, span, 0.68, pulse)
	# cible de la quête principale (épinglée au bord)
	if main.quest and main.quest.get("current_target") != null and on("objective"):
		var q: Vector3 = main.quest.current_target
		_icon("objective", _edge(w2v(q.x, q.z, center, span), 12.0), 21.0 + 3.0 * pulse, "", Color.WHITE)
	# repère posé sur la grande carte
	if main.get("waypoint") != null:
		var wp: Vector3 = main.waypoint
		WaypointIcon.draw_icon(self, _edge(w2v(wp.x, wp.z, center, span), 12.0), 1.0)
	# SUIVI + : épingle dorée
	var gn = main.get("guide_node")
	if gn and gn.beacon and gn.beacon.visible:
		var ga := _edge(w2v(gn.beacon.global_position.x, gn.beacon.global_position.z, center, span), 14.0)
		var s := 26.0 + 3.0 * pulse
		var pt := MI.tex("pin")
		if pt:
			draw_texture_rect(pt, Rect2(ga - Vector2(s * 0.5, s * 0.95), Vector2(s, s)), false)
	# sphère (épinglée au bord)
	if main.orb and on("sphere"):
		var o: Vector3 = main.orb.global_position
		var at := _edge(w2v(o.x, o.z, center, span), 14.0)
		draw_circle(at, 12.0 + 2.0 * pulse, Color(0.3, 1.0, 0.95, 0.2))
		_icon("sphere", at, 26.0, "", Color.WHITE)
	# ennemis des vagues (défense de la sphère)
	for z in main.zombie_cache:
		if is_instance_valid(z):
			var zp := w2v(z.global_position.x, z.global_position.z, center, span)
			if Rect2(Vector2.ZERO, size).has_point(zp):
				draw_circle(zp, 4.0 if z.is_boss else 2.6, Color(1.0, 0.2, 0.15))
	# autres joueurs
	for other in main.players:
		if other != p and is_instance_valid(other):
			var ap := _edge(w2v(other.global_position.x, other.global_position.z, center, span), 8.0)
			draw_circle(ap, 5.5, Color(0, 0, 0, 0.7))
			draw_circle(ap, 4.0, Color(0.35, 0.65, 1.0))
	# joueur : flèche orientée, au centre
	var me := size * 0.5
	var yaw: float = p.rotation.y
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	var side := Vector2(-fwd.y, fwd.x)
	var pts := PackedVector2Array([me + fwd * 11.0, me - fwd * 7.0 + side * 7.0, me - fwd * 3.0, me - fwd * 7.0 - side * 7.0])
	draw_colored_polygon(pts, Color(0.35, 0.65, 1.0))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color.WHITE, 1.6)
	# nord
	var font := ThemeDB.fallback_font
	var np := Vector2(size.x - 20.0, 22.0)
	draw_circle(np, 10.0, Color(0.06, 0.04, 0.08, 0.75))
	draw_string(font, np + Vector2(-5.5, 6), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.88, 0.5))


## Bordures des zones (même style que la grande carte, plus fin) ; la zone où l'on est ressort. Pas de titre.
func _mini_zones(center: Vector2, span: float) -> void:
	var here := ZonesL.zone_at(p.global_position.x, p.global_position.z)
	var view_r := Rect2(Vector2(-40, -40), size + Vector2(80, 80))
	for zd in ADL.ZONES:
		var zid := String(zd["id"])
		var pts := PackedVector2Array()
		var near := false
		for q in ZonesL.poly(zid):
			var v := w2v(q.x, q.y, center, span)
			pts.append(v)
			near = near or view_r.has_point(v)
		if pts.size() < 3:
			continue
		var mine := zid == here
		if not near and not mine:
			# aucun sommet en vue : la bordure peut quand même traverser le cadre (grandes zones)
			var bb := Rect2(pts[0], Vector2.ZERO)
			for v in pts:
				bb = bb.expand(v)
			if not bb.intersects(view_r):
				continue
		var zc: Color = MI.zone_color(zid)
		var closed := pts.duplicate()
		closed.append(pts[0])
		var glow := 0.95 if mine else 0.6
		draw_polyline(closed, Color(0.05, 0.03, 0.06, 0.4 * glow + 0.1), 4.5, true)
		draw_polyline(closed, Color(zc.r, zc.g, zc.b, 0.9 * glow), 2.0 if mine else 1.6, true)
		draw_polyline(closed, Color(1.0, 0.97, 0.88, 0.5 * glow), 0.8, true)
