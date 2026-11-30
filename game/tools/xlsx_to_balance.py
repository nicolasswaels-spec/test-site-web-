"""Lit le classeur d'équilibrage (equilibrage/equilibrage_zone_zero.xlsx) et écrit
game/scripts/balance_data.gd : toutes les valeurs d'équilibrage que le jeu utilise
(hache, personnage, compétences, armes). Le jeu ne contient plus ces valeurs en dur :
modifier le classeur puis relancer ce script suffit.
Usage : python3 xlsx_to_balance.py <classeur.xlsx> <balance_data.gd>"""
import re
import sys
import unicodedata
from openpyxl import load_workbook

src, out = sys.argv[1], sys.argv[2]
wb = load_workbook(src, data_only=False)


def num(v, default=0):
    if v is None or v == "" or (isinstance(v, str) and v.strip() in ("-", "—")):
        return default
    if isinstance(v, str):
        m = re.search(r"-?\d+(?:[.,]\d+)?", v)
        if not m:
            raise ValueError(f"nombre attendu : {v!r}")
        return float(m.group(0).replace(",", "."))
    return v


def norm(s):
    s = unicodedata.normalize("NFD", str(s)).encode("ascii", "ignore").decode().lower()
    return re.sub(r"[^a-z0-9]+", " ", s).strip()


RES_FR = {"Bois": "wood", "Pierre": "stone", "Pièces": "coins", "Os": "bone", "Os en flèche": "arrow_bone",
          "Os imposant": "big_bone", "Bois magique": "magic_wood", "Pierre magique": "magic_stone", "Nuage magique": "magic_cloud"}
WEAPON_KEYS = {"Pistolet": "pistol", "Fusil d'assaut": "rifle", "Canon cryo": "cryo", "Onde de choc": "shock",
               "Fusil de précision": "sniper", "Éclair de Zeus": "zeus"}
data = {}

# ------------------------------------------------------------------ hache
ws = wb["Hache"]
params = {}
for r in range(5, 12):
    params[norm(ws.cell(r, 1).value)] = num(ws.cell(r, 2).value)


def axe_branch(title):
    for r in range(1, ws.max_row + 1):
        if ws.cell(r, 1).value and str(ws.cell(r, 1).value).startswith(title):
            first = r + 2
            break
    rows = []
    unlock = -1
    for lvl in range(0, 30):
        r = first + lvl
        if ws.cell(r, 1).value is None or not isinstance(ws.cell(r, 1).value, (int, float)):
            break
        note = str(ws.cell(r, 6).value or "")
        if "pierre" in norm(note) and "debloque" in norm(note):
            unlock = int(ws.cell(r, 1).value)
        rows.append({"cost": int(num(ws.cell(r, 2).value)), "mult": float(num(ws.cell(r, 4).value, 1)),
                     "target": float(num(ws.cell(r, 5).value))})
    return rows, unlock


wood, unlock = axe_branch("Branche BOIS")
stone, _ = axe_branch("Branche PIERRE")
data["axe"] = {"wood": wood, "stone": stone, "stone_unlock": unlock if unlock > 0 else 4,
               "wood_per_hit": params.get(norm("Bois par coup (base)"), 1), "wood_fell": params.get(norm("Bois quand l'arbre tombe (base)"), 10),
               "stone_per_hit": params.get(norm("Pierre par coup (base)"), 1), "stone_break": params.get(norm("Pierre quand le rocher casse (base)"), 10),
               "spots": params.get(norm("Cibles par arbre / rocher"), 3)}

# ------------------------------------------------------------------ personnage
ws = wb["Personnage"]
PLAYER_KEYS = {"pv maximum": "max_hp", "vies au depart": "lives", "vitesse de marche m s": "walk", "vitesse de course m s": "sprint",
               "impulsion de saut": "jump", "bois au depart": "start_wood", "pierre au depart": "start_stone",
               "bois et pierre transportables max": "wood_stone_max", "autres ressources transportables max": "res_max",
               "jetons de competence par vague terminee": "tokens_per_wave", "bois gagne a chaque fin de manche": "wood_per_wave",
               "bois gagne a la fin de la zone 1": "wood_zone1"}
player = {}
r = 4
while ws.cell(r, 1).value:
    k = PLAYER_KEYS.get(norm(ws.cell(r, 1).value))
    if k:
        player[k] = num(ws.cell(r, 2).value)
    r += 1
data["player"] = player

STATS = {
    "arbres abattus": "trees", "rochers casses": "rocks", "cibles de recolte touchees": "targets",
    "bois et pierre recoltes": "harvested", "pieces ramassees": "coins", "ressources magiques obtenues": "magic",
    "pieces construites": "built", "os ramasses": "bones", "squelettes tues": "kills", "tirs a la tete": "headshots",
    "squelettes tues a la hache": "kills_axe", "squelettes tues par balle": "kills_gun",
    "squelettes tues a l onde de choc": "kills_shock", "boss tues": "boss_kills", "squelettes tues par le feu": "kills_fire",
    "vagues survecues": "waves", "degats encaisses": "dmg_taken", "metres parcourus": "distance",
    "degats absorbes par le bouclier": "shield_absorbed", "retours apres une mort": "revives",
    "amelioration d arme": "weapon_upgrades", "ameliorations d arme": "weapon_upgrades",
    "temps sans subir de degats": "nohit_best",
}
BR = {"RÉCOLTE": "farm", "ATTAQUE": "attack", "DÉFENSE": "defense"}
skills = []
start = None
for rr in range(1, ws.max_row + 1):
    if ws.cell(rr, 2).value == "Code":
        start = rr + 1
        break
for rr in range(start, ws.max_row + 1):
    code = ws.cell(rr, 2).value
    if not code:
        continue
    stat_label = norm(ws.cell(rr, 7).value)
    need_raw = ws.cell(rr, 8).value
    stat = STATS.get(stat_label)
    if stat is None:
        m = re.search(r"lancement de vague avec (\d+) secondes", stat_label)
        if m:
            stat = "launch_%s" % m.group(1)
    if stat is None:
        raise SystemExit(f"Condition inconnue (ligne {rr}) : {ws.cell(rr, 7).value!r}")
    need = num(need_raw)
    if isinstance(need_raw, str) and "minute" in norm(need_raw):
        need *= 60
    parent = ws.cell(rr, 4).value
    skills.append({"id": str(code).strip(), "branch": BR[str(ws.cell(rr, 3).value).strip()],
                   "parent": "" if parent in (None, "-") else str(parent).strip(),
                   "name": str(ws.cell(rr, 1).value).strip().upper(), "desc": str(ws.cell(rr, 6).value).strip(),
                   "stat": stat, "need": int(need) if float(need).is_integer() else need, "tokens": int(num(ws.cell(rr, 9).value, 1))})
# noms en double (ex. 3e « MAÎTRE D'ARME ») : on ajoute « + » pour les distinguer dans le jeu
seen = set()
for sk in skills:
    while sk["name"] in seen:
        sk["name"] = sk["name"] + "+" if sk["name"].endswith("+") else sk["name"] + " +"
    seen.add(sk["name"])
    sk["name"] = sk["name"].replace("PRÉSSÉ", "PRESSÉ")
data["skills"] = skills

# ------------------------------------------------------------------ armes
ws = wb["Données armes"]
hdr = [c.value for c in ws[4]]
weapons = {}
r = 5
while ws.cell(r, 1).value:
    name = ws.cell(r, 1).value
    row = {hdr[i]: ws.cell(r, i + 1).value for i in range(len(hdr)) if hdr[i]}
    craft = {}
    for fr, k in RES_FR.items():
        v = int(num(row.get(f"Fabrication : {fr}")))
        if v:
            craft[k] = v
    weapons[WEAPON_KEYS[name]] = {"name": name, "damage": float(num(row["Dégâts de base"])),
                                  "interval": float(num(row["Intervalle de base (s)"])),
                                  "mag": int(num(row["Chargeur de base (0 = aucun)"])), "reload": float(num(row["Rechargement (s)"])),
                                  "targets": int(num(row["Cibles par tir"])), "head": float(num(row.get("Multiplicateur tir à la tête"), 1)),
                                  "craft": craft, "branches": []}
    r += 1
lt = None
for rr in range(r, ws.max_row + 1):
    if ws.cell(rr, 2).value == "Arme" and ws.cell(rr, 3).value == "N° branche":
        lt = rr
        break
lh = [c.value for c in ws[lt]]
col = {h: i + 1 for i, h in enumerate(lh) if h}
for rr in range(lt + 1, ws.max_row + 1):
    name = ws.cell(rr, col["Arme"]).value
    if not name:
        continue
    w = weapons[WEAPON_KEYS[name]]
    bi = int(ws.cell(rr, col["N° branche"]).value) - 1
    while len(w["branches"]) <= bi:
        w["branches"].append({"name": "", "type": "", "levels": []})
    b = w["branches"][bi]
    b["name"] = ws.cell(rr, col["Branche"]).value
    b["type"] = ws.cell(rr, col["Type"]).value
    lvl = int(ws.cell(rr, col["Niveau"]).value)
    cost = {}
    for fr, k in RES_FR.items():
        v = int(num(ws.cell(rr, col[fr]).value))
        if v:
            cost[k] = v
    while len(b["levels"]) <= lvl:
        b["levels"].append(None)
    b["levels"][lvl] = {"v1": float(num(ws.cell(rr, col["Valeur 1"]).value)), "v2": float(num(ws.cell(rr, col["Valeur 2"]).value)), "cost": cost}
for k, w in weapons.items():
    for b in w["branches"]:
        if None in b["levels"]:
            raise SystemExit(f"Niveau manquant : {w['name']} / {b['name']}")
data["weapons"] = weapons


# ------------------------------------------------------------------ squelettes, vagues, zones
def find_row(ws, title):
    for r in range(1, ws.max_row + 1):
        if norm(ws.cell(r, 1).value or "") == norm(title):
            return r
    raise SystemExit(f"Section introuvable dans « {ws.title} » : {title}")


def read_params(ws, title, keys):
    """Tableau Paramètre / Valeur sous le titre `title` ; keys : libellé -> clé du jeu."""
    r = find_row(ws, title) + 2
    out = {}
    want = {norm(k): v for k, v in keys.items()}
    while ws.cell(r, 1).value:
        k = want.get(norm(ws.cell(r, 1).value))
        if k:
            out[k] = float(num(ws.cell(r, 2).value))
        r += 1
    missing = [k for k in want.values() if k not in out]
    if missing:
        raise SystemExit(f"« {ws.title} » / {title} : paramètres manquants {missing}")
    return out


def read_table(ws, title, ncols, first_col=1):
    r = find_row(ws, title) + 2
    rows = []
    while ws.cell(r, first_col).value not in (None, ""):
        rows.append([ws.cell(r, first_col + i).value for i in range(ncols)])
        r += 1
    return rows


if "Squelettes" in wb.sheetnames:
    ws = wb["Squelettes"]
    anchors = [[int(num(a)), float(num(b))] for a, b, _ in read_table(ws, "PV par niveau (repères)", 3)]
    if any(anchors[i][0] >= anchors[i + 1][0] for i in range(len(anchors) - 1)):
        raise SystemExit("Squelettes : les niveaux des repères doivent être croissants")
    en = read_params(ws, "Multiplicateurs et boss", {
        "PV des squelettes au-delà du dernier repère (+ par niveau)": "hp_growth",
        "Boss : multiplicateur de PV": "boss_hp", "Boss : multiplicateur de vitesse": "boss_speed",
        "Boss : multiplicateur de dégâts": "boss_damage", "Archer : multiplicateur de PV": "archer_hp",
        "Ange : multiplicateur de PV": "angel_hp", "Titan de lave : PV": "titan_hp",
        "Colosse des nuages : PV": "colossus_hp", "Titan / colosse : multiplicateur de PV à deux joueurs": "boss_coop"})
    en["hp_anchors"] = anchors
    en["guards"] = [{"level": int(num(b)), "hp": float(num(c)), "speed": float(num(d))}
                    for a, b, c, d in read_table(ws, "Gardiens des coffres", 4)]
    data["enemies"] = en

    ws = wb["Vagues et temps"]
    wv = read_params(ws, "Temps", {
        "Temps avant la défense de la sphère 1 (s)": "start_time", "Temps entre la sphère 1 et la sphère 2 (s)": "zone2_time",
        "Temps pour rejoindre le titan ou le colosse (s)": "boss_travel_time",
        "Temps entre le titan et la sphère 3 (s)": "zone4_time", "Temps entre le colosse et la sphère 4 (s)": "sky_time",
        "Part du temps restant reportée quand on lance (%)": "carry_ratio",
        "Attente de réapparition sans vie (s)": "out_wait_base",
        "Attente supplémentaire à chaque nouvelle mort sans vie (s)": "out_wait_step"})
    wv["breaks"] = [float(num(b)) for a, b, c in read_table(ws, "Pause entre deux manches", 3)]
    wv["spawn"] = read_params(ws, "Apparition des squelettes pendant les vagues", {
        "Délai avant le premier squelette (s)": "first_delay",
        "Intervalle entre deux apparitions, difficulté 1 (s)": "interval_first",
        "Intervalle entre deux apparitions, difficulté max (s)": "interval_last", "Difficulté max": "difficulty_max",
        "Squelettes en même temps, difficulté 1": "alive_first", "Squelettes en même temps, difficulté max": "alive_last",
        "Boss : un tous les N vagues": "boss_every"})
    keys = ["difficulty", "level_first", "level_step", "count_base", "count_step", "count_mult",
            "archers_base", "archers_step", "angels_base", "angels_step", "angels_max"]
    sph = read_table(ws, "Sphères", 12)
    if len(sph) != 4:
        raise SystemExit("Vagues et temps : il faut exactement 4 lignes de sphères")
    wv["spheres"] = [{k: float(num(v)) for k, v in zip(keys, row[1:])} for row in sph]
    wv["endless"] = read_params(ws, "Défense sans fin", {
        "Niveau des squelettes au départ": "start_level", "+1 niveau toutes les (s)": "level_every",
        "Intervalle entre deux apparitions au départ (s)": "interval_start", "Intervalle minimum (s)": "interval_min",
        "Temps pour atteindre l'intervalle minimum (s)": "interval_time",
        "Squelettes en même temps au départ": "alive_start", "+1 squelette en même temps toutes les (s)": "alive_every",
        "Squelettes en même temps (max)": "alive_max", "Premier boss au bout de (s)": "boss_first",
        "Boss : intervalle au départ (s)": "boss_start", "Boss : intervalle minimum (s)": "boss_min",
        "Boss : intervalle réduit de 1 s toutes les (s)": "boss_every", "Part d'archers (%)": "archers",
        "Part d'anges (%)": "angels", "Anges en même temps (max)": "angels_max"})
    data["waves"] = wv

    ws = wb["Zones et récolte"]
    zb = read_table(ws, "Bonus de récolte selon la zone de l'arbre / du rocher", 3)
    data["zones"] = {"harvest": [{"wood": float(num(b)), "stone": float(num(c))} for a, b, c in zb]}
    data["zones"]["clouds"] = read_params(ws, "Nuages (île des nuages)", {
        "Nuages au sol par zone": "ground", "Nuages en l'air par zone": "air",
        "Chance qu'un nuage soit magique (%)": "magic", "Chance qu'un nuage soit super magique (%)": "super",
        "Chance que la récompense soit du bois (%)": "wood_chance", "Bois par nuage (min)": "wood_min",
        "Bois par nuage (max)": "wood_max", "Pierre par nuage (min)": "stone_min", "Pierre par nuage (max)": "stone_max",
        "Nuages gagnés par nuage récolté": "yield"})
else:
    raise SystemExit("Onglets Squelettes / Vagues et temps / Zones et récolte absents : lancer tools/balance_sheets.py")


# ------------------------------------------------------------------ écriture GDScript
def gd(v, ind=0):
    pad = "\t" * ind
    if isinstance(v, dict):
        if not v:
            return "{}"
        items = [f'{pad}\t"{k}": {gd(x, ind + 1)}' for k, x in v.items()]
        return "{\n" + ",\n".join(items) + f"\n{pad}}}"
    if isinstance(v, list):
        if not v:
            return "[]"
        if all(not isinstance(x, (dict, list)) for x in v):
            return "[" + ", ".join(gd(x) for x in v) + "]"
        return "[\n" + ",\n".join(f"{pad}\t{gd(x, ind + 1)}" for x in v) + f"\n{pad}]"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, float):
        f = v
        return repr(round(f, 6)) if not f.is_integer() else (str(int(f)) + ".0")
    s = str(v).replace("\\", "\\\\").replace('"', '\\"')
    return f'"{s}"'


with open(out, "w", encoding="utf-8") as fh:
    fh.write("extends RefCounted\n## GÉNÉRÉ par tools/xlsx_to_balance.py depuis equilibrage/equilibrage_zone_zero.xlsx :\n"
             "## ne pas modifier à la main (modifier le classeur puis relancer le script).\n\n")
    fh.write("const DATA := " + gd(data) + "\n")
print("ok", out, "-", len(data["enemies"]["hp_anchors"]), "repères de PV,", len(skills), "compétences,", len(weapons), "armes, hache", len(wood), "niveaux, pierre débloquée au niveau", data["axe"]["stone_unlock"])
