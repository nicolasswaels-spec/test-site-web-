extends Node3D
## Ronceux : gobelin de ronces corrompu par la sphère rouge (premier ennemi de l'aventure).
## Il erre dans les forêts denses. Quand un joueur approche, il attaque de trois façons :
##  - GRIFFE (5 dégâts) : fonce, frappe, puis s'éloigne en courant (harcèlement) ;
##  - CAILLOU (5 dégâts) : ramasse et lance une pierre en cloche, assez lente pour être esquivée ;
##  - BOND D'ÉPINES (10 dégâts, plus rare) : s'accroupit en rougeoyant (on le voit venir),
##    puis bondit sur le joueur et retombe avec une onde d'épines.
## Touché par les tirs (corps sur la couche 4) ; meurt en tombant à la renverse, puis disparaît.
## Modèle Meshy squeletté + animations : tools/blender/assemble_creature.py -> assets/creatures/bramble.glb.

const MODEL := "res://assets/creatures/bramble.glb"
const Mats = preload("res://scripts/mats.gd")
const AD = preload("res://scripts/adventure_data.gd")
const Prog = preload("res://scripts/progression.gd")
# valeurs du niveau 1 : classeur de l'aventure, onglet « Monstres » (multipliées par le niveau)
const AGGRO_R: float = AD.V["bramble.aggro_r"]
const LEASH_R: float = AD.V["bramble.leash_r"]   # trop loin de son territoire : il abandonne
const WALK: float = AD.V["bramble.walk"]
const RUN: float = AD.V["bramble.run"]
const CLAW_DMG: float = AD.V["bramble.claw_dmg"]
const CLAW_RANGE: float = AD.V["bramble.claw_range"]
const ROCK_DMG: float = AD.V["bramble.rock_dmg"]
const ROCK_SPEED: float = AD.V["bramble.rock_speed"]   # m/s : visible et esquivable
const ROCK_MIN: float = AD.V["bramble.rock_min"]
const ROCK_MAX: float = AD.V["bramble.rock_max"]
const LEAP_DMG: float = AD.V["bramble.leap_dmg"]
const LEAP_RADIUS: float = AD.V["bramble.leap_radius"]
const LEAP_CD: float = AD.V["bramble.leap_cd"]
const SCALE: float = AD.V["bramble.scale"]
const MAX_LEVEL: int = AD.BRAMBLE_MAX_LEVEL

## Fiche affichée quand on le vise (hud.gd) : nom, niveau, barre rouge.
var display_name: String = AD.V["bramble.name"]
var hostile := true
var level := 1                  # choisi par world_stream.gd (distance à la stèle) avant l'ajout
var max_hp := 100.0
var dmg_k := 1.0
var spd_k := 1.0

var stream
var home := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var model: Node3D
var anim: AnimationPlayer
var hp := 100.0
var dead := false
var state := "wander"
var t := 0.0
var target := Vector3.ZERO
var yaw := 0.0
var speed := 0.0
var foe: Node3D = null
var hit_done := false
var leap_cd := 6.0
var leap_from := Vector3.ZERO
var leap_to := Vector3.ZERO
var glow: OmniLight3D
var cur_anim := ""
var hunting := false     # poursuit un chat mousse (pas un joueur)
var hunt_check := 0.0


func _ready() -> void:
	if not ResourceLoader.exists(MODEL):
		queue_free()
		return
	add_to_group("creature_hostile")   # aide à la visée
	rng.seed = hash(home) + 13
	var lv: Dictionary = AD.BRAMBLE_LEVELS[clampi(level, 1, MAX_LEVEL) - 1]
	level = clampi(level, 1, MAX_LEVEL)
	max_hp = lv["hp"]
	hp = max_hp
	dmg_k = lv["dmg"]
	spd_k = lv["speed"]
	model = (load(MODEL) as PackedScene).instantiate() as Node3D
	Mats.fix_glb_textures(model, MODEL)
	model.scale = Vector3.ONE * SCALE * float(lv["scale"])   # ~1,5 m au niveau 1 : lisible au-dessus des hautes herbes
	model.rotation.y = PI   # le modèle Meshy regarde vers +Z : on le tourne vers l'avant (-Z), face au joueur
	add_child(model)
	var found := model.find_children("*", "AnimationPlayer", true, false)
	if found.size() > 0:
		anim = found[0]
		for n in ["Idle", "Walk", "Run"]:
			if anim.has_animation(n):
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).visibility_range_end = 120.0
	# corps touchable
	var body := StaticBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 0
	body.set_meta("creature", self)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.55
	cs.shape = cap
	cs.position.y = 0.78
	body.add_child(cs)
	add_child(body)
	glow = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.15, 0.08)
	glow.light_energy = 0.0
	glow.omni_range = 3.5
	glow.position.y = 0.8
	add_child(glow)
	yaw = rng.randf() * TAU
	_play("Idle")


func _play(n: String, blend := 0.2, spd := 1.0) -> void:
	if anim == null or not anim.has_animation(n):
		return
	if n == cur_anim and anim.is_playing():
		return
	cur_anim = n
	anim.play(n, blend, spd)


func _ground(p: Vector3) -> float:
	return stream.ground_y(p.x, p.z)


func _closest_player() -> Node3D:
	var best: Node3D = null
	var bd := INF
	for p in stream.targets:
		if is_instance_valid(p) and not p.dead:
			var d: float = (p as Node3D).global_position.distance_to(global_position)
			if d < bd:
				bd = d
				best = p
	return best


## Touché par un tir.
func shot(_by: Node3D, dmg := 20.0) -> void:
	if dead:
		return
	hp -= dmg
	if hp <= 0.0:
		_die(_by)
		return
	if state in ["wander", "idle"]:
		state = "chase"   # on l'a provoqué
		foe = _by
	if state in ["chase", "retreat"] and rng.randf() < 0.5:
		_play("Hit", 0.05)
		t = maxf(t, 0.35)
		state = "stagger"


## Butin (classeur, onglet Monstres) : chaque ressource tirée indépendamment (commune, rare),
## mise directement dans l'inventaire du joueur, avec une notification (icône) à droite de l'écran.
func _give_loot(by: Node3D) -> void:
	if by == null or not by.has_method("add_resource"):
		return
	for e in AD.LOOT.get("bramble", []):
		if _is_owned_equip(by, e["item"]):
			continue   # équipement déjà possédé : un seul exemplaire
		# taux × CHANCE ; au-delà de 100 % : obtention sûre + chance d'une de plus (Prog.roll_drops)
		var k := Prog.roll_drops(Prog.drop_rate(float(e["chance"])))
		var q := 0
		for j in k:
			q += randi_range(int(e["min"]), int(e["max"]))
		if q > 0:
			var n: int = by.add_resource(e["item"], q)
			if n > 0 and by.hud:
				by.hud.loot_toast(e["item"], n)


## Vaincu : réputation et expérience de son niveau (classeur, onglet Monstres) pour le joueur.
func _die(by: Node3D = null) -> void:
	dead = true
	var lv: Dictionary = AD.BRAMBLE_LEVELS[level - 1]
	Settings.bramble_kills += 1   # quête, défis
	if by and by.has_method("add_resource"):   # objectif des équipements portés (panoplie de la Ronce Noire)
		load("res://scripts/equipment.gd").on_event("kill_bramble", by.get("hud"))
	_give_loot(by)
	var rep := Prog.add_rep(int(lv["rep"]))
	var xp := Prog.add_xp(int(lv["xp"]))
	if by and by.get("hud") and by.hud:
		var parts: Array[String] = []
		if rep > 0:
			parts.append("+%d réputation" % rep)
		if xp > 0:
			parts.append("+%d XP" % xp)
		by.hud.flash_message("%s vaincu%s" % [display_name, ("  ·  " + "  ·  ".join(parts)) if not parts.is_empty() else ""])
	glow.light_energy = 0.0
	for c in get_children():
		if c is StaticBody3D:
			c.queue_free()
	_play("Death", 0.1)
	Sfx.play_3d("hit", global_position, -2.0, 0.7)
	var tw := create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(model, "position:y", -1.5, 1.5)
	tw.tween_callback(queue_free)


func _process(delta: float) -> void:
	if dead:
		return
	var pl := _closest_player()
	var pd := INF if pl == null else pl.global_position.distance_to(global_position)
	if pd > 140.0:
		return
	t -= delta
	leap_cd -= delta
	var want := 0.0
	match state:
		"wander", "idle":
			hunt_check -= delta
			if pl and pd < AGGRO_R:
				foe = pl
				hunting = false
				state = "chase"
				Sfx.play_3d("equip", global_position, -4.0, 0.5)
			elif hunt_check <= 0.0 and _find_prey() != null:
				foe = _find_prey()
				hunting = true
				state = "chase"
			elif state == "idle":
				hunt_check = hunt_check if hunt_check > 0.0 else 0.5
				_play("Idle")
				if t <= 0.0:
					state = "wander"
					_pick_wander()
			else:
				var to := target - global_position
				to.y = 0.0
				if to.length() < 0.8 or t <= 0.0:
					state = "idle"
					t = rng.randf_range(2.0, 5.0)
				else:
					want = WALK * spd_k
					_face(target, delta, 3.0)
					_play("Walk")
		"chase":
			if not _foe_ok():
				return
			var fd := foe.global_position.distance_to(global_position)
			if fd > LEASH_R or home.distance_to(global_position) > LEASH_R * 1.5:
				state = "wander"
				target = home
				t = 15.0
				return
			# en chasse : le joueur qui approche redevient la cible
			if hunting and pl and pd < AGGRO_R:
				foe = pl
				hunting = false
				fd = pd
			_face(foe.global_position, delta, 7.0)
			# choix de l'attaque (contre un chat : la griffe seulement)
			if not hunting and leap_cd <= 0.0 and fd > 4.0 and fd < 11.0 and rng.randf() < 0.35:
				_start_leap()
			elif not hunting and fd > ROCK_MIN and fd < ROCK_MAX and rng.randf() < 0.012:
				state = "throw"
				t = 1.6
				hit_done = false
				_play("Throw", 0.1)
			elif fd < 1.8:
				state = "claw"
				t = 0.9
				hit_done = false
				_play("Claw", 0.08)
			else:
				want = RUN * spd_k
				_play("Run")
		"claw":
			if _foe_ok():
				_face(foe.global_position, delta, 8.0)
				if not hit_done and t < 0.5:
					hit_done = true
					if foe.global_position.distance_to(global_position) < CLAW_RANGE:
						_hurt(CLAW_DMG * dmg_k)
			if t <= 0.0:
				# griffe donnée : il repart en courant avant de revenir
				state = "retreat"
				t = rng.randf_range(1.4, 2.4)
		"retreat":
			want = RUN * spd_k
			_play("Run")
			if _foe_ok():
				_face(global_position + (global_position - foe.global_position), delta, 6.0)
			if t <= 0.0:
				state = "chase"
		"throw":
			if _foe_ok():
				_face(foe.global_position, delta, 6.0)
				if not hit_done and t < 0.75:
					hit_done = true
					_throw_rock()
			if t <= 0.0:
				state = "chase"
				_play("Idle")
		"leap_charge":
			# préparation visible : il s'accroupit et rougeoie
			glow.light_energy = lerpf(glow.light_energy, 3.0, delta * 4.0)
			if _foe_ok():
				_face(foe.global_position, delta, 8.0)
			if t <= 0.0:
				state = "leap"
				t = 0.7
				leap_from = global_position
				leap_to = foe.global_position if _foe_ok() else global_position
				_play("Leap", 0.05)
		"leap":
			var k := 1.0 - clampf(t / 0.7, 0.0, 1.0)
			var p := leap_from.lerp(leap_to, k)
			global_position.x = p.x
			global_position.z = p.z
			global_position.y = _ground(p) + sin(k * PI) * 2.2
			if t <= 0.0:
				_land()
			return
		"stagger":
			if t <= 0.0:
				state = "chase"
	glow.light_energy = lerpf(glow.light_energy, 0.0, delta * 3.0) if state != "leap_charge" else glow.light_energy
	speed = lerpf(speed, want, clampf(delta * 6.0, 0.0, 1.0))
	if speed > 0.05:
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		var np := global_position + fwd * speed * delta
		if _ground(np) > stream.WATER_Y + 0.2:
			global_position.x = np.x
			global_position.z = np.z
	global_position.y = _ground(global_position)
	rotation.y = yaw


func _foe_ok() -> bool:
	if foe == null or not is_instance_valid(foe) or foe.dead:
		hunting = false
		state = "wander"
		_pick_wander()
		return false
	return true


func _pick_wander() -> void:
	t = 12.0
	for i in 8:
		var a := rng.randf() * TAU
		var p := home + Vector3(cos(a), 0, sin(a)) * rng.randf_range(3.0, 16.0)
		if _ground(p) > stream.WATER_Y + 0.5:
			target = p
			return
	target = home


func _start_leap() -> void:
	state = "leap_charge"
	t = 0.7
	leap_cd = LEAP_CD + rng.randf_range(0.0, 5.0)
	_play("Idle", 0.1)
	Sfx.play_3d("equip", global_position, -2.0, 0.4)


## Retombée du bond : LEAP_DMG (× niveau) si le joueur est encore à portée, onde d'épines.
func _land() -> void:
	global_position.y = _ground(global_position)
	state = "retreat"
	t = 1.5
	if _foe_ok() and foe.global_position.distance_to(global_position) < LEAP_RADIUS:
		foe.take_damage(LEAP_DMG * dmg_k, self)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.2
	tm.outer_radius = 0.35
	ring.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.9, 0.2, 0.1, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = m
	stream.add_child(ring)
	ring.global_position = global_position + Vector3(0, 0.1, 0)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3(8, 1, 8), 0.35)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.35)
	tw.tween_callback(ring.queue_free)
	Sfx.play_3d("hit", global_position, 0.0, 0.5)


func _face(p: Vector3, delta: float, turn: float) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() < 0.01:
		return
	yaw = lerp_angle(yaw, atan2(-d.x, -d.z), clampf(delta * turn, 0.0, 1.0))


## Caillou lancé en cloche vers la position du joueur (sans anticipation : on peut l'esquiver).
func _throw_rock() -> void:
	var from := global_position + Vector3(0, 1.3, 0)
	var to: Vector3 = foe.global_position + Vector3(0, 1.0, 0)
	var rock := Rock.new()
	rock.stream = stream
	rock.foe = foe
	rock.dmg = ROCK_DMG * dmg_k
	rock.src = self
	var flat := Vector2(to.x - from.x, to.z - from.z).length()
	var ft := maxf(flat / ROCK_SPEED, 0.35)
	rock.vel = Vector3((to.x - from.x) / ft, (to.y - from.y + 0.5 * 9.8 * ft * ft) / ft, (to.z - from.z) / ft)
	stream.add_child(rock)
	rock.global_position = from


# ------------------------------------------------------------------ chasse aux chats mousse
## Un chat mousse à portée (monsters.hunt_r), s'il n'y a pas de joueur à attaquer.
func _find_prey() -> Node3D:
	var best: Node3D = null
	var bd: float = float(AD.V["monsters.hunt_r"])
	for c in get_tree().get_nodes_in_group("moss_cat"):
		if is_instance_valid(c) and not c.dead:
			var d: float = (c as Node3D).global_position.distance_to(global_position)
			if d < bd:
				bd = d
				best = c
	return best


## Dégâts à la cible : le joueur (take_damage) ou un chat mousse (shot).
func _hurt(amount: float) -> void:
	if foe == null or not is_instance_valid(foe):
		return
	if foe.has_method("take_damage"):
		foe.take_damage(amount, self)
	elif foe.has_method("shot"):
		foe.shot(self, amount)


class Rock extends Node3D:
	var stream
	var foe: Node3D
	var vel := Vector3.ZERO
	var dmg := 5.0
	var src: Node = null
	var life := 4.0
	func _ready() -> void:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.14
		sm.height = 0.24
		sm.radial_segments = 7
		sm.rings = 4
		mi.mesh = sm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.36, 0.33, 0.38)
		m.roughness = 1.0
		mi.material_override = m
		add_child(mi)
	func _process(delta: float) -> void:
		life -= delta
		vel.y -= 9.8 * delta
		global_position += vel * delta
		rotate_x(delta * 9.0)
		if is_instance_valid(foe) and not foe.dead and foe.global_position.distance_to(global_position - Vector3(0, 1.0, 0)) < 0.9:
			foe.take_damage(dmg, src)
			queue_free()
			return
		if life <= 0.0 or global_position.y < stream.ground_y(global_position.x, global_position.z):
			queue_free()


## Équipement déjà possédé (il ne tombe qu'une fois).
func _is_owned_equip(by: Node, item: String) -> bool:
	var It = load("res://scripts/items.gd")
	return It.LIST.get(item, {}).get("equip", false) and It.count(by, item) > 0
