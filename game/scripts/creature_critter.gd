extends Node3D
## Petits animaux gentils du monde ouvert, sur le modèle du chat mousse (creature_moss.gd) :
## lapin-luciole (« bunny », bondit) et hibou-boule (« owl », se dandine). Réglages : classeur, onglet
## « Créatures pacifiques » (clés <espèce>.*). Caresse (main.gd, groupe creature_pet) : <espèce>.pet_qty de la
## ressource commune de l'enclos (AD.PETS[espèce].item) + chance <espèce>.pet_rare de la rare ; une fois par animal.
## Tué par le joueur : son butin (AD.LOOT[espèce]) et une perte de réputation comme un chat mousse.
## Capturable au filet (nets.gd). Créé par world_stream.gd (props {"species": ...}).

const Mats = preload("res://scripts/mats.gd")
const AD = preload("res://scripts/adventure_data.gd")
const Prog = preload("res://scripts/progression.gd")
const Pets = preload("res://scripts/pets.gd")
const FOLLOW_TIME := 7.0

var species := "bunny"
var display_name := ""
var hostile := false
var level := 0
var max_hp := 20.0
var hp := 20.0
var pet_verb := ""
var pet_reach := 2.6

var stream          # world_stream.gd (sol, eau, joueurs)
var home := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var body: Node3D    # modèle (rebondit, s'écrase)
var state := "idle"
var flee_t := 0.0
var t := 0.0
var target := Vector3.ZERO
var phase := 0.0
var yaw := 0.0
var size_k := 1.0
var follow_t := 0.0
var joy_t := 0.0
var near_player: Node3D = null
var petted := false
var petter: Node3D = null
var dead := false
var hit_body: StaticBody3D
var speed := 1.5
var hop := 0.3
var wander_r := 12.0
var height := 0.9


func _v(k: String):
	return AD.V["%s.%s" % [species, k]]


func _ready() -> void:
	var model_path: String = Pets.MODELS.get(species, "")
	if model_path == "" or not ResourceLoader.exists(model_path):
		queue_free()   # modèle pas encore présent
		return
	display_name = String(_v("name"))
	max_hp = float(_v("hp"))
	hp = max_hp
	speed = float(_v("speed"))
	hop = float(_v("hop"))
	wander_r = float(_v("wander_r"))
	height = float(_v("height"))
	pet_verb = "CARESSER LE " + display_name
	add_to_group("creature_pet")
	add_to_group("capturable")   # filet de capture (nets.gd)
	rng.seed = hash(home) + species.hash()
	size_k = rng.randf_range(0.9, 1.1)
	body = Node3D.new()
	add_child(body)
	var inst := (load(model_path) as PackedScene).instantiate() as Node3D
	Mats.fix_glb_textures(inst, model_path)
	Pets.fit_model(inst, height)   # posé au sol, tourné vers -Z
	body.add_child(inst)
	body.scale = Vector3.ONE * size_k
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visibility_range_end = 90.0
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	yaw = rng.randf() * TAU
	t = rng.randf_range(0.5, 4.0)
	# corps touchable par les tirs (couche 4, comme les ennemis)
	hit_body = StaticBody3D.new()
	hit_body.collision_layer = 4
	hit_body.collision_mask = 0
	hit_body.set_meta("creature", self)
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.4 * height * size_k
	cs.shape = sp
	cs.position.y = 0.45 * height * size_k
	hit_body.add_child(cs)
	add_child(hit_body)


func _ground(p: Vector3) -> float:
	return stream.ground_y(p.x, p.z)


func _pick_target() -> void:
	for i in 8:
		var a := rng.randf() * TAU
		var r := rng.randf_range(2.0, wander_r)
		var p := home + Vector3(cos(a) * r, 0, sin(a) * r)
		if _ground(p) > stream.WATER_Y + 0.3 and stream.ground_slope(p.x, p.z) < 0.5:
			target = p
			return
	target = home


func _closest_player() -> Node3D:
	var best: Node3D = null
	var bd := INF
	for p in stream.targets:
		if is_instance_valid(p):
			var d: float = (p as Node3D).global_position.distance_to(global_position)
			if d < bd:
				bd = d
				best = p
	return best


## Début de caresse : il s'arrête et regarde le joueur.
func start_petting(by: Node3D) -> void:
	petter = by
	state = "petting"


func cancel_petting() -> void:
	petter = null
	if state == "petting":
		state = "idle"
		t = 0.5


## Caresse terminée : joie, une feuille ; plus jamais caressable.
func pet(by: Node3D) -> void:
	if dead or petted:
		return
	petted = true
	petter = null
	remove_from_group("creature_pet")
	joy_t = 1.6
	follow_t = FOLLOW_TIME
	near_player = by
	state = "joy"
	Sfx.play("equip", -4.0, 1.6)
	if by.has_method("add_resource"):
		# métier AMI DES ANIMAUX (tranche de l'espèce), puis expérience
		var Jobs = load("res://scripts/jobs.gd")
		var pb: float = Jobs.pet_bonus(species)
		var item: String = AD.PETS[species]["item"]
		var k: int = Prog.roll_drops(Prog.drop_rate(1.0))
		var n: int = by.add_resource(item, Jobs.scale_qty(float(_v("pet_qty")) * k, pb))
		if n > 0 and by.get("hud"):
			by.hud.loot_toast(item, n, "CARESSE")
		var kr: int = Prog.roll_drops(Prog.drop_rate(float(_v("pet_rare")) * (1.0 + pb)))
		if kr > 0:
			var rare: String = AD.PETS[species]["rare"]
			var nr: int = by.add_resource(rare, kr)
			if nr > 0 and by.get("hud"):
				by.hud.loot_toast(rare, nr, "CARESSE")
		Jobs.on_pet(by.get("hud"))


## Filet raté : il s'enfuit en bondissant.
func escape_net(from: Node3D) -> void:
	if dead:
		return
	state = "hop"
	target = global_position + (global_position - from.global_position).normalized() * 12.0
	t = 5.0
	flee_t = 5.0


## Capturé au filet : petit éclat de feuilles, puis il disparaît (il rejoint les animaux du joueur).
func captured() -> void:
	dead = true
	remove_from_group("capturable")
	remove_from_group("creature_pet")
	if hit_body:
		hit_body.queue_free()
	var tw := create_tween()
	tw.tween_property(body, "scale", Vector3.ONE * 0.01, 0.35)
	tw.tween_callback(queue_free)


## Touchée par un tir : à 0 PV, la créature meurt et laisse ses feuilles au sol.
func shot(_by: Node3D, dmg := 20.0) -> void:
	if dead:
		return
	var by_player: bool = _by != null and _by.has_method("add_resource")
	hp -= dmg
	if hp > 0.0:
		Sfx.play_3d("hit", global_position, -8.0, 1.6)
		if not by_player and _by:   # attaqué par un monstre : il s'enfuit en bondissant
			state = "hop"
			target = global_position + (global_position - _by.global_position).normalized() * 12.0
			t = 5.0
			flee_t = 5.0
		return
	hp = 0.0
	dead = true
	remove_from_group("capturable")
	if not by_player:
		# tué par un monstre : pas de réputation perdue, pas de feuilles pour personne
		remove_from_group("creature_pet")
		hit_body.queue_free()
		Sfx.play_3d("hit", global_position, -4.0, 1.4)
		var tw0 := create_tween()
		tw0.tween_property(body, "scale", Vector3(1.3, 0.05, 1.3) * size_k, 0.25)
		tw0.tween_interval(1.0)
		tw0.tween_callback(queue_free)
		return
	# tuer un animal gentil coûte (comme un chat mousse) de la réputation (de plus en plus : progression.gd)
	var loss := Prog.moss_killed()
	if loss > 0 and _by and _by.get("hud") and _by.hud:
		_by.hud.flash_message("-%d réputation" % loss)
	remove_from_group("creature_pet")
	hit_body.queue_free()
	Sfx.play_3d("hit", global_position, -4.0, 1.4)
	# butin (classeur, onglet Monstres) pour le joueur qui l'a tué
	for e in AD.LOOT.get(species, []):
		var kd: int = Prog.roll_drops(Prog.drop_rate(float(e["chance"])))
		var q := 0
		for j in kd:
			q += randi_range(int(e["min"]), int(e["max"]))
		if q > 0:
			var got: int = _by.add_resource(e["item"], q)
			if got > 0 and _by.get("hud") and _by.hud:
				_by.hud.loot_toast(e["item"], got)
	# petit nuage de feuilles, puis la créature disparaît
	var burst := CPUParticles3D.new()
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 24
	burst.lifetime = 1.2
	burst.explosiveness = 1.0
	burst.direction = Vector3.UP
	burst.spread = 70.0
	burst.initial_velocity_min = 1.5
	burst.initial_velocity_max = 3.5
	burst.gravity = Vector3(0, -3.0, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.92, 0.7) if species == "bunny" else Color(0.45, 0.4, 0.8)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	burst.mesh = q
	burst.position.y = 0.5 * height
	add_child(burst)
	var tw := create_tween()
	tw.tween_property(body, "scale", Vector3(1.3, 0.05, 1.3) * size_k, 0.25)
	tw.tween_interval(1.0)
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	if dead:
		return
	var pl := _closest_player()
	var pd := INF if pl == null else pl.global_position.distance_to(global_position)
	if pd > 110.0:
		return   # trop loin : en pause (économie)
	phase += delta
	t -= delta
	follow_t = maxf(follow_t - delta, 0.0)
	flee_t = maxf(flee_t - delta, 0.0)
	var moving := false
	var squash := 0.0
	match state:
		"idle":
			if pd < 5.0 and pl:
				_face(pl.global_position, delta, 4.0)
			if t <= 0.0:
				var r := rng.randf()
				if follow_t > 0.0 and pl:
					state = "hop"
					target = pl.global_position + (global_position - pl.global_position).normalized() * 1.6
					t = 6.0
				elif r < 0.6:
					state = "hop"
					_pick_target()
					t = 12.0
				elif r < 0.75:
					state = "sleep"
					t = rng.randf_range(6.0, 14.0)
				else:
					t = rng.randf_range(1.5, 4.0)
					yaw += rng.randf_range(-1.5, 1.5)
		"hop":
			var to := target - global_position
			to.y = 0.0
			if to.length() < 0.4 or t <= 0.0:
				state = "idle"
				t = rng.randf_range(1.0, 5.0) if follow_t <= 0.0 else 0.6
			else:
				var dir := to.normalized()
				var step := dir * speed * delta * (2.4 if flee_t > 0.0 else (1.4 if follow_t > 0.0 else 1.0))
				var np := global_position + step
				if _ground(np) < stream.WATER_Y + 0.25:
					state = "idle"
					t = 1.0
				else:
					global_position.x = np.x
					global_position.z = np.z
					_face(global_position + dir, delta, 8.0)
					moving = true
		"petting":
			if is_instance_valid(petter):
				_face(petter.global_position, delta, 6.0)
			else:
				state = "idle"
		"sleep":
			if t <= 0.0 or pd < 2.5:
				state = "idle"
				t = 1.0
		"joy":
			joy_t -= delta
			if pl:
				_face(pl.global_position, delta, 10.0)
			if joy_t <= 0.0:
				state = "idle"
				t = 0.5
	# sol + animation (sauts, écrasement, respiration)
	var gy := _ground(global_position)
	var hop_h := 0.0
	if moving:
		var s := absf(sin(phase * (7.0 if species == "bunny" else 10.0)))
		hop_h = s * hop * size_k
		squash = (1.0 - s) * 0.22
	elif state == "joy":
		var s := absf(sin(phase * 11.0))
		hop_h = s * maxf(hop * 1.8, 0.35) * size_k
		squash = (1.0 - s) * 0.3
	elif state == "sleep":
		squash = 0.08 + sin(phase * 1.6) * 0.04
	else:
		squash = sin(phase * 2.4) * 0.03
	global_position.y = gy + hop_h
	body.scale = Vector3(1.0 + squash * 0.6, 1.0 - squash, 1.0 + squash * 0.6) * size_k
	body.rotation.y = yaw
	if state == "sleep":
		body.rotation.x = lerpf(body.rotation.x, 0.12, delta * 2.0)
	else:
		body.rotation.x = lerpf(body.rotation.x, 0.0, delta * 4.0)


func _face(p: Vector3, delta: float, speed: float) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() < 0.01:
		return
	var want := atan2(-d.x, -d.z)
	yaw = lerp_angle(yaw, want, clampf(delta * speed, 0.0, 1.0))
