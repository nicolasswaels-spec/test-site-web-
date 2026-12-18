extends Control
## Roue des munitions (aventure) : maintenir R / X l'ouvre, relâcher choisit.
## Six emplacements (en haut, puis dans le sens des aiguilles d'une montre) : munitions de AD.AMMO
## (balles ordinaires infinies, balles en bois...), les autres encore vides.
## Choix : stick (gauche ou droit) ou souris vers un emplacement. Fond peint : assets/ui/ammo_wheel.png.

const AD = preload("res://scripts/adventure_data.gd")
const SLOTS := 6
const BG := "res://assets/ui/ammo_wheel.png"
const ICONS := {"base": "res://assets/ui/ammo_base.png", "wood": "res://assets/ui/ammo_wood.png", "silver": "res://assets/ui/ammo_silver.png",
	"rock": "res://assets/ui/ammo_rock.png", "lava": "res://assets/ui/ammo_lava.png", "lightning": "res://assets/ui/ammo_lightning.png"}
const RADIUS := 250.0

var p
var hover := -1
var bg: Texture2D
var icons := {}
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists(BG):
		bg = load(BG)
	for k in ICONS:
		if ResourceLoader.exists(ICONS[k]):
			icons[k] = load(ICONS[k])


func open(player) -> void:
	p = player
	visible = true
	_t = 0.0
	hover = -1
	for i in AD.AMMO.size():
		if AD.AMMO[i]["id"] == p.ammo_type:
			hover = i
	# souris au centre de la roue (choix par direction)
	if p.kbm:
		get_viewport().warp_mouse(get_global_rect().get_center())


## Ferme la roue ; renvoie la munition choisie ("" : aucune).
func close(confirm: bool) -> String:
	visible = false
	if confirm and hover >= 0 and hover < AD.AMMO.size():
		return AD.AMMO[hover]["id"]
	return ""


func _slot_center(i: int) -> Vector2:
	var a := -PI * 0.5 + TAU * i / SLOTS
	return size * 0.5 + Vector2(cos(a), sin(a)) * RADIUS * 0.62


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	# direction : stick (le plus poussé des deux) ou souris
	var v := Vector2.ZERO
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		var dev: int = p.pad if p and p.pad >= 0 else pads[0]
		var l := Vector2(Input.get_joy_axis(dev, JOY_AXIS_LEFT_X), Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y))
		var r := Vector2(Input.get_joy_axis(dev, JOY_AXIS_RIGHT_X), Input.get_joy_axis(dev, JOY_AXIS_RIGHT_Y))
		v = r if r.length() > l.length() else l
		if v.length() < 0.5:
			v = Vector2.ZERO
	if v == Vector2.ZERO and p and p.kbm:
		var m := get_local_mouse_position() - size * 0.5
		if m.length() > 40.0:
			v = m
	if v != Vector2.ZERO:
		var a := fposmod(atan2(v.y, v.x) + PI * 0.5 + PI / SLOTS, TAU)
		var i := int(a / (TAU / SLOTS)) % SLOTS
		if i < AD.AMMO.size() and i != hover:
			hover = i
			Sfx.play("equip", -12.0, 1.8)
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var k := clampf(_t / 0.12, 0.0, 1.0)
	draw_circle(c, RADIUS * 1.25, Color(0, 0, 0, 0.35 * k))
	if bg:
		var s := Vector2.ONE * RADIUS * 2.15 * (0.9 + 0.1 * k)
		draw_texture_rect(bg, Rect2(c - s * 0.5, s), false, Color(1, 1, 1, k))
	else:
		draw_circle(c, RADIUS, Color(0.12, 0.08, 0.05, 0.9 * k))
		draw_arc(c, RADIUS, 0, TAU, 64, Color(0.85, 0.65, 0.3, k), 4.0)
	var font := ThemeDB.fallback_font
	for i in SLOTS:
		var sc := _slot_center(i)
		if i == hover:
			draw_circle(sc, 62.0, Color(1.0, 0.8, 0.35, 0.28 * k))
			draw_arc(sc, 62.0, 0, TAU, 48, Color(1.0, 0.85, 0.45, 0.95 * k), 4.0)
		if i >= AD.AMMO.size():
			continue
		var d: Dictionary = AD.AMMO[i]
		if String(d.get("upgrade", "")) != "" and not Settings.unlocks.has(d["item"]):
			var tex0: Texture2D = icons.get(d["id"])
			if tex0:
				draw_texture_rect(tex0, Rect2(sc - Vector2(46, 52), Vector2(92, 92)), false, Color(0.25, 0.25, 0.3, 0.6 * k))
			_text(font, sc + Vector2(0, 58), "VERROUILLÉ", 14, Color(0.75, 0.75, 0.8, k))
			continue
		var stock: int = p.ammo_stock(d["id"]) if p else -1
		var empty := stock == 0
		var tex: Texture2D = icons.get(d["id"])
		var mod := Color(1, 1, 1, k) if not empty else Color(0.45, 0.45, 0.5, 0.8 * k)
		if tex:
			draw_texture_rect(tex, Rect2(sc - Vector2(46, 52), Vector2(92, 92)), false, mod)
		var qt := "∞" if stock < 0 else "×%d" % stock
		_text(font, sc + Vector2(0, 58), qt, 22, Color(1, 0.95, 0.8, k) if not empty else Color(0.7, 0.7, 0.75, k))
		if p and d["id"] == p.mag_type:
			_text(font, sc + Vector2(0, -60), "CHARGÉES", 13, Color(0.5, 1.0, 0.9, k))
	# centre : munition survolée
	if hover >= 0 and hover < AD.AMMO.size():
		var d: Dictionary = AD.AMMO[hover]
		_text(font, c + Vector2(0, -6), d["name"], 20, Color(1.0, 0.88, 0.5, k))
		var b := float(d["bonus"])
		_text(font, c + Vector2(0, 20), ("+%d dégâts" % int(b)) if b > 0 else "dégâts normaux", 16, Color(0.75, 0.95, 0.85, k))
		if float(d.get("vs_mult", 1.0)) > 1.0:
			_text(font, c + Vector2(0, 42), "+%s contre les %s" % [String.num(b * float(d["vs_mult"]), 1).replace(".", ",").trim_suffix(",0"), _vs_name(String(d["vs"]))], 15, Color(0.75, 0.85, 1.0, k))
	_text(font, c + Vector2(0, RADIUS * 1.12 + 10), "Relâche pour choisir", 16, Color(1, 1, 1, 0.6 * k))


func _text(font: Font, at: Vector2, t: String, sz: int, col: Color) -> void:
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var pos := at - Vector2(w * 0.5, 0)
	for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		draw_string(font, pos + o * 1.6, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(0.05, 0.03, 0.02, col.a))
	draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


static func _vs_name(id: String) -> String:
	match id:
		"wolf": return "loups-garous"
		"boar": return "sangliers"
	return id
