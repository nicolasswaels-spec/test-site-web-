extends Node3D
## Faon lunaire : créature rare et craintive du monde ouvert. Il broute, marche tranquillement ;
## si on s'approche en marchant, il relève la tête mais se laisse approcher ; il s'enfuit au galop
## seulement si on court près de lui ou si on tire (touché ou non), et ne se calme qu'une fois hors de vue. Squelette : tools/blender/rig_quadruped.py
## (os body, leg_fl, leg_fr, leg_bl, leg_br, neck) animé ici par programme.

const MODEL := "res://assets/creatures/fawn.glb"
const Mats = preload("res://scripts/mats.gd")
const AD = preload("res://scripts/adventure_data.gd")
# classeur de l'aventure, onglet « Créatures pacifiques »
const ALERT_R: float = AD.V["fawn.alert_r"]   # il relève la tête
const FLEE_R: float = AD.V["fawn.flee_r"]     # il s'enfuit si on court à moins de cette distance
const SHOT_SCARE_R: float = AD.V["fawn.shot_scare_r"]   # un coup de feu à moins de cette distance le fait fuir
const SIZE: float = AD.V["fawn.scale"]
const WALK_SPEED := 1.1
const RUN_SPEED: float = AD.V["fawn.run"]
const SAFE_R: float = AD.V["fawn.safe_r"]     # il se calme au-delà

## Fiche affichée quand on le vise (hud.gd) : nom, pas de niveau, barre bleue.
var display_name: String = AD.V["fawn.name"]
var hostile := false
var level := 0
var max_hp: float = AD.V["fawn.hp"]
var hp: float = AD.V["fawn.hp"]
var dead := false
var species := "fawn"   # capture au filet (nets.gd, pets.gd)
var model: Node3D

var stream
var home := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var skel: Skeleton3D
var bones := {}             # nom -> [index, repos (Quaternion)]
var state := "graze"
var t := 0.0
var target := Vector3.ZERO
var yaw := 0.0
var gait := 0.0             # phase de la foulée
var speed := 0.0
var neck_pitch := 0.0       # >0 : tête baissée (brouter)
var threat: Node3D = null
var petted := false         # caressé une fois (comme le chat mousse)
var petter: Node3D = null
var pet_reach := 3.0        # distance de caresse (main.gd)
var pet_verb := "CARESSER LE FAON LUNAIRE"


func _ready() -> void:
	if not ResourceLoader.exists(MODEL):
		queue_free()   # modèle pas encore présent
		return
	rng.seed = hash(home) + 7
	add_to_group("creature_pet")   # caressable : on s'approche en marchant (en courant, il fuit)
	add_to_group("capturable")     # filet de capture (nets.gd)
	var inst := (load(MODEL) as PackedScene).instantiate() as Node3D
	Mats.fix_glb_textures(inst, MODEL)
	inst.scale = Vector3.ONE * SIZE
	add_child(inst)
	var found := inst.find_children("*", "Skeleton3D", true, false)
	if found.size() > 0:
		skel = found[0]
		for n in ["body", "leg_fl", "leg_fr", "leg_bl", "leg_br", "neck"]:
			var i := skel.find_bone(n)
			if i >= 0:
				bones[n] = [i, skel.get_bone_rest(i).basis.get_rotation_quaternion()]
	model = inst
	var box := AABB()
	var first := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visibility_range_end = 160.0
		var xf := Transform3D()   # position du maillage dans le repère du faon (sans dépendre de l'arbre de scène)
		var n: Node = mi
		while n != self and n is Node3D:
			xf = (n as Node3D).transform * xf
			n = n.get_parent()
		var bb: AABB = xf * (mi as MeshInstance3D).get_aabb()
		box = bb if first else box.merge(bb)
		first = false
	# corps touchable par les tirs (couche 4) : boîte un peu plus petite que le modèle
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	body.set_meta("creature", self)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = (box.size * Vector3(0.8, 0.85, 0.8)).max(Vector3.ONE * 0.3)
	cs.shape = bs
	cs.position = box.get_center()
	body.add_child(cs)
	add_child(body)
	yaw = rng.randf() * TAU
	t = rng.randf_range(2.0, 6.0)


func _ground(p: Vector3) -> float:
	return stream.ground_y(p.x, p.z)


func _ok(p: Vector3) -> bool:
	return _ground(p) > stream.WATER_Y + 0.3 and stream.ground_slope(p.x, p.z) < 0.6


func _pick_target(r_min: float, r_max: float) -> void:
	for i in 10:
		var a := rng.randf() * TAU
		var p := home + Vector3(cos(a), 0, sin(a)) * rng.randf_range(r_min, r_max)
		if _ok(p):
			target = p
			return
	target = home


## Filet raté : il s'enfuit au galop.
func escape_net(from: Node3D) -> void:
	if dead:
		return
	state = "flee"
	threat = from
	t = rng.randf_range(7.0, 10.0)


## Capturé au filet : il rapetisse et disparaît (il rejoint les animaux du joueur).
func captured() -> void:
	dead = true
	remove_from_group("capturable")
	remove_from_group("creature_pet")
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 0.01, 0.4)
	tw.tween_callback(queue_free)


## Touché par un tir : il s'enfuit au galop ; à 0 PV il s'effondre (pas de butin pour l'instant).
func shot(by: Node3D, dmg := 20.0) -> void:
	if dead:
		return
	hp -= dmg
	if hp > 0.0:
		state = "flee"
		threat = by
		t = rng.randf_range(7.0, 10.0)
		Sfx.play_3d("hit", global_position, -6.0, 1.3)
		return
	hp = 0.0
	dead = true
	remove_from_group("capturable")
	# butin (classeur : velours lunaire, bois de lune) pour le joueur qui l'a tué
	if by and by.has_method("add_resource"):
		var Prog = load("res://scripts/progression.gd")
		for e in AD.LOOT.get("fawn", []):
			if _is_owned_equip(by, e["item"]):
				continue   # équipement déjà possédé : un seul exemplaire
			var k: int = Prog.roll_drops(Prog.drop_rate(float(e["chance"])))
			var q := 0
			for j in k:
				q += randi_range(int(e["min"]), int(e["max"]))
			if q > 0:
				var n: int = by.add_resource(e["item"], q)
				if n > 0 and by.get("hud"):
					by.hud.loot_toast(e["item"], n)
	for c in get_children():
		if c is StaticBody3D:
			c.queue_free()
	Sfx.play_3d("hit", global_position, -4.0, 0.9)
	var tw := create_tween()
	tw.tween_property(self, "rotation:z", PI * 0.5, 0.5).set_ease(Tween.EASE_IN)
	tw.tween_interval(3.0)
	tw.tween_property(self, "position:y", position.y - 1.2, 1.5)
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	if dead:
		return
	var pl: Node3D = null
	var pd := INF
	for p in stream.targets:
		if is_instance_valid(p):
			var d: float = (p as Node3D).global_position.distance_to(global_position)
			if d < pd:
				pd = d
				pl = p
	if pd > 180.0:
		return
	t -= delta
	var running_player: bool = pl != null and pl is CharacterBody3D and Vector2((pl as CharacterBody3D).velocity.x, (pl as CharacterBody3D).velocity.z).length() > 8.0
	# coup de feu récent tout près : il détale
	var gunshot: bool = pl != null and pl.get("last_shot_ms") != null and Time.get_ticks_msec() - int(pl.last_shot_ms) < 300 and pd < SHOT_SCARE_R
	var flee_r := FLEE_R if running_player else 0.0   # en marchant, on peut s'approcher tout contre lui
	var want_speed := 0.0
	if state == "petting":
		speed = 0.0
		if is_instance_valid(petter):
			_face(petter.global_position, delta, 4.0)
		neck_pitch = lerpf(neck_pitch, 0.35, delta * 3.0)
		global_position.y = _ground(global_position)
		rotation.y = yaw
		_animate()
		return
	match state:
		"graze", "walk", "alert":
			if pl and (pd < flee_r or gunshot):
				state = "flee"
				threat = pl
				t = rng.randf_range(5.0, 8.0)
				Sfx.play_3d("equip", global_position, -6.0, 0.6)
			elif pl and pd < ALERT_R and state != "alert":
				state = "alert"
				t = rng.randf_range(1.5, 3.0)
	match state:
		"graze":
			neck_pitch = lerpf(neck_pitch, 0.9, delta * 1.5)
			if t <= 0.0:
				state = "walk"
				_pick_target(4.0, 22.0)
				t = 14.0
		"walk":
			neck_pitch = lerpf(neck_pitch, 0.1, delta * 2.0)
			var to := target - global_position
			to.y = 0.0
			if to.length() < 0.6 or t <= 0.0:
				state = "graze"
				t = rng.randf_range(4.0, 10.0)
			else:
				want_speed = WALK_SPEED
				_face(target, delta, 2.0)
		"alert":
			neck_pitch = lerpf(neck_pitch, -0.25, delta * 5.0)
			if pl:
				_face(pl.global_position, delta, 3.0)
			if t <= 0.0:
				state = "graze" if pd > ALERT_R else "alert"
				t = rng.randf_range(2.0, 4.0)
		"flee":
			neck_pitch = lerpf(neck_pitch, -0.1, delta * 5.0)
			want_speed = RUN_SPEED
			if is_instance_valid(threat):
				var away := global_position - threat.global_position
				away.y = 0.0
				var dir := away.normalized()
				# contourne l'eau et les pentes raides : essaie quelques directions
				for k in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6]:
					var d2 := dir.rotated(Vector3.UP, k)
					if _ok(global_position + d2 * 6.0):
						dir = d2
						break
				_face(global_position + dir, delta, 6.0)
				if pd > SAFE_R and t <= 0.0:
					state = "walk"
					home = global_position
					_pick_target(3.0, 10.0)
					t = 10.0
			else:
				state = "graze"
	speed = lerpf(speed, want_speed, clampf(delta * (4.0 if want_speed > speed else 2.5), 0.0, 1.0))
	if speed > 0.05:
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		var np := global_position + fwd * speed * delta
		if _ok(np) or state == "flee":
			global_position.x = np.x
			global_position.z = np.z
	# hauteur : sol + bonds au galop
	gait += delta * (2.2 + speed * 0.9)
	var leap := 0.0
	if speed > 4.0:
		leap = absf(sin(gait)) * 0.35 * (speed / RUN_SPEED)
	global_position.y = _ground(global_position) + leap
	rotation.y = yaw
	_animate()


func _face(p: Vector3, delta: float, turn: float) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() < 0.01:
		return
	yaw = lerp_angle(yaw, atan2(-d.x, -d.z), clampf(delta * turn, 0.0, 1.0))


## Pattes : diagonales en phase (pas), amplitude selon la vitesse ; cou : brouter / alerte.
func _animate() -> void:
	if skel == null:
		return
	var amp := clampf(speed / RUN_SPEED, 0.0, 1.0) * 0.75 + clampf(speed / WALK_SPEED, 0.0, 1.0) * 0.3
	var s := sin(gait)
	var swing := {"leg_fl": s, "leg_br": s, "leg_fr": -s, "leg_bl": -s}
	if speed > 4.0:
		swing = {"leg_fl": s, "leg_fr": s * 0.8, "leg_bl": -s, "leg_br": -s * 0.8}   # galop
	for n in swing.keys():
		if bones.has(n):
			_rot(n, Vector3.RIGHT, swing[n] * amp)
	if bones.has("neck"):
		_rot("neck", Vector3.RIGHT, -(neck_pitch + sin(gait * 0.5) * 0.05))
	if bones.has("body"):
		_rot("body", Vector3.RIGHT, -0.08 * clampf(speed / RUN_SPEED, 0.0, 1.0) * sin(gait * 2.0))


## Tourne un os autour d'un axe du squelette (X = côté du faon), à partir de sa pose de repos.
func _rot(n: String, axis_skel: Vector3, angle: float) -> void:
	var b: Array = bones[n]
	var rest: Quaternion = b[1]
	var parent := skel.get_bone_parent(b[0])
	var pg := Quaternion.IDENTITY
	if parent >= 0:
		pg = skel.get_bone_global_pose(parent).basis.get_rotation_quaternion()
	var local_axis := ((pg * rest).inverse() * axis_skel).normalized()
	skel.set_bone_pose_rotation(b[0], rest * Quaternion(local_axis, angle))


## Équipement déjà possédé (il ne tombe qu'une fois).
func _is_owned_equip(by: Node, item: String) -> bool:
	var It = load("res://scripts/items.gd")
	return It.LIST.get(item, {}).get("equip", false) and It.count(by, item) > 0


# ------------------------------------------------------------------ caresse (comme le chat mousse, en plus rare)
func start_petting(by: Node3D) -> void:
	petter = by
	state = "petting"


func cancel_petting() -> void:
	petter = null
	if state == "petting":
		state = "graze"
		t = 1.0


## Caresse terminée : velours lunaire (fawn.pet_velvet), parfois un bois de lune (fawn.pet_antler) ; une seule fois.
func pet(by: Node3D) -> void:
	if dead or petted:
		return
	petted = true
	petter = null
	remove_from_group("creature_pet")
	var Prog = load("res://scripts/progression.gd")
	if by and by.has_method("add_resource"):
		var Jobs = load("res://scripts/jobs.gd")   # métier AMI DES ANIMAUX (tranche du faon)
		var pb: float = Jobs.pet_bonus("fawn")
		var k: int = Prog.roll_drops(Prog.drop_rate(1.0))
		var nv: int = by.add_resource("moon_velvet", Jobs.scale_qty(int(AD.V["fawn.pet_velvet"]) * k, pb))
		if nv > 0 and by.get("hud"):
			by.hud.loot_toast("moon_velvet", nv, "CARESSE")
		var ka: int = Prog.roll_drops(Prog.drop_rate(float(AD.V["fawn.pet_antler"]) * (1.0 + pb)))
		if ka > 0:
			var na: int = by.add_resource("moon_antler", ka)
			if na > 0 and by.get("hud"):
				by.hud.loot_toast("moon_antler", na, "CARESSE")
		Jobs.on_pet(by.get("hud"))
	Sfx.play("equip", -4.0, 1.3)
	# il repart tranquillement
	state = "walk"
	_pick_target(6.0, 14.0)
	t = 10.0
