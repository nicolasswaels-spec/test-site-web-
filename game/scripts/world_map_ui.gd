extends ColorRect
## Carte du monde ouvert (M au clavier, croix ▲ à la manette) : la carte calculée à partir du vrai
## relief (tools/bake_world_map.gd -> assets/ui/world_map.png), avec par-dessus : le joueur (flèche),
## la stèle, les lieux remarquables (dorés si découverts), la cible de la quête en cours, une échelle.
## Zoom : molette / LB RB (×1, ×2, ×4, centré sur le joueur).
## Repère : clic gauche (ou A, avec le curseur au stick gauche) pose un repère, à nouveau dessus
## ou clic droit (ou X) l'enlève. Il s'affiche ensuite sur la mini-carte avec un chemin lumineux (waypoint.gd).

const UI = preload("res://scripts/ui.gd")
const Pois = preload("res://scripts/pois.gd")
const MI = preload("res://scripts/map_icons.gd")
const MAP := "res://assets/ui/world_map.png"
const WORLD := 3600.0
const ZOOMS := [1.0, 2.0, 4.0]

var p
var main
var view: Control
var zoom_i := 0
var zoom_l: Label
var map_holder: Control
var filter_btns: Array = []   # boutons des filtres (même ordre que MI.FILTERS)
var pad_used := false         # bordure du filtre choisi : seulement si on joue à la manette
var filter_sel := 0           # filtre choisi à la manette (croix ◀ ▶, Y : montrer / masquer)
var hover_zone := ""         # zone sous le pointeur (MapView) -> fiche de zone
var shown_zone := "-"
var zone_card: Control
var zc_title: TextureRect
var zc_name: Label
var zc_body: RichTextLabel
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
	const MI = preload("res://scripts/map_icons.gd")
	var icons: Array = []                # icônes dessinées : [position, rayon, nom, couleur] (survol)
	var hover := Vector2(-1, -1)         # souris sur la carte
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
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
		icons.clear()
		var k := 1.0 if zoom <= 1.0 else 1.2   # icônes un peu plus grandes en zoomant
		if reg[2] == tex:
			_draw_zones(center, span)
		_draw_highlight(center, span, font)
		# lieux remarquables (les habitants à quête ont leur propre icône, plus bas)
		for poi in PoisL.LIST:
			if poi.get("silent", false) or poi.get("kind", "") in ["dg_gate", "npc_quest"]:
				continue
			var c: Vector3 = poi["pos"]
			var at := w2v(c.x, c.z, center, span)
			var known: bool = ui.main != null and ui.main.discovered.has(poi["id"])
			if known and on("place"):
				_icon("place", at, 30.0 * k, NQ._cap(String(poi["name"])), Color(1.0, 0.85, 0.45))
			elif not known and on("unknown"):
				_icon("unknown", at, 22.0 * k, "Lieu inconnu", Color(0.8, 0.8, 0.85), Color(1, 1, 1, 0.85))
		# sphère (stèle) : toujours nommée
		if ui.main and ui.main.orb and on("sphere"):
			var o: Vector3 = ui.main.orb.global_position
			var at := w2v(o.x, o.z, center, span)
			draw_circle(at, 20.0 * k + 3.0 * pulse, Color(0.3, 1.0, 0.95, 0.18))
			_icon("sphere", at, 40.0 * k, "La sphère de la braise" if reg[2] == tex_z2 else ("La Sphère des échos" if ui.main.orb == ui.main.get("orb_echo") else "La sphère"), Color(0.6, 1.0, 0.95), Color.WHITE, true)
		# autres sphères de la forêt : la sphère de la forêt et la Sphère des échos (une fois éveillée) toujours marquées
		if ui.main and ui.main.get("orb_echo") and Settings.echo_awake and reg[2] != tex_z2 and on("sphere"):
			for o2 in [ui.main.orb1, ui.main.orb_echo]:
				if o2 == ui.main.orb:
					continue
				var p2: Vector3 = o2.global_position
				_icon("sphere", w2v(p2.x, p2.z, center, span), 32.0 * k, "La Sphère des échos" if o2 == ui.main.orb_echo else "La sphère de la forêt", Color(1.0, 0.85, 0.5), Color.WHITE, true)
		if on("dungeon"):
			_draw_dungeons(center, span, k)
		_draw_npc_quests(center, span, k, pulse)
		# cible de la quête principale
		if ui.main and ui.main.quest and ui.main.quest.get("current_target") != null and on("objective"):
			var q: Vector3 = ui.main.quest.current_target
			_icon("objective", w2v(q.x, q.z, center, span), (30.0 + 4.0 * pulse) * k, "Quête principale", Color(1.0, 0.8, 0.4))
		# repère du joueur
		if ui.main and ui.main.get("waypoint") != null:
			var wp: Vector3 = ui.main.waypoint
			WaypointIcon.draw_icon(self, w2v(wp.x, wp.z, center, span), 1.6)
		# SUIVI + : épingle dorée (la pointe sur l'objectif) et nom de l'objectif
		var gn = ui.main.get("guide_node") if ui.main else null
		if gn and gn.beacon and gn.beacon.visible:
			var ga := w2v(gn.beacon.global_position.x, gn.beacon.global_position.z, center, span)
			var s := 40.0 * k + 4.0 * pulse
			var pt := MI.tex("pin")
			if pt:
				draw_texture_rect(pt, Rect2(ga - Vector2(s * 0.5, s * 0.95), Vector2(s, s)), false)
			if gn.label != "":
				_banner(font, ga + Vector2(0, -s - 8.0), "SUIVI + : " + gn.label, Color(1.0, 0.85, 0.4))
		# nom de l'icône survolée (souris ou curseur de la manette)
		_draw_hover(font)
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
	## Filtre de la carte (Settings.map_filters : type -> faux si masqué).
	func on(kind: String) -> bool:
		return bool(Settings.map_filters.get(kind, true))
	## Icône peinte (assets/ui/map) centrée en « at » ; mémorisée pour le survol. always : nom toujours affiché.
	func _icon(kind: String, at: Vector2, s: float, nm: String, col: Color, tint := Color.WHITE, always := false) -> void:
		if not Rect2(Vector2(-s, -s), size + Vector2(s, s) * 2.0).has_point(at):
			return
		var t := MI.tex(kind)
		if t:
			draw_texture_rect(t, Rect2(at - Vector2(s, s) * 0.5, Vector2(s, s)), false, tint)
		icons.append([at, s * 0.5, nm, col])
		if always and nm != "":
			_text(ThemeDB.fallback_font, at + Vector2(0, s * 0.5 + 16.0), nm, col)
	## Nom de l'icône la plus proche du pointeur (souris / curseur manette), dans un bandeau.
	func _draw_hover(font: Font) -> void:
		var ptr := cursor if cursor.x >= 0.0 else hover
		if ptr.x < 0.0:
			return
		var best = null
		var bd := 1e9
		for ic in icons:
			var d: float = ptr.distance_to(ic[0])
			if d < float(ic[1]) + 6.0 and d < bd and String(ic[2]) != "":
				bd = d
				best = ic
		if best != null:
			_banner(font, best[0] + Vector2(0, -float(best[1]) - 10.0), String(best[2]), best[3])
	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseMotion:
			hover = ev.position
	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_EXIT:
			hover = Vector2(-1, -1)
	## Zones : bordure stylisée (ruban sombre + trait coloré + filet clair, losanges aux sommets) qui
	## s'illumine sous le pointeur (souris / curseur manette) ou quand on y est ; intérieur légèrement éclairé
	## au survol. Titre peint de la zone (assets/ui/zones/<id>.png, celui qui s'affiche en y entrant) en
	## transparence au centre : il rétrécit quand on zoome pour rester dans le cadre.
	func _draw_zones(center: Vector2, span: float) -> void:
		var here := ZonesL.zone_at(ui.p.global_position.x, ui.p.global_position.z)
		var ptr := cursor if cursor.x >= 0.0 else hover
		var hz := ""
		if ptr.x >= 0.0:
			var w := v2w(ptr)
			hz = ZonesL.zone_at(w.x, w.y)
		ui.hover_zone = hz
		var zoom: float = ZOOMS_L[ui.zoom_i]
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
		for zd in ADL.ZONES:
			var zid := String(zd["id"])
			var pts := PackedVector2Array()
			for q in ZonesL.poly(zid):
				pts.append(w2v(q.x, q.y, center, span))
			if pts.size() < 3:
				continue
			var lit := zid == hz
			var mine := zid == here
			var zc: Color = MI.zone_color(zid)
			var closed := pts.duplicate()
			closed.append(pts[0])
			if lit:   # intérieur éclairé
				var tris := Geometry2D.triangulate_polygon(pts)
				if not tris.is_empty():
					var cols := PackedColorArray()
					cols.resize(pts.size())
					cols.fill(Color(zc.r, zc.g, zc.b, 0.16 + 0.05 * pulse))
					RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tris, pts, cols)
			var glow := 1.0 if lit else (0.7 if mine else 0.45)
			if lit:
				draw_polyline(closed, Color(zc.r, zc.g, zc.b, 0.25 + 0.15 * pulse), 14.0, true)
			draw_polyline(closed, Color(0.05, 0.03, 0.06, 0.45 * glow + 0.1), 6.0, true)
			draw_polyline(closed, Color(zc.r, zc.g, zc.b, 0.85 * glow), 3.2 if lit else 2.4, true)
			draw_polyline(closed, Color(1.0, 0.97, 0.88, 0.55 * glow), 1.0, true)
			# losanges dorés sur les angles marqués du contour
			for i in pts.size():
				var a := pts[i - 1]
				var b := pts[i]
				var c := pts[(i + 1) % pts.size()]
				if (b - a).normalized().dot((c - b).normalized()) < 0.6:
					var r := 4.0 if lit else 3.0
					var dm := PackedVector2Array([b + Vector2(0, -r), b + Vector2(r, 0), b + Vector2(0, r), b + Vector2(-r, 0)])
					draw_colored_polygon(dm, Color(1.0, 0.85, 0.4, 0.9 * glow))
			if not on("zones"):
				continue
			# titre peint au centre de gravité
			var ar := 0.0
			var g := Vector2.ZERO
			var bb := Rect2(pts[0], Vector2.ZERO)
			for i in pts.size():
				var p0 := pts[i]
				var p1 := pts[(i + 1) % pts.size()]
				var cr := p0.cross(p1)
				ar += cr
				g += (p0 + p1) * cr
				bb = bb.expand(p0)
			if absf(ar) < 1.0:
				continue
			g /= 3.0 * ar
			var tall := bb.size.y > bb.size.x * 2.2   # zone étroite des bords : titre couché
			var room := (bb.size.y if tall else bb.size.x) / zoom   # largeur de la zone au zoom ×1
			var tw := clampf(room * 0.8, 110.0, 250.0) / sqrt(zoom)
			var t := MI.zone_title(zid)
			if t == null:
				continue
			var th := tw * float(t.get_height()) / float(t.get_width())
			var alpha := 0.8 if lit else (0.6 if mine else 0.42)
			draw_set_transform(g, -PI * 0.5 if tall else 0.0, Vector2.ONE)
			draw_texture_rect(t, Rect2(-Vector2(tw, th) * 0.5, Vector2(tw, th)), false, Color(1, 1, 1, alpha))
			# surpopulation (overpop.gd) : jauge + pourcentage sous le titre
			var OP = load("res://scripts/overpop.gd")
			if OP.has_zone(zid):
				var bw: float = clampf(tw * 0.7, 70.0, 150.0)
				var by: float = th * 0.5 + 4.0
				var k: float = float(OP.pct(zid)) / 100.0
				var oc: Color = OP.color(zid)
				draw_rect(Rect2(-bw * 0.5 - 1.0, by - 1.0, bw + 2.0, 7.0), Color(0.05, 0.03, 0.06, 0.75))
				draw_rect(Rect2(-bw * 0.5, by, bw * k, 5.0), Color(oc.r, oc.g, oc.b, 0.95))
				var fnt := ThemeDB.fallback_font
				draw_string_outline(fnt, Vector2(-100.0, by + 21.0), "SURPOPULATION " + OP.label(zid).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 200.0, 13, 4, Color(0.05, 0.03, 0.06, 0.85))
				draw_string(fnt, Vector2(-100.0, by + 21.0), "SURPOPULATION " + OP.label(zid).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 200.0, 13, Color(oc.r, oc.g, oc.b, 0.95))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	## Entrées des donjons : icône d'arche (l'antre du loup : crâne), halo aux couleurs du portail, nom.
	func _draw_dungeons(center: Vector2, span: float, k: float) -> void:
		for d in DUNGEONS:
			var pre: String = d[1]
			if not ADL.V.has(pre + "entrance_x"):
				continue
			var at := w2v(float(ADL.V[pre + "entrance_x"]), float(ADL.V[pre + "entrance_z"]), center, span)
			var col: Color = PoisL.GATE_COLORS.get(d[0], [Color.RED, Color.RED])[1]
			draw_circle(at, 21.0 * k, Color(col.r, col.g, col.b, 0.35))
			_icon("lair" if d[0] == "wolf" else "dungeon", at, 36.0 * k, NQ._cap(String(ADL.V.get(pre + "name", "Donjon"))), col.lerp(Color.WHITE, 0.4), Color.WHITE, ui.zoom_i > 0)
	## Habitants : « ! » (quête à prendre), « ? » (à rendre), habitant grisé (rang ou quêtes manquantes),
	## habitant simple (rien en cours) ; objectifs des quêtes en cours (icône qui pulse).
	func _draw_npc_quests(center: Vector2, span: float, k: float, pulse: float) -> void:
		var marked := {}
		if on("quest"):
			for d in NQ.defs():
				var mk := NQ.marker(d, ui.p)
				if mk == "":
					continue
				marked[d["id"]] = true
				var at := w2v(NQ.npc_pos(d).x, NQ.npc_pos(d).z, center, span)
				var nm := NQ._cap(String(d["npc"]))
				if mk == "!rank":
					nm += ("  (rang %s)" % String(d["rank"]).to_lower()) if Prog.rank() < NQ.rank_index(d) else "  (quêtes à terminer avant)"
					_icon("npc", at, 22.0 * k, nm, Color(0.75, 0.75, 0.8), Color(0.55, 0.55, 0.6, 0.7))
				else:
					_icon("turnin" if mk == "?" else "quest", at, 32.0 * k, nm + (" : quête à rendre" if mk == "?" else " : nouvelle quête"), Color(1.0, 0.85, 0.35))
			# Ronceux au cœur (ronceux_quest.gd)
			var st := RQ.step()
			var has_heart: bool = ui.p != null and load("res://scripts/items.gd").count(ui.p, RQ.HEART) > 0
			if st == 0 or (st == 1 and has_heart):
				_icon("quest" if st == 0 else "turnin", w2v(RQ.npc_pos().x, RQ.npc_pos().z, center, span), 32.0 * k, "Ronceux au cœur", Color(1.0, 0.85, 0.35))
		if on("npc"):
			for d in NQ.defs():
				if marked.has(d["id"]):
					continue
				var at := w2v(NQ.npc_pos(d).x, NQ.npc_pos(d).z, center, span)
				_icon("npc", at, 24.0 * k, NQ._cap(String(d["npc"])), Color(0.95, 0.88, 0.75))
		# lieux à visiter (quêtes en cours)
		if on("objective"):
			var spots: Array = NQ.active_spots()
			if RQ.step() == 2:
				spots.append({"pos": RQ.roncier_pos(), "name": "Le Grand Roncier"})
			for sp in spots:
				_icon("objective", w2v(sp["pos"].x, sp["pos"].z, center, span), (28.0 + 4.0 * pulse) * k, NQ._cap(String(sp["name"])), Color(1.0, 0.75, 0.45))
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
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 34)
	col.add_child(row)
	# carte sous un cadre peint (bois et lianes, réutilisable : UI.add_frame)
	map_holder = Control.new()
	row.add_child(map_holder)
	var mv := MapView.new()
	mv.ui = self
	mv.tex = load(MAP)
	mv.tex_z2 = load("res://assets/ui/world_map_z2.png")
	mv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mv.clip_contents = true
	mv.mouse_filter = Control.MOUSE_FILTER_PASS
	map_holder.add_child(mv)
	UI.add_frame(map_holder, "wood", 1.0)
	view = mv
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 26)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(side)
	side.add_child(_build_filters())
	side.add_child(_build_zone_card())
	zoom_l = Label.new()
	zoom_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zoom_l.add_theme_font_size_override("font_size", 16)
	zoom_l.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	col.add_child(zoom_l)


## Colonne des filtres : une ligne par type d'icône (icône + nom), cliquer pour montrer / masquer.
func _build_filters() -> Control:
	var w := 280.0
	var hold := Control.new()
	hold.custom_minimum_size = Vector2(w, 70.0 + MI.FILTERS.size() * 43.0)
	hold.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.05, 0.1, 0.88)
	sb.set_corner_radius_all(8)
	bg.add_theme_stylebox_override("panel", sb)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.add_child(bg)
	var vb := VBoxContainer.new()
	vb.position = Vector2(22, 18)
	vb.size = Vector2(w - 44, hold.custom_minimum_size.y - 36)
	vb.add_theme_constant_override("separation", 5)
	hold.add_child(vb)
	var t := Label.new()
	t.text = "AFFICHER"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(t, 22)
	vb.add_child(t)
	for i in MI.FILTERS.size():
		var fd: Array = MI.FILTERS[i]
		var b := Button.new()
		b.text = fd[1]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 38)
		b.add_theme_font_size_override("font_size", 16)
		for fc in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(fc, Color(1.0, 0.93, 0.8))
		if fd[2] != "":
			b.icon = MI.tex(fd[2])
			b.expand_icon = true
			b.add_theme_constant_override("icon_max_width", 34)
		else:
			b.text = "Aa   " + String(fd[1])
		b.pressed.connect(func(): _toggle_filter(i))
		vb.add_child(b)
		filter_btns.append(b)
	UI.add_frame(hold, "gold", 0.5)
	return hold


## Fiche de zone (sous les filtres) : la zone survolée, sinon celle où l'on est. Titre peint, niveau
## recommandé (vert : à ta portée, orange : de justesse, rouge : trop fort), monstres, donjons.
func _build_zone_card() -> Control:
	var w := 280.0
	zone_card = Control.new()
	zone_card.custom_minimum_size = Vector2(w, 236)
	var bg := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.05, 0.1, 0.88)
	sb.set_corner_radius_all(8)
	bg.add_theme_stylebox_override("panel", sb)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone_card.add_child(bg)
	var vb := VBoxContainer.new()
	vb.position = Vector2(18, 14)
	vb.size = Vector2(w - 36, 236 - 28)
	vb.add_theme_constant_override("separation", 4)
	zone_card.add_child(vb)
	zc_title = TextureRect.new()
	zc_title.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	zc_title.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	zc_title.custom_minimum_size = Vector2(0, 64)
	vb.add_child(zc_title)
	zc_name = Label.new()
	zc_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(zc_name, 20)
	vb.add_child(zc_name)
	zc_body = RichTextLabel.new()
	zc_body.bbcode_enabled = true
	zc_body.fit_content = true
	zc_body.scroll_active = false
	zc_body.add_theme_font_size_override("normal_font_size", 14)
	zc_body.add_theme_color_override("default_color", Color(0.9, 0.9, 1.0))
	vb.add_child(zc_body)
	UI.add_frame(zone_card, "gold", 0.5)
	return zone_card


func _refresh_zone_card() -> void:
	var here := ""
	if p:
		here = load("res://scripts/zones.gd").zone_at(p.global_position.x, p.global_position.z)
	var z := hover_zone if hover_zone != "" else here
	if z == shown_zone:
		return
	shown_zone = z
	var Z = load("res://scripts/zones.gd")
	if z == "":
		zc_title.texture = null
		zc_name.text = "HORS DES ZONES"
		zc_body.text = "[center][color=#b0b0c8]Survole une zone de la carte pour voir sa fiche.[/color][/center]"
		return
	zc_title.texture = MI.zone_title(z)
	zc_name.text = "" if zc_title.texture else String(Z.zone_name(z))
	var inf := MI.zone_info(z)
	var lv: int = load("res://scripts/progression.gd").level()
	var col := "#8dff8a" if lv >= int(inf["lo"]) + (int(inf["hi"]) - int(inf["lo"])) / 3 else ("#ffc260" if lv >= int(inf["lo"]) else "#ff7a6a")
	var rng := str(int(inf["lo"])) if int(inf["lo"]) >= int(inf["hi"]) else "%d – %d" % [int(inf["lo"]), int(inf["hi"])]
	var t := "[center][color=#ffd98a]Niveau recommandé :[/color] [color=%s][b]%s[/b][/color]" % [col, rng]
	t += "\n[color=#a0a0c0]Ton niveau : %d[/color]" % lv
	if z == here:
		t += "  [color=#7ff0ff]✦ tu es ici[/color]"
	var OP = load("res://scripts/overpop.gd")
	if OP.has_zone(z):
		t += "\n[color=#ffd98a]Surpopulation :[/color] [color=#%s][b]%s[/b][/color]" % [OP.color(z).to_html(false), OP.label(z)]
	t += "[/center]\n[color=#ffd98a]Monstres :[/color] " + ", ".join(inf["monsters"])
	if not inf["dungeons"].is_empty():
		t += "\n[color=#ffd98a]Donjon :[/color] " + ", ".join(inf["dungeons"])
	zc_body.text = t


func _toggle_filter(i: int) -> void:
	var key: String = MI.FILTERS[i][0]
	Settings.map_filters[key] = not bool(Settings.map_filters.get(key, true))
	filter_sel = i
	Sfx.play("equip", -6.0, 1.3 if Settings.map_filters[key] else 0.9)
	_refresh_filters()


## Filtre affiché : couleur pleine + « ✓ » ; masqué : estompé. Choix manette : bordure dorée.
func _refresh_filters() -> void:
	for i in filter_btns.size():
		var b: Button = filter_btns[i]
		var shown := bool(Settings.map_filters.get(MI.FILTERS[i][0], true))
		b.modulate = Color.WHITE if shown else Color(1, 1, 1, 0.38)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.2, 0.14, 0.08, 0.9) if shown else Color(0.1, 0.08, 0.1, 0.6)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(6)
		sb.content_margin_left = 10
		if i == filter_sel and pad_used:
			sb.border_color = Color(1.0, 0.82, 0.35)
			sb.set_border_width_all(2)
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)


func open(player) -> void:
	highlight = {}
	p = player
	main = player.main
	visible = true
	# la carte tient dans la hauteur de l'écran
	var h := get_viewport_rect().size.y - 200.0
	map_holder.custom_minimum_size = Vector2.ONE * clampf(h, 400.0, 900.0)
	shown_zone = "-"
	_refresh_filters()
	_update_zoom()


## Ouvre la carte avec une zone en surbrillance (zoom ×1 : toute la carte).
func open_highlight(player, hl: Dictionary) -> void:
	open(player)
	highlight = hl
	zoom_i = 0
	_update_zoom()


func _update_zoom() -> void:
	zoom_l.text = "Clic / A : poser ou enlever un repère · clic droit / X : l'enlever · Zoom ×%d (molette / LB RB)\nFiltres : clic, ou croix ◀ ▶ puis Y · survoler une icône : son nom · M / ▲ / Échap : fermer" % int(ZOOMS[zoom_i])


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
	_refresh_zone_card()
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
		if ev.button_index in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN]:
			pad_used = true
			filter_sel = posmod(filter_sel + (-1 if ev.button_index == JOY_BUTTON_DPAD_LEFT else 1), filter_btns.size())
			_refresh_filters()
			return true
		if ev.button_index == JOY_BUTTON_Y:
			pad_used = true
			_toggle_filter(filter_sel)
			return true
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
