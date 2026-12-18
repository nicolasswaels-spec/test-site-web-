"""Lit le classeur de l'aventure (equilibrage/aventure_zone_zero.xlsx) et écrit
game/scripts/adventure_data.gd, que le jeu utilise à la place de valeurs en dur.
Usage : python3 xlsx_to_adventure.py <classeur.xlsx> <adventure_data.gd>

Relit :
  - toutes les lignes dont la colonne E contient une clé (« player.max_hp »...) : valeur en colonne B ;
  - les tableaux repérés par « table:nom » en colonne L (en-tête sur la même ligne, données dessous
    jusqu'à la première ligne vide)."""
import re
import sys
from openpyxl import load_workbook

src, out = sys.argv[1], sys.argv[2]


def _values_workbook(path):
    """Classeur en valeurs : les formules (courbes d'expérience...) sont lues par leur résultat.
    Fichier enregistré par Excel/LibreOffice : résultats déjà présents. Fichier tout juste généré
    (openpyxl, sans résultats) : recalcul par LibreOffice en mode sans interface."""
    wf = load_workbook(path, data_only=False)
    wv = load_workbook(path, data_only=True)
    missing = any(isinstance(c.value, str) and c.value.startswith("=") and wv[ws.title][c.coordinate].value is None
                  for ws in wf.worksheets for row in ws.iter_rows() for c in row)
    if not missing:
        return wv
    import os, shutil, subprocess, tempfile
    exe = shutil.which("soffice") or shutil.which("libreoffice")
    if not exe:
        raise SystemExit("Le classeur contient des formules sans résultat enregistré : ouvre-le et enregistre-le "
                         "dans Excel/LibreOffice (ou installe LibreOffice pour le recalcul automatique).")
    tmp = tempfile.mkdtemp()
    subprocess.run([exe, "--headless", "--calc", "--convert-to", "xlsx", "--outdir", tmp, path],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=300)
    res = load_workbook(os.path.join(tmp, os.path.basename(path)), data_only=True)
    shutil.rmtree(tmp, ignore_errors=True)
    return res


wb = _values_workbook(src)
KEY_RE = re.compile(r"^[a-z_][a-z0-9_]*(\.[a-z0-9_]+)+$")

V = {}
tables = {}
for ws in wb.worksheets:
    for r in range(1, ws.max_row + 1):
        k = ws.cell(r, 5).value
        if isinstance(k, str) and KEY_RE.match(k.strip()):
            v = ws.cell(r, 2).value
            if v is None:
                raise SystemExit(f"{ws.title}!B{r} ({k}) : valeur manquante")
            V[k.strip()] = v
        for tc in (12, 40):   # colonne 40 : tableaux larges (plus de 11 colonnes, ex. npc_quests)
            t = ws.cell(r, tc).value
            if isinstance(t, str) and t.startswith("table:"):
                rows = []
                rr = r + 1
                while ws.cell(rr, 1).value not in (None, ""):
                    rows.append([ws.cell(rr, c).value for c in range(1, 12 if tc == 12 else 40)])
                    rr += 1
                tables[t[6:]] = rows


def need(name):
    if name not in tables or not tables[name]:
        raise SystemExit(f"tableau « {name} » introuvable ou vide")
    return tables[name]


def num(v, where):
    if isinstance(v, bool) or not isinstance(v, (int, float)):
        raise SystemExit(f"{where} : nombre attendu, trouvé {v!r}")
    return float(v)


# niveaux du Ronceux
levels = []
for row in need("bramble_levels"):
    lv = int(num(row[0], "Monstres, niveau"))
    levels.append({"level": lv, "hp": num(row[1], f"Ronceux niv {lv} PV"), "dmg": num(row[2], f"Ronceux niv {lv} × dégâts"),
                   "speed": num(row[3], f"Ronceux niv {lv} × vitesse"), "scale": num(row[4], f"Ronceux niv {lv} × taille"),
                   "rep": int(num(row[5], f"Ronceux niv {lv} réputation"))})
if [l["level"] for l in levels] != list(range(1, len(levels) + 1)):
    raise SystemExit("Monstres : les niveaux du Ronceux doivent aller de 1 à N sans trou")

rep = [[str(r[0]).strip(), int(num(r[1], f"Réputation {r[0]}"))] for r in need("reputation")]
xp_levels = [int(num(r[1], f"Expérience niveau {r[0]}")) for r in need("xp_levels")]
job_xp_levels = [int(round(num(r[1], f"Métiers, expérience niveau {r[0]}"))) for r in need("job_xp_levels")]
pet_xp_levels = [int(round(num(r[1], f"Animaux, expérience niveau {r[0]}"))) for r in need("pet_xp_levels")]

items = {}
name_to_id = {}
heal = V.get("items.potion_heal.heal", 10)
for r in need("items"):
    ident = str(r[4]).strip()
    items[ident] = {"name": str(r[0]).strip(), "desc": str(r[1] or "").replace("{soin}", "%g" % heal)
                    .replace("{grand_soin}", "%g" % V.get("items.potion_big.heal", 30)), "how": str(r[2] or "")}
    for n_ in range(1, 7):
        items[ident]["desc"] = items[ident]["desc"].replace("{reset%d}" % n_, "%g" % V.get("items.potion_reset%d.max_level" % n_, 0))
    for k_ in ("net_basic", "net_fine"):
        for a_ in ("moss", "fawn", "bramble", "bunny", "owl"):
            items[ident]["desc"] = items[ident]["desc"].replace("{%s_%s}" % (k_, a_), "%d %%" % round(100 * V.get("nets.%s.%s" % (k_, a_), 0)))
    name_to_id[str(r[0]).strip().upper()] = ident


def item_id(n, where):
    k = str(n).strip().upper()
    if k not in name_to_id:
        raise SystemExit(f"{where} : « {n} » n'est pas dans le tableau des ressources")
    return name_to_id[k]


recipes = []
for r in need("recipes"):
    res = item_id(r[0], "Recette")
    cost = {}
    for c in (1, 3):
        if r[c] not in (None, ""):
            cost[item_id(r[c], f"Recette {r[0]}")] = int(num(r[c + 1], f"Recette {r[0]} quantité"))
    if len(r) > 10 and r[10] not in (None, ""):   # équipement fourni (×1), consommé à la fabrication
        cost[item_id(r[10], f"Recette {r[0]} équipement")] = 1
    out_n = int(num(r[5], f"Recette {r[0]} quantité produite")) if r[5] not in (None, "") else 1
    rec = {"id": res, "cost": cost, "qty": out_n}
    if r[6] not in (None, ""):
        rec["unlock"] = res    # débloquée par la quête (Settings.unlocks)
    if r[7] not in (None, ""):   # recette de métier (jobs.gd)
        jn = {"herboriste": "herb", "bricoleur": "craft", "récolte": "harvest", "ami des animaux": "pet"}.get(str(r[7]).strip().lower())
        if jn is None:
            raise SystemExit(f"Recette {r[0]} : métier inconnu « {r[7]} » (herboriste, bricoleur)")
        rec["job"] = jn
        rec["job_lv"] = int(num(r[8], f"Recette {r[0]} niveau du métier")) if r[8] not in (None, "") else 1
        rec["job_xp"] = int(num(r[9], f"Recette {r[0]} XP du métier")) if r[9] not in (None, "") else 1
    recipes.append(rec)

pets = {}
for r in need("pets"):
    pid = str(r[0]).strip()
    w = f"Animaux, {r[1]}"
    pets[pid] = {"name": str(r[1]).strip(), "item": item_id(r[2], w), "time": num(r[3], w), "rare": item_id(r[4], w),
                 "rare_chance": num(r[5], w), "speed": num(r[6], w), "pen_bonus": num(r[7], w),
                 "pen_lv": int(num(r[8], w)), "xp_res": int(num(r[9], w)), "xp_cap": int(num(r[10], w)),
                 "ref_lv": int(num(r[11], w)), "stat": str(r[12] or "").strip(), "per_lv": num(r[13] or 0, w)}

shop = {}
if "shop" in tables:   # ancien classeur : tableau séparé (onglet Marchand)
    for r in need("shop"):
        shop[item_id(r[0], "Marchand")] = {"value": int(num(r[1], f"Marchand, {r[0]}")), "lv": int(num(r[2], f"Marchand, {r[0]}"))}
else:   # colonnes F (valeur) et G (achat dès le niveau) du tableau des ressources
    _sh = [(item_id(r[0], "Marchand"), int(num(r[5], f"Marchand, valeur de {r[0]}")), int(num(r[6], f"Marchand, niveau de {r[0]}")))
           for r in need("items") if r[5] not in (None, "")]
    for _iid, _v, _lv in sorted(_sh, key=lambda e: e[2]):
        shop[_iid] = {"value": _v, "lv": _lv}

job_harvest = []
_jh_rows = need("job_harvest") if "job_harvest" in tables else \
    [[r[2], r[9], r[10], r[11], r[12]] for r in need("harvest") if len(r) > 9 and r[9] not in (None, "")]   # tableau large (onglet Métiers)
for r in _jh_rows:
    _jr = {"item": item_id(r[0], "Métiers, récolte"), "lv": int(num(r[1], f"Métiers, récolte {r[0]}")),
           "xp": int(round(num(r[2], f"Métiers, XP de {r[0]}")))}
    if r[3] not in (None, ""):
        _jr["rare"] = item_id(r[3], f"Métiers, rare de {r[0]}")
        _jr["rare_chance"] = num(r[4], f"Métiers, chance rare de {r[0]}")
        items[_jr["rare"]]["harvest"] = True
        items[_jr["rare"]]["rare"] = True
    job_harvest.append(_jr)
if "pet_caress" in tables:   # tableau unique des caresses (onglet Métiers)
    tables["pet_harvest"] = [[r[0], r[1], r[5], r[6], r[7], r[8]] for r in need("pet_caress")]
    tables["job_pet"] = [[r[2], r[0], r[3], r[4]] for r in need("pet_caress")]
pet_harvest = {}
for r in need("pet_harvest"):
    _pid = str(r[0]).strip()
    pet_harvest[_pid] = {"item1": item_id(r[2], f"Caresse {r[1]}"), "chance1": num(r[3], f"Caresse {r[1]} chance 1"),
                         "item2": item_id(r[4], f"Caresse {r[1]}") if r[4] not in (None, "") else "",
                         "chance2": num(r[5], f"Caresse {r[1]} chance 2") if r[4] not in (None, "") else 0.0}
job_pet = [{"name": str(r[0]).strip(), "id": str(r[1]).strip(), "from": int(num(r[2], f"Métiers, {r[0]}")),
            "xp": int(round(num(r[3], f"Métiers, XP caresse {r[0]}")))} for r in need("job_pet")]

def _rewards(txt, q):
    out = []
    for part in str(txt or "").split(","):
        part = part.strip()
        if not part:
            continue
        name, _, n = part.replace("x", "×").rpartition("×") if "×" in part.replace("x", "×") else (part, "", "1")
        out.append([item_id(name.strip(), f"Quête {q} récompense"), int(n.strip() or 1)])
    return out


side_quests = []
for r in need("side_quests"):
    side_quests.append({"id": str(r[0]).strip(), "name": str(r[1]).strip(), "desc": str(r[2] or "").strip(),
                        "goal": str(r[3] or "").strip(), "rep": int(num(r[4], f"Quête {r[0]} réputation")),
                        "xp": int(num(r[5], f"Quête {r[0]} expérience")),
                        "item": (item_id(r[6], f"Quête {r[0]}") if r[6] not in (None, "") and str(r[6]).strip() not in items else (str(r[6]).strip() if r[6] else "")),
                        "item_n": int(num(r[7], f"Quête {r[0]} quantité")) if r[7] not in (None, "") else 0,
                        "rewards": _rewards(r[8] if len(r) > 8 else None, r[0]),
                        "giver": (str(r[9]).strip() if len(r) > 9 and r[9] not in (None, "") else "sphère"),
                        "min_lv": (int(num(r[10], f"Quête {r[0]} niveau min.")) if len(r) > 10 and r[10] not in (None, "") else 0)})

NQ_TYPES = {"tuer": "kill", "apporter": "collect", "explorer": "explore", "zone2": "zone2", "sauvetage": "wolf"}
NQ_MONSTERS = ("bramble", "champignard", "wolf", "boar", "sylvan", "imp", "wraith")
npc_quests = []
for r in tables.get("npc_quests", []):
    qid = str(r[0]).strip()
    t = NQ_TYPES.get(str(r[9]).strip().lower())
    if t is None:
        raise SystemExit(f"Quête {qid} : type « {r[9]} » inconnu (tuer, apporter, explorer, zone2, sauvetage)")
    target = str(r[10] or "").strip()
    if t == "kill" and target not in NQ_MONSTERS:
        raise SystemExit(f"Quête {qid} : monstre « {target} » inconnu ({', '.join(NQ_MONSTERS)})")
    if t == "collect":
        target = item_id(target, f"Quête {qid} cible")
    npc_quests.append({"id": qid, "name": str(r[1]).strip(), "npc": str(r[2]).strip(), "model": str(r[3]).strip(),
                       "color": str(r[4] or "#FFFFFF").strip(), "x": num(r[5], f"Quête {qid} x"), "z": num(r[6], f"Quête {qid} z"),
                       "place": str(r[7] or "").strip(), "rank": str(r[8] or "").strip(), "type": t, "target": target,
                       "variant": int(num(r[11], f"Quête {qid} variante")) if r[11] not in (None, "") else 0,
                       "qty": int(num(r[12], f"Quête {qid} quantité")) if r[12] not in (None, "") else 1,
                       "spot_x": num(r[13], f"Quête {qid} lieu x") if r[13] not in (None, "") else 0.0,
                       "spot_z": num(r[14], f"Quête {qid} lieu z") if r[14] not in (None, "") else 0.0,
                       "spot_name": str(r[15] or "").strip(), "rep": int(num(r[16], f"Quête {qid} réputation")),
                       "xp": int(num(r[17], f"Quête {qid} expérience")), "rewards": _rewards(r[18], qid),
                       "desc": str(r[19] or "").strip(), "goal": str(r[20] or "").strip(),
                       "say_intro": str(r[21] or "").strip(), "say_accept": str(r[22] or "").strip(),
                       "say_wait": str(r[23] or "").strip(), "say_ready": str(r[24] or "").strip(),
                       "say_done": str(r[25] or "").strip(), "spot_text": str(r[26] or "").strip(),
                       "item": "", "item_n": 0, "giver": "npc",
                       "prereq": [x.strip() for x in str(r[27] or "").split(",") if x.strip()] if len(r) > 27 else []})

_qids = {q["id"] for q in npc_quests} | {str(r[0]).strip() for r in need("side_quests")}
for q in npc_quests:
    for x in q["prereq"]:
        if x not in _qids:
            raise SystemExit(f"Quête {q['id']} : prérequis « {x} » inconnu")

donations = {}
for r in need("donations"):
    donations[item_id(r[0], "Don")] = int(num(r[1], f"Don {r[0]}"))
rankups = {}
rank_rewards = {}
for r in need("rankups"):
    cost = {}
    for c in (1, 3, 5):
        if r[c] not in (None, ""):
            cost[item_id(r[c], f"Passage {r[0]}")] = int(num(r[c + 1], f"Passage {r[0]} quantité"))
    rankups[str(r[0]).strip()] = cost
    rank_rewards[str(r[0]).strip()] = {"level_cap": int(num(r[7], "niveau max")) if r[7] not in (None, "") else 0,
                                        "upgrade_tier": int(num(r[8], "palier")) if r[8] not in (None, "") else 0}
stats = [{"id": str(r[0]).strip(), "name": str(r[1]).strip(), "element": str(r[2]).strip(), "desc": str(r[3] or ""),
          "value": num(r[4], f"Caractéristique {r[0]}")} for r in need("stats")]
stat_costs = {}
for r in need("stat_costs"):
    stat_costs.setdefault(str(r[0]).strip(), []).append([int(num(r[1], "palier")), int(num(r[2], "coût"))])
upgrades = []
for r in need("weapon_upgrades"):
    cost = {}
    for c in (7, 9):
        if r[c] not in (None, ""):
            cost[item_id(r[c], f"Amélioration {r[1]}")] = int(num(r[c + 1], f"Amélioration {r[1]} quantité"))
    upgrades.append({"id": str(r[0]).strip(), "name": str(r[1]).strip(), "level": int(num(r[2], "niveau")), "value": num(r[3], "effet"),
                     "unit": str(r[4] or ""), "rank": str(r[5] or "").strip(), "quest": str(r[6] or "").strip(), "cost": cost})
for r in need("rifle_upgrades"):   # fusil d'assaut (sphère de la braise) : mêmes règles, branches r_*
    cost = {}
    for c in (7, 9):
        if r[c] not in (None, ""):
            cost[item_id(r[c], f"Amélioration fusil {r[1]}")] = int(num(r[c + 1], f"Amélioration fusil {r[1]} quantité"))
    upgrades.append({"id": str(r[0]).strip(), "name": str(r[1]).strip(), "level": int(num(r[2], "niveau")), "value": num(r[3], "effet"),
                     "unit": str(r[4] or ""), "rank": str(r[5] or "").strip(), "quest": str(r[6] or "").strip(), "cost": cost, "weapon": "rifle"})
for r in need("shock_upgrades"):   # onde de choc (sphère des échos) : branches s_*, seul le rang compte
    cost = {}
    for c in (7, 9):
        if r[c] not in (None, ""):
            cost[item_id(r[c], f"Amélioration onde {r[1]}")] = int(num(r[c + 1], f"Amélioration onde {r[1]} quantité"))
    upgrades.append({"id": str(r[0]).strip(), "name": str(r[1]).strip(), "level": int(num(r[2], "niveau")), "value": num(r[3], "effet"),
                     "unit": str(r[4] or ""), "rank": str(r[5] or "").strip(), "quest": str(r[6] or "").strip(), "cost": cost, "weapon": "shock"})
shock_craft = {}
for r in need("shock_craft"):
    shock_craft[item_id(r[0], "Création de l'onde de choc")] = int(num(r[1], "Création de l'onde quantité"))
rifle_craft = {}
for r in need("rifle_craft"):
    rifle_craft[item_id(r[0], "Création du fusil")] = int(num(r[1], "Création du fusil quantité"))
loot = {}
for r in need("loot"):
    _iid = item_id(r[1], f"Butin {r[0]}")
    items[_iid]["loot"] = True
    items[_iid]["rare"] = str(r[5]).strip() == "rare"
    mid = str(r[6]).strip()
    loot.setdefault(mid, []).append({"item": item_id(r[1], f"Butin {r[0]}"), "chance": num(r[2], f"Butin {r[1]} chance"),
                                     "min": int(num(r[3], "min")), "max": int(num(r[4], "max")), "rare": str(r[5]).strip() == "rare"})
harvest = []
for r in need("harvest"):
    hid = str(r[0]).strip()
    res = item_id(r[2], f"Récolte {r[1]}")
    items[res]["harvest"] = True
    harvest.append({"id": hid, "name": str(r[1]).strip(), "item": res, "chance": num(r[3], f"Récolte {r[1]} chance"),
                    "drop": num(r[4], f"Récolte {r[1]} taux"), "regrow": num(r[5], f"Récolte {r[1]} repousse"),
                    "where": str(r[6] or ""), "family": str(r[7] or "").strip(), "zone": str(r[8] or "").strip()})
zones = []
for r in need("zones"):
    pts = []
    if r[2] in (None, "") and r[6] not in (None, ""):
        import math
        cx, cz, rad = num(r[3], "centre x"), num(r[4], "centre z"), num(r[6], "rayon du cercle")
        pts = [[round(cx + rad * math.cos(2 * math.pi * i / 48), 1), round(cz + rad * math.sin(2 * math.pi * i / 48), 1)] for i in range(48)]
    for part in str(r[2] or "").split(";"):
        part = part.strip()
        if part:
            x, z = part.split(",")
            pts.append([float(x), float(z)])
    if len(pts) < 3:
        raise SystemExit(f"Zone {r[0]} : au moins 3 points")
    zones.append({"id": str(r[0]).strip(), "name": str(r[1]).strip(), "points": pts,
                  "peak": [num(r[3], "sommet x"), num(r[4], "sommet z")], "peak_r": num(r[5], "rayon du sommet")})
champi_levels = []
for row in need("champi_levels"):
    lv = int(num(row[0], "Champignard niveau"))
    champi_levels.append({"level": lv, "hp": num(row[1], f"Champignard niv {lv} PV"), "dmg": num(row[2], "× dégâts"),
                          "speed": num(row[3], "× vitesse"), "size": num(row[4], "taille"),
                          "rep": int(num(row[5], "réputation"))})
equip_stats = [{"id": str(r[0]).strip(), "name": str(r[1]).strip(), "unit": str(r[2]).strip(), "desc": str(r[3] or "")} for r in need("equip_stats")]
equip_sets = [{"id": str(r[0]).strip(), "name": str(r[1]).strip(), "stat1": str(r[2]).strip(), "per1": num(r[3], "par point"),
               "stat2": str(r[4]).strip(), "per2": num(r[5], "par point"), "goal": str(r[6]).strip(), "goal_name": str(r[7] or "")} for r in need("equip_sets")]
equipment = {}
for r in need("equipment"):
    eid = str(r[0]).strip()
    if eid not in items:
        raise SystemExit(f"Équipement {eid} : absent du tableau des ressources")
    items[eid]["equip"] = True
    equipment[eid] = {"name": str(r[1]).strip(), "set": str(r[2]).strip(), "slot": str(r[3]).strip(),
                      "stat1": str(r[4] or "").strip(), "stat2": str(r[5] or "").strip(), "desc": str(r[7] or ""),
                      "req": int(num(r[6], f"Équipement {eid} niveau requis")) if r[6] not in (None, "") else 1, "levels": []}
for r in need("equip_levels"):
    eid = str(r[0]).strip()
    if eid not in equipment:
        raise SystemExit(f"Niveau d'équipement : objet {eid} inconnu")
    equipment[eid]["levels"].append({"v1": num(r[2], "carac 1"), "v2": num(r[3] or 0, "carac 2"), "next": int(num(r[4] or 0, "objectif"))})
zone_spawns = []
for r in need("zone_spawns"):
    zone_spawns.append({"zone": str(r[0]).strip(), "monster": str(r[1]).strip(), "chance": num(r[2], "chance"),
                        "min": int(num(r[3], "groupe min")), "max": int(num(r[4], "groupe max")),
                        "lv_min": int(num(r[5], "niveau min")), "lv_max": int(num(r[6], "niveau max"))})
beast_levels = {}
for mid in ["wolf", "boar", "lavaslime", "limule", "charred", "magmadrake", "sylvan", "imp", "wraith"]:
    beast_levels[mid] = [{"level": int(num(row[0], mid)), "hp": num(row[1], "PV"), "dmg": num(row[2], "dégâts"), "speed": num(row[3], "vitesse"),
                          "size": num(row[4], "taille"), "rep": int(num(row[5], "rep"))} for row in need(mid + "_levels")]
chests = []
for r in need("chests"):
    chests.append({"id": str(r[6]).strip(), "name": str(r[0]).strip(), "chance": num(r[1], f"Coffre {r[0]} chance"),
                   "xp": int(num(r[2], f"Coffre {r[0]} expérience")), "item": item_id(r[3], f"Coffre {r[0]}"),
                   "min": int(num(r[4], "min")), "max": int(num(r[5], "max"))})
if abs(sum(c["chance"] for c in chests) - 1.0) > 0.001:
    raise SystemExit("Coffres : la somme des chances doit faire 100 %")
challenges = []
for r in need("challenges"):
    cid = str(r[0]).strip()
    cat = str(r[2]).strip()
    if cat not in ("permanent", "hebdo"):
        raise SystemExit(f"Défi {cid} : catégorie « permanent » ou « hebdo » attendue, trouvé {cat!r}")
    if not challenges or challenges[-1]["id"] != cid:
        challenges.append({"id": cid, "name": str(r[1]).strip(), "cat": cat, "type": str(r[3]).strip(), "tiers": []})
    ch = challenges[-1]
    if int(num(r[4], f"Défi {cid} étape")) != len(ch["tiers"]) + 1:
        raise SystemExit(f"Défi {cid} : les étapes doivent se suivre (1, 2, 3...)")
    ch["tiers"].append({"goal": int(num(r[5], f"Défi {cid} objectif")), "rep": int(num(r[6], f"Défi {cid} réputation")),
                        "xp": int(num(r[7], f"Défi {cid} expérience")), "desc": str(r[8] or "").replace("{n}", "%d")})

ammo = []
for r in need("ammo"):
    ammo.append({"id": str(r[4]).strip(), "name": str(r[0]).strip(), "bonus": num(r[1], f"Munition {r[0]}"),
                 "item": item_id(r[2], f"Munition {r[0]}") if r[2] not in (None, "") else "", "desc": str(r[3] or ""),
                 "upgrade": str(r[5] or "").strip(), "vs": str(r[6] or "").strip(),
                 "vs_mult": num(r[7], f"Munition {r[0]} multiplicateur") if r[7] not in (None, "") else 1.0})


def gd(v, ind=0):
    p = "\t" * ind
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(float(v)) if isinstance(v, float) else str(v)
    if isinstance(v, str):
        return '"' + v.replace("\\", "\\\\").replace('"', '\\"') + '"'
    if isinstance(v, list):
        if not v:
            return "[]"
        return "[\n" + "".join(p + "\t" + gd(x, ind + 1) + ",\n" for x in v) + p + "]"
    if isinstance(v, dict):
        if not v:
            return "{}"
        return "{\n" + "".join(p + "\t" + gd(k) + ": " + gd(x, ind + 1) + ",\n" for k, x in v.items()) + p + "}"
    raise TypeError(v)


# nombres : toujours en flottant (sauf entiers « de comptage » laissés tels quels par Godot via int())
Vf = {k: (float(v) if isinstance(v, (int, float)) and not isinstance(v, bool) else v) for k, v in V.items()}
txt = ["extends RefCounted",
       "## FICHIER GÉNÉRÉ par game/tools/xlsx_to_adventure.py depuis equilibrage/aventure_zone_zero.xlsx.",
       "## Ne pas modifier à la main : modifier le classeur puis relancer le script.",
       "",
       "## Paramètres (onglets Personnage, Armes, Monstres, Créatures pacifiques, Quêtes, Créations).",
       "const V := " + gd(Vf),
       "",
       "## Ronceux : un élément par niveau (1 à N).",
       "const BRAMBLE_LEVELS := " + gd(levels),
       "const BRAMBLE_MAX_LEVEL := %d" % len(levels),
       "",
       "## Expérience pour passer au niveau suivant (index 0 = du niveau 1 au 2).",
       "const XP_LEVELS := " + gd(xp_levels),
       "const JOB_XP_LEVELS := " + gd(job_xp_levels),
       "const PET_XP_LEVELS := " + gd(pet_xp_levels),
       "",
       "## Rangs de réputation : [nom, réputation requise].",
       "const REPUTATION := " + gd(rep),
       "",
       "## Ressources et objets : nom et description affichés.",
       "const ITEMS := " + gd(items),
       "",
       "## Offrande : réputation par objet donné.",
       "const DONATIONS := " + gd(donations),
       "",
       "## Offrande : passage au rang (nom du rang atteint -> coût).",
       "## Quêtes des habitants (PNJ) : onglet Quêtes, tableau npc_quests (npc_quests.gd).",
       "const NPC_QUESTS := " + gd(npc_quests),
       "",
       "const RANKUPS := " + gd(rankups),
       "",
       "## Butin des monstres : identifiant -> [{item, chance, min, max, rare}].",
       "const LOOT := " + gd(loot),
       "",
       "## Récompenses des passages de rang : rang -> {level_cap, upgrade_tier}.",
       "const RANK_REWARDS := " + gd(rank_rewards),
       "",
       "## Caractéristiques (éléments) et coût des paliers : id -> [[à partir de, points par palier]...].",
       "const STATS := " + gd(stats),
       "const STAT_COSTS := " + gd(stat_costs),
       "",
       "## Améliorations du pistolet usé (une entrée par niveau).",
       "const WEAPON_UPGRADES := " + gd(upgrades),
       "",
       "## Création du fusil d'assaut (sphère de la braise, zone 2) : objet -> quantité.",
       "const RIFLE_CRAFT := " + gd(rifle_craft),
       "const SHOCK_CRAFT := " + gd(shock_craft),
       "",
       "## Récolte : éléments de la forêt (chance par zone, taux d'obtention, repousse).",
       "const HARVEST := " + gd(harvest),
       "",
       "## Zones de la carte : contour (x, z), sommet (niveau max des monstres de la zone).",
       "const ZONES := " + gd(zones),
       "",
       "## Champignard : un élément par niveau (1 à 20).",
       "const CHAMPI_LEVELS := " + gd(champi_levels),
       "",
       "## Équipements : caractéristiques, panoplies (bonus par point de panoplie), objets (niveaux 1 à 5).",
       "const EQUIP_STATS := " + gd(equip_stats),
       "const EQUIP_SETS := " + gd(equip_sets),
       "const EQUIPMENT := " + gd(equipment),
       "",
       "## Apparitions par zone : monstre, chance d'un groupe par morceau, taille, niveaux.",
       "const ZONE_SPAWNS := " + gd(zone_spawns),
       "## Loup-garou et sanglier-racine : niveaux 1 à 40.",
       "const BEAST_LEVELS := " + gd(beast_levels),
       "",
       "## Coffres de la forêt : raretés (chance, expérience, contenu).",
       "const CHESTS := " + gd(chests),
       "",
       "## Quêtes secondaires de la sphère (onglet QUÊTES).",
       "const SIDE_QUESTS := " + gd(side_quests),
       "",
       "## Défis de la sphère.",
       "const CHALLENGES := " + gd(challenges),
       "",
       "## Munitions (roue de sélection), dans l'ordre des emplacements.",
       "const AMMO := " + gd(ammo),
       "",
       "## Métiers (jobs.gd) : déblocage des récoltes, tranches de niveaux des animaux.",
       "const JOB_HARVEST := " + gd(job_harvest),
       "const JOB_PET := " + gd(job_pet),
       "const PET_HARVEST := " + gd(pet_harvest),
       "const PETS := " + gd(pets),
       "const SHOP := " + gd(shop),
       "",
       "## Recettes de la sphère (qty : exemplaires produits par fabrication).",
       "const RECIPES := " + gd(recipes),
       ""]
open(out, "w", encoding="utf-8").write("\n".join(txt))
print(f"écrit : {out} ({len(V)} paramètres, {len(levels)} niveaux, {len(rep)} rangs, {len(items)} objets, {len(recipes)} recettes)")
