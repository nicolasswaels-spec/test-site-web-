extends SubViewportContainer
## Le pistolet usé en 3D, qui tourne lentement (inventaire et menu de la sphère du monde ouvert).

const Mats = preload("res://scripts/mats.gd")
const Worn = preload("res://scripts/worn.gd")
const PISTOL := "res://assets/weapons/pistol.glb"

var pivot: Node3D
var spin := 0.5
var fit := 0.32
var model_path := PISTOL      # autre modèle possible (fusil d'assaut : sphère de la braise)
var worn := true              # aspect usé (pistolet) ; false : arme neuve


func _init(view_size := Vector2(600, 400), path := PISTOL, is_worn := true) -> void:
	model_path = path
	worn = is_worn and not (path == PISTOL and Settings.pistol_flame)   # pistolet ranimé : plus d'aspect usé
	stretch = true
	custom_minimum_size = view_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS     # tourne même jeu en pause


func _ready() -> void:
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	add_child(sv)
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
	var inst := (load(model_path) as PackedScene).instantiate() as Node3D
	Mats.fix_glb_textures(inst, model_path)
	if worn:
		Worn.apply(inst)
	pivot.add_child(inst)
	var box := _bounds(inst, Transform3D.IDENTITY)
	if box.size != Vector3.ZERO:
		inst.position = -box.get_center()
		pivot.scale = Vector3.ONE * fit / maxf(box.size.x, maxf(box.size.y, box.size.z))
	reset_pose()


func reset_pose() -> void:
	if pivot:
		pivot.rotation = Vector3(0.12, -0.6, 0)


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
	if pivot and is_visible_in_tree():
		pivot.rotate_y(delta * spin)
