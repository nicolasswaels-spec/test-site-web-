extends RefCounted
## Niveau des monstres de l'aventure, tiré au sort selon la distance à la stèle.
## Réglages propres à chaque monstre : onglet « Monstres » du classeur de l'aventure
## (<monstre>.lv_dist_min, lv_dist_max, lv_spread ; ex. bramble.lv_dist_min).
##   niveau attendu = 1 + (N-1) × (distance − min) / (max − min), borné entre 1 et N ;
##   poids d'un niveau = exp(−(niveau − attendu)² / (2 × dispersion²)).
## Près de la stèle : presque toujours niveau 1 ; aux confins de la carte : surtout le niveau max.

const AD = preload("res://scripts/adventure_data.gd")


## Probabilité de chaque niveau (index 0 = niveau 1) à cette distance de la stèle.
static func weights(kind: String, dist: float, max_level: int) -> PackedFloat32Array:
	var d0: float = AD.V[kind + ".lv_dist_min"]
	var d1: float = AD.V[kind + ".lv_dist_max"]
	var s: float = AD.V[kind + ".lv_spread"]
	var expect := 1.0 + (max_level - 1) * clampf((dist - d0) / maxf(d1 - d0, 1.0), 0.0, 1.0)
	var w := PackedFloat32Array()
	var total := 0.0
	for l in range(1, max_level + 1):
		var x := exp(-pow(l - expect, 2.0) / (2.0 * s * s))
		w.append(x)
		total += x
	for i in w.size():
		w[i] /= total
	return w


## Tire un niveau (1..max_level) ; u : nombre au hasard dans [0, 1[.
static func roll(kind: String, dist: float, max_level: int, u: float) -> int:
	var w := weights(kind, dist, max_level)
	var acc := 0.0
	for i in w.size():
		acc += w[i]
		if u < acc:
			return i + 1
	return max_level
