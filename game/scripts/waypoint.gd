extends Node
## Repère personnel du monde ouvert : posé sur la grande carte (clic / A), il apparaît sur la mini-carte
## et un chemin lumineux bleu (comme celui des quêtes, qui est doré) mène jusqu'à lui ; une colonne
## de lumière le signale de loin. Atteint (moins de ARRIVE_R m) : il disparaît.
## La position est dans main.waypoint (null = aucun), enregistrée par save_game.gd.

const PATH_STEP := 1.4
const PATH_MAX := 110
const ARRIVE_R := 6.0
const COL := Color(0.45, 0.85, 1.0)

var main
var p
var col := COL          # couleur du chemin et de la balise (guide.gd : doré)
var path_mm: MultiMeshInstance3D
var beacon: Node3D
var _t := 0.0


## Icône d'épingle (mini-carte et grande carte) : pointe en bas sur « at ».
static func draw_icon(ci: CanvasItem, at: Vector2, k: float, c: Color = COL) -> void:
	var head := at + Vector2(0, -13.0 * k)
	var tip := PackedVector2Array([at, head + Vector2(-5.5 * k, 2.5 * k), head + Vector2(5.5 * k, 2.5 * k)])
	ci.draw_colored_polygon(tip, Color(0.05, 0.1, 0.18))
	ci.draw_circle(head, 7.5 * k, Color(0.05, 0.1, 0.18))
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -1.5 * k), head + Vector2(-4 * k, 2 * k), head + Vector2(4 * k, 2 * k)]), c)
	ci.draw_circle(head, 6.0 * k, c)
	ci.draw_circle(head, 2.4 * k, Color(1, 1, 1))


func _ready() -> void:
	path_mm = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sp := SphereMesh.new()
	sp.radius = 0.1
	sp.height = 0.2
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
	path_mm.top_level = true
	main.add_child(path_mm)
	# balise : colonne de lumière bleue, visible de loin
	beacon = Node3D.new()
	main.add_child(beacon)
	var beam := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.15
	cm.bottom_radius = 0.45
	cm.height = 60.0
	cm.radial_segments = 12
	cm.cap_top = false
	cm.cap_bottom = false
	beam.mesh = cm
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bm.albedo_color = Color(col.r, col.g, col.b, 0.35)
	beam.material_override = bm
	beam.position.y = 30.0
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon.add_child(beam)
	var li := OmniLight3D.new()
	li.light_color = col
	li.light_energy = 1.5
	li.omni_range = 6.0
	li.position.y = 1.0
	beacon.add_child(li)
	beacon.visible = false


func _process(delta: float) -> void:
	_t += delta
	var mm := path_mm.multimesh
	var w = _target()
	if w == null or p == null or not is_instance_valid(p):
		mm.visible_instance_count = 0
		beacon.visible = false
		return
	var tgt: Vector3 = w
	tgt.y = main.stream.ground_y(tgt.x, tgt.z)
	beacon.visible = true
	beacon.global_position = tgt
	var a: Vector3 = p.global_position
	var flat := Vector2(tgt.x - a.x, tgt.z - a.z)
	var dist := flat.length()
	if dist < ARRIVE_R:
		mm.visible_instance_count = 0
		_arrived()
		return
	var n := mini(PATH_MAX, int(dist / PATH_STEP))
	var dir := flat.normalized()
	var k := 0
	for i in n:
		var d := 1.5 + i * PATH_STEP
		if d > dist - 1.0:
			break
		var x := a.x + dir.x * d
		var z := a.z + dir.y * d
		var y: float = main.stream.ground_y(x, z) + 0.22
		mm.set_instance_transform(k, Transform3D(Basis(), Vector3(x, y, z)))
		var wave := 0.5 + 0.5 * sin(i * 0.45 - _t * 6.0)
		mm.set_instance_color(k, Color(col.r, col.g, col.b, 0.3 + 0.6 * wave))
		k += 1
	mm.visible_instance_count = k


## Cible du chemin (null : aucune). Repère : main.waypoint ; guide.gd : objectif de la quête en SUIVI +.
func _target() -> Variant:
	return main.waypoint


func _arrived() -> void:
	main.waypoint = null
	if p.hud:
		p.hud.flash_message("Repère atteint")
