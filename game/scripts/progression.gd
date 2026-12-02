extends RefCounted
## Progression du personnage dans l'aventure : réputation (Settings.reputation), expérience
## (Settings.xp) et chats mousse tués (Settings.moss_kills). Règles : classeur de l'aventure
## (onglets Personnage, Réputation, Monstres, Créatures pacifiques).
##  - réputation plafonnée au seuil du rang suivant le « rang maximum pour l'instant » (rep.rank_cap) :
##    avec 1, on plafonne à 100 et on reste INCONNU ;
##  - expérience plafonnée de même au niveau max actuel (player.level_cap) ;
##  - chat mousse tué : -moss.rep_loss, puis -1 de plus tous les moss.rep_loss_step tués ;
##  - mort : -rep.death_loss (20 %) de la réputation TOTALE du rang en cours (INCONNU 0 -> 100 : -20,
##    même si l'on n'en a que 50), sans descendre sous 0.

const AD = preload("res://scripts/adventure_data.gd")


static func rep_max() -> int:
	var cap := int(AD.V["rep.rank_cap"])
	if cap < AD.REPUTATION.size():
		return int(AD.REPUTATION[cap][1])
	return 1 << 30


## Ajoute (ou retire) de la réputation, bornée entre 0 et le plafond. Renvoie la variation réelle.
static func add_rep(n: int) -> int:
	var before: int = Settings.reputation
	Settings.reputation = clampi(before + n, 0, rep_max())
	return Settings.reputation - before


static func xp_max() -> int:
	var cap := int(AD.V["player.level_cap"])
	var total := 0
	for i in mini(cap, AD.XP_LEVELS.size()):
		total += int(AD.XP_LEVELS[i])
	return total


static func add_xp(n: int) -> int:
	var before: int = Settings.xp
	Settings.xp = clampi(before + n, 0, xp_max())
	return Settings.xp - before


## [niveau, expérience dans ce niveau, expérience pour le suivant, bloqué ?]
static func level_info() -> Array:
	var xp: int = Settings.xp
	var lv := 1
	var cap := int(AD.V["player.level_cap"])
	for need in AD.XP_LEVELS:
		if lv >= cap or xp < int(need):
			var blocked: bool = lv >= cap and xp >= int(need)
			return [lv, mini(xp, int(need)), int(need), blocked]
		xp -= int(need)
		lv += 1
	return [lv, 0, 0, true]


## Réputation perdue pour le prochain chat mousse tué (et compte le meurtre).
static func moss_killed() -> int:
	var step: int = maxi(1, int(AD.V["moss.rep_loss_step"]))
	var loss := int(AD.V["moss.rep_loss"]) + Settings.moss_kills / step
	Settings.moss_kills += 1
	return -add_rep(-loss)


## Rang de réputation atteint (index dans AD.REPUTATION), plafonné au rang maximum actuel.
static func rank() -> int:
	var lv := 0
	for i in AD.REPUTATION.size():
		if Settings.reputation >= int(AD.REPUTATION[i][1]):
			lv = i
	return mini(lv, int(AD.V["rep.rank_cap"]) - 1)


## Mort : retire rep.death_loss × (réputation totale du rang en cours). Renvoie la perte réelle.
static func death_penalty() -> int:
	var r := rank()
	var a: int = AD.REPUTATION[r][1]
	var b: int = AD.REPUTATION[r + 1][1] if r + 1 < AD.REPUTATION.size() else a * 2
	var loss := int(round((b - a) * float(AD.V["rep.death_loss"])))
	return -add_rep(-loss)
