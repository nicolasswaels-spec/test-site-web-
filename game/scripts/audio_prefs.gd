extends RefCounted
## Réglages audio (communs à toutes les sauvegardes) dans user://options.cfg, section « audio ».
## Bus créés au démarrage par Sfx (autoload) :
##   Master (GÉNÉRAL) ─┬─ Musique    : musique de fond (music.gd)
##                     ├─ Armes      : tirs, rechargement, impacts, onde de choc (Sfx.play, sons d'armes)
##                     ├─ Monde      : créatures, arbres, récoltes... (Sfx.play_3d)
##                     └─ Interface  : pièces, menus, équipement, victoire (Sfx.play, sons d'interface)
## Volumes en 0..1 (curseur linéaire), convertis en dB ; 0 = muet.

const AD = preload("res://scripts/adventure_data.gd")
const PATH := "user://options.cfg"
const BUSES := [["Master", "GÉNÉRAL"], ["Musique", "MUSIQUE"], ["Armes", "ARMES ET COMBAT"],
				["Monde", "CRÉATURES ET MONDE"], ["Interface", "INTERFACE"]]
const DEFAULTS := {"Master": 1.0, "Musique": 0.8, "Armes": 0.9, "Monde": 0.9, "Interface": 0.8}


static func ensure_buses() -> void:
	for b in BUSES:
		var bname: String = b[0]
		if AudioServer.get_bus_index(bname) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bname)
			AudioServer.set_bus_send(i, "Master")


static func get_vol(bname: String) -> float:
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		return clampf(float(cf.get_value("audio", bname, DEFAULTS.get(bname, 1.0))), 0.0, 1.0)
	return float(DEFAULTS.get(bname, 1.0))


static func set_vol(bname: String, v: float, save := true) -> void:
	v = clampf(v, 0.0, 1.0)
	var i := AudioServer.get_bus_index(bname)
	if i != -1:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(i, v <= 0.001)
	if save:
		var cf := ConfigFile.new()
		cf.load(PATH)
		cf.set_value("audio", bname, v)
		cf.save(PATH)


## Son du pistolet choisi (0 = ancien, 1..8 = candidats) ; défaut : classeur sfx.pistol_default.
static func get_pistol() -> int:
	var d := int(AD.V.get("sfx.pistol_default", 6))
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		return int(cf.get_value("audio", "pistol", d))
	return d


static func set_pistol(n: int) -> void:
	var cf := ConfigFile.new()
	cf.load(PATH)
	cf.set_value("audio", "pistol", n)
	cf.save(PATH)


static func apply_all() -> void:
	ensure_buses()
	for b in BUSES:
		set_vol(b[0], get_vol(b[0]), false)
