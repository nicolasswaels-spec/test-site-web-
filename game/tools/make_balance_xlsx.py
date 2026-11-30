"""ANCIEN générateur : le classeur de référence est maintenant equilibrage/equilibrage_zone_zero.xlsx
(modifié par le joueur) ; le jeu le lit via tools/xlsx_to_balance.py. Ce script ne sert plus qu'à
recréer la mise en page de départ (valeurs anciennes).
Génère le classeur d'équilibrage (hache, personnage, armes) à partir des valeurs du jeu.
Usage : python3 make_balance_xlsx.py <sortie.xlsx>
Les valeurs reprennent scripts/upgrades.gd, player.gd, skills.gd (à garder synchronisés)."""
import re
import sys
from openpyxl import Workbook
from openpyxl.comments import Comment
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
from openpyxl.utils import get_column_letter
from openpyxl.worksheet.datavalidation import DataValidation

OUT = sys.argv[1]
FONT = "Arial"
BLUE = Font(name=FONT, color="0000FF")
BLACK = Font(name=FONT, color="000000")
GREEN = Font(name=FONT, color="008000")
BOLD = Font(name=FONT, bold=True)
TITLE = Font(name=FONT, bold=True, size=14)
HEAD = Font(name=FONT, bold=True, color="FFFFFF")
HEAD_FILL = PatternFill("solid", fgColor="3B2F63")
SUB_FILL = PatternFill("solid", fgColor="E8E4F4")
YELLOW = PatternFill("solid", fgColor="FFFF00")
THIN = Side(style="thin", color="BBBBBB")
BOX = Border(left=THIN, right=THIN, top=THIN, bottom=THIN)
WRAP = Alignment(wrap_text=True, vertical="top")
CENTER = Alignment(horizontal="center", vertical="center", wrap_text=True)

wb = Workbook()


def header(ws, row, labels, col=1):
    for i, t in enumerate(labels):
        c = ws.cell(row=row, column=col + i, value=t)
        c.font = HEAD
        c.fill = HEAD_FILL
        c.alignment = CENTER
        c.border = BOX


def put(ws, row, col, value, font=BLACK, fmt=None, fill=None):
    c = ws.cell(row=row, column=col, value=value)
    c.font = font
    c.border = BOX
    if fmt:
        c.number_format = fmt
    if fill:
        c.fill = fill
    return c


def widths(ws, ws_widths):
    for i, w in enumerate(ws_widths, 1):
        ws.column_dimensions[get_column_letter(i)].width = w


# ======================================================================== Lisez-moi
ws = wb.active
ws.title = "Lisez-moi"
widths(ws, [110])
lines = [
    ("Zone Zéro : classeur d'équilibrage", TITLE),
    ("", BLACK),
    ("Légende des couleurs", BOLD),
    ("Texte BLEU : valeur saisie (à modifier librement). Ce sont ces cellules que Claude relit pour mettre le jeu à jour.", BLUE),
    ("Texte NOIR : formule calculée à partir des valeurs bleues (ne pas modifier).", BLACK),
    ("Fond JAUNE : cellules de sélection du comparateur d'armes (arme, variante de Dieu, niveaux).", BLACK),
    ("", BLACK),
    ("Onglets", BOLD),
    ("Hache : coût de chaque amélioration (bois et pierre), bois / pierre gagnés par coup, par arbre / rocher, avec ou sans cibles.", BLACK),
    ("Personnage : caractéristiques de base et les 27 compétences (condition de déblocage, effet).", BLACK),
    ("Armes : comparateur (3 armes côte à côte) : choisis l'arme, les niveaux de chaque branche, et lis dégâts, DPS et coût total.", BLACK),
    ("Données armes : caractéristiques de base et, pour chaque branche et chaque niveau, l'effet et le coût. C'est ici qu'on modifie l'équilibrage des armes.", BLACK),
    ("", BLACK),
    ("Conventions", BOLD),
    ("Pourcentages saisis en fraction affichée en % (ex. 0,05 = 5 %). Coût d'une ligne de niveau = prix pour PASSER à ce niveau (le niveau 0 ne coûte rien).", BLACK),
    ("Pour renvoyer des changements : modifie les cellules bleues et renvoie le fichier tel quel.", BLACK),
    ("Valeurs reprises du jeu le jour de la génération (scripts/upgrades.gd, player.gd, skills.gd).", BLACK),
]
for i, (t, f) in enumerate(lines, 1):
    c = ws.cell(row=i, column=1, value=t)
    c.font = f
    c.alignment = Alignment(wrap_text=True)

# ======================================================================== Hache
AXE_COSTS = [120, 350, 500, 1000, 3000, 5000, 12000]
AXE_MULT = [1, 2, 2, 4, 4, 8, 16, 32]
AXE_TARGET = [0.0, 0.0, 0.5, 0.5, 1.0, 1.0, 1.0, 2.0]
NOTES = ["Départ : 1 par coup, 10 à la fin, pas de cibles", "×2", "Débloque les cibles (+50 %)", "×2",
         "×2 et cibles +100 %", "Cibles +100 % · DÉBLOQUE LA PIERRE (branche bois)", "×2", "×2 et cibles +200 %"]
NOTES = ["Départ : 1 par coup, 10 à la fin, pas de cibles", "×2", "Débloque les cibles (+50 %)", "×2",
         "Cibles +100 % · DÉBLOQUE LA PIERRE (branche bois)", "×2", "×2", "×2 et cibles +200 %"]

ws = wb.create_sheet("Hache")
widths(ws, [30, 10, 14, 14, 15, 13, 40, 13, 14, 15, 16, 15, 16, 16])
ws["A1"] = "Hache : améliorations et récolte"
ws["A1"].font = TITLE
ws["A2"] = "Chaque cible touchée : +bonus sur ce coup, et +bonus (par cible touchée) sur le gain de fin. Bonus de compétences (Bûcheron, Abondance…) non inclus."
ws["A2"].font = Font(name=FONT, italic=True)

params = [
    ("Bois par coup (base)", 1, "tree.gd WOOD_PER_HIT"),
    ("Bois quand l'arbre tombe (base)", 10, "tree.gd WOOD_FELL"),
    ("Coups pour abattre un arbre", 8, "PV arbre 200 / dégâts de hache 25"),
    ("Cibles par arbre / rocher", 3, "harvest.gd SPOT_COUNT"),
    ("Pierre par coup (base)", 1, "rock.gd STONE_PER_HIT"),
    ("Pierre quand le rocher casse (base)", 10, "rock.gd STONE_BREAK"),
    ("Coups pour casser un rocher (moyen)", 10, "PV rocher 120 × taille (≈2) / 25"),
]
header(ws, 4, ["Paramètre", "Valeur", "Origine"], col=1)
for i, (lab, v, src) in enumerate(params):
    r = 5 + i
    put(ws, r, 1, lab)
    put(ws, r, 2, v, BLUE)
    put(ws, r, 3, src).font = Font(name=FONT, italic=True, color="666666")
P = {k: f"$B${5 + i}" for i, k in enumerate(["wph", "wfall", "whits", "tgt", "sph", "sfall", "shits"])}


def axe_table(top, title, unit, ph, fall, hits):
    ws.cell(row=top, column=1, value=title).font = BOLD
    cols = ["Niveau", f"Coût ({unit})", "Coût cumulé", "Multiplicateur", "Bonus par cible", "Effet",
            f"{unit.capitalize()} par coup", f"{unit.capitalize()} par coup sur cible",
            "Fin (sans cible)", f"Fin (toutes cibles)", "Par ressource (sans cible)", "Par ressource (toutes cibles)",
            "Ressources pour payer le niveau suivant"]
    header(ws, top + 1, cols)
    first = top + 2
    for lvl in range(8):
        r = first + lvl
        put(ws, r, 1, lvl, BLACK)
        put(ws, r, 2, 0 if lvl == 0 else AXE_COSTS[lvl - 1], BLUE, "#,##0")
        put(ws, r, 3, f"=SUM($B${first}:B{r})", BLACK, "#,##0")
        put(ws, r, 4, AXE_MULT[lvl], BLUE, '"×"0')
        put(ws, r, 5, AXE_TARGET[lvl], BLUE, "0%")
        put(ws, r, 6, NOTES[lvl] if unit == "bois" else NOTES[lvl].replace(" · DÉBLOQUE LA PIERRE (branche bois)", ""), BLUE).alignment = WRAP
        put(ws, r, 7, f"={ph}*D{r}", BLACK, "#,##0.0")
        put(ws, r, 8, f"=G{r}*(1+E{r})", BLACK, "#,##0.0")
        put(ws, r, 9, f"={fall}*D{r}", BLACK, "#,##0.0")
        put(ws, r, 10, f"={fall}*D{r}*(1+E{r}*{P['tgt']})", BLACK, "#,##0.0")
        put(ws, r, 11, f"=({hits}-1)*G{r}+I{r}", BLACK, "#,##0")
        put(ws, r, 12, f"=IF(E{r}>0,({hits}-1-{P['tgt']})*G{r}+{P['tgt']}*H{r}+J{r},K{r})", BLACK, "#,##0")
        if lvl < 7:
            put(ws, r, 13, f"=IFERROR(B{r + 1}/L{r},\"-\")", BLACK, "0.0")
        else:
            put(ws, r, 13, "max", BLACK)
    ws.cell(row=first + 8, column=1, value="La dernière colonne compte les arbres / rochers à récolter (toutes cibles touchées) pour se payer le niveau suivant.").font = Font(name=FONT, italic=True, color="666666")
    return first


axe_table(14, "Branche BOIS (payée en bois)", "bois", P["wph"], P["wfall"], P["whits"])
axe_table(26, "Branche PIERRE (payée en pierre)", "pierre", P["sph"], P["sfall"], P["shits"])
for r in range(15, 37):
    ws.row_dimensions[r].height = 30
ws.freeze_panes = "A5"

# ======================================================================== Personnage
src = open("scripts/skills.gd", encoding="utf-8").read()
stat_names = dict(re.findall(r'"(\w+)": "([^"]+)"', src[src.index("const STAT_NAMES"):src.index("static func new_stats")]))
skills = re.findall(r'"(\w\d)": \{"branch": "(\w+)", "pos": Vector2\([^)]*\), "parent": "(\w*)", "name": "([^"]+)",\s*"desc": "([^"]+)", "stat": "(\w+)", "need": (\d+)\}', src)
BR = {"farm": "RÉCOLTE", "attack": "ATTAQUE", "defense": "DÉFENSE"}
names = {s[0]: s[3] for s in skills}

ws = wb.create_sheet("Personnage")
widths(ws, [30, 12, 34, 18, 22, 60, 30, 12, 12])
ws["A1"] = "Personnage : caractéristiques et compétences"
ws["A1"].font = TITLE
header(ws, 3, ["Caractéristique", "Valeur", "Remarque"])
base = [("PV maximum", 100, "+20 avec la compétence D1"), ("Vies au départ", 5, "+1 avec la compétence D9"),
        ("Vitesse de marche (m/s)", 6.5, ""), ("Vitesse de course (m/s)", 10, ""), ("Impulsion de saut", 7.5, ""),
        ("Bois au départ", 0, ""), ("Pierre au départ", 0, ""), ("Bois et pierre transportables (max)", 100000, ""),
        ("Autres ressources transportables (max)", 9999, "pièces, nuages, os"),
        ("Jetons de compétence par vague terminée", 1, "3 après le titan de lave"),
        ("Bois gagné à chaque fin de manche", 50, ""), ("Bois gagné à la fin de la zone 1", 500, "pour chaque joueur")]
for i, (k, v, rem) in enumerate(base):
    r = 4 + i
    put(ws, r, 1, k)
    put(ws, r, 2, v, BLUE, "#,##0.##")
    put(ws, r, 3, rem)
top = 4 + len(base) + 2
ws.cell(row=top - 1, column=1, value="Compétences : 1 jeton chacune, la compétence parente doit être débloquée et la condition atteinte.").font = BOLD
header(ws, top, ["Nom", "Code", "Branche", "Parent", "Parent (nom)", "Effet", "Condition", "Seuil", "Coût (jetons)"])
for i, (code, br, parent, name, desc, stat, need) in enumerate(skills):
    r = top + 1 + i
    put(ws, r, 1, name, BOLD)
    put(ws, r, 2, code)
    put(ws, r, 3, BR[br])
    put(ws, r, 4, parent or "-")
    put(ws, r, 5, names.get(parent, "-"))
    put(ws, r, 6, desc, BLUE).alignment = WRAP
    put(ws, r, 7, stat_names.get(stat, stat))
    put(ws, r, 8, int(need), BLUE, "#,##0")
    put(ws, r, 9, 1, BLUE)
    ws.row_dimensions[r].height = 32
ws.freeze_panes = ws.cell(row=top + 1, column=2)

# ======================================================================== Données armes
RATE = [0, 3, 7, 12, 20, 30, 45, 65, 100]
DMG = [0, 3, 10, 20, 35, 55, 80, 120, 200]
MAGP = [12, 14, 14, 16, 16, 18, 20, 22, 26]
RCUT = [0, 0, 5, 5, 10, 12, 15, 25, 50]
PISTOL_COSTS = [{"wood": 20}, {"wood": 70}, {"wood": 150}, {"wood": 300}, {"wood": 500, "stone": 10},
                {"wood": 800, "stone": 50}, {"wood": 1200, "stone": 300}, {"wood": 2500, "stone": 600, "coins": 10}]
RIFLE_COSTS = [{"wood": 600}, {"wood": 1500}, {"wood": 1500, "stone": 100}, {"wood": 2000, "stone": 300},
               {"wood": 2800, "stone": 600}, {"wood": 4500, "stone": 800, "coins": 10},
               {"wood": 6000, "stone": 1000, "coins": 15, "big_bone": 1}, {"wood": 8000, "stone": 1200, "coins": 20, "big_bone": 1}]
CRYO_COSTS = [{"wood": 800, "stone": 400, "coins": 10}, {"wood": 1200, "stone": 700, "coins": 15},
              {"wood": 1700, "stone": 1000, "coins": 20}, {"wood": 2200, "stone": 1400, "coins": 25},
              {"wood": 2800, "stone": 1800, "coins": 30}, {"wood": 3500, "stone": 2300, "coins": 40},
              {"wood": 4300, "stone": 2900, "coins": 50}, {"wood": 5200, "stone": 3600, "coins": 60}]
SHOCK = {"damage": {"wood": [300, 450, 600, 800, 1000, 1300, 1600, 2000, 2500, 3000],
                    "stone": [100, 150, 200, 300, 400, 500, 650, 800, 1000, 1200],
                    "coins": [0, 0, 2, 4, 6, 8, 10, 14, 18, 25], "bone": [5, 5, 8, 10, 12, 15, 18, 22, 26, 30]},
         "cooldown": {"wood": [600, 1200, 2000, 3000], "stone": [300, 600, 1000, 1500], "coins": [5, 10, 20, 30], "bone": [10, 20, 30, 40]},
         "range": {"wood": [400, 700, 1100, 1600, 2200, 3000], "stone": [200, 350, 550, 800, 1100, 1500],
                   "coins": [2, 5, 8, 12, 16, 22], "bone": [6, 10, 14, 18, 24, 30]}}
SNIPER = {"wood": [400, 700, 1000, 1400, 1900, 2500, 3200, 4000], "stone": [150, 300, 450, 650, 900, 1200, 1500, 1900],
          "coins": [0, 2, 4, 6, 9, 12, 16, 22], "arrow_bone": [1, 2, 2, 3, 3, 4, 5, 6]}
ZEUS_COSTS = [{"magic_wood": 1}, {"magic_stone": 1}, {"magic_wood": 2}, {"magic_stone": 2},
              {"magic_cloud": 1, "magic_wood": 3, "magic_stone": 3}]
RES = ["wood", "stone", "coins", "bone", "arrow_bone", "big_bone", "magic_wood", "magic_stone", "magic_cloud"]
RES_FR = ["Bois", "Pierre", "Pièces", "Os", "Os en flèche", "Os imposant", "Bois magique", "Pierre magique", "Nuage magique"]


def sniper_cost(l):
    c = {k: SNIPER[k][l - 1] for k in SNIPER}
    if l == 8:
        c["big_bone"] = 1
    return c


def shock_cost(b, l):
    c = {k: SHOCK[b][k][l - 1] for k in SHOCK[b]}
    if l == len(SHOCK[b]["wood"]):
        c["big_bone"] = 1
    return c


# arme : base (dégâts, intervalle, chargeur, rechargement, cibles, munition, Dieu possible, fabrication)
HEADSHOT = {"Pistolet": 2, "Fusil d'assaut": 2, "Canon cryo": 1, "Onde de choc": 1, "Fusil de précision": 3, "Éclair de Zeus": 1}
WEAP = [
    ("Pistolet", 34, 0.2, 12, 1.2, 1, "illimitées", "Oui", {}),
    ("Fusil d'assaut", 21.6, 0.333, 27, 1.6, 1, "illimitées", "Oui", {}),
    ("Canon cryo", 84, 0.1, 0, 0, 1, "illimitées (rayon)", "Oui", {"wood": 1500, "stone": 800, "magic_wood": 5, "magic_stone": 3}),
    ("Onde de choc", 250, 4.0, 0, 0, 1, "1 os par tir", "Oui", {"wood": 2000, "stone": 1000, "bone": 30}),
    ("Fusil de précision", 175, 1.6, 0, 0, 1, "1 os par balle", "Oui", {"wood": 2000, "stone": 1000, "arrow_bone": 20}),
    ("Éclair de Zeus", 3000, 1.5, 0, 0, 7, "1 nuage magique par tir", "Non", {"magic_cloud": 5, "magic_wood": 3, "magic_stone": 3}),
]
# branches : (nom, type, [(niveau, v1, v2, coût)])
pistol_like = lambda costs, base_mag: [
    ("Cadence de tir", "cadence_%", [(l, RATE[l] / 100, None, costs[l - 1] if l else {}) for l in range(9)]),
    ("Dégâts par balle", "degats_%", [(l, DMG[l] / 100, None, costs[l - 1] if l else {}) for l in range(9)]),
    ("Chargeur et rechargement", "chargeur", [(l, int(base_mag * MAGP[l] / 12 + 0.5), RCUT[l] / 100, costs[l - 1] if l else {}) for l in range(9)]),
    ("Défense (arme en main)", "defense_%", [(l, 0.05 * l, None, costs[l - 1] if l else {}) for l in range(9)]),
]
BRANCHES = {
    "Pistolet": pistol_like(PISTOL_COSTS, 12),
    "Fusil d'assaut": pistol_like(RIFLE_COSTS, 27),
    "Canon cryo": [
        ("Ralentissement (à 10 statuts)", "ralent_%", [(l, 0.30 + 0.0125 * l, None, CRYO_COSTS[l - 1] if l else {}) for l in range(9)]),
        ("Dégâts", "degats_x", [(l, round(1 + (3200 / 840 - 1) / 8 * l, 4), None, CRYO_COSTS[l - 1] if l else {}) for l in range(9)]),
        ("Vulnérabilité (à 10 statuts)", "vuln_%", [(l, round(0.30 + 0.0875 * l, 4), None, CRYO_COSTS[l - 1] if l else {}) for l in range(9)]),
        ("Durée d'un statut de glace", "duree_s", [(l, 1 + 0.25 * l, None, CRYO_COSTS[l - 1] if l else {}) for l in range(9)]),
    ],
    "Onde de choc": [
        ("Dégâts", "degats_abs", [(l, 250 + 35 * l, None, shock_cost("damage", l) if l else {}) for l in range(11)]),
        ("Rechargement", "delai_s", [(l, 4 - 0.5 * l, None, shock_cost("cooldown", l) if l else {}) for l in range(5)]),
        ("Portée", "portee_m", [(l, 6 + l, None, shock_cost("range", l) if l else {}) for l in range(7)]),
    ],
    "Fusil de précision": [
        ("Réarmement", "delai_s", [(l, round(1.6 - 0.1 * l, 2), None, sniper_cost(l) if l else {}) for l in range(9)]),
        ("Dégâts de base", "degats_abs", [(l, 175 + 21.875 * l, None, sniper_cost(l) if l else {}) for l in range(9)]),
        ("Multiplicateur tir à la tête", "tete_x", [(l, 3 + 0.25 * l, None, sniper_cost(l) if l else {}) for l in range(9)]),
        ("Défense (arme en main)", "defense_%", [(l, 0.05 * l, None, sniper_cost(l) if l else {}) for l in range(9)]),
    ],
    "Éclair de Zeus": [
        ("Nombre de cibles", "cibles", [(l, v, None, ZEUS_COSTS[l - 1] if l else {}) for l, v in enumerate([7, 8, 10, 11, 13, 15])]),
        ("Dégâts par cible", "degats_abs", [(l, v, None, ZEUS_COSTS[l - 1] if l else {}) for l, v in enumerate([3000, 3500, 4200, 5200, 7000, 10000])]),
        ("Toucher divin (bonus de dégâts)", "boost_%", [(l, v, None, ZEUS_COSTS[l - 1] if l else {}) for l, v in enumerate([0, 0.15, 0.3, 0.5, 0.7, 1.0])]),
        ("Durée du toucher divin", "duree_s", [(l, v, None, ZEUS_COSTS[l - 1] if l else {}) for l, v in enumerate([2, 3, 4.5, 6, 8, 10])]),
    ],
}

wd = wb.create_sheet("Données armes")
wd["A1"] = "Données des armes (valeurs bleues modifiables)"
wd["A1"].font = TITLE
wd["A2"] = ("Types d'effet : cadence_% (bonus de cadence) · degats_% (bonus de dégâts) · degats_x (multiplicateur) · degats_abs (dégâts) · "
            "delai_s (secondes entre deux tirs) · chargeur (Valeur 1 = balles, Valeur 2 = réduction du rechargement) · defense_% · cibles · "
            "tete_x · ralent_% · vuln_% · duree_s · portee_m · boost_% (informatifs).")
wd["A2"].font = Font(name=FONT, italic=True)
wd["A2"].alignment = Alignment(wrap_text=True)
wd.merge_cells("A2:P2")
wd.row_dimensions[2].height = 45
bh = ["Arme", "Dégâts de base", "Intervalle de base (s)", "Chargeur de base (0 = aucun)", "Rechargement (s)", "Cibles par tir",
      "Munition", "Variante de Dieu possible", "Nb de branches"] + [f"Fabrication : {r}" for r in RES_FR] + ["Multiplicateur tir à la tête"]
header(wd, 4, bh)
BT0, BT1 = 5, 5 + len(WEAP) - 1
for i, (n, dmg, itv, mag, rel, tg, ammo, god, fab) in enumerate(WEAP):
    r = BT0 + i
    put(wd, r, 1, n, BOLD)
    put(wd, r, 2, dmg, BLUE, "#,##0.0")
    put(wd, r, 3, itv, BLUE, "0.000")
    put(wd, r, 4, mag, BLUE, "0")
    put(wd, r, 5, rel, BLUE, "0.0")
    put(wd, r, 6, tg, BLUE, "0")
    put(wd, r, 7, ammo, BLUE)
    put(wd, r, 8, god, BLUE)
    put(wd, r, 9, len(BRANCHES[n]), BLACK)
    for j, k in enumerate(RES):
        put(wd, r, 10 + j, fab.get(k, 0), BLUE, "#,##0")
    c = put(wd, r, 19, HEADSHOT[n], BLUE, '"×"0.0#')
    if n == "Fusil de précision":
        c.comment = Comment("Remplacé par la branche « Multiplicateur tir à la tête » selon son niveau.", "Claude")
BASE_RNG = f"'Données armes'!$A${BT0}:$A${BT1}"


def base_col(col_idx, weapon_ref):
    col = get_column_letter(col_idx)
    return f"INDEX('Données armes'!${col}${BT0}:${col}${BT1},MATCH({weapon_ref},{BASE_RNG},0))"


LT = BT1 + 4
lh = ["Clé", "Arme", "N° branche", "Branche", "Type", "Niveau", "Valeur 1", "Valeur 2"] + RES_FR + \
     ["× dégâts", "× intervalle", "Chargeur", "× rechargement", "Défense", "Cibles", "Effet (texte)", "× tête"]
wd.cell(row=LT - 1, column=1, value="Effets et coûts par niveau (coût = prix pour passer à ce niveau)").font = BOLD
header(wd, LT, lh)
r = LT + 1
for n, *_ in WEAP:
    for bi, (bname, btype, levels) in enumerate(BRANCHES[n], 1):
        for (lvl, v1, v2, cost) in levels:
            put(wd, r, 1, f'=B{r}&"|"&C{r}&"|"&F{r}', BLACK)
            put(wd, r, 2, n)
            put(wd, r, 3, bi)
            put(wd, r, 4, bname)
            put(wd, r, 5, btype, BLUE)
            put(wd, r, 6, lvl)
            pct = btype.endswith("%")
            put(wd, r, 7, v1, BLUE, "0.0%" if pct else "#,##0.###")
            put(wd, r, 8, v2 if v2 is not None else None, BLUE, "0%" if v2 is not None else None)
            for j, k in enumerate(RES):
                put(wd, r, 9 + j, cost.get(k, 0), BLUE, "#,##0;-#,##0;-")
            base_dmg = base_col(2, f"B{r}")
            base_itv = base_col(3, f"B{r}")
            put(wd, r, 18, f'=IF(E{r}="degats_%",1+G{r},IF(E{r}="degats_x",G{r},IF(E{r}="degats_abs",G{r}/{base_dmg},1)))', BLACK, "0.000")
            put(wd, r, 19, f'=IF(E{r}="cadence_%",1/(1+G{r}),IF(E{r}="delai_s",G{r}/{base_itv},1))', BLACK, "0.000")
            put(wd, r, 20, f'=IF(E{r}="chargeur",G{r},0)', BLACK, "0")
            put(wd, r, 21, f'=IF(E{r}="chargeur",1-H{r},1)', BLACK, "0.00")
            put(wd, r, 22, f'=IF(E{r}="defense_%",G{r},0)', BLACK, "0%")
            put(wd, r, 23, f'=IF(E{r}="cibles",G{r},0)', BLACK, "0")
            txt = (f'=IF(OR(E{r}="cadence_%",E{r}="degats_%",E{r}="defense_%",E{r}="ralent_%",E{r}="vuln_%",E{r}="boost_%"),"+"&ROUND(G{r}*100,1)&" %",'
                   f'IF(E{r}="chargeur",G{r}&" balles, rechargement -"&ROUND(H{r}*100,0)&" %",'
                   f'IF(OR(E{r}="delai_s",E{r}="duree_s"),ROUND(G{r},2)&" s",'
                   f'IF(E{r}="degats_abs",ROUND(G{r},1)&" dégâts",'
                   f'IF(OR(E{r}="degats_x",E{r}="tete_x"),"×"&ROUND(G{r},2),'
                   f'IF(E{r}="cibles",G{r}&" cibles",IF(E{r}="portee_m",G{r}&" m",G{r})))))))')
            put(wd, r, 24, txt, BLACK)
            put(wd, r, 25, f'=IF(E{r}="tete_x",G{r},0)', BLACK, "0.00")
            r += 1
LT1 = r - 1
widths(wd, [26, 18, 10, 30, 12, 8, 11, 10] + [9] * 9 + [10, 11, 10, 13, 9, 8, 34, 9])
wd.column_dimensions["A"].hidden = False
wd.freeze_panes = wd.cell(row=LT + 1, column=2)

# ======================================================================== Armes (comparateur)
wa = wb.create_sheet("Armes", 1 + wb.sheetnames.index("Personnage"))
widths(wa, [42, 30, 30, 30])
wa["A1"] = "Comparateur d'armes"
wa["A1"].font = TITLE
wa["A2"] = "Choisis jusqu'à 3 armes (cellules jaunes) et le niveau de chaque branche ; tout le reste se calcule. Les valeurs viennent de l'onglet « Données armes »."
wa["A2"].font = Font(name=FONT, italic=True)
COLS = [2, 3, 4]
header(wa, 4, ["", "Arme 1", "Arme 2", "Arme 3"])
dv_w = DataValidation(type="list", formula1=f"={BASE_RNG}", allow_blank=False)
dv_god = DataValidation(type="list", formula1='"Oui,Non"', allow_blank=False)
dv_lvl = DataValidation(type="whole", operator="between", formula1="0", formula2="10", allow_blank=False)
for dv in (dv_w, dv_god, dv_lvl):
    wa.add_data_validation(dv)
defaults = ["Pistolet", "Fusil d'assaut", "Canon cryo"]
rows = {}


def label(r, text, bold=False):
    c = put(wa, r, 1, text, BOLD if bold else BLACK)
    c.fill = SUB_FILL
    return c


r = 5
label(r, "Arme", True)
rows["w"] = r
for k, c in enumerate(COLS):
    put(wa, r, c, defaults[k], BLUE, fill=YELLOW)
    dv_w.add(wa.cell(row=r, column=c))
r += 1
label(r, "Variante de Dieu (×2 dégâts, cadence, chargeur, rechargement)")
rows["god"] = r
for c in COLS:
    put(wa, r, c, "Non", BLUE, fill=YELLOW)
    dv_god.add(wa.cell(row=r, column=c))
r += 1
label(r, "Tir à la tête (Oui) ou au corps (Non)")
rows["head"] = r
for c in COLS:
    put(wa, r, c, "Non", BLUE, fill=YELLOW)
    dv_god.add(wa.cell(row=r, column=c))
r += 1
label(r, "Inclure le coût de fabrication")
rows["fab"] = r
for c in COLS:
    put(wa, r, c, "Oui", BLUE, fill=YELLOW)
    dv_god.add(wa.cell(row=r, column=c))
r += 2
wa.cell(row=r, column=1, value="Niveaux des branches").font = BOLD
r += 1
for k in range(1, 5):
    rows[f"name{k}"] = r
    label(r, f"Branche {k}")
    for c in COLS:
        w = f"{get_column_letter(c)}${rows['w']}"
        put(wa, r, c, f'=IFERROR(INDEX(\'Données armes\'!$D${LT+1}:$D${LT1},MATCH({w}&"|{k}|0",\'Données armes\'!$A${LT+1}:$A${LT1},0)),"—")', GREEN)
    r += 1
    rows[f"lvl{k}"] = r
    label(r, f"   niveau (0 à max)")
    for c in COLS:
        put(wa, r, c, 0, BLUE, "0", YELLOW)
        dv_lvl.add(wa.cell(row=r, column=c))
    r += 1
    rows[f"eff{k}"] = r
    label(r, f"   effet à ce niveau")
    for c in COLS:
        col = get_column_letter(c)
        put(wa, r, c, f'=IFERROR(INDEX(\'Données armes\'!$X${LT+1}:$X${LT1},MATCH({col}${rows["w"]}&"|{k}|"&{col}${rows[f"lvl{k}"]},\'Données armes\'!$A${LT+1}:$A${LT1},0)),IF({col}${rows[f"name{k}"]}="—","—","niveau hors limites"))', GREEN)
    r += 1
r += 1
wa.cell(row=r, column=1, value="Résultats").font = BOLD
r += 1


def look(col, k, data_col, default):
    """valeur de la colonne data_col pour la branche k au niveau choisi (default si absente)."""
    return (f"IFERROR(INDEX('Données armes'!${data_col}${LT+1}:${data_col}${LT1},"
            f"MATCH({col}${rows['w']}&\"|{k}|\"&{col}${rows[f'lvl{k}']},'Données armes'!$A${LT+1}:$A${LT1},0)),{default})")


out_rows = [
    ("god_k", "Facteur variante de Dieu", lambda col: f'=IF(AND({col}${rows["god"]}="Oui",{base_col(8, col + "$" + str(rows["w"]))}="Oui"),2,1)', "0"),
    ("head_k", "Multiplicateur tir à la tête appliqué", lambda col: f'=IF({col}${rows["head"]}="Oui",MAX({base_col(19, col + "$" + str(rows["w"]))},' + ",".join(look(col, k, "Y", 0) for k in range(1, 5)) + "),1)", '"×"0.00'),
    ("dmg", "Dégâts par tir (par cible)", lambda col: f"={base_col(2, col + '$' + str(rows['w']))}*" + "*".join(look(col, k, "R", 1) for k in range(1, 5)) + f"*{col}{{god_k}}*{col}{{head_k}}", "#,##0.0"),
    ("itv", "Temps entre deux tirs (s)", lambda col: f"={base_col(3, col + '$' + str(rows['w']))}*" + "*".join(look(col, k, "S", 1) for k in range(1, 5)) + f"/{col}{{god_k}}", "0.000"),
    ("rate", "Tirs par seconde", lambda col: f"=1/{col}{{itv}}", "0.00"),
    ("tgt", "Cibles par tir", lambda col: f"=MAX({base_col(6, col + '$' + str(rows['w']))}," + ",".join(look(col, k, "W", 0) for k in range(1, 5)) + ")", "0"),
    ("mag", "Chargeur (0 = sans chargeur)", lambda col: f"=IF({base_col(4, col + '$' + str(rows['w']))}=0,0,MAX({base_col(4, col + '$' + str(rows['w']))}," + ",".join(look(col, k, "T", 0) for k in range(1, 5)) + f")*{col}{{god_k}})", "0"),
    ("rel", "Temps de rechargement (s)", lambda col: f"={base_col(5, col + '$' + str(rows['w']))}*" + "*".join(look(col, k, "U", 1) for k in range(1, 5)) + f"/{col}{{god_k}}", "0.00"),
    ("dps", "DPS en rafale (dégâts / s, toutes cibles)", lambda col: f"={col}{{dmg}}*{col}{{tgt}}/{col}{{itv}}", "#,##0"),
    ("dpss", "DPS soutenu (rechargements compris)", lambda col: f"=IF({col}{{mag}}=0,{col}{{dps}},{col}{{dmg}}*{col}{{tgt}}*{col}{{mag}}/({col}{{mag}}*{col}{{itv}}+{col}{{rel}}))", "#,##0"),
    ("def", "Défense arme en main (dégâts subis en moins)", lambda col: "=" + "+".join(look(col, k, "V", 0) for k in range(1, 5)), "0%"),
    ("ammo", "Munition", lambda col: f"={base_col(7, col + '$' + str(rows['w']))}", "@"),
]
for key, lab, f, fmt in out_rows:
    rows[key] = r
    r += 1
for key, lab, f, fmt in out_rows:
    rr = rows[key]
    label(rr, lab, key in ("dmg", "dps", "dpss"))
    for c in COLS:
        col = get_column_letter(c)
        formula = f(col)
        for k2, v in rows.items():
            formula = formula.replace("{" + k2 + "}", str(v))
        cell = put(wa, rr, c, formula, BLACK, fmt)
        if key in ("dmg", "dps", "dpss"):
            cell.font = Font(name=FONT, bold=True)
r += 1
wa.cell(row=r, column=1, value="Coût total (améliorations jusqu'aux niveaux choisis + fabrication + variante de Dieu)").font = BOLD
r += 1
GOD_COST = {"magic_wood": 5, "magic_stone": 5, "magic_cloud": 5}
for j, (k, fr) in enumerate(zip(RES, RES_FR)):
    rr = r + j
    label(rr, fr)
    cost_col = get_column_letter(9 + j)
    for c in COLS:
        col = get_column_letter(c)
        parts = []
        for k3 in range(1, 5):
            parts.append(f"SUMIFS('Données armes'!${cost_col}${LT+1}:${cost_col}${LT1},'Données armes'!$B${LT+1}:$B${LT1},{col}${rows['w']},"
                         f"'Données armes'!$C${LT+1}:$C${LT1},{k3},'Données armes'!$F${LT+1}:$F${LT1},\"<=\"&{col}${rows[f'lvl{k3}']})")
        fab = f"IF({col}${rows['fab']}=\"Oui\",{base_col(10 + j, col + '$' + str(rows['w']))},0)"
        god = f"IF({col}${rows['god_k']}=2,{GOD_COST.get(k, 0)},0)"
        put(wa, rr, c, "=" + "+".join(parts) + f"+{fab}+{god}", BLACK, "#,##0;-#,##0;-")
note_r = r + len(RES) + 1
wa.cell(row=note_r, column=1, value=(
    "Notes : DPS soutenu = dégâts × cibles × chargeur / (chargeur × intervalle + rechargement). Canon cryo : rayon continu (10 tics / s), "
    "sans vulnérabilité ni statuts de glace. Onde de choc : 1 cible comptée (le cône en touche souvent plusieurs). Fusil de précision : "
    "multiplicateur de tête selon la branche. Tir à la tête : ×2 pour le pistolet et le fusil d'assaut (×2,5 avec la compétence A5, non incluse), sans effet pour le cryo, l'onde de choc et Zeus. Éclair de Zeus : limité par les nuages magiques, pas par la cadence. Bonus de compétences non inclus."))
wa.cell(row=note_r, column=1).alignment = Alignment(wrap_text=True, vertical="top")
wa.merge_cells(start_row=note_r, start_column=1, end_row=note_r, end_column=4)
wa.row_dimensions[note_r].height = 75
wa.freeze_panes = "B5"

for s in wb.worksheets:
    s.sheet_view.zoomScale = 100
wb.save(OUT)
print("ok", OUT, "lignes de données", LT1 - LT)
