extends RefCounted
## Coût en ressources, très lisible : une case par ressource, icône + GROS « ×N » + « tu en as X »,
## bordure verte si on a assez, rouge sinon. Utilisé partout où l'on fabrique ou paie quelque chose
## (table de création, sphère : création, fusil, améliorations, passage de rang).

const Items = preload("res://scripts/items.gd")

const OK_COL := Color(0.45, 1.0, 0.6)
const BAD_COL := Color(1.0, 0.45, 0.4)


## Rangée de cases pour un coût {ressource: quantité} multiplié par mult. size : côté de l'icône.
static func make(cost: Dictionary, p, mult := 1, size := 64) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	for k in cost:
		row.add_child(tile(String(k), int(cost[k]) * mult, Items.count(p, String(k)), size))
	return row


## Une case : icône, « ×N » en gros, « X / N » en petit (vert si assez, rouge sinon).
static func tile(id: String, need: int, have: int, size := 64) -> PanelContainer:
	var it: Dictionary = Items.LIST.get(id, {})
	var ok := have >= need
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.1, 0.85)
	sb.border_color = OK_COL if ok else BAD_COL
	sb.border_color.a = 0.85
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(6)
	pc.add_theme_stylebox_override("panel", sb)
	pc.tooltip_text = "%s\nIl en faut %d · tu en as %d" % [String(it.get("name", id)), need, have]
	pc.mouse_filter = Control.MOUSE_FILTER_PASS
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(v)
	var ic := TextureRect.new()
	ic.texture = load(it["icon"]) if it.has("icon") and ResourceLoader.exists(it["icon"]) else null
	ic.custom_minimum_size = Vector2(size, size)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(ic)
	var q := Label.new()   # GROS chiffre : quantité demandée
	q.text = "×%d" % need
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.add_theme_font_size_override("font_size", maxi(16, int(size * 0.5)))
	q.add_theme_color_override("font_color", Color(1.0, 0.95, 0.8))
	q.add_theme_constant_override("outline_size", 6)
	q.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04))
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(q)
	var h := Label.new()   # ce qu'on possède
	h.text = "%d / %d" % [have, need]
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", maxi(11, int(size * 0.22)))
	h.add_theme_color_override("font_color", OK_COL if ok else BAD_COL)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)
	pc.custom_minimum_size = Vector2(size + 22, 0)
	return pc
