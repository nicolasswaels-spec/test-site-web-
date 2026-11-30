extends ColorRect
## Inventaire du monde ouvert (provisoire) : « INVENTAIRE », le pistolet usé en grand (3D, il tourne
## lentement), et une grille de cases encore vides. Même interface que inventory_ui.gd
## (open(), next_page(), visible) pour que hud.gd puisse l'utiliser à sa place.

const UI = preload("res://scripts/ui.gd")
const Mats = preload("res://scripts/mats.gd")
const Worn = preload("res://scripts/worn.gd")
const PISTOL := "res://assets/weapons/pistol.glb"
const COLS := 8
const ROWS := 3

var p
var pivot: Node3D
var slots: Array[PanelContainer] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	material = UI.blur_material(Color(0.04, 0.03, 0.11, 0.7))
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS     # le pistolet tourne même jeu en pause
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(col)

	var title := Label.new()
	title.text = "INVENTAIRE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.style_title(title, 64)
	title.add_theme_color_override("font_color", UI.YELLOW)
	col.add_child(title)

	# --- le pistolet en gros plan
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.box(Color(0.06, 0.05, 0.14, 0.75), 18, 10.0, 10.0))
	col.add_child(frame)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(980, 400)
	frame.add_child(svc)
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	svc.add_child(sv)
	_build_scene(sv)

	var name_l := Label.new()
	name_l.text = "PISTOLET USÉ"
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.add_theme_font_size_override("font_size", 28)
	name_l.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	col.add_child(name_l)
	var desc := Label.new()
	desc.text = "Trouvé à ton réveil, près de la sphère. Son cristal est gris et éteint."
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 18)
	desc.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	col.add_child(desc)

	# --- cases (vides pour l'instant)
	var grid := GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	var gc := CenterContainer.new()
	gc.add_child(grid)
	col.add_child(gc)
	for i in COLS * ROWS:
		var s := PanelContainer.new()
		s.custom_minimum_size = Vector2(84, 84)
		var st := UI.box(Color(0.08, 0.07, 0.18, 0.8), 10, 6.0, 6.0)
		st.border_color = Color(1.0, 0.8, 0.42, 0.22)
		st.set_border_width_all(2)
		s.add_theme_stylebox_override("panel", st)
		grid.add_child(s)
		slots.append(s)

	var hint := Label.new()
	hint.text = "I / Échap / Select : fermer"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	col.add_child(hint)


func _build_scene(sv: SubViewport) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.7)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.02, 0.62)
	cam.fov = 30.0
	sv.add_child(cam)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, 30, 0)
	key.light_energy = 1.4
	key.light_color = Color(1.0, 0.92, 0.8)
	sv.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-10, 200, 0)
	rim.light_energy = 0.8
	rim.light_color = Color(0.6, 0.65, 1.0)
	sv.add_child(rim)
	pivot = Node3D.new()
	sv.add_child(pivot)
	var inst := (load(PISTOL) as PackedScene).instantiate() as Node3D
	Mats.fix_glb_textures(inst, PISTOL)
	Worn.apply(inst)
	pivot.add_child(inst)
	# centre le modèle sur le pivot
	var box := _bounds(inst, Transform3D.IDENTITY)
	if box.size != Vector3.ZERO:
		inst.position = -box.get_center()
		var k := 0.32 / maxf(box.size.x, maxf(box.size.y, box.size.z))
		pivot.scale = Vector3.ONE * k


func _bounds(n: Node, xf: Transform3D) -> AABB:
	var out := AABB()
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out = t * (n as MeshInstance3D).mesh.get_aabb()
	for c in n.get_children():
		var b := _bounds(c, t)
		if b.size != Vector3.ZERO:
			out = b if out.size == Vector3.ZERO else out.merge(b)
	return out


func _process(delta: float) -> void:
	if visible and pivot:
		pivot.rotate_y(delta * 0.5)


func open(player) -> void:
	p = player
	visible = true
	if pivot:
		pivot.rotation = Vector3(0.12, -0.6, 0)


func next_page(_dir: int) -> void:
	pass
