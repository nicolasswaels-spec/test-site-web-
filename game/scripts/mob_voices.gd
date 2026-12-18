extends Node
## Bruitages des monstres (pas, voix, apparitions), ajouté par main.gd en mode aventure.
## Un seul nœud pour toutes les créatures du groupe « creature_hostile » : toutes les 0,1 s il regarde
## celles qui sont près d'un joueur, joue un pas tous les « stride » mètres parcourus, une voix de temps en
## temps (grognement si le monstre poursuit quelqu'un, bavardage sinon) et un son quand un monstre apparaît
## près du joueur. Volumes, portées, délais et nombres maximum : classeur, section « Bruitages des monstres ».
## Fichiers : assets/sfx/mob_<famille>_<chat|growl|spawn>_N.wav et mob_step_<sol>_N.wav (OpenArt, retraités).

const AD = preload("res://scripts/adventure_data.gd")

## Famille → [pas, pas de la foulée en m, voix calme, voix agressive, apparition, hauteur (pitch)]
const FAMILIES := {
	"bramble":    ["twig", 0.9, "bramble_chat", "bramble_growl", "bramble_spawn", 1.0],
	"champi":     ["squish", 0.7, "champi_chat", "champi_growl", "champi_spawn", 1.0],
	"wolf":       ["paw", 1.4, "wolf_growl", "wolf_growl", "wolf_spawn", 1.0],
	"boar":       ["hoof", 1.2, "boar_growl", "boar_growl", "boar_spawn", 1.0],
	"sylvan":     ["wood", 1.6, "sylvan_growl", "sylvan_growl", "sylvan_spawn", 1.0],
	"imp":        ["paw", 0.8, "imp_chat", "imp_chat", "imp_spawn", 1.25],
	"wraith":     ["", 1.0, "wraith_growl", "wraith_growl", "wraith_spawn", 1.0],
	"lavaslime":  ["slime", 1.0, "lava_chat", "lava_chat", "lava_spawn", 1.0],
	"limule":     ["slime", 0.9, "lava_chat", "lava_chat", "lava_spawn", 1.2],
	"charred":    ["twig", 1.0, "bramble_growl", "bramble_growl", "bramble_spawn", 0.75],
	"magmadrake": ["claw", 1.5, "drake_growl", "drake_growl", "drake_spawn", 1.0],
}
const AGGRO_STATES := ["chase", "rush", "claw", "windup", "stomp", "quake", "attack", "charge", "leap", "lunge"]
const TICK := 0.1

var main: Node
var t := 0.0
var age := 0.0
var info := {}           # instance_id → {"pos", "acc", "next", "fam"}
var voices := 0
var last_howl := -999.0   # un seul hurlement à la fois dans tout le monde (howl_gap)
var steps := 0
var p := {}


func _ready() -> void:
	for k in ["step_db", "step_range", "voice_db", "spawn_db", "range", "voice_min", "voice_max", "aggro_k",
			"max_voices", "max_steps", "unit", "howl_db", "howl_range", "howl_unit", "howl_min", "howl_max", "howl_gap",
			"howl_chase"]:
		p[k] = float(AD.V.get("sfx.mob." + k, 0.0))
	var names := {}
	for f in FAMILIES.values():
		if f[0] != "":
			names["mob_step_" + f[0]] = true
		for i in [2, 3, 4]:
			names["mob_" + f[i]] = true
	names["mob_wolf_howl"] = true
	for n in names:
		Sfx.ensure(n)


func _family(c: Node) -> String:
	var path: String = c.get_script().resource_path if c.get_script() else ""
	if path.ends_with("creature_bramble.gd"):
		return "bramble"
	if path.ends_with("creature_champignard.gd"):
		return "champi"
	var k = c.get("kind")
	return String(k) if k != null and FAMILIES.has(String(k)) else ""


func _process(delta: float) -> void:
	age += delta
	t += delta
	if t < TICK:
		return
	var dt := t
	t = 0.0
	var pls: Array = main.players if main and "players" in main else []
	if pls.is_empty():
		return
	var seen := {}
	for c in get_tree().get_nodes_in_group("creature_hostile"):
		if not (c is Node3D) or not c.is_inside_tree() or c.get("dead") == true:
			continue
		var id := c.get_instance_id()
		seen[id] = true
		var pos: Vector3 = c.global_position
		var d := INF
		for pl in pls:
			if is_instance_valid(pl):
				d = minf(d, pos.distance_to(pl.global_position))
		var e = info.get(id)
		if e == null:
			var fam0 := _family(c)
			e = {"pos": pos, "acc": 0.0, "fam": fam0, "next": age + randf_range(p.voice_min * 0.3, p.voice_max),
				"howl": age + randf_range(5.0, p.howl_max), "aggro": false}
			info[id] = e
			# Apparition : seulement une fois le monde chargé (pas pour les monstres présents au démarrage).
			if fam0 != "" and age > 4.0 and d < p.range:
				_play(c, "mob_" + FAMILIES[fam0][4], p.spawn_db, FAMILIES[fam0][5], true)
		var fam: String = e.fam
		if fam == "":
			continue
		var f: Array = FAMILIES[fam]
		var scale := float(c.get("boss_scale")) if c.get("boss_scale") != null else 1.0
		var pitch: float = f[5] / sqrt(maxf(scale, 0.3))
		# Pas : distance horizontale parcourue depuis le dernier passage.
		var mv := Vector2(pos.x - e.pos.x, pos.z - e.pos.z).length()
		e.pos = pos
		if f[0] != "" and d < p.step_range and mv < 5.0:
			e.acc += mv
			var stride: float = f[1] * maxf(scale, 0.5)
			if e.acc >= stride:
				e.acc = fmod(e.acc, stride)
				if steps < int(p.max_steps):
					var sp := _play(c, "mob_step_" + f[0], p.step_db, pitch, false)
					if sp:
						steps += 1
						sp.finished.connect(func(): steps -= 1)
		elif d >= p.step_range:
			e.acc = 0.0
		# Hurlements des loups : portent très loin (on les entend avant de les voir), faibles et étouffés au loin.
		if fam == "wolf":
			var chasing: bool = c.get("foe") != null
			var start_chase: bool = chasing and not e.aggro and p.howl_chase > 0.0
			e.aggro = chasing
			if (age >= e.howl or start_chase) and d < p.howl_range and age - last_howl >= p.howl_gap:
				e.howl = age + randf_range(p.howl_min, p.howl_max)
				e.next = maxf(e.next, age + 4.0)   # pas de grognement par-dessus son propre hurlement
				last_howl = age
				Sfx.play_3d("mob_wolf_howl", pos + Vector3(0, 1.0, 0), p.howl_db, pitch, p.howl_unit, p.howl_range)
			elif age >= e.howl:
				e.howl = age + randf_range(p.howl_min * 0.3, p.howl_max * 0.5)
		# Voix
		if age >= e.next:
			var aggro: bool = c.get("foe") != null or str(c.get("state")) in AGGRO_STATES
			var k: float = p.aggro_k if aggro else 1.0
			e.next = age + randf_range(p.voice_min, p.voice_max) * k
			if d < p.range and str(c.get("state")) != "dormant":
				_play(c, "mob_" + (f[3] if aggro else f[2]), p.voice_db, pitch, true)
	if info.size() > seen.size():
		for id in info.keys():
			if not seen.has(id):
				info.erase(id)


func _play(c: Node3D, sound: String, db: float, pitch: float, is_voice: bool) -> AudioStreamPlayer3D:
	if is_voice and voices >= int(p.max_voices):
		return null
	var sp: AudioStreamPlayer3D = Sfx.play_3d(sound, c.global_position + Vector3(0, 0.6, 0), db, pitch, p.unit,
			maxf(p.range, p.step_range) + 5.0)
	if sp and is_voice:
		voices += 1
		sp.finished.connect(func(): voices -= 1)
	return sp
