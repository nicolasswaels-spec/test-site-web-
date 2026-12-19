"""Crée le classeur de l'aventure (monde ouvert) : equilibrage/aventure_zone_zero.xlsx.
Usage : python3 make_adventure_xlsx.py <sortie.xlsx>

Un onglet par sujet (personnage, armes, monstres, créatures pacifiques, quêtes, compétences,
réputation, créations et ressources, lieux). Les cellules BLEUES sont relues par
xlsx_to_adventure.py, qui écrit game/scripts/adventure_data.gd : le jeu n'a plus ces valeurs en dur.

Repères relus par le convertisseur (ne pas les déplacer ni les renommer) :
  - colonne E « Clé » des onglets paramètres : nom technique de la valeur de la colonne B ;
  - colonne L « table:… » : début d'un tableau (ligne d'en-tête juste en dessous)."""
import math
import sys
from openpyxl import Workbook
import os as _os, sys as _sys
_sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
from loot_defs import DEFS as LOOT_DEFS
import npc_quests_defs as NQ
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
from openpyxl.utils import get_column_letter

out = sys.argv[1]
FONT = "Arial"
BLUE = Font(name=FONT, color="0000FF")
BLACK = Font(name=FONT, color="000000")
GREEN = Font(name=FONT, color="008000")
GREY = Font(name=FONT, color="999999", size=8)
NOTE = Font(name=FONT, italic=True, color="666666")
BOLD = Font(name=FONT, bold=True)
TITLE = Font(name=FONT, bold=True, size=14)
SECTION = Font(name=FONT, bold=True, size=11, color="2E5D34")
HEAD = Font(name=FONT, bold=True, color="FFFFFF")
HEAD_FILL = PatternFill("solid", fgColor="2E5D34")     # vert forêt (l'autre classeur est violet)
SUB_FILL = PatternFill("solid", fgColor="E6F0E2")
TODO_FILL = PatternFill("solid", fgColor="FFF4CC")
THIN = Side(style="thin", color="BBBBBB")
BOX = Border(left=THIN, right=THIN, top=THIN, bottom=THIN)
WRAP = Alignment(wrap_text=True, vertical="top")
CENTER = Alignment(horizontal="center", vertical="center", wrap_text=True)
TABLE_COL = 12   # colonne L : repères « table:… »

# ------------------------------------------------------------------ équipements (panoplies)
EQ_STATS = [("flat_dmg", "DOMMAGES FIXES", "pt", "Ajoutés à chaque tir qui touche (avant critique et tir dans la tête)."),
            ("thorns", "RENVOI DE DOMMAGES", "pt", "Un monstre qui nous frappe subit ces dégâts."),
            ("flat_res", "RÉSISTANCE FIXE", "pt", "Retirée de chaque coup reçu (3 dégâts − 1 = 2)."),
            ("pct_res", "RÉSISTANCE", "%", "Part des dégâts reçus annulée (plafond : paramètre ci-dessous)."),
            ("poison", "EMPOISONNEMENT", "%", "Part des dégâts d'un tir réinfligée en poison sur 3 s."),
            ("hp", "VIE", "pt", "PV maximum en plus."),
            ("loot", "BUTIN", "%", "Ajouté aux chances d'obtention (comme la CHANCE)."),
            ("st_fire", "VITALITÉ (FEU)", "pt", "Paliers de VITALITÉ en plus, comme des points investis (onglet Caractéristiques)."),
            ("st_earth", "FORCE (TERRE)", "pt", "Paliers de FORCE en plus (dégâts)."),
            ("st_air", "PRÉCISION (AIR)", "pt", "Paliers de PRÉCISION en plus (dégâts critiques)."),
            ("st_water", "CHANCE (EAU)", "pt", "Paliers de CHANCE en plus (butin)."),
            ("crit", "COUP CRITIQUE", "%", "Chance de coup critique en plus (5 % de base + 1 % = 6 %)."),
            ("crit_dmg", "DÉGÂTS CRITIQUES", "%", "Dégâts d'un coup critique en plus (150 % de base + 10 % = 160 %).")]
EQ_SETS = [("ronce", "PANOPLIE DE LA RONCE NOIRE", "flat_dmg", 0.6, "thorns", 1.0, "kill_bramble", "Ronceux vaincus"),
           ("myc", "PANOPLIE DU MYCÉLIUM", "pct_res", 0.5, "poison", 1.0, "kill_champi", "Champignards vaincus"),
           ("faon", "PANOPLIE DU FAON LUNAIRE", "hp", 5.0, "loot", 2.5, "harvest", "Récoltes réussies"),
           # panoplies neutres (aucun monstre attitré) : paliers d'éléments, critique
           ("voyageur", "PANOPLIE DU VOYAGEUR", "st_earth", 2.0, "st_fire", 2.0, "kill", "Monstres vaincus (tous)"),
           ("ermite", "PANOPLIE DE L'ERMITE", "st_water", 2.0, "hp", 12.0, "harvest", "Récoltes réussies"),
           ("chasseur", "PANOPLIE DU CHASSEUR", "crit", 0.8, "crit_dmg", 3.0, "kill", "Monstres vaincus (tous)"),
           # animaux gentils (lapin-luciole, hibou-boule) : seulement à la table de création
           ("crepu", "PANOPLIE DU CRÉPUSCULE", "crit_dmg", 2.5, "hp", 6.0, "harvest", "Récoltes réussies"),
           # monstres des bords de la zone 1 (haut niveau)
           ("sylve", "PANOPLIE DE L'ARBRE ANCIEN", "hp", 20.0, "flat_res", 0.5, "kill_sylvan", "Arbres anciens vaincus"),
           ("diable", "PANOPLIE DU DIABLOTIN", "flat_dmg", 1.5, "crit", 0.8, "kill_imp", "Diablotins vaincus"),
           ("brume", "PANOPLIE DES BRUMES", "crit_dmg", 5.0, "pct_res", 0.6, "kill_wraith", "Spectres des brumes vaincus")]
# id, nom, panoplie, emplacement, carac 1, valeurs 1-5, carac 2, valeurs 1-5, description, recette (ing1, q1, ing2, q2)
EQUIP = [
    ("eq_ronce_amulet", "AMULETTE D'ÉPINES", "ronce", "amulet", "flat_dmg", [2, 3, 4, 5, 7], "", None,
     "Un nœud de ronces noires serré autour d'un cœur d'épines qui rougeoie.", ("RONCE", 6, "CŒUR DE RONCE", 1)),
    ("eq_ronce_ring", "ANNEAU DE RONCE", "ronce", "ring", "flat_dmg", [1, 2, 3, 4, 5], "thorns", [1, 1, 2, 2, 3],
     "Une tige de ronce enroulée sur elle-même ; ses épines piquent qui s'approche trop.", ("RONCE", 6, "FEUILLE DE CHAT MOUSSE", 4)),
    ("eq_ronce_belt", "CEINTURE TRESSÉE", "ronce", "belt", "thorns", [2, 3, 4, 5, 7], "", None,
     "Des ronces tressées serré, fermées par un nœud d'épines encore chaud.", ("RONCE ÉPINEUSE", 10, "", None)),
    ("eq_ronce_boots", "BOTTES ÉPINEUSES", "ronce", "boots", "thorns", [1, 2, 3, 4, 5], "flat_dmg", [1, 1, 2, 2, 3],
     "Du cuir d'écorce hérissé d'épines rougies : on ne les frappe pas impunément.", ("RONCE ÉPINEUSE", 8, "ÉCORCE LUNAIRE", 4)),
    ("eq_ronce_cape", "CAPE DE RONCES NOIRES", "ronce", "cape", "flat_dmg", [1, 2, 2, 3, 4], "thorns", [1, 2, 3, 4, 5],
     "Une cape de ronces et de feuilles sombres ; des braises couvent entre les épines.", ("RONCE ÉCARLATE", 9, "MÛRE", 1)),
    ("eq_myc_amulet", "AMULETTE DE SPORES", "myc", "amulet", "poison", [5, 7, 9, 11, 14], "pct_res", [1, 1, 2, 2, 3],
     "Un petit chapeau violet serti de racines ; il souffle des spores à chaque tir.", ("SPORES DE CHAMPIGNARD", 8, "CŒUR DE MYCÉLIUM", 1)),
    ("eq_myc_ring", "ANNEAU MYCÉLIEN", "myc", "ring", "pct_res", [2, 3, 4, 5, 6], "flat_res", [0, 0, 1, 1, 1],
     "Une racine pâle cerclée de mycélium luisant.", ("SPORES DE CHAMPIGNARD", 8, "FEUILLE DE CHAT MOUSSE", 4)),
    ("eq_myc_belt", "CEINTURE DE RACINES", "myc", "belt", "flat_res", [1, 1, 2, 2, 3], "", None,
     "Des racines tressées où poussent de petits champignons en console.", ("SPORES AZUR", 14, "", None)),
    ("eq_myc_boots", "BOTTES DE CHAMPIGNARD", "myc", "boots", "flat_res", [1, 1, 1, 2, 2], "pct_res", [1, 2, 3, 4, 5],
     "Des pieds de racine solides comme ceux d'un champignard.", ("SPORES AZUR", 10, "ÉCORCE LUNAIRE", 4)),
    ("eq_myc_cape", "CAPE-CHAPEAU", "myc", "cape", "poison", [3, 4, 6, 8, 10], "pct_res", [2, 3, 4, 5, 6],
     "Un grand chapeau violet en guise de capuche, des lamelles pour manteau.", ("SPORES ROUILLE", 12, "ÉCORCE LUNAIRE", 6)),
    ("eq_faon_amulet", "AMULETTE DE BOIS DE LUNE", "faon", "amulet", "loot", [8, 11, 14, 18, 24], "hp", [5, 7, 9, 12, 15],
     "Un fragment de bois de faon et un croissant d'argent ; il guide vers les trésors.", ("VELOURS LUNAIRE", 1, "BOIS DE LUNE", 1)),
    ("eq_faon_ring", "ANNEAU DE VELOURS", "faon", "ring", "hp", [14, 19, 25, 32, 40], "loot", [3, 4, 5, 6, 8],
     "Du bois de faon poli, incrusté de velours lilas.", ("VELOURS LUNAIRE", 2, "", None)),
    ("eq_faon_belt", "CEINTURE DE VELOURS", "faon", "belt", "hp", [16, 22, 28, 36, 45], "", None,
     "Un velours lilas tacheté de blanc, boucle en croissant de lune.", ("VELOURS LUNAIRE", 2, "", None)),
    ("eq_faon_boots", "BOTTES DU FAON", "faon", "boots", "hp", [8, 11, 14, 18, 24], "loot", [5, 7, 9, 12, 15],
     "Légères comme des sabots de faon : on court vers ce qui brille.", ("VELOURS LUNAIRE", 2, "", None)),
    ("eq_faon_cape", "CAPE DE VELOURS LUNAIRE", "faon", "cape", "hp", [12, 16, 21, 27, 34], "loot", [5, 7, 10, 13, 18],
     "Un velours lunaire, et deux petits bois sur la capuche.", ("VELOURS LUNAIRE", 3, "", None)),
    # --- panoplies neutres
    ("eq_voy_amulet", "BOUSSOLE DU VOYAGEUR", "voyageur", "amulet", "st_earth", [8, 12, 17, 23, 30], "st_fire", [5, 8, 11, 15, 20],
     "Une boussole de laiton au bout d'un cordon de cuir ; son aiguille tremble vers l'aventure.", ("MINERAI DE BRAISE", 6, "ÉCORCE LUNAIRE", 6)),
    ("eq_voy_ring", "ANNEAU DE CUIVRE", "voyageur", "ring", "st_earth", [6, 9, 13, 18, 24], "", None,
     "Un anneau de cuivre martelé serti d'un petit éclat d'ambre.", ("MINERAI DE BRAISE", 8, "RÉSINE D'AMBRE", 2)),
    ("eq_voy_belt", "CEINTURE DE ROUTE", "voyageur", "belt", "st_fire", [8, 12, 17, 23, 30], "", None,
     "Du cuir épais, des bourses partout : tout ce qu'il faut pour la route.", ("RACINE NOUEUSE", 10, "TRUFFE NOIRE", 4)),
    ("eq_voy_boots", "BOTTES DE MARCHE", "voyageur", "boots", "st_fire", [5, 8, 11, 15, 20], "st_earth", [4, 6, 9, 12, 16],
     "Rapiécées cent fois, et toujours prêtes pour cent lieues de plus.", ("RACINE NOUEUSE", 8, "FEUILLE DE CHAT MOUSSE", 8)),
    ("eq_voy_cape", "CAPE DE VOYAGE", "voyageur", "cape", "st_earth", [8, 12, 17, 23, 30], "st_fire", [8, 12, 17, 23, 30],
     "Une cape de laine verte délavée par la pluie et le soleil, fermée d'une agrafe de laiton.", ("CROC D'ÉCORCE", 8, "BAIES DE CRÉPUSCULE", 4)),
    ("eq_erm_amulet", "LARME DE SAULE", "ermite", "amulet", "st_water", [8, 12, 17, 23, 30], "hp", [20, 30, 42, 56, 75],
     "Une goutte de cristal bleu tenue par une branche de saule argentée.", ("FLEUR D'AURORE", 4, "QUARTZ LUNAIRE", 1)),
    ("eq_erm_ring", "ANNEAU DE ROSÉE", "ermite", "ring", "st_water", [6, 9, 13, 18, 24], "", None,
     "Du bois pâle tressé, une perle de rosée qui ne sèche jamais.", ("FLEUR D'AURORE", 3, "ÉCORCE LUNAIRE", 6)),
    ("eq_erm_belt", "CORDELIÈRE D'HERBES", "ermite", "belt", "st_fire", [8, 12, 17, 23, 30], "st_water", [4, 6, 9, 12, 16],
     "Une corde tressée où pendent des bouquets d'herbes séchées et de petites fioles.", ("FEUILLE DE CHAT MOUSSE", 12, "BAIES DE CRÉPUSCULE", 3)),
    ("eq_erm_boots", "SANDALES DE L'ERMITE", "ermite", "boots", "st_water", [5, 8, 11, 15, 20], "st_fire", [5, 8, 11, 15, 20],
     "Semelles de bois, bandes de tissu bleu et un peu de mousse : on n'entend pas ses pas.", ("RÉSINE D'AMBRE", 3, "ÉCORCE LUNAIRE", 8)),
    ("eq_erm_cape", "ROBE DE L'ERMITE", "ermite", "cape", "st_water", [10, 15, 21, 28, 36], "hp", [30, 45, 62, 82, 105],
     "Une longue robe gris-bleu doublée d'écorce, brodée de runes qui luisent la nuit.", ("CHAMPIGNON LUMINESCENT", 3, "FLEUR D'AURORE", 4)),
    ("eq_cha_amulet", "CROC DU CHASSEUR", "chasseur", "amulet", "crit", [3, 4, 5, 6, 8], "crit_dmg", [15, 22, 30, 40, 52],
     "Un énorme croc blanc noué de cordon rouge ; un éclat rouge y palpite à chaque tir.", ("CROC D'ÉCORCE", 10, "ŒIL D'AMBRE", 1)),
    ("eq_cha_ring", "ŒIL DE FAUCON", "chasseur", "ring", "crit", [3, 4, 5, 7, 9], "", None,
     "Une gemme dorée à pupille fendue, sertie d'acier sombre : rien ne lui échappe.", ("ŒIL D'AMBRE", 1, "MINERAI DE BRAISE", 8)),
    ("eq_cha_belt", "CARTOUCHIÈRE", "chasseur", "belt", "crit_dmg", [20, 30, 42, 56, 72], "", None,
     "Des rangées de balles rougeoyantes et un couteau à dépecer.", ("DÉFENSE ANCESTRALE", 1, "RACINE NOUEUSE", 10)),
    ("eq_cha_boots", "BOTTES DE TRAQUE", "chasseur", "boots", "st_air", [8, 12, 17, 23, 30], "crit", [2, 2.5, 3, 4, 5],
     "Du feutre gris et de la fourrure : la proie n'entend rien venir.", ("CROC D'ÉCORCE", 8, "HERBE DE LUNE", 5)),
    ("eq_cha_cape", "MANTEAU DE PLUMES", "chasseur", "cape", "crit_dmg", [18, 27, 37, 49, 64], "crit", [2, 3, 4, 5, 6],
     "Des plumes noires et pourpres agrafées d'os : la cape des grands chasseurs.", ("DÉFENSE ANCESTRALE", 2, "ŒIL D'AMBRE", 2)),
    # --- panoplie du crépuscule (lapin-luciole, hibou-boule)
    ("eq_crepu_amulet", "PENDENTIF DE LUCIOLE", "crepu", "amulet", "crit_dmg", [8, 12, 16, 21, 28], "hp", [10, 14, 19, 25, 32],
     "Une petite bulle de verre où dort une lueur de luciole ; elle s'éveille au crépuscule.", ("DUVET DE LUCIOLE", 4, "LUEUR DE LUCIOLE", 1)),
    ("eq_crepu_ring", "ANNEAU DE PLUMES", "crepu", "ring", "crit_dmg", [6, 9, 12, 16, 21], "", None,
     "Des plumes indigo enroulées sur un fil d'argent : léger comme un hibou qui plane.", ("PLUME CRÉPUSCULE", 4, "FEUILLE DE CHAT MOUSSE", 4)),
    ("eq_crepu_belt", "CEINTURE DE DUVET", "crepu", "belt", "hp", [20, 28, 37, 48, 62], "", None,
     "Un duvet crème rembourré, bouclé d'une luciole dorée.", ("DUVET DE LUCIOLE", 6, "ÉCORCE LUNAIRE", 3)),
    ("eq_crepu_boots", "CHAUSSONS DE PLUMES", "crepu", "boots", "hp", [12, 17, 23, 30, 38], "crit_dmg", [4, 6, 8, 11, 14],
     "Des chaussons de plumes et de duvet : on marche sans un bruit, comme un hibou.", ("PLUME CRÉPUSCULE", 5, "DUVET DE LUCIOLE", 3)),
    ("eq_crepu_cape", "CAPE DU CRÉPUSCULE", "crepu", "cape", "crit_dmg", [10, 15, 20, 27, 35], "hp", [15, 21, 28, 36, 46],
     "Une cape de plumes indigo semée d'étoiles, avec deux petites aigrettes de hibou sur la capuche.", ("PLUME CRÉPUSCULE", 6, "PLUME D'ÉTOILE", 1)),
    # --- panoplie de l'arbre ancien (bord nord) : vie, résistance fixe, vitalité
    ("eq_sylve_amulet", "CŒUR D'AUBIER", "sylve", "amulet", "hp", [60, 85, 115, 150, 195], "flat_res", [2, 2, 3, 3, 4],
     "Un nœud de bois vivant où bat une sève dorée ; l'écorce se referme sur les blessures.", ("ÉCORCE ANCIENNE", 14, "GRAINE DU PREMIER ARBRE", 1)),
    ("eq_sylve_ring", "ANNEAU DE RACINES", "sylve", "ring", "st_fire", [16, 24, 33, 44, 58], "", None,
     "De fines racines enroulées en anneau, qui serrent un peu plus quand le danger approche.", ("ÉCORCE ANCIENNE", 12, "BOIS NOUEUX", 8)),
    ("eq_sylve_belt", "CEINTURE D'ÉCORCE", "sylve", "belt", "flat_res", [3, 4, 5, 6, 8], "", None,
     "Une large bande d'écorce cendrée, dure comme une armure.", ("BRANCHE CENDRÉE", 16, "", None)),
    ("eq_sylve_boots", "BOTTES-SOUCHES", "sylve", "boots", "hp", [40, 56, 76, 100, 130], "st_fire", [10, 15, 21, 28, 36],
     "Deux petites souches creusées : on y est planté comme un vieil arbre.", ("BRANCHE CENDRÉE", 12, "ÉCORCE ANCIENNE", 8)),
    ("eq_sylve_cape", "MANTEAU DE FEUILLAGE", "sylve", "cape", "hp", [80, 112, 150, 196, 255], "flat_res", [2, 3, 4, 5, 6],
     "Un lourd manteau de feuilles d'automne et de branches, qui bruisse même sans vent.", ("BRANCHE CENDRÉE", 14, "GRAINE DU PREMIER ARBRE", 2)),
    # --- panoplie du diablotin (bord est) : dommages fixes, critique, force
    ("eq_diable_amulet", "CORNE PORTE-BONHEUR", "diable", "amulet", "flat_dmg", [6, 8, 11, 14, 18], "crit", [4, 5, 6, 8, 10],
     "Une petite corne verte cerclée d'or ; elle chauffe juste avant un coup chanceux.", ("CORNE VERTE", 14, "CŒUR DE DIABLOTIN", 1)),
    ("eq_diable_ring", "ANNEAU DE SOUFRE", "diable", "ring", "crit", [4, 5, 7, 9, 11], "", None,
     "Un anneau noir où dansent de minuscules flammes vertes.", ("CORNE VERTE", 12, "MINERAI DE BRAISE", 10)),
    ("eq_diable_belt", "CEINTURE À GRIFFES", "diable", "belt", "st_earth", [18, 26, 36, 48, 62], "", None,
     "Une ceinture de cuir rouge hérissée de petites griffes, bouclée d'une tête de diablotin.", ("CORNE ÉCARLATE", 16, "", None)),
    ("eq_diable_boots", "SABOTS DU DIABLOTIN", "diable", "boots", "flat_dmg", [4, 6, 8, 10, 13], "st_earth", [12, 17, 24, 32, 42],
     "Des sabots rouges et fendus : on bondit au combat comme un diablotin.", ("CORNE ÉCARLATE", 12, "CORNE VERTE", 8)),
    ("eq_diable_cape", "CAPE AUX AILES RUBIS", "diable", "cape", "flat_dmg", [7, 10, 13, 17, 22], "crit", [3, 4, 5, 7, 9],
     "Deux petites ailes de chauve-souris rouge rubis cousues sur une cape sombre.", ("CORNE ÉCARLATE", 14, "CŒUR DE DIABLOTIN", 2)),
    # --- panoplie des brumes (bord sud) : dégâts critiques, résistance, précision
    ("eq_brume_amulet", "FIOLE DE BRUME", "brume", "amulet", "crit_dmg", [30, 42, 56, 74, 96], "pct_res", [2, 3, 3, 4, 5],
     "Une fiole où tourne une brume pâle ; elle souffle froid quand on vise.", ("VOILE SPECTRAL", 14, "LARME DE BRUME", 1)),
    ("eq_brume_ring", "ANNEAU D'OS", "brume", "ring", "st_air", [18, 26, 36, 48, 62], "", None,
     "Un anneau taillé dans un os blanc, gravé de petites étoiles.", ("ÉCLAT D'OS", 12, "VOILE SPECTRAL", 6)),
    ("eq_brume_belt", "CEINTURE DE LINCEUL", "brume", "belt", "pct_res", [3, 4, 5, 6, 8], "", None,
     "Une étoffe pâle et légère, qui flotte toute seule autour de la taille.", ("ÉCLAT D'OS", 16, "", None)),
    ("eq_brume_boots", "CHAUSSONS FANTÔMES", "brume", "boots", "crit_dmg", [20, 28, 38, 50, 65], "st_air", [10, 15, 21, 28, 36],
     "On ne les entend pas, on ne les voit presque pas : seuls les pas dans la brume.", ("VOILE SPECTRAL", 12, "ÉCLAT D'OS", 8)),
    ("eq_brume_cape", "SUAIRE DES BRUMES", "brume", "cape", "crit_dmg", [36, 50, 67, 88, 114], "pct_res", [2, 3, 4, 5, 6],
     "Un grand voile de brume tissée, déchiré au bas, qui laisse une traînée pâle derrière soi.", ("VOILE SPECTRAL", 14, "LARME DE BRUME", 2)),
]
EQ_THRESH = {"ronce": [20, 60, 150, 300], "myc": [30, 90, 200, 400], "faon": [20, 60, 150, 300],
             "voyageur": [40, 120, 300, 600], "ermite": [30, 90, 200, 400], "chasseur": [50, 150, 350, 700],
             "crepu": [25, 75, 180, 350], "sylve": [40, 120, 280, 550], "diable": [40, 120, 280, 550], "brume": [40, 120, 280, 550]}
SLOT_NAMES = {"amulet": "Amulette", "ring": "Anneau", "belt": "Ceinture", "boots": "Bottes", "cape": "Cape"}

wb = Workbook()
REF = {}         # clé -> référence absolue de sa cellule (pour les formules)


def header(ws, row, labels, col=1):
    for i, t in enumerate(labels):
        c = ws.cell(row=row, column=col + i, value=t)
        c.font = HEAD
        c.fill = HEAD_FILL
        c.alignment = CENTER
        c.border = BOX


def put(ws, row, col, value, font=BLACK, fmt=None, fill=None, align=None):
    c = ws.cell(row=row, column=col, value=value)
    c.font = font
    c.border = BOX
    if fmt:
        c.number_format = fmt
    if fill:
        c.fill = fill
    if align:
        c.alignment = align
    return c


def sheet(name, title, sub, widths):
    ws = wb.create_sheet(name)
    ws["A1"] = title
    ws["A1"].font = TITLE
    ws["A2"] = sub
    ws["A2"].font = Font(name=FONT, italic=True)
    for i, w in enumerate(widths):
        ws.column_dimensions[get_column_letter(i + 1)].width = w
    ws.sheet_view.showGridLines = False
    return ws


def section(ws, row, text):
    ws.cell(row=row, column=1, value=text).font = SECTION
    return row + 1


def params(ws, row, rows):
    """Bloc paramètres : Paramètre | Valeur | Unité | Notes | Clé. Renvoie la ligne suivante."""
    header(ws, row, ["Paramètre", "Valeur", "Unité", "Notes", "Clé"])
    row += 1
    for label, value, unit, note, key in rows:
        put(ws, row, 1, label)
        fmt = "0%" if unit == "%" else ("0.###" if isinstance(value, float) else None)
        put(ws, row, 2, value, BLUE, fmt, align=Alignment(horizontal="center"))
        put(ws, row, 3, unit if unit != "%" else "")
        put(ws, row, 4, note, NOTE).alignment = WRAP
        put(ws, row, 5, key, GREY)
        REF[key] = "'%s'!$B$%d" % (ws.title, row)
        row += 1
    return row + 1


def table_mark(ws, row, name):
    c = ws.cell(row=row, column=TABLE_COL, value="table:" + name)
    c.font = GREY


# ================================================================== Lisez-moi
ws = wb.active
ws.title = "Lisez-moi"
ws.column_dimensions["A"].width = 120
ws.sheet_view.showGridLines = False
ws["A1"] = "ZONE ZÉRO · AVENTURE (monde ouvert) — classeur d'équilibrage"
ws["A1"].font = TITLE
lines = [
    ("Ce classeur regroupe tout ce qui fait le mode aventure. Chaque information n'est saisie qu'à UN seul endroit : "
     "les autres onglets y renvoient par une note grise (« ... : onglet X »).", BLACK),
    ("Le mini-jeu de défense garde son propre classeur (equilibrage_zone_zero.xlsx).", BLACK),
    ("", BLACK),
    ("CODE COULEUR", BOLD),
    ("Texte BLEU : valeur saisie, à modifier librement. Ce sont ces cellules que le jeu utilise.", BLUE),
    ("Texte NOIR : formule ou aperçu calculé (on peut le remplacer par un nombre si besoin).", BLACK),
    ("Texte GRIS (colonne « Clé », repères « table:… ») : noms techniques relus par le convertisseur. Ne pas les modifier.", GREY),
    ("Fond JAUNE PÂLE : partie à définir plus tard (le jeu ne la lit pas encore).", BLACK),
    ("", BLACK),
    ("METTRE LE JEU À JOUR", BOLD),
    ("1. Modifier les valeurs bleues et enregistrer (garder le format .xlsx).", BLACK),
    ("2. Me dire « j'ai modifié le classeur de l'aventure » : je reporte les changements dans le générateur et je relance "
     "game/tools/xlsx_to_adventure.py, qui réécrit game/scripts/adventure_data.gd.", BLACK),
    ("On peut ajouter des lignes dans les tableaux (niveaux, recettes...) tant qu'il n'y a pas de ligne vide au milieu.", BLACK),
]
for i, (t, f) in enumerate(lines):
    ws.cell(row=3 + i, column=1, value=t).font = f
    ws.cell(row=3 + i, column=1).alignment = WRAP
r = 4 + len(lines)
ws.cell(row=r, column=1, value="ONGLETS").font = BOLD
tabs = [
    "Personnage : PV, soins, mort, vitesses, niveaux et expérience du personnage, caresse.",
    "Armes : pistolet, fusil, onde de choc (dégâts, rangs, améliorations), munitions et balles spéciales.",
    "Caractéristiques : points gagnés par niveau et leurs effets.",
    "Monstres : toutes les créatures hostiles (PV, attaques, vitesses, niveaux selon la distance, butin).",
    "Créatures pacifiques : chat mousse, faon, lapin-luciole, hibou-boule (vie, comportement, apparition).",
    "Quêtes : quête principale, quêtes secondaires et quêtes des habitants (objectifs, récompenses).",
    "Donjons : les six donjons (entrée, clé, salles, renforts, maître : Ronceux alpha, Grand Sanglier, loup...).",
    "Défis : défis permanents et hebdomadaires de la sphère.",
    "Équipements : panoplies, pièces, objectifs de montée de niveau.",
    "Carte : zones dessinées, qui apparaît où, surpopulation, zone 2, ambiances et lumière, coffres, lieux à découvrir.",
    "Réputation : rangs de réputation.",
    "Créations & ressources : effets des potions, toutes les ressources et objets (avec valeur et niveau d'achat au marchand), recettes.",
    "Métiers : courbe d'XP, RÉCOLTE (éléments récoltables, déblocage, ressources rares, caresses), bricoleur, herboriste.",
    "Animaux : filets, capture, compagnon, enclos et métier AMI DES ANIMAUX.",
    "Marchand : multiplicateurs de prix (les valeurs par ressource sont dans Créations & ressources).",
]
for i, t in enumerate(tabs):
    ws.cell(row=r + 1 + i, column=1, value="• " + t).font = BLACK
r += len(tabs) + 2
ws.cell(row=r, column=1, value="OÙ TROUVER... (une seule saisie par information)").font = BOLD
WHERE = [
    "Chances et ressources des caresses + XP + niveau de départ : Métiers (tableau des caresses).",
    "Éléments récoltables (chance, repousse, zone) + niveau de déblocage + ressource rare : Métiers (tableau Récolte).",
    "Prix d'une ressource au marchand : Créations & ressources (colonnes F et G du tableau des ressources).",
    "Butin des monstres : Monstres. Production de l'enclos : Animaux. Récompenses des quêtes : Quêtes.",
    "Apparitions par zone (densités, zone 2) : Carte. Statistiques des monstres : Monstres. Maîtres des donjons : Donjons.",
]
for i, t in enumerate(WHERE):
    ws.cell(row=r + 1 + i, column=1, value="• " + t).font = BLACK

# ================================================================== Personnage
ws = sheet("Personnage", "PERSONNAGE", "Valeurs propres à l'aventure. Les vitesses de déplacement sont communes aux deux modes.",
           [46, 12, 10, 60, 22])
r = section(ws, 4, "Vie")
r = params(ws, r, [
    ("PV maximum", 50, "PV", "Le mini-jeu de défense reste à 100.", "player.max_hp"),
    ("PV au début de l'aventure", 30, "PV", "On commence blessé : premières potions = première quête.", "player.start_hp"),
])
r = section(ws, r, "Mort")
r = params(ws, r, [
    ("Délai avant le réveil à la stèle", 4, "s", "Tué : on se réveille à la stèle.", "player.respawn_time"),
    ("PV au réveil", 10, "PV", "Il faut se soigner (potions) après une mort.", "player.respawn_hp"),
])
r = section(ws, r, "Interactions")
r = params(ws, r, [
    ("Durée d'une caresse", 1, "s", "Joueur et animal immobiles pendant la caresse (barre de progression). Appuyer sur TIR l'annule (sans tirer) : tu es libre aussitôt.", "player.pet_time"),
    ("Aide à la visée (manette) : ralentissement", 0.8, "×", "Vitesse du stick quand le viseur passe sur un monstre (1 = aucun effet).", "aim.slow"),
    ("Aide à la visée : angle du ralentissement", 4, "°", "Autour du centre du monstre (agrandi pour les gros monstres proches).", "aim.slow_angle"),
    ("Aide à la visée : attraction", 0.12, "rad/s", "Le viseur glisse doucement vers le monstre quand on bouge le stick (0 = aucune). Coupée dès que le viseur est sur sa silhouette : on vise librement la tête.", "aim.pull"),
    ("Aide à la visée : attraction en visant (LT)", 0.2, "rad/s", "", "aim.pull_ads"),
    ("Aide à la visée : part verticale de l'attraction", 0.0, "×", "0 = attraction horizontale seulement (ne force jamais vers le corps : la tête reste visable) ; 1 = aussi en hauteur.", "aim.pull_vertical"),
    ("Aide à la visée : angle de l'attraction", 5, "°", "", "aim.pull_angle"),
    ("Aide à la visée : portée", 60, "m", "Jamais à travers un obstacle ; seulement à la manette.", "aim.range"),
])
r = section(ws, r, "Relief : pentes et escalade (lus par le jeu)")
r = params(ws, r, [
    ("Pente maximale où l'on marche", 55, "°", "Au-delà, on glisse (Godot : 45° par défaut). Aventure seulement.", "move.slope_max"),
    ("Escalade du relief : vitesse de montée", 3.0, "m/s", "En avançant contre un relief trop raide, on grimpe (pour sortir d'un creux ou franchir une marche).", "move.climb_speed"),
    ("Escalade du relief : durée", 1.2, "s", "Souffle d'escalade, rechargé dès qu'on touche un sol praticable. 3 m/s × 1,2 s ≈ 3,6 m de haut au plus (plus le saut).", "move.climb_time"),
])
r = section(ws, r, "Sensation de jeu : déplacements, caméra, arme en main (lus par le jeu, aventure et mini-jeu)")
r = params(ws, r, [
    ("Accélération au sol", 10, "1/s", "Plus haut = départ plus sec ; plus bas = plus d'inertie. Ancienne valeur ≈ 14.", "feel.accel_ground"),
    ("Freinage au sol", 8, "1/s", "Vitesse d'arrêt quand on lâche les commandes.", "feel.decel_ground"),
    ("Contrôle en l'air", 3, "1/s", "Ancienne valeur ≈ 4.", "feel.accel_air"),
    ("Saut après avoir quitté un rebord", 0.12, "s", "Saut encore permis juste après avoir quitté le sol (0 = désactivé).", "feel.coyote"),
    ("Saut mémorisé avant l'atterrissage", 0.12, "s", "Un appui juste avant de toucher le sol fait sauter à l'atterrissage.", "feel.jump_buffer"),
    ("Balancement de caméra (marche)", 0.015, "m", "0 = aucun. Plus fort en courant, réduit en visant. Divisé par 2 (tremblement signalé en marchant).", "feel.cam_bob"),
    ("Cadence du balancement", 1.1, "×", "", "feel.bob_freq"),
    ("Creux de caméra à l'atterrissage", 0.09, "m", "Selon la hauteur de chute.", "feel.land_dip"),
    ("Inclinaison en pas chassé", 1.2, "°", "La caméra penche un peu quand on se déplace de côté.", "feel.strafe_tilt"),
    ("Champ de vision en plus en courant", 6, "°", "0 = aucun.", "feel.sprint_fov"),
    ("Lissage du stick de visée", 22, "1/s", "Manette seulement (la souris n'est jamais lissée). Plus haut = plus direct ; 0 = aucun lissage.", "feel.stick_smooth"),
    ("Retard de l'arme sur la caméra", 0.5, "×", "L'arme suit la rotation avec un léger retard (0 = aucun). Réduit de moitié (tremblement signalé).", "feel.sway"),
    ("Retard de l'arme : maximum", 0.07, "rad", "", "feel.sway_max"),
    ("Balancement de l'arme", 0.0, "×", "Balancement propre à l'arme, en plus de la caméra. Coupé (tremblement signalé) ; 1 = ancien réglage.", "feel.weapon_bob"),
    ("Pose de course de l'arme", 1.0, "×", "Arme abaissée et tournée en courant (0 = aucune).", "feel.sprint_pose"),
    ("Recul visuel de l'arme", 1.0, "×", "", "feel.recoil_weapon"),
    ("Recul visuel de la caméra", 1.0, "×", "Multiplie les reculs ci-dessous (0 = aucun). Purement visuel : la visée n'est pas déviée.", "feel.recoil_cam"),
    ("Recul caméra : pistolet", 1.1, "°", "", "feel.kick_pistol"),
    ("Recul caméra : fusil d'assaut", 0.55, "°", "", "feel.kick_rifle"),
    ("Recul caméra : onde de choc", 2.2, "°", "", "feel.kick_shock"),
    ("Recul caméra : fusil de précision", 2.6, "°", "Mini-jeu.", "feel.kick_sniper"),
    ("Secousses de caméra", 1.0, "×", "Multiplie toutes les secousses (0 = aucune).", "feel.shake_mult"),
    ("Durée d'une secousse", 0.22, "s", "", "feel.shake_time"),
    ("Secousse quand on est touché", 0.05, "m", "Selon les dégâts reçus.", "feel.hurt_shake"),
    ("Recul caméra quand on est touché", 3.0, "°/s", "", "feel.hurt_kick"),
    ("Secousse quand on tue un monstre", 0.012, "m", "", "feel.kill_shake"),
    ("Flash d'impact sur un monstre touché", 0.07, "s", "0 = désactivé.", "feel.hit_flash"),
])
r = section(ws, r, "Bruitages des monstres : pas, voix, apparitions (lus par le jeu ; bus « Créatures et monde »)")
r = params(ws, r, [
    ("Volume des pas", -20, "dB", "Volume de base avant atténuation par la distance. 0 = plein volume ; -6 dB ≈ deux fois moins fort.", "sfx.mob.step_db"),
    ("Portée des pas", 18, "m", "Au-delà, aucun pas n'est joué.", "sfx.mob.step_range"),
    ("Volume des voix (grognements, bavardages)", -14, "dB", "", "sfx.mob.voice_db"),
    ("Volume des apparitions", -12, "dB", "Joué quand un monstre apparaît près du joueur.", "sfx.mob.spawn_db"),
    ("Portée des voix et apparitions", 35, "m", "", "sfx.mob.range"),
    ("Délai entre deux voix d'un monstre : minimum", 7, "s", "Tirage au hasard entre le minimum et le maximum.", "sfx.mob.voice_min"),
    ("Délai entre deux voix d'un monstre : maximum", 18, "s", "", "sfx.mob.voice_max"),
    ("Voix agressives : délai ×", 0.5, "×", "Un monstre qui poursuit le joueur grogne plus souvent.", "sfx.mob.aggro_k"),
    ("Voix simultanées au plus", 4, "", "Toutes créatures confondues (évite la cacophonie).", "sfx.mob.max_voices"),
    ("Distance du plein volume", 8, "m", "Plus près : plein volume. Au-delà, -6 dB à chaque doublement de la distance (16 m : -6, 32 m : -12...), et le son est de plus en plus étouffé.", "sfx.mob.unit"),
    ("Hurlement du loup : volume", -3, "dB", "Fort de près, faible et lointain de loin.", "sfx.mob.howl_db"),
    ("Hurlement du loup : portée", 240, "m", "On l'entend bien avant de voir le loup.", "sfx.mob.howl_range"),
    ("Hurlement du loup : distance du plein volume", 20, "m", "Même règle que ci-dessus (40 m : -6 dB, 80 m : -12, 160 m : -18).", "sfx.mob.howl_unit"),
    ("Hurlement du loup : délai minimum", 40, "s", "Par loup, tiré au hasard entre minimum et maximum.", "sfx.mob.howl_min"),
    ("Hurlement du loup : délai maximum", 100, "s", "", "sfx.mob.howl_max"),
    ("Hurlements : écart minimum", 18, "s", "Entre deux hurlements, tous loups confondus (une meute ne hurle pas en boucle).", "sfx.mob.howl_gap"),
    ("Hurlement quand un loup te prend en chasse", 1, "0/1", "1 = il hurle en se lançant à ta poursuite (si l'écart minimum est passé).", "sfx.mob.howl_chase"),
    ("Pas simultanés au plus", 6, "", "", "sfx.mob.max_steps"),
    ("Son du pistolet par défaut", 6, "n°", "Candidat 1 à 8 (0 = ancien son). Chacun peut le changer dans Pause > OPTIONS > SON.", "sfx.pistol_default"),
])
r = section(ws, r, "Potions de soin en combat (lus par le jeu)")
r = params(ws, r, [
    ("Délai entre deux potions en combat", 3, "s", "Après une potion de soin, il faut attendre ce délai avant la suivante (décompte sur l'emplacement rapide). Donne de l'intérêt aux grosses potions.", "potion.cooldown"),
    ("Durée « en combat »", 5, "s", "On est en combat pendant ce temps après avoir été touché ou avoir tiré. Hors combat : pas de délai (on peut boire plusieurs potions d'affilée depuis l'inventaire).", "potion.combat_window"),
])
r = section(ws, r, "Déplacement (info : réglé dans le classeur du mini-jeu, commun aux deux modes)")
header(ws, r, ["Paramètre", "Valeur", "Unité", "Notes"])
for i, (a, b, c, d) in enumerate([("Vitesse de marche", 6.5, "m/s", "Onglet Personnage du classeur de défense."),
                                  ("Vitesse de course", 10, "m/s", "")]):
    put(ws, r + 1 + i, 1, a)
    put(ws, r + 1 + i, 2, b, BLACK, align=Alignment(horizontal="center"))
    put(ws, r + 1 + i, 3, c)
    put(ws, r + 1 + i, 4, d, NOTE)
r += 4
r = section(ws, r, "Niveau et expérience (barre en bas de l'écran)")
r = params(ws, r, [
    ("Niveau maximum au départ (rang INCONNU)", 1, "niv.", "L'expérience plafonne à celle du niveau suivant sans le débloquer. Les passages de rang relèvent ce maximum (onglet Réputation).", "player.level_cap"),
])
table_mark(ws, r, "xp_levels")
header(ws, r, ["Niveau", "Expérience pour passer au suivant", "", "Total depuis le niveau 1"])
XP_FIRST, XP_LEVEL_COUNT = 50, 101   # niveau N : expérience du niveau N−1 + 5 × N² (formule modifiable)
XP_NEEDS = [XP_FIRST] * XP_LEVEL_COUNT
for i in range(XP_LEVEL_COUNT):
    row = r + 1 + i
    put(ws, row, 1, i + 1, BLUE, align=Alignment(horizontal="center"))
    put(ws, row, 2, XP_FIRST if i == 0 else "=B%d+5*A%d^2" % (row - 1, row), BLUE if i == 0 else BLACK, "#,##0", align=Alignment(horizontal="center"))
    put(ws, row, 4, "=SUM($B$%d:B%d)" % (r + 1, row), BLACK, "#,##0", align=Alignment(horizontal="center"))
r += len(XP_NEEDS) + 2
ws.cell(row=r, column=1, value="Gains d'expérience : onglet Monstres. Chaque niveau gagné donne des points de caractéristiques (onglet Caractéristiques).").font = NOTE

# ================================================================== Armes
ws = sheet("Armes", "ARMES DU PERSONNAGE", "Dans l'aventure, on ne porte que le pistolet usé (cristal éteint) pour l'instant.",
           [46, 12, 10, 60, 26])
r = section(ws, 4, "Pistolet usé")
r = params(ws, r, [
    ("Nom affiché", "PISTOLET USÉ", "", "", "weapon.pistol.name"),
    ("Dégâts par balle", 20.0, "PV", "", "weapon.pistol.damage"),
    ("Intervalle entre deux tirs", 0.3, "s", "Tir coup par coup.", "weapon.pistol.interval"),
    ("Chargeur", 10, "balles", "", "weapon.pistol.mag"),
    ("Durée du rechargement", 1.2, "s", "", "weapon.pistol.reload"),
    ("Multiplicateur tir à la tête", 2.0, "×", "Squelettes du mini-jeu ; les créatures de l'aventure n'ont pas encore de tête distincte.", "weapon.pistol.head"),
])
r = section(ws, r, "Aperçu (calculé)")
header(ws, r, ["Mesure", "Valeur", "Unité", "Calcul"])
d, itv, mag, rel = REF["weapon.pistol.damage"], REF["weapon.pistol.interval"], REF["weapon.pistol.mag"], REF["weapon.pistol.reload"]
for i, (a, f, u, n) in enumerate([
        ("Dégâts par seconde (sans recharger)", "=%s/%s" % (d, itv), "PV/s", "dégâts ÷ intervalle"),
        ("Dégâts par seconde (avec rechargement)", "=%s*%s/((%s-1)*%s+%s)" % (d, mag, mag, itv, rel), "PV/s", "un chargeur complet + rechargement"),
        ("Dégâts d'un chargeur", "=%s*%s" % (d, mag), "PV", "")]):
    put(ws, r + 1 + i, 1, a)
    put(ws, r + 1 + i, 2, f, BLACK, "0.0", align=Alignment(horizontal="center"))
    put(ws, r + 1 + i, 3, u)
    put(ws, r + 1 + i, 4, n, NOTE)
r += 5
r = section(ws, r, "Munitions (roue de sélection : maintenir R / X)")
table_mark(ws, r, "ammo")
header(ws, r, ["Munition", "Dégâts en plus", "Objet consommé", "Description", "Identifiant", "Débloquée par (amélioration)", "Cible favorite", "× bonus de la balle contre elle"])
for i, (nm, bonus, item, desc, ident, unl, vs, vsm) in enumerate([
        ("BALLES ORDINAIRES", 0, "", "Infinies.", "base", "", "", None),
        ("BALLES EN BOIS", 10, "BALLES EN BOIS", "Plus de dégâts. Le chargeur se remplit avec ce qu'il reste ; à court, retour aux balles ordinaires.", "wood", "", "", None),
        ("BALLES EN ARGENT", 15, "BALLES EN ARGENT", "Argent poli gravé de runes lunaires : un peu plus de dégâts que le bois, et bonus ×2,5 contre les loups (+37,5 au lieu de +15 ; loups-garous, Grand méchant loup). Recette : quête « Sauver les villageois ».", "silver", "", "wolf", 2.5)]):
    put(ws, r + 1 + i, 1, nm, BLUE)
    put(ws, r + 1 + i, 2, bonus, BLUE, align=Alignment(horizontal="center"))
    put(ws, r + 1 + i, 3, item, BLUE)
    put(ws, r + 1 + i, 4, desc, NOTE).alignment = WRAP
    put(ws, r + 1 + i, 5, ident, GREY)
    put(ws, r + 1 + i, 6, unl, BLUE)
    put(ws, r + 1 + i, 7, vs, BLUE)
    put(ws, r + 1 + i, 8, vsm, BLUE, align=Alignment(horizontal="center"))
r += 5
ws.cell(row=r, column=1, value="Cible favorite : wolf (loup-garou), boar, bramble, champi, moss... Dégâts en plus : ajoutés aux dégâts de l'arme (pistolet usé 20 -> 30 avec des balles en bois). 6 emplacements dans la roue.").font = NOTE
r += 2
r = section(ws, r, "Améliorations du pistolet usé (menu de la sphère, AMÉLIORATIONS)")
table_mark(ws, r, "weapon_upgrades")
header(ws, r, ["Branche", "Nom", "Niveau", "Effet", "Unité", "Rang requis", "Quête requise", "Ingrédient 1", "Quantité 1", "Ingrédient 2", "Quantité 2"])
for i, row_v in enumerate([
        ("mag", "CHARGEUR", 1, 2, "balles en plus", "VOYAGEUR", "", "RONCE", 15, "FEUILLE DE CHAT MOUSSE", 20),
        ("handling", "MANIABILITÉ", 1, 0.15, "rechargement plus rapide (%)", "VOYAGEUR", "", "MINERAI DE BRAISE", 5, "ÉCORCE LUNAIRE", 15),
        ("power", "PUISSANCE MAGIQUE", 1, 5, "dégâts en plus", "VOYAGEUR", "INFILTRER LE DOMAINE DES RONCES", "CŒUR DE RONCE", 1, "", None),
        ("mag", "CHARGEUR", 2, 3, "balles en plus", "AMI DE LA FORÊT", "", "RONCE ÉCARLATE", 15, "RACINE NOUEUSE", 6),
        ("handling", "MANIABILITÉ", 2, 0.15, "rechargement plus rapide (%)", "AMI DE LA FORÊT", "", "MINERAI DE BRAISE", 15, "ÉCORCE LUNAIRE", 30),
        ("power", "PUISSANCE MAGIQUE", 2, 8, "dégâts en plus", "AMI DE LA FORÊT", "", "CŒUR DE RONCE", 3, "ÉPINE MAÎTRESSE", 1),
        ("mag", "CHARGEUR", 3, 4, "balles en plus", "GARDIEN DES SPHÈRES", "", "RACINE MOUSSUE", 10, "DÉFENSE ANCESTRALE", 3),
        ("handling", "MANIABILITÉ", 3, 0.15, "rechargement plus rapide (%)", "GARDIEN DES SPHÈRES", "", "MINERAI DE BRAISE", 30, "FLEUR D'AURORE", 20),
        ("power", "PUISSANCE MAGIQUE", 3, 10, "dégâts en plus", "GARDIEN DES SPHÈRES", "", "CŒUR DE MYCÉLIUM", 4, "CŒUR DE RONCE", 6),
        ("mag", "CHARGEUR", 4, 6, "balles en plus", "HÉROS DES SPHÈRES", "", "CROC D'ÉCORCE", 15, "ŒIL D'AMBRE", 3),
        ("handling", "MANIABILITÉ", 4, 0.15, "rechargement plus rapide (%)", "HÉROS DES SPHÈRES", "", "FLEUR D'AURORE", 25, "RÉSINE D'AMBRE", 10),
        ("power", "PUISSANCE MAGIQUE", 4, 12, "dégâts en plus", "HÉROS DES SPHÈRES", "", "CROC D'ÉCORCE", 25, "ŒIL D'AMBRE", 5),
        ("flame", "FLAMME RANIMÉE", 1, 15, "dégâts en plus", "LÉGENDE DES SPHÈRES", "nq_flamme4", "LARME DE BRUME", 3, "CŒUR DE DIABLOTIN", 2)]):
    for c, v in enumerate(row_v):
        f_ = GREY if c == 0 else BLUE
        put(ws, r + 1 + i, c + 1, v, f_, "0%" if (c == 3 and isinstance(v, float)) else None,
            align=Alignment(horizontal="center") if isinstance(v, (int, float)) else None)
r += 16
r = params(ws, r, [
    ("FLAMME RANIMÉE : niveau minimum du chat mousse", 20, "niv.", "Un chat mousse capturé (enclos ou compagnon) de ce niveau au moins : il rejoint la flamme (retiré de la collection).", "flame.pet_lv"),
])
ws.cell(row=r, column=1, value="Un niveau par ligne. Rang requis : rang de réputation à atteindre (palier du rang : VOYAGEUR 1, AMI DE LA FORÊT 2, GARDIEN 3, HÉROS 4 ; colonne « palier » de l'onglet Réputation). FLAMME RANIMÉE : quête « Rallumer la flamme » (4 habitants, nq_flamme1 à 4) + chat mousse ; elle rallume le cristal bleuté du pistolet. Quête requise : nom d'une quête secondaire (à VALIDER à la sphère). Une munition dont la colonne « Débloquée par » vaut le nom d'une branche est verrouillée tant que cette branche n'est pas achetée (vide : utilisable dès qu'on en possède).").font = NOTE
r += 2
# fusil d'assaut : sphère de la braise (zone 2) — création puis améliorations (identifiants r_*)
r = section(ws, r, "Fusil d'assaut (sphère de la braise, zone 2 : CRÉATION puis AMÉLIORATIONS)")
r = params(ws, r, [
    ("Nom affiché", "FUSIL D'ASSAUT", "", "Arme 1 au choix avec le pistolet usé (inventaire, PERSONNAGE).", "weapon.rifle.name"),
    ("Dégâts par balle", 22, "PV", "× FORCE, comme le pistolet.", "weapon.rifle.damage"),
    ("Intervalle entre deux tirs", 0.12, "s", "Tir automatique (gâchette maintenue).", "weapon.rifle.interval"),
    ("Chargeur", 30, "balles", "", "weapon.rifle.mag"),
    ("Durée du rechargement", 2.0, "s", "", "weapon.rifle.reload"),
])
r = section(ws, r, "Création du fusil d'assaut (sphère de la braise)")
table_mark(ws, r, "rifle_craft")
header(ws, r, ["Ingrédient", "Quantité"])
RIFLE_CRAFT = [("CŒUR DE BRAISE", 1), ("ÉCAILLE DE MAGMA", 10), ("RONCE CALCINÉE", 15), ("CHARBON", 10)]
for i, (n_, q_) in enumerate(RIFLE_CRAFT):
    put(ws, r + 1 + i, 1, n_, BLUE)
    put(ws, r + 1 + i, 2, q_, BLUE, align=Alignment(horizontal="center"))
r += len(RIFLE_CRAFT) + 2
r = section(ws, r, "Améliorations du fusil d'assaut (sphère de la braise, AMÉLIORATIONS)")
table_mark(ws, r, "rifle_upgrades")
header(ws, r, ["Branche", "Nom", "Niveau", "Effet", "Unité", "Rang requis", "Quête requise", "Ingrédient 1", "Quantité 1", "Ingrédient 2", "Quantité 2"])
for i, row_v in enumerate([
        ("r_mag", "CHARGEUR", 1, 10, "balles en plus", "GARDIEN DES SPHÈRES", "", "PIERRE PONCE", 20, "CHARBON", 15),
        ("r_handling", "MANIABILITÉ", 1, 0.15, "rechargement plus rapide (%)", "GARDIEN DES SPHÈRES", "", "CENDRE TIÈDE", 15, "ÉPINE ARDENTE", 10),
        ("r_power", "PUISSANCE MAGIQUE", 1, 4, "dégâts en plus", "GARDIEN DES SPHÈRES", "", "CŒUR DE CRATÈRE", 1, "ÉCAILLE DE MAGMA", 15),
        ("r_rate", "CADENCE", 1, 0.1, "tirs plus rapides (%)", "GARDIEN DES SPHÈRES", "", "RONCE CALCINÉE", 20, "PIERRE PONCE", 15),
        ("r_mag", "CHARGEUR", 2, 15, "balles en plus", "GARDIEN DES SPHÈRES", "", "ÉCLAT D'OBSIDIENNE", 20, "CENDRE TIÈDE", 15),
        ("r_handling", "MANIABILITÉ", 2, 0.15, "rechargement plus rapide (%)", "GARDIEN DES SPHÈRES", "", "PLAQUE DE BASALTE", 12, "DIAMANT BRUT", 1),
        ("r_power", "PUISSANCE MAGIQUE", 2, 6, "dégâts en plus", "GARDIEN DES SPHÈRES", "", "CROC DE LAVE", 2, "CŒUR DE BRAISE", 2),
        ("r_rate", "CADENCE", 2, 0.1, "tirs plus rapides (%)", "GARDIEN DES SPHÈRES", "", "ÉPINE ARDENTE", 20, "PLAQUE DE BASALTE", 10)]):
    for c, v in enumerate(row_v):
        f_ = GREY if c == 0 else BLUE
        put(ws, r + 1 + i, c + 1, v, f_, "0%" if (c == 3 and isinstance(v, float)) else None,
            align=Alignment(horizontal="center") if isinstance(v, (int, float)) else None)
r += 10
ws.cell(row=r, column=1, value="Mêmes règles que le pistolet. Les branches commencent par r_ (fusil). Les effets s'ajoutent niveau par niveau ; CADENCE : intervalle entre deux tirs réduit de ce pourcentage.").font = NOTE
r += 2
# onde de choc : sphère des échos (quête « Le chant des sphères ») — création puis améliorations (identifiants s_*)
r = section(ws, r, "Onde de choc (sphère des échos : CRÉATION puis AMÉLIORATIONS)")
r = params(ws, r, [
    ("Nom affiché", "ONDE DE CHOC", "", "Arme 1 au choix (inventaire, PERSONNAGE). Une onde en éventail devant soi touche tous les monstres dedans.", "weapon.shock.name"),
    ("Dégâts par monstre touché", 120, "PV", "× FORCE, comme le pistolet. + dommages fixes des équipements, critique, poison. Une onde toutes les 5 s contre un tir toutes les 0,3 s pour le pistolet : il lui faut bien plus de dégâts par coup.", "weapon.shock.damage"),
    ("Temps de rechargement entre deux ondes", 5, "s", "", "weapon.shock.cooldown"),
    ("Portée de l'onde", 7.0, "m", "", "weapon.shock.range"),
    ("Demi-angle de l'éventail", 60.0, "°", "60° = éventail de 120° devant soi.", "weapon.shock.angle"),
    ("Chance de coup critique de base", 0.35, "", "Propre à l'onde (le pistolet : stats.crit_base). Les bonus de CHANCE CRITIQUE des équipements s'y ajoutent.", "weapon.shock.crit"),
    ("Munitions spéciales consommées par onde", 10, "balles", "Avec des balles spéciales choisies dans la roue (R / X maintenu). Balles ordinaires : gratuites et infinies.", "weapon.shock.ammo_cost"),
    ("Multiplicateur du bonus de munition", 5.0, "×", "Bonus de dégâts de la balle (onglet Munitions) × ce nombre, pour chaque monstre touché. Le ×N contre une famille (balles en argent) s'applique aussi.", "weapon.shock.ammo_mult"),
])
r = section(ws, r, "Création de l'onde de choc (sphère des échos)")
table_mark(ws, r, "shock_craft")
header(ws, r, ["Ingrédient", "Quantité"])
SHOCK_CRAFT = [("RACINE NOUEUSE", 15), ("RACINE MOUSSUE", 8), ("RACINE CENDRÉE", 5), ("TRUFFE NOIRE", 6), ("DÉFENSE ANCESTRALE", 1)]
for i, (n_, q_) in enumerate(SHOCK_CRAFT):
    put(ws, r + 1 + i, 1, n_, BLUE)
    put(ws, r + 1 + i, 2, q_, BLUE, align=Alignment(horizontal="center"))
r += len(SHOCK_CRAFT) + 2
r = section(ws, r, "Améliorations de l'onde de choc (sphère des échos)")
table_mark(ws, r, "shock_upgrades")
header(ws, r, ["Branche", "Nom", "Niveau", "Effet", "Unité", "Rang requis", "Quête requise", "Ingrédient 1", "Quantité 1", "Ingrédient 2", "Quantité 2"])
for i, row_v in enumerate([
        ("s_range", "PORTÉE", 1, 1.5, "mètres en plus", "PROTECTEUR", "", "RACINE NOUEUSE", 12, "TRUFFE NOIRE", 4),
        ("s_reload", "RECHARGEMENT", 1, 0.12, "rechargement plus rapide (%)", "PROTECTEUR", "", "RACINE MOUSSUE", 10, "ÉCORCE LUNAIRE", 20),
        ("s_power", "PUISSANCE", 1, 20, "dégâts en plus", "PROTECTEUR", "", "DÉFENSE ANCESTRALE", 1, "CŒUR DE RONCE", 2),
        ("s_range", "PORTÉE", 2, 1.5, "mètres en plus", "GARDIEN DES SPHÈRES", "", "RACINE CENDRÉE", 12, "HERBE DE LUNE", 6),
        ("s_reload", "RECHARGEMENT", 2, 0.12, "rechargement plus rapide (%)", "GARDIEN DES SPHÈRES", "", "CŒUR DE MYCÉLIUM", 2, "RACINE MOUSSUE", 15),
        ("s_power", "PUISSANCE", 2, 30, "dégâts en plus", "GARDIEN DES SPHÈRES", "", "DÉFENSE ANCESTRALE", 2, "CROC D'ÉCORCE", 8),
        ("s_range", "PORTÉE", 3, 2.0, "mètres en plus", "HÉROS DES SPHÈRES", "", "ÉCORCE ANCIENNE", 12, "BOIS NOUEUX", 10),
        ("s_reload", "RECHARGEMENT", 3, 0.12, "rechargement plus rapide (%)", "HÉROS DES SPHÈRES", "", "RÉSINE D'AMBRE", 15, "CORNE VERTE", 8),
        ("s_power", "PUISSANCE", 3, 40, "dégâts en plus", "HÉROS DES SPHÈRES", "", "GRAINE DU PREMIER ARBRE", 1, "DÉFENSE ANCESTRALE", 3),
        ("s_range", "PORTÉE", 4, 2.0, "mètres en plus", "LÉGENDE DES SPHÈRES", "", "LARME DE BRUME", 2, "CORNE ÉCARLATE", 8),
        ("s_reload", "RECHARGEMENT", 4, 0.12, "rechargement plus rapide (%)", "LÉGENDE DES SPHÈRES", "", "CŒUR DE DIABLOTIN", 1, "RÉSINE D'AMBRE", 20),
        ("s_power", "PUISSANCE", 4, 50, "dégâts en plus", "LÉGENDE DES SPHÈRES", "", "CŒUR DE DIABLOTIN", 2, "LARME DE BRUME", 2)]):
    for c, v in enumerate(row_v):
        f_ = GREY if c == 0 else BLUE
        put(ws, r + 1 + i, c + 1, v, f_, "0%" if (c == 3 and isinstance(v, float) and v < 1) else None,
            align=Alignment(horizontal="center") if isinstance(v, (int, float)) else None)
r += 14
ws.cell(row=r, column=1, value="Branches s_ (onde de choc). Rangs : deux rangs au-dessus du pistolet pour les niveaux 1 et 2 (pistolet VOYAGEUR / AMI DE LA FORÊT -> onde PROTECTEUR / GARDIEN), puis un rang par niveau jusqu'au dernier rang. Pas de palier d'amélioration (colonne « palier » du pistolet) : seul le rang compte.").font = NOTE
r += 2
r = section(ws, r, "Armes à venir (à définir)")
header(ws, r, ["Arme", "Dégâts", "Intervalle (s)", "Chargeur", "Comment l'obtenir"])
for i in range(4):
    for c in range(1, 6):
        put(ws, r + 1 + i, c, None, fill=TODO_FILL)

# ================================================================== Caractéristiques
ws = sheet("Caractéristiques", "CARACTÉRISTIQUES DU PERSONNAGE", "Points gagnés à chaque niveau, répartis dans l'inventaire (onglet PERSONNAGE).",
           [40, 14, 14, 46, 16, 4, 4, 4, 4, 4, 4, 22])
r = section(ws, 4, "Règles générales")
r = params(ws, r, [
    ("Points de caractéristiques par niveau gagné", 5, "points", "Comme les points de caractéristiques de Dofus.", "stats.points_per_level"),
    ("PV maximum en plus par niveau gagné", 5, "PV", "S'ajoute aux points de caractéristiques à chaque niveau.", "stats.hp_per_level"),
    ("Chance de coup critique de base", 0.05, "%", "Avant les équipements (caractéristique COUP CRITIQUE).", "stats.crit_base"),
    ("Multiplicateur de dégâts d'un coup critique", 1.5, "×", "Critique = dégâts × ce nombre × (100 % + PRÉCISION (air) + équipements (DÉGÂTS CRITIQUES)). Ex. pistolet 20 + balle en bois 10 = 30 ; 100 % de PRÉCISION et 100 % d'objets : 30 × 1,5 × 3 = 135.", "stats.crit_mult"),
    ("Multiplicateur de dégâts d'un tir dans la tête", 1.5, "×", "Créatures de l'aventure (haut du corps). Cumulable avec le critique.", "stats.head_mult"),
])
r = section(ws, r, "Les quatre éléments (lus par le jeu)")
table_mark(ws, r, "stats")
header(ws, r, ["Identifiant", "Nom", "Élément", "Effet de chaque palier", "Valeur par palier"])
for i, (sid, nm, el, eff, val) in enumerate([("fire", "VITALITÉ", "Feu", "+2 PV maximum", 2), ("earth", "FORCE", "Terre", "+1 % de dégâts", 0.01),
                                              ("air", "PRÉCISION", "Air", "+2 % de dégâts critiques", 0.02), ("water", "CHANCE", "Eau", "+2 % de butin (ressources communes et rares)", 0.02)]):
    put(ws, r + 1 + i, 1, sid, GREY)
    put(ws, r + 1 + i, 2, nm, BLUE)
    put(ws, r + 1 + i, 3, el, BLUE)
    put(ws, r + 1 + i, 4, eff, NOTE)
    put(ws, r + 1 + i, 5, val, BLUE, "0%" if isinstance(val, float) else None, align=Alignment(horizontal="center"))
r += 6
ws.cell(row=r, column=1, value="Butin : la chance de chaque ressource est multipliée par (1 + bonus) ; ex. 25 % avec +10 % -> 27,5 %.").font = NOTE
r += 2
r = section(ws, r, "Coût d'un palier selon les paliers déjà obtenus (lu par le jeu)")
table_mark(ws, r, "stat_costs")
header(ws, r, ["Identifiant", "À partir de (paliers déjà obtenus)", "Points par palier"])
row_i = 0
for sid, steps in [("fire", [(0, 1)]), ("earth", [(0, 1), (50, 2), (100, 3)]), ("air", [(0, 1), (50, 2), (100, 3)]), ("water", [(0, 1), (20, 2), (50, 3)])]:
    for frm, cost in steps:
        put(ws, r + 1 + row_i, 1, sid, GREY)
        put(ws, r + 1 + row_i, 2, frm, BLUE, align=Alignment(horizontal="center"))
        put(ws, r + 1 + row_i, 3, cost, BLUE, align=Alignment(horizontal="center"))
        row_i += 1
r += row_i + 2
ws.cell(row=r, column=1, value="Ex. FORCE : 1 point par palier jusqu'à 50 paliers, puis 2 points par palier, puis 3 à partir de 100 (comme Dofus).").font = NOTE

# ================================================================== Monstres
ws = sheet("Monstres", "MONSTRES (créatures hostiles)", "Barre de vie ROUGE avec niveau quand on les vise.",
           [44, 12, 12, 12, 12, 12, 12, 12, 12, 12, 4, 22])
ws.column_dimensions["D"].width = 14
r = section(ws, 4, "EXPÉRIENCE GAGNÉE EN TUANT UN MONSTRE (type × niveau du monstre × écart de niveau avec toi)")
XP_MON = [("bramble", "Ronceux", 5, 2.5), ("champi", "Champignard", 10, 5), ("wolf", "Loup-garou", 12, 4),
          ("boar", "Sanglier-racine", 9, 3),
          ("lavaslime", "Slime de lave (zone 2)", 14, 4), ("limule", "Limule de braise (zone 2)", 14, 4),
          ("charred", "Ronceux calciné (zone 2)", 16, 5), ("magmadrake", "Dragonnet de magma (zone 2)", 18, 5), ("sylvan", "Arbre ancien (bords de la zone 1)", 22, 5), ("imp", "Diablotin (bords de la zone 1)", 22, 5),
          ("wraith", "Spectre des brumes (bords de la zone 1)", 24, 5.5), ("alpha", "Ronceux alpha (maître du donjon, niveau alpha.level)", 60, 0)]
rows_ = []
for mid_, mn_, b_, pl_ in XP_MON:
    rows_.append(("%s : XP au niveau 1" % mn_, b_, "XP", "XP d'un monstre de ton niveau = ce nombre + (XP par niveau) × (niveau du monstre − 1), arrondi à l'entier inférieur." if mid_ == "bramble" else "", "xp.%s.base" % mid_))
    rows_.append(("%s : XP en plus par niveau" % mn_, pl_, "XP", "Ex. Ronceux 5 et 2,5 : niv. 1 → 5, niv. 2 → 7, niv. 5 → 15." if mid_ == "bramble" else "", "xp.%s.per_level" % mid_))
r = params(ws, r, rows_ + [
    ("Écart de niveau sans pénalité", 2, "niv.", "Jusqu'à ce nombre de niveaux d'écart (au-dessus ou en dessous de toi) : 100 % de l'XP.", "xp.gap.free"),
    ("Perte par niveau d'écart : monstre PLUS FAIBLE", 0.08, "%", "Au-delà de l'écart libre, chaque niveau d'écart retire ce pourcentage. Ex. toi niv. 10, Ronceux niv. 1 : 9 − 2 = 7 niveaux → −56 % → 2 XP au lieu de 5.", "xp.gap.below_step"),
    ("Perte par niveau d'écart : monstre PLUS FORT", 0.1, "%", "Même principe pour un monstre bien plus fort que toi (évite les gros gains si une faille permet de le tuer).", "xp.gap.above_step"),
    ("Part minimale de l'XP", 0.05, "%", "L'écart ne descend jamais sous cette part.", "xp.gap.min"),
    ("XP minimale par monstre", 1, "XP", "Un monstre tué rapporte toujours au moins ceci.", "xp.min"),
])
ws.cell(row=r, column=1, value="Exemples (calculés par le classeur avec les valeurs ci-dessus) : XP reçue selon TON niveau (lignes) et le monstre (colonnes).").font = NOTE
r += 1
XP_EX = [("bramble", 1), ("bramble", 5), ("champi", 1), ("champi", 10), ("champi", 20), ("wolf", 20), ("boar", 30)]
header(ws, r, ["Ton niveau"] + ["%s niv. %d" % ({"bramble": "Ronceux", "champi": "Champi.", "wolf": "Loup", "boar": "Sanglier"}[m_], l_) for m_, l_ in XP_EX])
for i_, pl in enumerate([1, 3, 5, 10, 15, 20, 30]):
    row = r + 1 + i_
    put(ws, row, 1, pl, BOLD, align=Alignment(horizontal="center"))
    for j_, (m_, l_) in enumerate(XP_EX):
        base_ = "ROUNDDOWN(%s+%s*(%d-1),0)" % (REF["xp.%s.base" % m_], REF["xp.%s.per_level" % m_], l_)
        d_ = "(%d-A%d)" % (l_, row)
        f_ = "IF(ABS(%s)<=%s,1,MAX(%s,1-IF(%s<0,%s,%s)*(ABS(%s)-%s)))" % (d_, REF["xp.gap.free"], REF["xp.gap.min"], d_, REF["xp.gap.below_step"], REF["xp.gap.above_step"], d_, REF["xp.gap.free"])
        put(ws, row, 2 + j_, "=MAX(%s,ROUNDDOWN(%s*%s,0))" % (REF["xp.min"], base_, f_), BLACK, "0", align=Alignment(horizontal="center"))
r += 9
r = section(ws, r, "VARIANTES DES MONSTRES (3 par type ; le loup-garou reste unique). Même XP et mêmes ressources ; équipements répartis (butin plus bas)")
r = params(ws, r, [
    ("Ronceux (variante 1) : nom", "RONCEUX", "", "Griffe + caillou lancé + bond. Équipements : amulette et anneau.", "bramble.v1.name"),
    ("Ronceux (variante 1) : teinte", "#FFFFFF", "", "Couleur multipliée sur le modèle (#FFFFFF = couleurs d'origine).", "bramble.v1.color"),
    ("Ronceux (variante 1) : part des apparitions", 0.5, "", "Les parts des 3 variantes sont relatives (0,5 / 0,3 / 0,2 = 50 %, 30 %, 20 %).", "bramble.v1.weight"),
    ("Ronceux épineux (variante 2) : nom", "RONCEUX ÉPINEUX", "", "Griffe + VOLÉE D'ÉPINES (éventail) + ÉPINES SURGISSANTES sous toi. Équipements : ceinture et bottes.", "bramble.v2.name"),
    ("Ronceux épineux : teinte", "#9C7BFF", "", "Violet.", "bramble.v2.color"),
    ("Ronceux épineux : part des apparitions", 0.3, "", "", "bramble.v2.weight"),
    ("Volée d'épines : dégâts par épine", 3, "PV", "× multiplicateur de dégâts du niveau.", "bramble.v2.thorn_dmg"),
    ("Volée d'épines : nombre", 3, "", "En éventail.", "bramble.v2.thorn_count"),
    ("Volée d'épines : écart entre deux épines", 0.22, "rad", "", "bramble.v2.thorn_spread"),
    ("Volée d'épines : vitesse", 17, "m/s", "", "bramble.v2.thorn_speed"),
    ("Épines surgissantes : dégâts", 7, "PV", "Cercle rouge sous toi, puis les épines jaillissent : bouge !", "bramble.v2.spike_dmg"),
    ("Épines surgissantes : rayon", 1.6, "m", "", "bramble.v2.spike_radius"),
    ("Épines surgissantes : délai", 1.0, "s", "", "bramble.v2.spike_delay"),
    ("Épines surgissantes : recharge", 7, "s", "+ 0 à 3 s au hasard.", "bramble.v2.spike_cd"),
    ("Ronceux écarlate (variante 3) : nom", "RONCEUX ÉCARLATE", "", "Griffe (souvent DOUBLE) + ONDE DE RONCES (saute par-dessus). Équipement : cape.", "bramble.v3.name"),
    ("Ronceux écarlate : teinte", "#FF6A5A", "", "Rouge.", "bramble.v3.color"),
    ("Ronceux écarlate : part des apparitions", 0.2, "", "", "bramble.v3.weight"),
    ("Double griffe : chance", 0.6, "%", "Chance d'enchaîner un 2e coup de griffe.", "bramble.v3.combo_chance"),
    ("Onde de ronces : dégâts", 7, "PV", "× multiplicateur de dégâts du niveau.", "bramble.v3.wave_dmg"),
    ("Onde de ronces : rayon max", 7, "m", "", "bramble.v3.wave_radius"),
    ("Onde de ronces : vitesse", 8, "m/s", "", "bramble.v3.wave_speed"),
    ("Onde de ronces : préparation", 0.9, "s", "Griffes plantées au sol, il rougeoie.", "bramble.v3.wave_windup"),
    ("Onde de ronces : recharge", 8, "s", "+ 0 à 3 s au hasard.", "bramble.v3.wave_cd"),
    ("Champignard (variante 1) : nom", "CHAMPIGNARD", "", "Coup de chapeau + spore + nuage toxique + ronde mycélienne. Équipements : amulette et anneau.", "champi.v1.name"),
    ("Champignard (variante 1) : teinte", "#FFFFFF", "", "", "champi.v1.color"),
    ("Champignard (variante 1) : part des apparitions", 0.5, "", "", "champi.v1.weight"),
    ("Champignard azur (variante 2) : nom", "CHAMPIGNARD AZUR", "", "Coup de chapeau + GERBE DE SPORES (éventail) + BOND ÉCRASANT (onde au sol). Équipements : ceinture et bottes.", "champi.v2.name"),
    ("Champignard azur : teinte", "#7FB8FF", "", "Bleu.", "champi.v2.color"),
    ("Champignard azur : part des apparitions", 0.3, "", "", "champi.v2.weight"),
    ("Gerbe de spores : nombre", 3, "", "Dégâts d'une spore normale chacune.", "champi.v2.burst_count"),
    ("Gerbe de spores : écart", 0.3, "rad", "", "champi.v2.burst_spread"),
    ("Bond écrasant : dégâts", 6, "PV", "× multiplicateur de dégâts du niveau, dans le rayon à l'atterrissage.", "champi.v2.slam_dmg"),
    ("Bond écrasant : rayon", 2.6, "m", "× taille du champignard (au moins 0,8).", "champi.v2.slam_radius"),
    ("Bond écrasant : recharge", 8, "s", "+ 0 à 3 s au hasard.", "champi.v2.slam_cd"),
    ("Champignard rouille (variante 3) : nom", "CHAMPIGNARD ROUILLE", "", "Coup de chapeau + PLUIE DE SPORES (nuage qui tombe sur toi après un avertissement) + ronde mycélienne. Équipement : cape.", "champi.v3.name"),
    ("Champignard rouille : teinte", "#FFA05A", "", "Orange.", "champi.v3.color"),
    ("Champignard rouille : part des apparitions", 0.2, "", "", "champi.v3.weight"),
    ("Pluie de spores : délai", 1.3, "s", "Le cercle au sol prévient ; le nuage (dégâts du nuage toxique) tombe ensuite.", "champi.v3.rain_delay"),
    ("Pluie de spores : recharge", 9, "s", "+ 0 à 3 s au hasard.", "champi.v3.rain_cd"),
    ("Sanglier-racine (variante 1) : nom", "SANGLIER-RACINE", "", "Coup de boutoir + charge + sillon de racines.", "boar.v1.name"),
    ("Sanglier-racine (variante 1) : teinte", "#FFFFFF", "", "", "boar.v1.color"),
    ("Sanglier-racine (variante 1) : part des apparitions", 0.5, "", "", "boar.v1.weight"),
    ("Sanglier moussu (variante 2) : nom", "SANGLIER MOUSSU", "", "Coup de boutoir + DOUBLE CHARGE (il recharge aussitôt) + PIÉTINEMENT (onde au sol : saute).", "boar.v2.name"),
    ("Sanglier moussu : teinte", "#8FE07A", "", "Vert.", "boar.v2.color"),
    ("Sanglier moussu : part des apparitions", 0.3, "", "", "boar.v2.weight"),
    ("Piétinement : dégâts", 6, "PV", "× multiplicateur de dégâts du niveau.", "boar.v2.stomp_dmg"),
    ("Piétinement : rayon max", 6, "m", "", "boar.v2.stomp_radius"),
    ("Piétinement : recharge", 8, "s", "+ 0 à 3 s au hasard.", "boar.v2.stomp_cd"),
    ("Sanglier cendré (variante 3) : nom", "SANGLIER CENDRÉ", "", "Coup de boutoir + TRIPLE SILLON (trois lignes de racines en éventail), pas de charge.", "boar.v3.name"),
    ("Sanglier cendré : teinte", "#B0A8A0", "", "Gris cendre.", "boar.v3.color"),
    ("Sanglier cendré : part des apparitions", 0.2, "", "", "boar.v3.weight"),
    ("Triple sillon : écart entre deux lignes", 0.35, "rad", "", "boar.v3.root_spread"),
])
r = section(ws, r, "Ronceux — gobelin de ronces corrompu par la sphère rouge (forêts denses, loin de l'eau)")
r = params(ws, r, [
    ("Nom affiché", "RONCEUX", "", "", "bramble.name"),
    ("Distance de détection", 24, "m", "Il attaque si on s'approche à moins de cette distance.", "bramble.aggro_r"),
    ("Distance d'abandon", 55, "m", "Trop loin de nous ou de son territoire : il abandonne.", "bramble.leash_r"),
    ("Vitesse de marche (niveau 1)", 1.6, "m/s", "", "bramble.walk"),
    ("Vitesse de course (niveau 1)", 6.2, "m/s", "", "bramble.run"),
    ("Taille (niveau 1)", 1.25, "×", "Environ 1,5 m.", "bramble.scale"),
])
r = section(ws, r, "Attaques du Ronceux (dégâts du niveau 1, multipliés par le niveau : tableau plus bas)")
r = params(ws, r, [
    ("Griffe : dégâts", 5, "PV", "Fonce, frappe, puis s'enfuit en courant avant de revenir (harcèlement).", "bramble.claw_dmg"),
    ("Griffe : portée", 2.3, "m", "", "bramble.claw_range"),
    ("Caillou : dégâts", 5, "PV", "Lancé en cloche vers notre position : esquivable.", "bramble.rock_dmg"),
    ("Caillou : vitesse", 13, "m/s", "Plus bas = plus facile à esquiver.", "bramble.rock_speed"),
    ("Caillou : distance min", 8, "m", "Il ne lance qu'entre ces deux distances.", "bramble.rock_min"),
    ("Caillou : distance max", 20, "m", "", "bramble.rock_max"),
    ("Bond d'épines : dégâts", 10, "PV", "S'accroupit en rougeoyant 0,7 s (on le voit venir), bondit, onde d'épines.", "bramble.leap_dmg"),
    ("Bond d'épines : rayon de l'onde", 2.6, "m", "", "bramble.leap_radius"),
    ("Bond d'épines : temps de recharge", 12, "s", "+ 0 à 5 s au hasard.", "bramble.leap_cd"),
])
r = section(ws, r, "Apparition du Ronceux")
r = params(ws, r, [
    ("Chance par zone de 128 m", 0.6, "%", "Seulement en forêt dense, loin de l'eau, des chemins et des lieux.", "bramble.spawn_chance"),
    ("Nombre par zone : minimum", 1, "", "Tiré au hasard entre le minimum et le maximum.", "bramble.count_min"),
    ("Nombre par zone : maximum", 3, "", "", "bramble.count_max"),
    ("Jamais à moins de (de la stèle)", 280, "m", "Zone sûre autour de la stèle.", "bramble.safe_r"),
    ("Jamais à plus de (de la stèle)", 99999, "m", "Pour limiter le Ronceux à un anneau autour de la stèle (99999 = partout).", "bramble.max_dist"),
    ("Densité de forêt minimale", 0.55, "", "0 = n'importe où, 1 = cœur des forêts les plus denses seulement.", "bramble.min_density"),
    ("Hauteur minimale au-dessus de l'eau", 3, "m", "Le tient loin des berges.", "bramble.water_margin"),
    ("Niveau max dans le monde ouvert", 5, "niv.", "Les niveaux au-delà (6, 7) sont réservés au Domaine de la ronce (Ronceux alpha), 8 à 15 au mode ancestral.", "bramble.world_max_level"),
    ("Zones où il est plus rare", "mushroom_zone, twisted_wood, wolf_den, boar_wallow, edge_north, edge_east, edge_south, edge_se", "", "Domaines des autres monstres : moins de Ronceux (voir ci-dessous). Identifiants séparés par des virgules.", "bramble.reduced_zone"),
    ("… chance d'apparition multipliée par", 0.5, "×", "0,5 = deux fois moins de Ronceux dans cette zone.", "bramble.reduced_mult"),
    ("Chasse aux chats mousse : rayon", 14, "m", "Ronceux et champignards attaquent un chat mousse qui passe à cette distance (le joueur reste prioritaire).", "monsters.hunt_r"),
])
r = section(ws, r, "Niveaux du Ronceux")
table_mark(ws, r, "bramble_levels")
header(ws, r, ["Niveau", "PV", "× dégâts", "× vitesse", "× taille", "Réputation gagnée", "XP (même niveau)", "Griffe", "Caillou", "Bond", "Tirs de pistolet"])
lv_first = r + 1
LEVELS = [(1, 100, 1.0, 1.0, 1.0), (2, 160, 1.2, 1.04, 1.05), (3, 230, 1.4, 1.08, 1.1), (4, 310, 1.6, 1.12, 1.15), (5, 400, 1.8, 1.16, 1.2),
          (6, 500, 2.0, 1.2, 1.25), (7, 620, 2.2, 1.24, 1.3),
          # 8 à 15 : réservés au Domaine de la ronce ANCESTRAL (salles niv. 5 → 15, maîtres niv. 15)
          (8, 760, 2.4, 1.26, 1.33), (9, 920, 2.6, 1.28, 1.36), (10, 1100, 2.8, 1.3, 1.39), (11, 1300, 3.0, 1.32, 1.42),
          (12, 1520, 3.2, 1.34, 1.45), (13, 1760, 3.4, 1.36, 1.48), (14, 2020, 3.6, 1.38, 1.51), (15, 2300, 3.8, 1.4, 1.54)]
for i, (lv, hp, dm, sp, sc) in enumerate(LEVELS):
    row = lv_first + i
    put(ws, row, 1, lv, BLUE, align=Alignment(horizontal="center"))
    put(ws, row, 2, hp, BLUE, align=Alignment(horizontal="center"))
    put(ws, row, 3, dm, BLUE, '"×"0.00', align=Alignment(horizontal="center"))
    put(ws, row, 4, sp, BLUE, '"×"0.00', align=Alignment(horizontal="center"))
    put(ws, row, 5, sc, BLUE, '"×"0.00', align=Alignment(horizontal="center"))
    put(ws, row, 6, 5, BLUE, align=Alignment(horizontal="center"))
    put(ws, row, 7, "=ROUNDDOWN(%s+%s*(A%d-1),0)" % (REF["xp.bramble.base"], REF["xp.bramble.per_level"], row), BLACK, "0", align=Alignment(horizontal="center"))
    put(ws, row, 8, "=ROUND(%s*C%d,1)" % (REF["bramble.claw_dmg"], row), BLACK, "0.#", align=Alignment(horizontal="center"))
    put(ws, row, 9, "=ROUND(%s*C%d,1)" % (REF["bramble.rock_dmg"], row), BLACK, "0.#", align=Alignment(horizontal="center"))
    put(ws, row, 10, "=ROUND(%s*C%d,1)" % (REF["bramble.leap_dmg"], row), BLACK, "0.#", align=Alignment(horizontal="center"))
    put(ws, row, 11, "=ROUNDUP(B%d/%s,0)" % (row, REF["weapon.pistol.damage"]), BLACK, "0", align=Alignment(horizontal="center"))
r = lv_first + len(LEVELS) + 1
ws.cell(row=r, column=1, value="Réputation : gagnée quand on le bat. Colonnes noires : expérience pour un joueur du même niveau (réglages en haut de l'onglet), dégâts réels par niveau et balles de pistolet usé pour le tuer.").font = NOTE
r += 2
r = section(ws, r, "Niveau du Ronceux selon la distance à la stèle (chaque monstre aura son propre réglage)")
r = params(ws, r, [
    ("Distance où l'on est « au niveau 1 »", 350, "m", "En deçà : niveau 1 très probable, niveau 5 quasi impossible.", "bramble.lv_dist_min"),
    ("Distance où l'on est « au niveau max »", 1700, "m", "Au-delà (bords de la carte) : niveau max le plus probable.", "bramble.lv_dist_max"),
    ("Dispersion", 0.6, "niv.", "Plus grand = plus de surprises (niveaux éloignés du niveau attendu).", "bramble.lv_spread"),
])
ws.cell(row=r - 1, column=1, value=("Calcul : niveau attendu = 1 + 4 × (distance − min) / (max − min), borné entre 1 et 5 ; "
                                    "chaque niveau a un poids exp(−(niveau − attendu)² / (2 × dispersion²)).")).font = NOTE
r += 1
ws.cell(row=r, column=1, value="Aperçu : probabilité de chaque niveau selon la distance (calculé)").font = BOLD
r += 1
header(ws, r, ["Distance à la stèle (m)", "Niv. 1", "Niv. 2", "Niv. 3", "Niv. 4", "Niv. 5", "Niveau moyen", "Niveau attendu"])
dmin, dmax, spread = REF["bramble.lv_dist_min"], REF["bramble.lv_dist_max"], REF["bramble.lv_spread"]
for i, dist in enumerate([350, 500, 650, 800, 1000, 1200, 1400, 1550, 1700, 2000]):
    row = r + 1 + i
    put(ws, row, 1, dist, BLUE, align=Alignment(horizontal="center"))
    exp_cell = "H%d" % row
    put(ws, row, 8, "=1+4*MIN(1,MAX(0,(A%d-%s)/(%s-%s)))" % (row, dmin, dmax, dmin), BLACK, "0.00", align=Alignment(horizontal="center"))
    ws_terms = ["EXP(-((%d-%s)^2)/(2*%s^2))" % (L, exp_cell, spread) for L in range(1, 6)]
    total = "+".join(ws_terms)
    for L in range(1, 6):
        put(ws, row, 1 + L, "=%s/(%s)" % (ws_terms[L - 1], total), BLACK, "0%", align=Alignment(horizontal="center"))
    put(ws, row, 7, "=SUMPRODUCT({1,2,3,4,5},B%d:F%d)" % (row, row), BLACK, "0.0", align=Alignment(horizontal="center"))
r += 12
ws.cell(row=r, column=1, value="Repères : la stèle est au centre, les lieux du bord sont à 1 450 – 2 100 m, le bord de la carte à environ 1 800 m (2 500 m dans les coins).").font = NOTE
r += 2

r = section(ws, r, "Butin des monstres (lu par le jeu ; tiré à chaque monstre vaincu)")
table_mark(ws, r, "loot")
header(ws, r, ["Monstre", "Ressource", "Chance", "Quantité min", "Quantité max", "Type", "Identifiant monstre"])
# ressource commune : une par monstre (variante comprise, identifiant « monstre.vN ») ; rare : une par famille
LOOT_ROWS = [("RONCEUX", "bramble.v1", [("RONCE", 0)]), ("RONCEUX ÉPINEUX", "bramble.v2", [("RONCE ÉPINEUSE", 0)]),
             ("RONCEUX ÉCARLATE", "bramble.v3", [("RONCE ÉCARLATE", 0)]), ("RONCEUX (toutes variantes)", "bramble", [("CŒUR DE RONCE", 1)]),
             ("CHAMPIGNARD", "champignard.v1", [("SPORES DE CHAMPIGNARD", 0)]), ("CHAMPIGNARD AZUR", "champignard.v2", [("SPORES AZUR", 0)]),
             ("CHAMPIGNARD ROUILLE", "champignard.v3", [("SPORES ROUILLE", 0)]), ("CHAMPIGNARD (toutes variantes)", "champignard", [("CŒUR DE MYCÉLIUM", 1)]),
             ("LOUP-GAROU", "wolf", [("CROC D'ÉCORCE", 0), ("ŒIL D'AMBRE", 1)]),
             ("SANGLIER-RACINE", "boar.v1", [("RACINE NOUEUSE", 0)]), ("SANGLIER MOUSSU", "boar.v2", [("RACINE MOUSSUE", 0)]),
             ("SANGLIER CENDRÉ", "boar.v3", [("RACINE CENDRÉE", 0)]), ("SANGLIER-RACINE (toutes variantes)", "boar", [("DÉFENSE ANCESTRALE", 1)]),
             # zone 2 (volcanique)
             ("SLIME DE LAVE", "lavaslime.v1", [("PIERRE PONCE", 0)]), ("SLIME D'OBSIDIENNE", "lavaslime.v2", [("ÉCLAT D'OBSIDIENNE", 0)]),
             ("SLIME DE LAVE (toutes variantes)", "lavaslime", [("CŒUR DE CRATÈRE", 1)]),
             ("LIMULE DE BRAISE", "limule.v1", [("CHARBON", 0)]), ("LIMULE DE CENDRE", "limule.v2", [("CENDRE TIÈDE", 0)]),
             ("LIMULE DE BRAISE (toutes variantes)", "limule", [("DIAMANT BRUT", 1)]),
             ("RONCEUX CALCINÉ", "charred.v1", [("RONCE CALCINÉE", 0)]), ("RONCEUX ARDENT", "charred.v2", [("ÉPINE ARDENTE", 0)]),
             ("RONCEUX CALCINÉ (toutes variantes)", "charred", [("CŒUR DE BRAISE", 1)]),
             ("DRAGONNET DE MAGMA", "magmadrake.v1", [("ÉCAILLE DE MAGMA", 0)]), ("DRAGONNET D'OBSIDIENNE", "magmadrake.v2", [("PLAQUE DE BASALTE", 0)]),
             ("DRAGONNET DE MAGMA (toutes variantes)", "magmadrake", [("CROC DE LAVE", 1)])]
for (_i, _n, _rr, _mid, _mn, _d, _en) in LOOT_DEFS:
    for row_ in LOOT_ROWS:
        if row_[1] == _mid:
            row_[2].append((_n, _rr))
            break
    else:
        LOOT_ROWS.append((_mn.upper(), _mid, [(_n, _rr)]))
# chances retouchées dans le classeur (monstre, ressource) -> chance
LOOT_CHANCE = {('bramble.v1', 'RONCE'): 0.35, ('bramble.v2', 'RONCE ÉPINEUSE'): 0.35, ('bramble.v3', 'RONCE ÉCARLATE'): 0.35, ('bramble', 'CŒUR DE RONCE'): 0.08, ('champignard.v1', 'SPORES DE CHAMPIGNARD'): 0.3, ('champignard.v2', 'SPORES AZUR'): 0.3, ('champignard.v3', 'SPORES ROUILLE'): 0.3, ('champignard', 'CŒUR DE MYCÉLIUM'): 0.06, ('boar.v1', 'RACINE NOUEUSE'): 0.3, ('boar.v2', 'RACINE MOUSSUE'): 0.3, ('boar.v3', 'RACINE CENDRÉE'): 0.3, ('boar', 'DÉFENSE ANCESTRALE'): 0.06, ('moss', 'PERLE DE MOUSSE'): 0.01, ('bunny', 'DUVET DE LUCIOLE'): 0.3, ('bunny', 'LUEUR DE LUCIOLE'): 0.06, ('imp.v1', 'CORNE VERTE'): 0.2, ('imp.v2', 'CORNE ÉCARLATE'): 0.2, ('imp', 'CŒUR DE DIABLOTIN'): 0.04, ('wraith.v1', 'VOILE SPECTRAL'): 0.2, ('wraith.v2', "ÉCLAT D'OS"): 0.2, ('wraith', 'LARME DE BRUME'): 0.04, ('sylvan.v1', "CŒUR D'AUBIER"): 0.003, ('sylvan.v1', 'ANNEAU DE RACINES'): 0.003, ('sylvan.v2', "CEINTURE D'ÉCORCE"): 0.003, ('sylvan.v2', 'BOTTES-SOUCHES'): 0.003, ('sylvan.v2', 'MANTEAU DE FEUILLAGE'): 0.003, ('imp.v1', 'CORNE PORTE-BONHEUR'): 0.003, ('imp.v1', 'ANNEAU DE SOUFRE'): 0.003, ('imp.v2', 'CEINTURE À GRIFFES'): 0.003, ('imp.v2', 'SABOTS DU DIABLOTIN'): 0.003, ('imp.v2', 'CAPE AUX AILES RUBIS'): 0.003, ('wraith.v1', 'FIOLE DE BRUME'): 0.003, ('wraith.v1', "ANNEAU D'OS"): 0.003, ('wraith.v2', 'CEINTURE DE LINCEUL'): 0.003, ('wraith.v2', 'CHAUSSONS FANTÔMES'): 0.003, ('wraith.v2', 'SUAIRE DES BRUMES'): 0.003}
i = 0
for mname, mid, lst_ in LOOT_ROWS:
    for res, rr_ in lst_:
        ch, kind = (0.05, "rare") if rr_ else (0.25, "commune")
        if mid == "bramble_alpha":
            ch = 0.10   # Ronceux alpha : sa ressource propre (non doublée par alpha.loot_mult)
        ch = LOOT_CHANCE.get((mid, res), ch)
        row = r + 1 + i
        put(ws, row, 1, mname, BOLD)
        put(ws, row, 2, res, BLUE)
        put(ws, row, 3, ch, BLUE, "0%", align=Alignment(horizontal="center"))
        put(ws, row, 4, 1, BLUE, align=Alignment(horizontal="center"))
        put(ws, row, 5, 1, BLUE, align=Alignment(horizontal="center"))
        put(ws, row, 6, kind, fill=SUB_FILL if kind == "rare" else None)
        put(ws, row, 7, mid, GREY)
        i += 1
EQ_MONSTER = {"ronce": ("RONCEUX", "bramble"), "myc": ("CHAMPIGNARD", "champignard"), "faon": ("FAON LUNAIRE", "fawn"),
              "sylve": ("ARBRE ANCIEN", "sylvan"), "diable": ("DIABLOTIN", "imp"), "brume": ("SPECTRE DES BRUMES", "wraith")}
# variantes : amulette + anneau (1), ceinture + bottes (2), cape (3) ; le faon n'a pas de variante
EQ_VARIANT = {"amulet": 1, "ring": 1, "belt": 2, "boots": 2, "cape": 3}
EQ_VNAME = {"ronce": ["RONCEUX", "RONCEUX ÉPINEUX", "RONCEUX ÉCARLATE"], "myc": ["CHAMPIGNARD", "CHAMPIGNARD AZUR", "CHAMPIGNARD ROUILLE"],
            "sylve": ["ARBRE ANCIEN", "ARBRE CENDRÉ"], "diable": ["DIABLOTIN VERT", "DIABLOTIN ÉCARLATE"], "brume": ["SPECTRE DES BRUMES", "CRÂNE ERRANT"]}
for (i_, n_, pn, sl, c1, v1, c2, v2, d_, rec) in EQUIP:
    if pn not in EQ_MONSTER:   # panoplies neutres : seulement à la table de création
        continue
    row = r + 1 + i
    vv = min(EQ_VARIANT[sl], len(EQ_VNAME[pn])) if pn in EQ_VNAME else 0   # 2 variantes : la cape tombe de la 2e
    put(ws, row, 1, EQ_VNAME[pn][vv - 1] if vv else EQ_MONSTER[pn][0], BOLD)
    put(ws, row, 2, n_, BLUE)
    put(ws, row, 3, LOOT_CHANCE.get((EQ_MONSTER[pn][1] + (".v%d" % vv if vv else ""), n_), 0.005), BLUE, "0.0%", align=Alignment(horizontal="center"))
    put(ws, row, 4, 1, BLUE, align=Alignment(horizontal="center"))
    put(ws, row, 5, 1, BLUE, align=Alignment(horizontal="center"))
    put(ws, row, 6, "équipement", fill=SUB_FILL)
    put(ws, row, 7, EQ_MONSTER[pn][1] + (".v%d" % vv if vv else ""), GREY)
    i += 1
r += i + 2
ws.cell(row=r, column=1, value="Équipements : 0,5 % chacun sur leur monstre, seulement si on ne l'a pas déjà (un seul exemplaire). Identifiant « monstre.vN » : seulement la variante N. Ressource commune : une par variante ; ressource rare : une par famille (toutes variantes).").font = NOTE
r += 1
ws.cell(row=r, column=1, value="Chaque ligne est tirée indépendamment (on peut avoir la commune ET la rare). Seul le Ronceux est en jeu ; les autres créatures (y compris les gentilles) sont prêtes pour plus tard.").font = NOTE
r += 2
r = section(ws, r, "Monstres passifs ou agressifs (aggro.gd)")
r = params(ws, r, [
    ("Écart de niveau pour être passif", 5, "niv.", "Mode « selon le niveau » : un groupe de niveau ≤ (ton niveau − ce nombre) ne t'attaque pas (les champignards restent enterrés). Plus haut niveau que toi : agressif comme avant.", "aggro.gap"),
    ("Provocation : tir à moins de", 8, "m", "Tirer sur un membre du groupe, OU tirer (n'importe où) en étant à moins de cette distance du groupe : tout le groupe attaque. Revenu chez lui, il redevient passif.", "aggro.provoke_r"),
    ("Champignard", 1, "mode", "2 = toujours agressif · 1 = selon le niveau · 0 = jamais (passif forcé, quel que soit son niveau, tant qu'on ne le provoque pas).", "aggro.champi"),
    ("Loup-garou", 2, "mode", "Toujours agressif.", "aggro.wolf"),
    ("Sanglier-racine", 1, "mode", "", "aggro.boar"),
    ("Arbre ancien", 0, "mode", "Passif forcé : n'attaque que si on lui tire dessus ou qu'on tire près de lui.", "aggro.sylvan"),
    ("Diablotin", 1, "mode", "", "aggro.imp"),
    ("Spectre des brumes", 1, "mode", "", "aggro.wraith"),
    ("Slime de lave (zone 2)", 1, "mode", "", "aggro.lavaslime"),
    ("Limule de braise (zone 2)", 1, "mode", "", "aggro.limule"),
    ("Ronceux calciné (zone 2)", 1, "mode", "", "aggro.charred"),
    ("Dragonnet de magma (zone 2)", 1, "mode", "", "aggro.magmadrake"),
])
ws.cell(row=r, column=1, value="Les Ronceux sont toujours agressifs. Les monstres de donjon et les boss aussi. Un monstre passif chasse toujours ses proies (chats mousse...).").font = NOTE
r += 2
r = section(ws, r, "CHAMPIGNARD (zone aux champignons) : toujours en groupe")
r = params(ws, r, [
    ("Nom affiché", "CHAMPIGNARD", "", "", "champi.name"),
    ("Rayon de réveil", 11, "m", "Au repos, à moitié enterrés (on les prend pour des champignons) ; ils surgissent si on approche.", "champi.wake_r"),
    ("Rayon d'alerte", 18, "m", "Un champignard qui nous voit (ou qu'on touche) alerte tout son groupe.", "champi.aggro_r"),
    ("Abandon de la poursuite", 60, "m", "", "champi.leash_r"),
    ("Vitesse au pas", 1.4, "m/s", "Niveau 1 ; × vitesse du niveau (tableau).", "champi.walk"),
    ("Vitesse de course", 4.6, "m/s", "Les petits sont rapides, les gros lents.", "champi.run"),
])
r = section(ws, r, "Attaques du champignard (dégâts du niveau 1, × dégâts du niveau)")
r = params(ws, r, [
    ("Coup de chapeau : dégâts", 3, "PV", "Bond court tête la première.", "champi.bonk_dmg"),
    ("Coup de chapeau : portée", 1.7, "m", "× taille du niveau.", "champi.bonk_range"),
    ("Coup de chapeau : préparation", 0.2, "s", "Il recule avant de bondir (plus court = plus dur à esquiver).", "champi.bonk_windup"),
    ("Coup de chapeau : durée du bond", 0.22, "s", "", "champi.bonk_time"),
    ("Spore lancée : dégâts", 3, "PV", "Boule de spores lancée en cloche : esquivable.", "champi.spore_dmg"),
    ("Spore lancée : vitesse", 17, "m/s", "", "champi.spore_speed"),
    ("Spore lancée : anticipation", 0.6, "", "0 = vise où l'on est, 1 = vise où l'on sera si on garde sa course (plus dur à esquiver en ligne droite).", "champi.spore_lead"),
    ("Spore lancée : distance min", 6, "m", "", "champi.spore_min"),
    ("Spore lancée : distance max", 16, "m", "", "champi.spore_max"),
    ("Nuage toxique : dégâts par seconde", 2, "PV/s", "Il secoue son chapeau (on le voit venir) et libère un nuage autour de lui.", "champi.cloud_dps"),
    ("Nuage toxique : rayon", 3, "m", "× taille du niveau.", "champi.cloud_r"),
    ("Nuage toxique : durée", 3.5, "s", "", "champi.cloud_time"),
    ("Nuage toxique : recharge", 10, "s", "+ 0 à 4 s au hasard.", "champi.cloud_cd"),
    ("Nuage toxique : préparation", 0.45, "s", "Secousse du chapeau avant le nuage.", "champi.cloud_windup"),
    ("Ronde mycélienne : dégâts par participant", 2, "PV", "ATTAQUE DE GROUPE : ils encerclent le joueur, un anneau de mycélium grandit au sol pendant la canalisation puis explose.", "champi.ring_dmg"),
    ("Ronde mycélienne : bonus par participant en plus", 0.15, "%", "Dégâts = dégâts par participant × somme des × dégâts des participants × (1 + bonus × (participants − 1)).", "champi.ring_bonus"),
    ("Ronde mycélienne : participants minimum", 3, "", "Les champignards à portée la rejoignent ; en tuer un pendant la canalisation la réduit.", "champi.ring_min"),
    ("Ronde mycélienne : canalisation", 3, "s", "Le temps de sortir de l'anneau ou d'abattre des participants.", "champi.ring_time"),
    ("Ronde mycélienne : rayon de l'anneau", 5, "m", "", "champi.ring_r"),
    ("Ronde mycélienne : portée pour la rejoindre", 22, "m", "", "champi.ring_join_r"),
    ("Ronde mycélienne : recharge du groupe", 22, "s", "", "champi.ring_cd"),
])
r = section(ws, r, "Niveaux du champignard (1 à 20) : niveau 20 au sanctuaire, 1 à l'entrée de la zone")
table_mark(ws, r, "champi_levels")
header(ws, r, ["Niveau", "PV", "× dégâts", "× vitesse", "Taille (m)", "Réputation gagnée", "XP (même niveau)", "Coup de chapeau", "Spore", "Nuage /s", "Tirs de pistolet"])
lv_first = r + 1
for i in range(40):
    lv = i + 1
    row = lv_first + i
    if i < 20:
        hp = int(round(30 * 1.2 ** i / 5.0) * 5)
        vals = [lv, hp, round(1 + 0.27 * i, 2), round(1.35 - 0.6 * i / 19, 2), round(0.55 + 0.1 * i, 2), 2 + i]
    else:   # au-delà de 20 (Bois tortueux) : croissance plus douce
        k_ = i - 19
        vals = [lv, int(round(960 * 1.06 ** k_ / 5.0) * 5), round(6.13 + 0.15 * k_, 2), 0.75, round(2.45 + 0.03 * k_, 2), 2 + i]
    fm = [None, None, '"×"0.00', '"×"0.00', '0.00', None, None]
    for c_, v in enumerate(vals):
        put(ws, row, c_ + 1, v, BLUE, fm[c_], align=Alignment(horizontal="center"))
    put(ws, row, 7, "=ROUNDDOWN(%s+%s*(A%d-1),0)" % (REF["xp.champi.base"], REF["xp.champi.per_level"], row), BLACK, "0", align=Alignment(horizontal="center"))
    put(ws, row, 8, "=ROUND(%s*C%d,1)" % (REF["champi.bonk_dmg"], row), BLACK, "0.#", align=Alignment(horizontal="center"))
    put(ws, row, 9, "=ROUND(%s*C%d,1)" % (REF["champi.spore_dmg"], row), BLACK, "0.#", align=Alignment(horizontal="center"))
    put(ws, row, 10, "=ROUND(%s*C%d,1)" % (REF["champi.cloud_dps"], row), BLACK, "0.#", align=Alignment(horizontal="center"))
    put(ws, row, 11, "=ROUNDUP(B%d/%s,0)" % (row, REF["weapon.pistol.damage"]), BLACK, "0", align=Alignment(horizontal="center"))
r = lv_first + 41
ws.cell(row=r, column=1, value=("Niveau selon la position : t = 1 − (distance au sommet de la zone) / (distance du sommet au bord de la zone dans la même direction) ; "
                                "niveau = 1 + 19 × t, ± 1 au hasard. Dans le rayon du sommet (onglet Zones) : niveau 20.")).font = NOTE
r += 2

for (mid, mname, solo, prm, lvf) in [
        ("wolf", "LOUP-GAROU", "toujours seul",
         [("Rayon d'alerte", 22, "m", "", "aggro_r"), ("Abandon de la poursuite", 70, "m", "", "leash_r"),
          ("Vitesse au pas", 1.6, "m/s", "", "walk"), ("Vitesse de course", 4.8, "m/s", "Lent : moins que notre marche (6,5 m/s). Il se rattrape avec de courts sprints.", "run"),
          ("Sprint : vitesse", 10.5, "m/s", "De temps en temps il fonce vers toi... mais il a peu d'endurance.", "sprint_speed"),
          ("Sprint : durée", 1.4, "s", "Endurance : durée d'un sprint.", "sprint_time"),
          ("Sprint : recharge", 7, "s", "Temps pour reprendre son souffle (+ 0 à 3 s au hasard).", "sprint_cd"),
          ("Sprint : distance min", 6, "m", "Il ne sprinte que s'il est au moins à cette distance.", "sprint_min"),
          ("Griffes : dégâts", 12, "PV", "Corps à corps seulement. Gros dégâts, mais le coup de patte se voit venir.", "claw_dmg"),
          ("Griffes : préparation du coup de patte", 0.8, "s", "Il se dresse et arme sa patte (grognement) avant de frapper : recule ou écarte-toi pour l'esquiver.", "claw_windup"),
          ("Griffes : portée", 2.3, "m", "× taille / 2 m.", "claw_range"),
          ("Ruée : dégâts", 10, "PV", "Il s'accroupit (on le voit venir) puis bondit vers l'avant.", "rush_dmg"),
          ("Ruée : préparation (accroupi)", 0.7, "s", "", "rush_windup"), ("Ruée : vitesse", 22, "m/s", "", "rush_speed"),
          ("Ruée : longueur", 11, "m", "", "rush_dist"), ("Ruée : distance min", 4, "m", "Il ne lance la ruée qu'entre ces deux distances.", "rush_min"),
          ("Ruée : distance max", 13, "m", "", "rush_max"), ("Ruée : recharge", 6, "s", "+ 0 à 3 s au hasard.", "rush_cd")],
         lambda l: [l, int(160 + 60 * (l - 1) + 2 * (l - 1) ** 2), round(1 + 0.12 * (l - 1), 2), 1.0, round(2.0 + 0.02 * (l - 1), 2), 3 + l]),
        ("boar", "SANGLIER-RACINE", "seul ou à deux",
         [("Rayon d'alerte", 18, "m", "", "aggro_r"), ("Abandon de la poursuite", 60, "m", "", "leash_r"),
          ("Vitesse au pas", 1.2, "m/s", "", "walk"), ("Vitesse de course", 6.8, "m/s", "En combat. À peine plus que notre marche (6,5 m/s) : on le distance en sprintant.", "run"),
          ("Coup de défenses : dégâts", 5, "PV", "Corps à corps.", "claw_dmg"), ("Coup de défenses : portée", 2.0, "m", "× taille / 1 m.", "claw_range"),
          ("Coup de défenses : bond en avant", 2.5, "m", "Il avance en frappant : reculer ne suffit plus à l'esquiver.", "gore_lunge"),
          ("Charge : correction de trajectoire", 1.2, "rad/s", "Pendant la 1re moitié de la charge, il tourne un peu vers sa cible : il faut s'écarter sur le côté au dernier moment.", "rush_turn"),
          ("Sillon de racines : dégâts", 7, "PV", "3e attaque : il se cabre et frappe le sol ; une ligne de racines jaillit vers toi. S'écarter sur le côté (reculer ne sert à rien).", "root_dmg"),
          ("Sillon de racines : préparation", 0.8, "s", "Cabré, racines qui luisent : on le voit venir.", "root_windup"),
          ("Sillon de racines : vitesse", 14, "m/s", "", "root_speed"), ("Sillon de racines : longueur", 18, "m", "", "root_range"),
          ("Sillon de racines : largeur touchée", 1.2, "m", "De part et d'autre de la ligne.", "root_width"),
          ("Sillon de racines : distance min", 5, "m", "Il ne le lance qu'entre ces deux distances (souvent quand on recule).", "root_min"),
          ("Sillon de racines : distance max", 16, "m", "", "root_max"), ("Sillon de racines : recharge", 7, "s", "+ 0 à 3 s au hasard.", "root_cd"),
          ("Charge : dégâts", 8, "PV", "Il gratte le sol tête baissée (on le voit venir) puis charge.", "rush_dmg"),
          ("Charge : préparation", 0.6, "s", "", "rush_windup"), ("Charge : vitesse", 20, "m/s", "", "rush_speed"),
          ("Charge : longueur", 10, "m", "", "rush_dist"), ("Charge : distance min", 3, "m", "", "rush_min"),
          ("Charge : distance max", 12, "m", "", "rush_max"), ("Charge : recharge", 5, "s", "+ 0 à 3 s au hasard.", "rush_cd")],
         lambda l: [l, int(50 + 20 * (l - 1) + 0.6 * (l - 1) ** 2), round(1 + 0.1 * (l - 1), 2), 1.0, round(0.9 + 0.015 * (l - 1), 2), 2 + l])]:
    r = section(ws, r, "%s (%s) : beaucoup de vie, corps à corps et ruée" % (mname, solo))
    r = params(ws, r, [("Nom affiché", mname, "", "", mid + ".name")] + [(a_, b_, c_, d_, mid + "." + e_) for (a_, b_, c_, d_, e_) in prm])
    r = section(ws, r, "Niveaux du %s (1 à 40)" % mname.lower())
    table_mark(ws, r, mid + "_levels")
    header(ws, r, ["Niveau", "PV", "× dégâts", "× vitesse", "Taille (m)", "Réputation gagnée", "XP (même niveau)", "", "", "", "Tirs de pistolet"])
    for i in range(40):
        vals = lvf(i + 1)
        row = r + 1 + i
        for c_, v in enumerate(vals):
            put(ws, row, c_ + 1, v, BLUE, '"×"0.00' if c_ in (2, 3) else None, align=Alignment(horizontal="center"))
        put(ws, row, 7, "=ROUNDDOWN(%s+%s*(A%d-1),0)" % (REF["xp.%s.base" % mid], REF["xp.%s.per_level" % mid], row), BLACK, "0", align=Alignment(horizontal="center"))
        put(ws, row, 11, "=ROUNDUP(B%d/%s,0)" % (row, REF["weapon.pistol.damage"]), BLACK, "0", align=Alignment(horizontal="center"))
    r += 42

# zone 2 (volcanique) : modèles gratuits CC0 (assets/creatures/z2), même comportement que le loup (griffes + ruée)
Z2_MON = [
    ("lavaslime", "SLIME DE LAVE", "en petits groupes", ("SLIME DE LAVE", "#FF7A3A"), ("SLIME D'OBSIDIENNE", "#6A5A80"),
     [8, 50, 1.0, 5.0, 8, 1.4, 12, 0.9, 14, 7, 3, 9, 6]),
    ("limule", "LIMULE DE BRAISE", "seule ou à deux", ("LIMULE DE BRAISE", "#FF9A60"), ("LIMULE DE CENDRE", "#9A9590"),
     [16, 60, 1.6, 8.0, 7, 1.6, 10, 0.6, 22, 9, 4, 12, 5]),
    ("charred", "RONCEUX CALCINÉ", "seul", ("RONCEUX CALCINÉ", "#6A5048"), ("RONCEUX ARDENT", "#FF7030"),
     [20, 70, 1.8, 7.5, 11, 2.4, 14, 0.8, 20, 10, 4, 13, 6]),
    ("magmadrake", "DRAGONNET DE MAGMA", "seul", ("DRAGONNET DE MAGMA", "#FF5A30"), ("DRAGONNET D'OBSIDIENNE", "#4A4060"),
     [24, 80, 2.2, 9.0, 12, 2.2, 16, 0.7, 24, 12, 4, 14, 6])]
Z2_LV = {"lavaslime": lambda l: [l, int(60 + 22 * (l - 1) + 0.7 * (l - 1) ** 2), round(1 + 0.1 * (l - 1), 2), 1.0, round(1.2 + 0.01 * (l - 1), 2), 3 + l],
         "limule": lambda l: [l, int(50 + 20 * (l - 1) + 0.6 * (l - 1) ** 2), round(1 + 0.11 * (l - 1), 2), 1.0, round(1.6 + 0.012 * (l - 1), 2), 3 + l],
         "charred": lambda l: [l, int(90 + 32 * (l - 1) + (l - 1) ** 2), round(1 + 0.12 * (l - 1), 2), 1.0, round(2.4 + 0.015 * (l - 1), 2), 4 + l],
         "magmadrake": lambda l: [l, int(100 + 34 * (l - 1) + 1.1 * (l - 1) ** 2), round(1 + 0.13 * (l - 1), 2), 1.0, round(1.8 + 0.015 * (l - 1), 2), 5 + l]}
Z2_KEYS = [("Rayon d'alerte", "m", "aggro_r"), ("Abandon de la poursuite", "m", "leash_r"), ("Vitesse au pas", "m/s", "walk"),
           ("Vitesse de course", "m/s", "run"), ("Coup : dégâts", "PV", "claw_dmg"), ("Coup : portée", "m", "claw_range"),
           ("Ruée : dégâts", "PV", "rush_dmg"), ("Ruée : préparation", "s", "rush_windup"), ("Ruée : vitesse", "m/s", "rush_speed"),
           ("Ruée : longueur", "m", "rush_dist"), ("Ruée : distance min", "m", "rush_min"), ("Ruée : distance max", "m", "rush_max"),
           ("Ruée : recharge", "s", "rush_cd")]
for (mid, mname, solo, v1, v2, vals) in Z2_MON:
    r = section(ws, r, "ZONE 2 — %s (%s) : coup au contact et ruée" % (mname, solo))
    prm = [("Nom affiché", mname, "", "Modèle gratuit (CC0), pas dans le style du jeu.", mid + ".name")]
    prm += [(a_, vals[i_], u_, "", mid + "." + k_) for i_, (a_, u_, k_) in enumerate(Z2_KEYS)]
    prm += [("Variante 1 : nom", v1[0], "", "", mid + ".v1.name"), ("Variante 1 : teinte", v1[1], "", "Couleur appliquée au modèle (blanc à l'origine).", mid + ".v1.color"),
            ("Variante 1 : part des apparitions", 0.6, "", "", mid + ".v1.weight"),
            ("Variante 2 : nom", v2[0], "", "", mid + ".v2.name"), ("Variante 2 : teinte", v2[1], "", "", mid + ".v2.color"),
            ("Variante 2 : part des apparitions", 0.4, "", "", mid + ".v2.weight")]
    r = params(ws, r, prm)
    r = section(ws, r, "Niveaux du %s (1 à 40)" % mname.lower())
    table_mark(ws, r, mid + "_levels")
    header(ws, r, ["Niveau", "PV", "× dégâts", "× vitesse", "Taille (m)", "Réputation gagnée", "XP (même niveau)", "", "", "", "Tirs de pistolet"])
    for i in range(40):
        vals_ = Z2_LV[mid](i + 1)
        row = r + 1 + i
        for c_, v in enumerate(vals_):
            put(ws, row, c_ + 1, v, BLUE, '"×"0.00' if c_ in (2, 3) else None, align=Alignment(horizontal="center"))
        put(ws, row, 7, "=ROUNDDOWN(%s+%s*(A%d-1),0)" % (REF["xp.%s.base" % mid], REF["xp.%s.per_level" % mid], row), BLACK, "0", align=Alignment(horizontal="center"))
        put(ws, row, 11, "=ROUNDUP(B%d/%s,0)" % (row, REF["weapon.pistol.damage"]), BLACK, "0", align=Alignment(horizontal="center"))
    r += 42

# bords de la zone 1 (haut niveau) : modèles gratuits CC0 (Quaternius, assets/creatures/edge), comportement du loup
EDGE_MON = [
    ("sylvan", "ARBRE ANCIEN", "seul", ("ARBRE ANCIEN", "#FFFFFF"), ("ARBRE CENDRÉ", "#9A9AA4"),
     [18, 60, 1.2, 6.6, 14, 2.6, 22, 0.9, 18, 10, 4, 12, 7],
     lambda l: [l, int(140 + 40 * (l - 1) + 1.2 * (l - 1) ** 2), round(1 + 0.12 * (l - 1), 2), 1.0, round(2.2 + 0.01 * (l - 1), 2), 6 + l]),
    ("imp", "DIABLOTIN", "seul ou à deux", ("DIABLOTIN VERT", "#FFFFFF"), ("DIABLOTIN ÉCARLATE", "#FFFFFF"),
     [22, 70, 2.2, 9.0, 11, 2.0, 17, 0.6, 24, 12, 4, 14, 5],
     lambda l: [l, int(100 + 34 * (l - 1) + 1.0 * (l - 1) ** 2), round(1 + 0.12 * (l - 1), 2), 1.0, round(1.6 + 0.01 * (l - 1), 2), 6 + l]),
    ("wraith", "SPECTRE DES BRUMES", "seul ou à deux", ("SPECTRE DES BRUMES", "#DCE8FF"), ("CRÂNE ERRANT", "#FFFFFF"),
     [24, 70, 1.8, 8.0, 12, 2.4, 19, 0.7, 20, 14, 5, 16, 6],
     lambda l: [l, int(110 + 36 * (l - 1) + 1.1 * (l - 1) ** 2), round(1 + 0.13 * (l - 1), 2), 1.0, round(1.9 + 0.01 * (l - 1), 2), 7 + l])]
for (mid, mname, solo, v1, v2, vals, lvf) in EDGE_MON:
    r = section(ws, r, "BORDS DE LA ZONE 1 — %s (%s) : coup au contact et ruée" % (mname, solo))
    prm = [("Nom affiché", mname, "", "Modèle gratuit (CC0, Quaternius), pas dans le style du jeu.", mid + ".name")]
    prm += [(a_, vals[i_], u_, "", mid + "." + k_) for i_, (a_, u_, k_) in enumerate(Z2_KEYS)]
    prm += [("Variante 1 : nom", v1[0], "", "", mid + ".v1.name"), ("Variante 1 : teinte", v1[1], "", "Multipliée par la texture du modèle (blanc : couleurs d'origine).", mid + ".v1.color"),
            ("Variante 1 : part des apparitions", 0.6, "", "", mid + ".v1.weight"),
            ("Variante 2 : nom", v2[0], "", "Diablotin et spectre : un autre modèle (diablotin rouge, crâne)." if mid != "sylvan" else "", mid + ".v2.name"),
            ("Variante 2 : teinte", v2[1], "", "", mid + ".v2.color"),
            ("Variante 2 : part des apparitions", 0.4, "", "", mid + ".v2.weight")]
    r = params(ws, r, prm)
    r = section(ws, r, "Niveaux du %s (1 à 60)" % mname.lower())
    table_mark(ws, r, mid + "_levels")
    header(ws, r, ["Niveau", "PV", "× dégâts", "× vitesse", "Taille (m)", "Réputation gagnée", "XP (même niveau)", "", "", "", "Tirs de pistolet"])
    for i in range(60):
        vals_ = lvf(i + 1)
        row = r + 1 + i
        for c_, v in enumerate(vals_):
            put(ws, row, c_ + 1, v, BLUE, '"×"0.00' if c_ in (2, 3) else None, align=Alignment(horizontal="center"))
        put(ws, row, 7, "=ROUNDDOWN(%s+%s*(A%d-1),0)" % (REF["xp.%s.base" % mid], REF["xp.%s.per_level" % mid], row), BLACK, "0", align=Alignment(horizontal="center"))
        put(ws, row, 11, "=ROUNDUP(B%d/%s,0)" % (row, REF["weapon.pistol.damage"]), BLACK, "0", align=Alignment(horizontal="center"))
    r += 62

r = section(ws, r, "Monstres à venir (modèles 3D prêts, pas encore en jeu)")
header(ws, r, ["Monstre", "Statut", "Idée", "", "", "", "Attaques", "", "", "Où"])
FUTURE = [("CHAMPIGNARD", "Modèle prêt", "Champignon trapu qui lâche des nuages de spores.", "À définir", "À définir"),
          ("LOUP-ÉCORCE", "Modèle prêt", "Loup au pelage d'écorce, chasse en meute.", "À définir", "À définir"),
          ("SANGLIER-RACINE", "En jeu", "Sanglier couvert de racines : coup de défenses, charge, sillon de racines.", "Voir plus haut", "Bauge, Bois tortueux")]
for i, (n, s, idea, atk, where) in enumerate(FUTURE):
    row = r + 1 + i
    put(ws, row, 1, n, BOLD)
    put(ws, row, 2, s)
    ws.merge_cells(start_row=row, start_column=3, end_row=row, end_column=6)
    put(ws, row, 3, idea, NOTE)
    ws.merge_cells(start_row=row, start_column=7, end_row=row, end_column=9)
    put(ws, row, 7, atk, fill=TODO_FILL)
    put(ws, row, 10, where, fill=TODO_FILL)
ws.merge_cells(start_row=r, start_column=3, end_row=r, end_column=6)
ws.merge_cells(start_row=r, start_column=7, end_row=r, end_column=9)

# ================================================================== Créatures pacifiques
ws = sheet("Créatures pacifiques", "CRÉATURES PACIFIQUES", "Barre de vie BLEUE, sans niveau, quand on les vise.",
           [46, 12, 10, 62, 26])
r = section(ws, 4, "Chat mousse — petite boule de mousse curieuse, partout, surtout en plaine et près de l'eau")
r = params(ws, r, [
    ("Nom affiché", "CHAT MOUSSE", "", "", "moss.name"),
    ("PV", 15, "PV", "Une balle de pistolet suffit.", "moss.hp"),
    ("Caressable de nouveau après", 120, "s", "Comme un élément récoltable qui repousse (le bouleau lunaire : 600 s, mais les chats sont moins nombreux à la fois).", "moss.pet_again"),
    ("Feuilles laissées s'il meurt", 3, "feuilles", "À ramasser au sol.", "moss.leaves_death"),
    ("Vitesse (sautillements)", 1.7, "m/s", "", "moss.speed"),
    ("Rayon de promenade autour du nid", 14, "m", "", "moss.wander_r"),
    ("Temps pendant lequel il suit le joueur", 9, "s", "Après une caresse.", "moss.follow_time"),
    ("Réputation perdue s'il est tué", 1, "", "Pour les premiers tués.", "moss.rep_loss"),
    ("… +1 de perte tous les N tués", 15, "tués", "1 par chat mousse jusqu'au 15e, 2 du 16e au 30e, 3 ensuite...", "moss.rep_loss_step"),
])
r = section(ws, r, "Apparition du chat mousse")
r = params(ws, r, [
    ("Chats par groupe : minimum", 1, "", "1 groupe par zone de 128 m, parfois 2.", "moss.group_min"),
    ("Chats par groupe : maximum", 3, "", "", "moss.group_max"),
    ("Chance d'un 2e groupe", 0.28, "%", "Hors des abords de la stèle.", "moss.second_group"),
    ("Rayon « près de la stèle »", 350, "m", "Zone sans Ronceux : bien plus de chats mousse (premières potions).", "moss.home_r"),
    ("Près de la stèle : groupes par zone", 3, "", "Le 1er toujours, les suivants de moins en moins souvent.", "moss.home_groups"),
    ("Près de la stèle : chats par groupe (min)", 1, "", "Maximum : celui du dessus.", "moss.home_group_min"),
    ("Altitude où tous apparaissent", 8, "m", "En dessous : plaines et berges.", "moss.alt_full"),
    ("Altitude où presque plus aucun", 40, "m", "Montagnes.", "moss.alt_max"),
])
r = section(ws, r, "Faon lunaire — rare et craintif, surtout près de l'eau")
r = params(ws, r, [
    ("Nom affiché", "FAON LUNAIRE", "", "", "fawn.name"),
    ("PV", 40, "PV", "Touché : il s'enfuit au galop.", "fawn.hp"),
    ("Taille", 1.5, "×", "Par rapport au modèle d'origine.", "fawn.scale"),
    ("Distance d'alerte", 26, "m", "Il relève la tête mais reste : en marchant, on peut aller tout contre lui.", "fawn.alert_r"),
    ("Distance de fuite si l'on court", 12, "m", "Il ne fuit jamais quelqu'un qui marche.", "fawn.flee_r"),
    ("Fuit un coup de feu à moins de", 40, "m", "Même si le tir ne le touche pas.", "fawn.shot_scare_r"),
    ("Vitesse de fuite", 10, "m/s", "", "fawn.run"),
    ("Se calme au-delà de", 55, "m", "", "fawn.safe_r"),
])
r = section(ws, r, "Apparition du faon lunaire")
r = params(ws, r, [
    ("Chance par zone (sans berge)", 0.035, "%", "", "fawn.chance"),
    ("Chance par zone (avec berges)", 0.075, "%", "Il préfère l'eau.", "fawn.chance_shore"),
    ("Jamais à moins de (de la stèle)", 150, "m", "", "fawn.min_dist"),
])
r += 1
r = section(ws, r, "Lapin-luciole — boule de duvet aux antennes de luciole, dans les plaines")
r = params(ws, r, [
    ("Nom affiché", "LAPIN-LUCIOLE", "", "", "bunny.name"),
    ("PV", 20, "PV", "", "bunny.hp"),
    ("Hauteur du modèle", 0.9, "m", "", "bunny.height"),
    ("Vitesse (bonds)", 2.2, "m/s", "Il sautille comme le chat mousse, en plus vif.", "bunny.speed"),
    ("Hauteur des bonds", 0.45, "m", "", "bunny.hop"),
    ("Rayon de promenade", 16, "m", "", "bunny.wander_r"),
    ("Chance par zone", 0.3, "%", "Un petit groupe (1 à 2) par zone de 128 m, plaines et berges.", "bunny.chance"),
    ("Jamais à moins de (de la stèle)", 120, "m", "", "bunny.min_dist"),
])
r = section(ws, r, "Hibou-boule — petit hibou tout rond, plus rare, en lisière de forêt")
r = params(ws, r, [
    ("Nom affiché", "HIBOU-BOULE", "", "", "owl.name"),
    ("PV", 25, "PV", "", "owl.hp"),
    ("Hauteur du modèle", 0.85, "m", "", "owl.height"),
    ("Vitesse (dandinement)", 1.2, "m/s", "Il se dandine à petits pas.", "owl.speed"),
    ("Hauteur des petits sauts", 0.12, "m", "", "owl.hop"),
    ("Rayon de promenade", 10, "m", "", "owl.wander_r"),
    ("Chance par zone", 0.12, "%", "Seul, en lisière de forêt.", "owl.chance"),
    ("Jamais à moins de (de la stèle)", 250, "m", "", "owl.min_dist"),
])
ws.cell(row=r, column=1, value="Tués : ils laissent leur butin (onglet Monstres, butin) mais coûtent de la réputation, comme un chat mousse.").font = NOTE
r += 2
ws.cell(row=r, column=1, value="Caresse : ressources obtenues, chances, niveau de RÉCOLTE et XP par animal : onglet Métiers (tableau des caresses).").font = NOTE
r += 2

# ================================================================== Quêtes
ws = sheet("Quêtes", "QUÊTES", "Chapitre 1 : « Une stèle, une forêt ».", [10, 44, 14, 50, 26, 26])
r = section(ws, 4, "Objectifs chiffrés (lus par le jeu)")
ws.column_dimensions["A"].width = 46
r = params(ws, r, [
    ("Feuilles de chat mousse à récolter (étape 2)", 10, "feuilles", "", "quest.leaves_goal"),
    ("Potions à créer (étape 3)", 2, "potions", "", "quest.potions_goal"),
    ("Écorces lunaires à avoir (étape 4, préparation au combat)", 1, "écorces", "Le bouleau lunaire le plus proche est indiqué.", "quest.bark_goal"),
    ("Réputation gagnée à la fin de la préparation au combat", 10, "", "", "quest.prep_reward"),
    ("Se préparer au combat : pièce de panoplie à fabriquer puis équiper", "eq_ronce_ring", "", "Identifiant d'équipement (onglet Équipements) : l'ANNEAU DE RONCE, la pièce de la panoplie de la ronce la moins chère (6 ronces + 4 feuilles ; BRICOLEUR niv. 2). Toute autre pièce de la ronce valide aussi l'étape.", "quest.prep_piece"),
    ("Tour du jeu : quêtes d'habitants à valider", 2, "quêtes", "Étape « Les habitants de la forêt » (« ! » sur la carte).", "quest.npc_goal"),
    ("Tour du jeu : niveau de RÉCOLTE à atteindre", 5, "niv.", "Étape « Les métiers » (le minerai de braise se débloque au niveau 5).", "quest.harvest_goal"),
])
r = section(ws, r, "Déblocage par la quête principale (lu par le jeu) : ces quêtes n'apparaissent qu'à partir de l'étape indiquée")
r = params(ws, r, [
    ("« Sauver les villageois » (Grand méchant loup) : à partir de l'étape", 19, "étape", "En plus du rang requis (tableau des quêtes des habitants).", "quest.gate.nq_loup"),
    ("« Le chant des sphères » (2e stèle, onde de choc) : à partir de l'étape", 20, "étape", "En plus du niveau minimum (tableau des quêtes de la sphère).", "quest.gate.echos_spheres"),
    ("« L'appel de la braise » (zone volcanique) : à partir de l'étape", 21, "étape", "En plus du rang et des prérequis (loup, chant des sphères, Bauge, Champignonnière).", "quest.gate.nq_zone2"),
    ("« L'appel de la braise » : niveau du personnage requis", 50, "niv.", "Gros prérequis : la zone 2 est faite pour le niveau 50 et plus.", "quest.lvl.nq_zone2"),
])
r = section(ws, r, "Quêtes secondaires (onglet QUÊTES de la sphère, lues par le jeu)")
table_mark(ws, r, "side_quests")
header(ws, r, ["Identifiant", "Nom", "Description", "Objectif (suivi)", "Réputation", "Expérience", "Objet donné", "Quantité", "Objets en récompense", "Donnée par", "Niveau min."])
SIDE = [("infiltrer_ronce", "INFILTRER LE DOMAINE DES RONCES",
         "La sphère sent une ronce maîtresse grandir sous le Grand Arbre Mort. Prends cette clé de ronce, entre dans le Domaine de la ronce et terrasse son maître.",
         "Va au Domaine de la ronce (Grand Arbre Mort) et vaincs le maître du donjon", 150, 260, "key_ronce", 1,
         "RONCE ×5, CŒUR DE RONCE ×1, ÉPINE MAÎTRESSE ×1, POTION DE SOIN ×2, GLANDOR ×80", "sphère"),
        ("infiltrer_bauge", "INFILTRER LA BAUGE",
         "Les sangliers deviennent fous au Bourbier : un Grand Sanglier s'est terré dans une bauge souterraine. Prends cette clé et va le déloger.",
         "Va à la Bauge du Grand Sanglier (Bourbier des sangliers) et vaincs le maître du donjon", 200, 520, "key_boar", 1,
         "RACINE NOUEUSE ×6, DÉFENSE ANCESTRALE ×2, GRANDE POTION DE SOIN ×1, GLANDOR ×150", "sphère"),
        ("infiltrer_champi", "INFILTRER LA CHAMPIGNONNIÈRE",
         "Sous la zone aux champignons pulse un mycélium géant. Son cœur, un Champignard ancestral, réveille tous les autres. Prends cette clé et descends l'abattre.",
         "Va à la Champignonnière profonde (zone aux champignons) et vaincs le Champignard ancestral", 300, 1200, "key_champi", 1,
         "SPORES DE CHAMPIGNARD ×10, CŒUR DE MYCÉLIUM ×3, POTION DE RÉSURRECTION ×1, GLANDOR ×250", "sphère"),
        ("infiltrer_souche", "INFILTRER LE CŒUR DE LA SOUCHE",
         "Tout au nord, sous la Lisière des Anciens, le Premier Arbre s'est réveillé : c'est lui qui fait se lever les vieilles souches. Prends cette clé et va l'abattre.",
         "Va au Cœur de la souche (Lisière des Anciens, bord nord) et vaincs le Premier Arbre", 600, 3900, "key_sylvan", 1,
         "ÉCORCE ANCIENNE ×12, GRAINE DU PREMIER ARBRE ×2, GRANDE POTION DE SOIN ×2, GLANDOR ×600", "sphère"),
        ("infiltrer_fournaise", "INFILTRER LA FOURNAISE",
         "Aux Crêtes du soufre, un Archidiablotin attise une fournaise sous la roche : chaque nuit, de nouveaux diablotins en sortent. Prends cette clé et éteins-la.",
         "Va à la Fournaise des diablotins (Crêtes du soufre, bord est) et vaincs l'Archidiablotin", 700, 4700, "key_imp", 1,
         "CORNE VERTE ×8, CORNE ÉCARLATE ×8, CŒUR DE DIABLOTIN ×2, GRANDE POTION DE SOIN ×2, GLANDOR ×700", "sphère"),
        ("ronceux_coeur", "UN RONCEUX QUI A DU CŒUR",
         "Un Ronceux pacifique, non loin de la stèle, voudrait apaiser le cœur d'un de ses frères corrompus.",
         "Rapporte un cœur de ronce au Ronceux au cœur, puis pose le cœur apaisé sur l'autel du Grand Roncier", 0, 400, "", "",
         "MÛRE ×1, POTION DE SOIN ×2, GLANDOR ×60", "ronceux"),
        ("echos_spheres", "LE CHANT DES SPHÈRES",
         "La sphère vibre d'un chant que tu n'avais jamais entendu : elle n'est pas seule. Jadis, d'autres sphères veillaient sur la forêt, reliées par des pierres gravées. Suis leur écho jusqu'à la sphère qui dort encore.",
         "Suis l'écho des sphères (Cercle de pierres, Ruines du guet), éveille la Sphère des échos et forges-y l'ONDE DE CHOC", 250, 900, "", "",
         "POTION DE SOIN ×3, GRANDE POTION DE SOIN ×1, RACINE NOUEUSE ×6, GLANDOR ×200", "sphère", 10)]
for i, row_v in enumerate(SIDE):
    for c_, v in enumerate(row_v):
        put(ws, r + 1 + i, c_ + 1, v, GREY if c_ in (0, 6) else BLUE, align=Alignment(horizontal="center") if c_ in (4, 5, 7) else (WRAP if c_ in (2, 3, 8) else None))
r += len(SIDE) + 2
ws.cell(row=r, column=1, value="Niveau min. : niveau d'expérience du personnage à partir duquel la quête apparaît à la sphère (avant : invisible et impossible à accepter ; vide = toujours).").font = NOTE
r += 1
ws.cell(row=r, column=1, value="Objets en récompense : noms du tableau des ressources, « NOM ×quantité » séparés par des virgules. Accepter : l'objet est donné. Objectif rempli : revenir à la sphère, onglet QUÊTES, VALIDER (réputation : au-delà du max, gardée en réserve, comme les défis).").font = NOTE
r += 2
ws.cell(row=r, column=1, value="Donnée par : « sphère » (onglet QUÊTES de la sphère) ou « ronceux » (le Ronceux au cœur, dialogue ; récompenses versées à l'autel du Grand Roncier).").font = NOTE
r += 2
r = section(ws, r, "Le chant des sphères (quête de la sphère, niveau 10 : étapes, lieux, textes)")
r = params(ws, r, [
    ("Étape 1 : lieu à examiner (x)", -370, "m", "Le Cercle de pierres (la rune turquoise au centre).", "echo.stone_x"),
    ("Étape 1 : lieu à examiner (z)", -674, "m", "", "echo.stone_z"),
    ("Étape 1 : nom du lieu", "LE CERCLE DE PIERRES", "", "", "echo.stone_name"),
    ("Étape 1 : ce qu'on découvre", "La rune du cercle s'illumine au contact de ta main. Une voix lointaine résonne : « Nous étions plusieurs, reliées par la pierre... Au Guet, les gardiens ont gravé notre histoire. »", "", "", "echo.t1"),
    ("Étape 2 : lieu à examiner (x)", -434, "m", "Les Ruines du guet (devant l'autel runique).", "echo.ruin_x"),
    ("Étape 2 : lieu à examiner (z)", 280, "m", "", "echo.ruin_z"),
    ("Étape 2 : nom du lieu", "LES RUINES DU GUET", "", "", "echo.ruin_name"),
    ("Étape 2 : ce qu'on découvre", "Une fresque à demi effacée : des gardiens lèvent la main vers une sphère dorée, et l'air devant eux se plie en une vague qui renverse les bêtes. Dessous : « La Sphère des échos dort au sud-est, au-delà du camp, sur la route du bourbier. »", "", "", "echo.t2"),
    ("Sphère des échos (x)", 360, "m", "Deuxième sphère de la forêt (assez loin de la première, vers la Bauge des sangliers).", "echo.orb_x"),
    ("Sphère des échos (z)", 600, "m", "", "echo.orb_z"),
    ("Sphère des échos : nom", "LA SPHÈRE DES ÉCHOS", "", "", "echo.orb_name"),
    ("Étape 3 : éveil de la sphère", "Tu poses la main sur la sphère éteinte. Le chant de la sphère de la forêt la traverse... elle s'éveille dans une lueur dorée ! Elle partage tout avec sa sœur (réputation, création, défis), mais c'est ici que se forge l'ONDE DE CHOC.", "", "", "echo.t3"),
])
ws.cell(row=r, column=1, value="Étapes : 1 examiner le Cercle de pierres, 2 examiner les Ruines du guet, 3 éveiller la Sphère des échos (E / X), 4 y forger l'ONDE DE CHOC (bouton ONDE DE CHOC) ; puis VALIDER à une sphère. Une fois éveillée, VOYAGER relie les sphères.").font = NOTE
r += 2
r = section(ws, r, "Quêtes des habitants (PNJ, « ! » sur la carte ; lues par le jeu)")
r = params(ws, r, [
    ("Distance pour discuter avec un habitant", 3.4, "m", "", "nq.talk_r"),
    ("Clairière autour d'un habitant", 14, "m", "Ni monstre, ni arbre (lieu du PNJ, annoncé à l'écran la première fois).", "nq.clear_r"),
    ("Distance pour examiner un lieu de quête", 4.0, "m", "Quêtes « explorer » et « zone2 » : un repère lumineux marque l'endroit tant que la quête est en cours.", "nq.spot_r"),
])
# Récompenses des quêtes des habitants (remplacent XP et objets de npc_quests_defs.py) : ressources de monstre
# (communes ; rares sur les quêtes plus dures), potions et GLANDORS (monnaie, marchand).
QREW = {
    "nq_bucheron": (200, "POTION DE SOIN ×2, RONCE ×4, GLANDOR ×40"),
    "nq_meuniere": (260, "GRANDE POTION DE SOIN ×1, ÉCORCE LUNAIRE ×4, RONCE ×3, GLANDOR ×50"),
    "nq_guetteur": (240, "ÉCORCE LUNAIRE ×5, POTION DE SOIN ×2, RONCE ×3, GLANDOR ×40"),
    "nq_chasseuse": (460, "BALLES EN ARGENT ×30, POTION DE RÉSURRECTION ×1, CROC D'ÉCORCE ×4, ŒIL D'AMBRE ×1, GLANDOR ×90"),
    "nq_herboriste": (320, "POTION DE SOIN ×3, FEUILLE DE CHAT MOUSSE ×10, RACINE NOUEUSE ×3, GLANDOR ×60"),
    "nq_lila": (160, "FEUILLE DE CHAT MOUSSE ×10, PERLE DE MOUSSE ×1, POTION DE SOIN ×1, GLANDOR ×30"),
    "nq_pelerin": (460, "CŒUR DE RONCE ×1, RONCE ÉCARLATE ×4, POTION DE SOIN ×2, GLANDOR ×80"),
    "nq_mineur": (320, "QUARTZ LUNAIRE ×2, BALLES EN BOIS ×40, POTION DE SOIN ×2, GLANDOR ×60"),
    "nq_champi": (400, "CŒUR DE MYCÉLIUM ×1, SPORES ROUILLE ×5, POTION DE SOIN ×2, GLANDOR ×80"),
    "nq_odile": (290, "POTION DE RÉSURRECTION ×1, GRANDE POTION DE SOIN ×1, RONCE ×4, GLANDOR ×50"),
    "nq_maraicher": (260, "POTION DE SOIN ×3, ÉCORCE LUNAIRE ×6, RACINE NOUEUSE ×4, GLANDOR ×50"),
    "nq_tisserande": (290, "FILET LUNAIRE ×1, POTION DE SOIN ×2, SPORES DE CHAMPIGNARD ×3, GLANDOR ×50"),
    "nq_eclaireur": (400, "POTION DE SPHÈRE ×2, GRANDE POTION DE SOIN ×1, CROC D'ÉCORCE ×3, GLANDOR ×80"),
    "nq_apiculteur": (400, "POTION DE RÉINITIALISATION I ×1, POTION DE SOIN ×3, RACINE NOUEUSE ×4, GLANDOR ×80"),
    "nq_bergere": (340, "CŒUR DE RONCE ×1, RONCE ÉPINEUSE ×5, ÉCORCE LUNAIRE ×5, POTION DE SOIN ×1, GLANDOR ×60"),
    "nq_cartographe": (210, "POTION DE SPHÈRE ×1, POTION DE SOIN ×2, RONCE ×3, GLANDOR ×40"),
    "nq_zone2": (800, "POTION DE SOIN ×5, GRANDE POTION DE SOIN ×1, PIERRE PONCE ×4, GLANDOR ×150"),
    "nq_loup": (2000, "GRANDE POTION DE SOIN ×3, POTION DE RÉSURRECTION ×1, BALLES EN ARGENT ×40, CROC D'ÉCORCE ×8, ŒIL D'AMBRE ×2, GLANDOR ×300"),
    "nq_sylvain": (3300, "GRAINE DU PREMIER ARBRE ×1, ÉCORCE ANCIENNE ×6, GRANDE POTION DE SOIN ×2, GLANDOR ×400"),
    "nq_alchimiste": (3700, "CŒUR DE DIABLOTIN ×1, CORNE VERTE ×6, POTION DE RÉSURRECTION ×1, GRANDE POTION DE SOIN ×1, GLANDOR ×450"),
    "nq_fossoyeur": (4200, "LARME DE BRUME ×1, VOILE SPECTRAL ×6, GRANDE POTION DE SOIN ×3, GLANDOR ×500"),
    "nq_confins": (6500, "GRAINE DU PREMIER ARBRE ×1, CŒUR DE DIABLOTIN ×1, LARME DE BRUME ×1, GRANDE POTION DE SOIN ×2, GLANDOR ×800"),
    "nq_flamme1": (5200, "ÉCORCE ANCIENNE ×5, GRANDE POTION DE SOIN ×2, GLANDOR ×500"),
    "nq_flamme2": (5800, "ÉCORCE ANCIENNE ×10, GRANDE POTION DE SOIN ×2, GLANDOR ×600"),
    "nq_flamme3": (6500, "CORNE ÉCARLATE ×10, CŒUR DE DIABLOTIN ×1, GRANDE POTION DE SOIN ×2, GLANDOR ×700"),
    "nq_flamme4": (7800, "LARME DE BRUME ×2, VOILE SPECTRAL ×8, GRANDE POTION DE SOIN ×3, GLANDOR ×900"),
}
for i_, row_v in enumerate(NQ.QUESTS):
    if row_v[0] in QREW:
        row_v = list(row_v)
        row_v[17], row_v[18] = QREW[row_v[0]]
        NQ.QUESTS[i_] = tuple(row_v)
header(ws, r, NQ.COLS)
ws.cell(row=r, column=40, value="table:npc_quests").font = GREY   # tableau large : repère en colonne 40
for i, row_v in enumerate(NQ.QUESTS):
    for c_, v in enumerate(row_v):
        put(ws, r + 1 + i, c_ + 1, v, GREY if c_ == 0 else BLUE, align=Alignment(horizontal="center") if isinstance(v, (int, float)) else (WRAP if c_ >= 19 else None))
r += len(NQ.QUESTS) + 2
for t in ["Types : « tuer » (Cible : bramble / champignard / wolf / boar ; Variante : 0 = toutes, 1 à 3 = une seule), « apporter » (Cible : NOM de l'objet, rendu au PNJ),",
          "« explorer » (aller au lieu, EXAMINER, puis revenir voir le PNJ), « zone2 » (franchir la faille : la quête se termine en arrivant dans la zone volcanique, qui est débloquée).",
          "« sauvetage » (Sauver les villageois, onglet Donjon : antre, fragments wq.*) : Lieu = l'antre ; Quantité = balles en argent à fabriquer avant le 2e combat.",
          "Rang requis : avant ce rang de réputation, le « ! » est grisé sur la carte et le PNJ demande de revenir plus tard. Modèles : voyageur, ronceux, champignard, chat, faon.",
          "Les quêtes se valident auprès du PNJ (« ? » sur la carte et au-dessus de lui) ; réputation au-delà du maximum : mise en réserve, comme les défis."]:
    ws.cell(row=r, column=1, value=t).font = NOTE
    r += 1
r += 1
r = section(ws, r, "Quête « Un ronceux qui a du cœur » : lieux et dialogues (lus par le jeu)")
r = params(ws, r, [
    ("Ronceux au cœur : position x", -222, "m", "Sud-ouest de la stèle, à ~310 m (les Ronceux apparaissent au-delà de 280 m).", "rc.npc_x"),
    ("Ronceux au cœur : position z", -212, "m", "", "rc.npc_z"),
    ("Aucun monstre n'apparaît à moins de", 20, "m", "Clairière autour du Ronceux au cœur (ni Ronceux, ni autre monstre, ni arbre).", "rc.npc_clear"),
    ("Nom affiché du PNJ", "RONCEUX AU CŒUR", "", "", "rc.npc_name"),
    ("Teinte du PNJ", "#8CFFB0", "", "Multipliée sur le modèle du Ronceux.", "rc.npc_color"),
    ("Distance pour discuter", 3.4, "m", "", "rc.talk_r"),
    ("Grand Roncier : position x", -467, "m", "À ~300 m du Ronceux au cœur, vers le nord-ouest (~605 m de la stèle).", "rc.roncier_x"),
    ("Grand Roncier : position z", -384, "m", "", "rc.roncier_z"),
    ("Grand Roncier : rayon", 24, "m", "Clairière envahie de ronces, autel au centre.", "rc.roncier_r"),
    ("Grand Roncier : Ronceux qui y rôdent", 5, "", "Autour de la clairière.", "rc.roncier_guards"),
    ("Dialogue : présentation (pages séparées par |)",
     "Ne tire pas, voyageur... Je ne te veux aucun mal. Regarde : mes épines sont rentrées.|"
     "Autrefois, nous, les Ronceux, n'étions pas méchants. Nous veillions sur la forêt et offrions nos plus beaux fruits aux aventuriers de passage.|"
     "Puis on nous a volé nos cœurs, un à un. Sans cœur, mes frères ne savent plus que griffer et lancer des pierres.|"
     "Certains ont gardé le leur... mais il s'est corrompu : il bat rouge, et brûle de colère. Moi, j'ai eu de la chance. Pas eux.|"
     "Rapporte-moi un CŒUR DE RONCE, pris sur l'un d'eux : je saurai l'apaiser. Peut-être qu'ainsi, l'un des nôtres retrouvera la paix. M'aideras-tu ?",
     "", "Dernière page : choix VOLONTIERS / UN RONCEUX RESTE UN RONCEUX.", "rc.say_intro"),
    ("Choix : accepter", "VOLONTIERS", "", "", "rc.opt_yes"),
    ("Choix : refuser", "UN RONCEUX RESTE UN RONCEUX", "", "Ferme le dialogue ; reparler au Ronceux le relance depuis le début.", "rc.opt_no"),
    ("Dialogue : quête acceptée", "Merci, voyageur. Les miens portent parfois encore leur cœur corrompu : prends-en un et rapporte-le-moi. Je t'attendrai ici.", "", "", "rc.say_accept"),
    ("Dialogue : en attente du cœur", "As-tu trouvé un cœur de ronce ? Les Ronceux corrompus en portent parfois un... Je t'attends ici.", "", "", "rc.say_wait"),
    ("Dialogue : le joueur a un cœur", "Je le sens battre dans ton sac... Tu l'as trouvé ! Veux-tu me le confier ?", "", "Bouton DONNER LE CŒUR DE RONCE.", "rc.say_has"),
    ("Dialogue : cœur donné (pages séparées par |)",
     "Le Ronceux serre le cœur entre ses épines. Peu à peu, la lueur rouge s'éteint... et un vert tendre la remplace.|"
     "Voilà un CŒUR DE RONCEUX APAISÉ. Porte-le au GRAND RONCIER, à trois cents pas d'ici vers le nord-ouest, et pose-le sur l'autel, au milieu des ronces. Là-bas, il refleurira.",
     "", "", "rc.say_give"),
    ("Dialogue : en route vers le Grand Roncier", "Le Grand Roncier est à environ 300 m d'ici, vers le nord-ouest. Pose le cœur apaisé sur l'autel : il saura quoi en faire.", "", "", "rc.say_go"),
    ("Dialogue : quête terminée", "Je l'ai senti battre, là-bas... Le Grand Roncier refleurit. Merci, ami : les ronces se souviendront de toi.", "", "", "rc.say_done"),
    ("Autel : texte sans cœur apaisé", "Un creux en forme de cœur, au milieu d'un nid de ronces sèches. Il manque quelque chose ici.", "", "", "rc.altar_empty"),
    ("Autel : cœur posé", "Le cœur apaisé s'enfonce dans les ronces : elles reverdissent et se couvrent de fruits. Tu cueilles une MÛRE.", "", "", "rc.altar_done"),
])
r = section(ws, r, "Déroulé du chapitre 1")
header(ws, r, ["Étape", "Objectif", "Quantité", "Aide à l'écran", "Récompense"])
STEPS = [(1, "Lire le livre devant la stèle", "", "Chemin lumineux + repère jusqu'au livre.", ""),
         (2, "Récupérer des feuilles de chat mousse", "=" + REF["quest.leaves_goal"], "Compteur ; le chat mousse le plus proche est marqué jusqu'à la 1re feuille.", ""),
         (3, "Créer des potions de soin (table de création) puis en boire une", "=" + REF["quest.potions_goal"], "Table indiquée, onglet HERBORISTE, potion, FABRIQUER ; inventaire, UTILISER.", ""),
         (4, "Préparation au combat : écorce lunaire, balles en bois, roue des munitions", "=" + REF["quest.bark_goal"], "Bouleau indiqué ; sphère, CRÉATION ; maintenir R / X.", "=" + REF["quest.prep_reward"] + "&\" réputation\""),
         (5, "Chasser : vaincre une créature agressive", 1, "Rien n'est indiqué : il faut explorer.", "XP + réputation"),
         (6, "Un défi : « À bas les Ronceux », puis le valider à la sphère", 5, "Compteur ; sphère, DÉFIS, VALIDER.", "Défi"),
         (7, "Une réputation grandissante : passer au rang suivant", "", "Sphère, OFFRANDE : dons puis passage de rang.", "Rang VOYAGEUR"),
         (8, "Monter en puissance : gagner un niveau puis répartir ses points de caractéristiques", "", "Inventaire, PERSONNAGE, CARACTÉRISTIQUES, + puis VALIDER ; encart qui explique les 4 éléments et le coup critique.", ""),
         (9, "Un compagnon de la forêt : filet de chanvre, l'équiper, capturer un chat mousse", 1, "Table (BRICOLEUR), inventaire PERSONNAGE (ARME 2), chat mousse indiqué.", ""),
         (10, "Un compagnon fidèle : équiper le chat mousse en COMPAGNON", "", "Inventaire, onglet ANIMAUX, le chat mousse, ÉQUIPER EN COMPAGNON.", ""),
         (11, "L'enclos : capturer un 2e chat mousse et le mettre dans l'enclos", "", "Chat mousse indiqué, puis l'enclos (près de la sphère), une place.", ""),
         (12, "Se préparer au combat : fabriquer une pièce de la panoplie de la ronce et l'équiper", "", "Table (BRICOLEUR, ANNEAU DE RONCE) ; inventaire, PERSONNAGE, case ANNEAU.", ""),
         (13, "Infiltrer le domaine des ronces (quête de la sphère)", "", "Sphère, QUÊTES, ACCEPTER ; puis le Grand Arbre Mort ; VALIDER.", "Quête de la sphère"),
         (14, "Amélioration d'arme : toutes les pièces du pistolet au niveau 1", 3, "Sphère, AMÉLIORATIONS, AMÉLIORER.", ""),
         (15, "Une réputation remarquable : niveau 5 de réputation (GARDIEN DES SPHÈRES)", "", "Offrandes de passage à la sphère.", ""),
         (16, "Le marchand : vendre un objet puis acheter une ressource", "", "Étal du marchand indiqué (près de la sphère).", ""),
         (17, "Les habitants de la forêt : valider des quêtes d'habitants", "=" + REF["quest.npc_goal"], "Les « ! » de la carte.", ""),
         (18, "Les métiers : atteindre ce niveau de RÉCOLTE", "=" + REF["quest.harvest_goal"], "Onglet MÉTIERS de l'inventaire.", ""),
         (19, "Le Grand méchant loup : « Sauver les villageois » (débloquée ici)", "", "Bertille (hameau des collines), puis l'antre.", "Balles en argent"),
         (20, "Le chant des sphères : la 2e stèle et l'ONDE DE CHOC (débloquée ici, niveau 10)", "", "Sphère, QUÊTES.", "Onde de choc"),
         (21, "L'appel de la braise : la zone volcanique (débloquée ici, niveau 50 + prérequis)", "", "La Gardienne, à la stèle.", "Zone 2"),
         (22, "Fin du chapitre 1", "", "", "")]
for i, (n, obj, q, aid, rew) in enumerate(STEPS):
    row = r + 1 + i
    put(ws, row, 1, n, align=Alignment(horizontal="center"))
    put(ws, row, 2, obj)
    put(ws, row, 3, q, align=Alignment(horizontal="center"))
    put(ws, row, 4, aid, NOTE).alignment = WRAP
    put(ws, row, 5, rew, fill=TODO_FILL if rew else None)
r += len(STEPS) + 3
r = section(ws, r, "Chapitres suivants (à définir)")
header(ws, r, ["Chapitre", "Titre", "Zone / stèle", "Objectifs", "Récompense"])
for i in range(4):
    put(ws, r + 1 + i, 1, i + 2, align=Alignment(horizontal="center"))
    for c in range(2, 6):
        put(ws, r + 1 + i, c, None, fill=TODO_FILL)

# ================================================================== Donjon
ws = sheet("Donjons", "DONJONS", "Six donjons : le Domaine de la ronce (entrée près du Grand Arbre Mort), la Bauge, la Champignonnière, le Cœur de la souche, la Fournaise et l'Antre du loup. Chaque section : entrée, clé, salles, maître.",
           [46, 16, 10, 70, 26])
r = section(ws, 4, "Réglages (lus par le jeu)")
r = params(ws, r, [
    ("Nom affiché", "DOMAINE DE LA RONCE", "", "", "dungeon.name"),
    ("Entrée : X", -684, "m", "Près du Grand Arbre Mort (-700, -200), côté stèle.", "dungeon.entrance_x"),
    ("Entrée : Z", -190, "m", "", "dungeon.entrance_z"),
    ("Clés consommées à l'entrée", 1, "", "0 = la clé n'est que montrée (jamais consommée).", "dungeon.key_cost"),
    ("Ronceux par salle", 6, "", "5 salles : niveau 1 dans la première, puis 2, 3, 4, 5 (30 Ronceux).", "dungeon.per_room"),
    ("Niveau de la première salle", 1, "niv.", "", "dungeon.lv_first"),
    ("Niveau de la dernière salle", 5, "niv.", "Les salles intermédiaires sont réparties entre les deux.", "dungeon.lv_last"),
    ("Délai avant le 1er Ronceux d'une salle", 1.5, "s", "Après la fermeture des portes.", "dungeon.first_spawn"),
    ("Délai entre deux apparitions", 8, "s", "Les Ronceux d'une salle apparaissent un par un.", "dungeon.spawn_delay"),
    ("Salle vidée : délai restant divisé par", 3, "÷", "Tous les donjons, sauf la salle du maître : si tous les monstres déjà apparus sont morts mais qu'il en reste à venir, le temps avant la vague suivante passe 3 fois plus vite.", "dungeon.empty_speed"),
    ("Taille d'une case du plan", 6, "m", "Le plan du donjon (salles et couloirs) est une grille ; murs de ronces de 7 m.", "dungeon.cell"),
])
r = section(ws, r, "MODE ANCESTRAL (lu par le jeu) : choisi au menu de l'entrée, contre une clé ancestrale (Domaine de la ronce pour l'instant)")
r = params(ws, r, [
    ("Ronce : clé ancestrale", "CLÉ DE RONCE ANCESTRALE", "", "Fabriquée à la table : clé de ronce + écorce lunaire ascendante. Vide = pas de mode ancestral.", "dungeon.anc_key_name"),
    ("Monstres par salle ×", 3, "×", "Ronceux par salle multipliés (6 → 18).", "dungeon.anc_mobs_mult"),
    ("Niveau de la première salle", 5, "niv.", "", "dungeon.anc_lv_first"),
    ("Niveau de la dernière salle", 15, "niv.", "Salles intermédiaires réparties entre les deux (5, 8, 10, 13, 15).", "dungeon.anc_lv_last"),
    ("Délai entre deux apparitions ×", 0.667, "×", "2/3 du délai normal (8 s → 5,3 s). Le délai avant la 1re apparition aussi.", "dungeon.anc_spawn_mult"),
    ("Maîtres", 2, "", "Nombre de maîtres dans la dernière salle (tous à vaincre).", "dungeon.anc_boss_count"),
    ("Niveau des maîtres", 15, "niv.", "Ligne du tableau des niveaux (les multiplicateurs du maître — PV, taille — s'appliquent en plus).", "dungeon.anc_boss_level"),
    ("Renforts du maître : niveaux", 10, "niv.", "Niveau du premier renfort ; +1 à chaque renfort, jusqu'au niveau des maîtres.", "dungeon.anc_add_lv"),
    ("Taux de butin de base ×", 2, "×", "Chance de base de chaque ressource doublée (25 % → 50 %) AVANT la CHANCE et les équipements.", "dungeon.anc_loot_mult"),
])
r += 1
for t in ["Déroulé : entrée → 5 salles de Ronceux reliées par des couloirs → salle du maître (Ronceux alpha, onglet Monstres).",
          "Chaque salle se ferme quand on y entre ; ses Ronceux apparaissent un par un ; tous vaincus : les portes s'ouvrent.",
          "Le maître vaincu : un portail de sortie s'ouvre au centre de sa salle (retour devant l'entrée) ; ses renforts se fanent.",
          "Mort ou sortie : réveil à la stèle ; la progression est gardée. À l'entrée : REPRENDRE (sans clé, à la salle en cours)",
          "ou RECOMMENCER (une clé). Une salle quittée en plein combat est à refaire en entier."]:
    ws.cell(row=r, column=1, value=t).font = NOTE
    r += 1
r += 1
# --- autres donjons : mêmes règles (clé, salles fermées, progression gardée), autres monstres et ambiance
def dg_params(p, name, x, z, key_cost, per_room, lv_first, lv_last, first_spawn, delay, gmin, gmax, boss, blv, bscale, bhp,
              add_first, add_every, add_lv, add_lv_max, adds_max, mob):
    return [
        ("Nom affiché", name, "", "", p + "name"),
        ("Entrée : X", x, "m", "", p + "entrance_x"),
        ("Entrée : Z", z, "m", "", p + "entrance_z"),
        ("Clés consommées à l'entrée", key_cost, "", "0 = pas de clé (accès par la quête).", p + "key_cost"),
        (mob + " par salle", per_room, "", "5 salles, comme le Domaine de la ronce.", p + "per_room"),
        ("Niveau de la première salle", lv_first, "niv.", "", p + "lv_first"),
        ("Niveau de la dernière salle", lv_last, "niv.", "Salles intermédiaires réparties entre les deux.", p + "lv_last"),
        ("Délai avant la 1re apparition d'une salle", first_spawn, "s", "Après la fermeture des portes.", p + "first_spawn"),
        ("Délai entre deux apparitions", delay, "s", "Entre deux monstres (ou deux groupes).", p + "spawn_delay"),
        ("Taille d'un groupe : minimum", gmin, "", "Monstres qui apparaissent ensemble (1 = un par un).", p + "group_min"),
        ("Taille d'un groupe : maximum", gmax, "", "", p + "group_max"),
        ("Maître : nom affiché", boss, "", "", p + "boss_name"),
        ("Maître : niveau", blv, "niv.", "Ligne du tableau des niveaux du monstre (PV, dégâts, vitesse, taille).", p + "boss_level"),
        ("Maître : taille", bscale, "×", "En plus de la taille de son niveau.", p + "boss_scale"),
        ("Maître : PV", bhp, "×", "Multiplie les PV de son niveau.", p + "boss_hp"),
        ("Renforts : premier après", add_first, "s", "De combat contre le maître.", p + "add_first"),
        ("Renforts : puis un toutes les", add_every, "s", "", p + "add_every"),
        ("Renforts : niveau du premier", add_lv, "niv.", "+1 à chaque renfort.", p + "add_lv"),
        ("Renforts : niveau maximum", add_lv_max, "niv.", "", p + "add_lv_max"),
        ("Renforts : en vie au maximum", adds_max, "", "0 = le maître est seul.", p + "adds_max"),
    ]
r += 1
r = section(ws, r, "LE DOMAINE DE LA RONCE : son maître, le RONCEUX ALPHA (PV, dégâts, vitesse : tableau des niveaux du Ronceux, onglet Monstres)")
r = params(ws, r, [
    ("Nom affiché", "RONCEUX ALPHA", "", "", "alpha.name"),
    ("Niveau", 7, "niv.", "Ligne du tableau des niveaux du Ronceux utilisée (PV, dégâts, vitesse).", "alpha.level"),
    ("Taille", 2.0, "×", "En plus de la taille de son niveau : beaucoup plus gros.", "alpha.scale"),
    ("Vitesse", 0.7, "×", "Il se déplace plus lentement qu'un Ronceux.", "alpha.speed"),
    ("PV", 3, "×", "Multiplie les PV de son niveau.", "alpha.hp_mult"),
    ("Butin", 2, "×", "Taux de butin du Ronceux multipliés (doublés pour l'instant).", "alpha.loot_mult"),
    ("Réputation gagnée", 40, "", "", "alpha.rep"),
    ("Griffe : portée", 3.6, "m", "Plus grand, il frappe de plus loin.", "alpha.claw_range"),
    ("ONDE DE RONCES : dégâts", 18, "PV", "Il plante les griffes au sol en rougeoyant, puis un anneau d'épines s'étend : saute par-dessus !", "alpha.wave_dmg"),
    ("Onde : préparation", 1.1, "s", "Temps pour la voir venir.", "alpha.wave_windup"),
    ("Onde : rayon max", 14, "m", "", "alpha.wave_radius"),
    ("Onde : vitesse", 9, "m/s", "", "alpha.wave_speed"),
    ("Onde : temps de recharge", 9, "s", "+ 0 à 3 s au hasard.", "alpha.wave_cd"),
    ("ÉPINES SURGISSANTES : dégâts", 20, "PV", "Des cercles rouges apparaissent sous toi et autour : des épines en jaillissent peu après.", "alpha.spike_dmg"),
    ("Épines : nombre de cercles", 4, "", "Le premier sous le joueur, les autres autour.", "alpha.spike_count"),
    ("Épines : rayon d'un cercle", 1.8, "m", "", "alpha.spike_radius"),
    ("Épines : délai avant de jaillir", 1.1, "s", "Temps pour sortir du cercle.", "alpha.spike_delay"),
    ("Épines : temps de recharge", 7, "s", "+ 0 à 3 s au hasard.", "alpha.spike_cd"),
    ("RENFORTS : premier Ronceux après", 5, "s", "De combat contre le maître (niveau 1).", "alpha.add_first"),
    ("Renforts : puis un toutes les", 15, "s", "Niveau +1 à chaque renfort (2, 3, 4...).", "alpha.add_every"),
    ("Renforts : niveau maximum", 5, "niv.", "Atteint, tous les renforts suivants ont ce niveau.", "alpha.add_lv_max"),
    ("Renforts : en vie au maximum", 3, "", "Au-delà, le suivant attend qu'un renfort tombe (évite l'emballement).", "alpha.adds_max"),
])
r += 1

r = section(ws, r, "LA BAUGE DU GRAND SANGLIER (lue par le jeu) : entrée au Bourbier des sangliers, clé de la bauge")
r = params(ws, r, dg_params("dg_boar.", "LA BAUGE DU GRAND SANGLIER", 494, 883, 1, 6, 8, 13, 1.5, 8, 2, 2,
                            "GRAND SANGLIER", 15, 2.3, 5, 5, 15, 8, 12, 3, "Sangliers"))
r += 1
r = section(ws, r, "LA CHAMPIGNONNIÈRE PROFONDE (lue par le jeu) : entrée dans la zone aux champignons, clé mycélienne")
r = params(ws, r, dg_params("dg_champi.", "LA CHAMPIGNONNIÈRE PROFONDE", 615, -797, 1, 10, 13, 22, 2, 15, 3, 5,
                            "CHAMPIGNARD ANCESTRAL", 25, 2.8, 5, 0, 30, 12, 16, 10, "Champignards"))
r += 1
r = section(ws, r, "LE CŒUR DE LA SOUCHE (lue par le jeu) : entrée à la Lisière des Anciens (bord nord), clé de la souche")
r = params(ws, r, dg_params("dg_sylvan.", "LE CŒUR DE LA SOUCHE", 520, -1620, 1, 4, 40, 48, 2, 9, 1, 1,
                            "LE PREMIER ARBRE", 52, 1.7, 5, 6, 16, 42, 50, 2, "Arbres anciens"))
r += 1
r = section(ws, r, "LA FOURNAISE DES DIABLOTINS (lue par le jeu) : entrée aux Crêtes du soufre (bord est), clé du soufre")
r = params(ws, r, dg_params("dg_imp.", "LA FOURNAISE DES DIABLOTINS", 1640, -420, 1, 6, 44, 52, 1.5, 7, 1, 2,
                            "ARCHIDIABLOTIN", 56, 1.6, 5, 5, 12, 46, 54, 3, "Diablotins"))
r += 1
r = section(ws, r, "L'ANTRE DU GRAND MÉCHANT LOUP (lue par le jeu) : quête « Sauver les villageois », pas de clé")
r = params(ws, r, [p_ for p_ in dg_params("dg_wolf.", "L'ANTRE DU GRAND MÉCHANT LOUP", -1093, 1118, 0, 0, 1, 1, 0, 0, 1, 1,
                                          "GRAND MÉCHANT LOUP", 25, 1.6, 3, 8, 15, 15, 22, 3, "Loups")
                   if p_[4].split(".")[1] not in ("per_room", "lv_first", "lv_last", "first_spawn", "spawn_delay", "group_min", "group_max", "key_cost")] + [
    ("Clés consommées à l'entrée", 0, "", "Antre : une seule salle fermée, accès par la quête.", "dg_wolf.key_cost"),
    ("Retour du Grand méchant loup", 600, "s", "Temps de jeu après sa mort (quête finie) avant qu'il revienne dans l'antre. Minuteur affiché au-dessus de la porte.", "dg_wolf.respawn"),
    ("1re rencontre : tirs avant la rage", 6, "tirs", "Les balles ne lui font rien ; après ce nombre de tirs (ou le délai ci-dessous), il enrage.", "wq.immune_hits"),
    ("1re rencontre : rage au plus tard après", 25, "s", "", "wq.enrage_time"),
    ("1re rencontre : élan de la rage", 1.6, "s", "Il grandit, hurle, puis bondit : cette mort ne coûte pas de réputation.", "wq.enrage_windup"),
    ("Fragment 1 de la recette : X", -406, "m", "Les 3 fragments : repères lumineux, à ~200-300 m du hameau.", "wq.part1_x"),
    ("Fragment 1 : Z", 1215, "m", "", "wq.part1_z"),
    ("Fragment 1 : nom du lieu", "LE VIEUX PUITS", "", "", "wq.part1_name"),
    ("Fragment 2 : X", -642, "m", "", "wq.part2_x"),
    ("Fragment 2 : Z", 1407, "m", "", "wq.part2_z"),
    ("Fragment 2 : nom du lieu", "LA SOUCHE CREUSE", "", "", "wq.part2_name"),
    ("Fragment 3 : X", -676, "m", "", "wq.part3_x"),
    ("Fragment 3 : Z", 915, "m", "", "wq.part3_z"),
    ("Fragment 3 : nom du lieu", "LE CAIRN DU CHASSEUR", "", "", "wq.part3_name"),
    ("Texte au fragment trouvé", "Coincé sous une pierre, un morceau de parchemin roulé : une partie de la recette des balles en argent.", "", "", "wq.part_text"),
    ("Dialogue : retour après la défaite (pages |)",
     "Tu es vivant ! Je t'ai vu revenir en titubant... Alors c'est vrai : les balles ordinaires ne lui font rien.|"
     "Mon grand-père parlait de BALLES EN ARGENT. Il avait écrit la recette, mais le parchemin a été déchiré et dispersé quand le loup a ravagé le hameau.|"
     "J'ai marqué sur ta carte les TROIS endroits où on a retrouvé ses affaires. Rapporte-moi les trois morceaux !", "", "", "wq.say_back"),
    ("Dialogue : recette rapportée (pages |)",
     "La recette complète ! Voyons... du MINERAI DE BRAISE fondu, et une FLEUR D'AURORE pour la lueur de lune.|"
     "Je te la recopie pour ta sphère : tu pourras y fabriquer des balles en argent (CRÉATION).|"
     "Fabriques-en une bonne réserve, puis retourne dans l'antre. Cette fois, il saignera.", "", "", "wq.say_recipe"),
    ("Dialogue : en attendant les balles", "Il te faut des balles en argent : fabrique-les à la sphère (minerai de braise et fleur d'aurore, métier de récolte niveau 20 pour la fleur).", "", "", "wq.say_craft"),
    ("Dialogue : prêt pour le combat", "Tu as tes balles ? Alors va. L'antre est à l'ouest, dans les collines des loups. Que la lune te garde.", "", "", "wq.say_fight"),
])
r += 1
for t in ["Antre : une seule grande salle fermée par une porte. 1re rencontre (quête) : le loup est invulnérable, enrage et nous tue (sans perte de réputation).",
          "2e rencontre (balles en argent fabriquées) : il est vulnérable à toutes les balles, mais les balles en argent lui font ×2,5 (onglet Armes, Munitions) ; il appelle des loups."]:
    ws.cell(row=r, column=1, value=t).font = NOTE
    r += 1

# ================================================================== Défis
ws = sheet("Défis", "DÉFIS DE LA SPHÈRE", "Interface DÉFIS de la sphère : défis PERMANENTS (en plusieurs étapes) et HEBDOMADAIRES (mini-jeu de défense, renouvelés chaque lundi). Objectif atteint : revenir à la sphère pour VALIDER l'étape.",
           [24, 30, 14, 18, 8, 12, 12, 12, 48, 4, 4, 22])
r = section(ws, 4, "Réglages (lus par le jeu)")
r = params(ws, r, [
    ("Monstres « rares » (défi TRAQUEUR DE RARETÉS)", "bramble.v3, champignard.v3, boar.v3, wolf, alpha", "",
     "Identifiants séparés par des virgules : <monstre>.v3 = 3e variante (Ronceux écarlate, Champignard rouille, Sanglier cendré), wolf = loup-garou, alpha = maître du donjon.", "chal.rare_kinds"),
    ("Alerte XP perdue en validant", 0.5, "part",
     "VALIDER un défi demande confirmation si plus de cette part de son XP serait perdue (XP plafonnée par le rang). 0,5 = 50 %.", "chal.xp_warn"),
])
r = section(ws, r, "Défis (lus par le jeu) : une ligne par étape, dans l'ordre")
table_mark(ws, r, "challenges")
header(ws, r, ["Identifiant", "Nom", "Catégorie", "Type d'objectif", "Étape", "Objectif", "Réputation", "Expérience", "Description ({n} = objectif)"])
CHAL = [
    ("a_bas_ronceux", "À BAS LES RONCEUX", "permanent", "kill_bramble", [5, 50, 150, 400, 800, 1500], [50, 150, 300, 500, 800, 1200], [20, 80, 200, 400, 700, 1200], "Vaincre {n} Ronceux"),
    ("fleau_champignards", "FLÉAU DES CHAMPIGNARDS", "permanent", "kill_champignard", [5, 40, 120, 300, 600, 1000], [60, 150, 300, 500, 800, 1200], [30, 100, 250, 450, 750, 1200], "Vaincre {n} champignards"),
    ("chasseur_sangliers", "CHASSEUR DE SANGLIERS", "permanent", "kill_boar", [5, 30, 100, 250, 500, 800], [60, 150, 300, 500, 800, 1200], [30, 100, 250, 450, 750, 1200], "Vaincre {n} sangliers-racines"),
    ("tueur_loups", "TUEUR DE LOUPS-GAROUS", "permanent", "kill_wolf", [1, 10, 30, 80, 150, 300], [80, 200, 400, 600, 900, 1300], [40, 150, 300, 500, 800, 1300], "Vaincre {n} loups-garous"),
    ("gardien_foret", "GARDIEN DE LA FORÊT", "permanent", "kill_all", [25, 250, 1000, 2500, 5000, 10000], [80, 250, 600, 1000, 1600, 2500], [50, 200, 500, 900, 1500, 2500], "Vaincre {n} monstres (tous types)"),
    ("traqueur_raretes", "TRAQUEUR DE RARETÉS", "permanent", "kill_rare", [1, 5, 15, 40, 80, 150], [80, 200, 400, 700, 1000, 1500], [50, 150, 350, 600, 900, 1400], "Vaincre {n} monstres rares (3es variantes, loups-garous, maître du donjon)"),
    ("maitre_defis", "MAÎTRE DES DÉFIS", "permanent", "challenges", [5, 15, 30, 50, 80], [100, 250, 500, 800, 1200], [60, 200, 400, 700, 1000], "Valider {n} étapes d'autres défis"),
    ("renommee", "RENOMMÉE", "permanent", "reputation", [500, 2000, 5000, 15000, 40000], [50, 150, 300, 600, 1000], [50, 150, 350, 700, 1200], "Gagner {n} points de réputation"),
    ("aventurier", "AVENTURIER", "permanent", "quests", [2, 5, 10, 20], [80, 200, 400, 800], [60, 150, 350, 700], "Terminer {n} quêtes ou étapes de quête"),
    ("hebdo_def1", "PREMIÈRE DÉFENSE", "hebdo", "def_zone1", [1], [40], [60], "Terminer la première défense (1re sphère, 10 vagues)"),
    ("hebdo_def2", "DEUXIÈME DÉFENSE", "hebdo", "def_zone2", [1], [60], [90], "Terminer la deuxième défense (2e sphère)"),
    ("hebdo_def3", "TROISIÈME DÉFENSE", "hebdo", "def_zone3", [1], [90], [140], "Terminer la troisième défense (3e sphère, volcan)"),
    ("hebdo_nuages", "DÉFENSE DES NUAGES", "hebdo", "def_sky", [1], [120], [200], "Terminer la défense des nuages (4e sphère)"),
    ("hebdo_5min", "TENIR 5 MINUTES", "hebdo", "def_endless", [300], [100], [160], "Tenir 5 minutes dans la défense sans fin des nuages"),
    ("hebdo_10min", "TENIR 10 MINUTES", "hebdo", "def_endless", [600], [200], [300], "Tenir 10 minutes dans la défense sans fin des nuages"),
    ("hebdo_chrono", "COURSE CONTRE LA MONTRE", "hebdo", "def_speed", [40], [250], [400], "Terminer les 4 défenses en moins de {n} minutes"),
]
rr = r
SINGULIER = {"tueur_loups": "Vaincre 1 loup-garou", "traqueur_raretes": "Vaincre 1 monstre rare (3e variante, loup-garou, maître du donjon)"}
for (cid, nm, cat, typ, goals, reps, xps, desc) in CHAL:
    for k in range(len(goals)):
        rr += 1
        d_ = SINGULIER[cid] if goals[k] == 1 and cid in SINGULIER else desc   # texte propre à chaque étape (modifiable)
        for c_, v in enumerate([cid, nm, cat, typ, k + 1, goals[k], reps[k], xps[k], d_]):
            put(ws, rr, c_ + 1, v, GREY if c_ in (0, 2, 3, 4) else BLUE,
                align=Alignment(horizontal="center") if c_ in (4, 5, 6, 7) else (WRAP if c_ == 8 else None))
r = rr + 2
for t in ["Permanents : débloqués tous ensemble par la quête (étape 6) ; chaque étape compte depuis ce moment (cumulé). Une étape validée fait passer à la suivante.",
          "Hebdomadaires : une seule étape, remis à zéro chaque lundi (heure UTC). Comptent les parties du mini-jeu de défense lancées depuis la sphère ou le menu (pas le mode test).",
          "Types : kill_bramble / kill_champignard / kill_boar / kill_wolf (monstres vaincus), kill_all (tous les monstres), kill_rare (voir réglage),",
          "challenges (étapes validées des AUTRES défis, hebdomadaires compris), reputation (réputation gagnée, réserve comprise), quests (étapes de la quête principale + quêtes secondaires terminées),",
          "def_zone1 / def_zone2 / def_zone3 / def_sky (défense terminée cette semaine), def_endless (secondes tenues en défense sans fin), def_speed (Objectif = minutes : les 4 défenses en moins de ce temps).",
          "La réputation des défis n'est jamais perdue : au-delà du maximum du rang, elle est gardée en réserve. L'expérience suit le plafond du rang comme toute expérience."]:
    ws.cell(row=r, column=1, value=t).font = NOTE
    r += 1

# ================================================================== Équipements
ws = sheet("Équipements", "ÉQUIPEMENTS ET PANOPLIES", "Objets fabriqués à la sphère, portés dans l'inventaire (onglet PERSONNAGE). Chacun monte du niveau 1 au niveau 5 en remplissant son objectif pendant qu'il est porté.",
           [26, 30, 16, 14, 16, 16, 18, 60, 4, 4, 4, 22])
r = section(ws, 4, "Réglages")
r = params(ws, r, [
    ("Résistance (%) : plafond", 60, "%", "La résistance en pourcentage ne dépasse jamais cette valeur.", "equip.pct_res_cap"),
    ("Empoisonnement : durée", 3, "s", "Les dégâts du poison sont répartis sur cette durée (un tic toutes les 0,5 s).", "equip.poison_time"),
])
r = section(ws, r, "Caractéristiques des équipements (lues par le jeu)")
table_mark(ws, r, "equip_stats")
header(ws, r, ["Identifiant", "Nom affiché", "Unité", "Effet"])
for i, row_v in enumerate(EQ_STATS):
    for c_, v in enumerate(row_v):
        put(ws, r + 1 + i, c_ + 1, v, GREY if c_ in (0, 2) else BLUE)
r += len(EQ_STATS) + 2
r = section(ws, r, "Panoplies (lues par le jeu) : bonus = « par point » × (points de panoplie − 1), à partir de 2 points")
table_mark(ws, r, "equip_sets")
header(ws, r, ["Identifiant", "Nom", "Bonus 1", "Par point", "Bonus 2", "Par point", "Objectif des objets", "Objectif (texte)"])
for i, row_v in enumerate(EQ_SETS):
    for c_, v in enumerate(row_v):
        put(ws, r + 1 + i, c_ + 1, v, GREY if c_ in (0, 2, 4, 6) else BLUE, "0.0#" if c_ in (3, 5) else None)
r += len(EQ_SETS) + 2
ws.cell(row=r, column=1, value=("Points de panoplie = somme des niveaux des objets portés de la panoplie (3 objets niveau 1 = 3 points ; "
                                "1 objet niveau 3 = 3 points ; 1 niveau 3 + 2 niveau 1 = 5 points). Bonus entiers pour les points fixes "
                                "(arrondi à l'inférieur), au dixième pour les %.")).font = NOTE
r += 1
ws.cell(row=r + 1, column=1, value="Échelle : plus le niveau requis est haut, plus les caractéristiques sont fortes (personnages prévus jusqu'au niveau 200 : un palier d'élément = +1 % ; 5 points par niveau).").font = NOTE
ws.cell(row=r, column=1, value="Niveau requis : niveau du personnage à partir duquel l'objet peut être équipé. Objectifs possibles : kill_bramble (Ronceux vaincus), kill_champi (Champignards vaincus), kill (tout monstre vaincu), harvest (récoltes réussies). Ils ne comptent que si l'objet est porté.").font = NOTE
r += 2
r = section(ws, r, "Objets (lus par le jeu)")
table_mark(ws, r, "equipment")
header(ws, r, ["Identifiant", "Nom", "Panoplie", "Emplacement", "Carac 1", "Carac 2", "Niveau requis", "Description"])
EQ_REQ = {"ronce": 1, "faon": 3, "myc": 6, "voyageur": 8, "ermite": 10, "chasseur": 12, "crepu": 5, "sylve": 30, "diable": 35, "brume": 40}    # niveau requis du 1er objet ; puis +1 par emplacement (amulette, anneau, ceinture, bottes, cape)
SLOT_ORDER = ["amulet", "ring", "belt", "boots", "cape"]
for i, (i_, n_, pn, sl, c1, v1, c2, v2, d_, rec) in enumerate(EQUIP):
    rr = r + 1 + i
    for c_, v in enumerate([i_, n_, pn, sl, c1, c2, EQ_REQ[pn] + SLOT_ORDER.index(sl), d_]):
        put(ws, rr, c_ + 1, v, GREY if c_ in (0, 2, 3, 4, 5) else BLUE, align=Alignment(horizontal="center") if c_ == 6 else None)
r += len(EQUIP) + 2
r = section(ws, r, "Niveaux des objets (lus par le jeu) : valeurs des caractéristiques et objectif pour passer au niveau suivant")
table_mark(ws, r, "equip_levels")
header(ws, r, ["Objet", "Niveau", "Carac 1", "Carac 2", "Pour le niveau suivant", "Nom (info)"])
rr = r + 1
for (i_, n_, pn, sl, c1, v1, c2, v2, d_, rec) in EQUIP:
    for lv in range(5):
        put(ws, rr, 1, i_, GREY)
        put(ws, rr, 2, lv + 1, BLUE, align=Alignment(horizontal="center"))
        put(ws, rr, 3, v1[lv], BLUE, align=Alignment(horizontal="center"))
        put(ws, rr, 4, v2[lv] if v2 else 0, BLUE, align=Alignment(horizontal="center"))
        put(ws, rr, 5, EQ_THRESH[pn][lv] if lv < 4 else 0, BLUE, align=Alignment(horizontal="center"))
        put(ws, rr, 6, n_ if lv == 0 else "", NOTE)
        rr += 1
r = rr + 1
ws.cell(row=r, column=1, value="« Pour le niveau suivant » : nombre d'objectifs à remplir (objet porté) pour passer du niveau de la ligne au suivant ; 0 au niveau 5.").font = NOTE

# ================================================================== Zones
ws = sheet("Carte", "CARTE : ZONES, APPARITIONS, AMBIANCES, COFFRES, LIEUX", "Zones dessinées sur la carte (polygones en mètres : x vers l'est, z vers le sud ; la stèle est en 0,0) et tout ce qui dépend de l'endroit.",
           [22, 30, 90, 12, 12, 14, 4, 4, 4, 4, 4, 22])
r = section(ws, 4, "Zones (lues par le jeu)")
table_mark(ws, r, "zones")
header(ws, r, ["Identifiant", "Nom affiché", "Contour (x,z ; x,z ; ...)", "Sommet x", "Sommet z", "Rayon du sommet", "Cercle : rayon"])
put(ws, r, 13, None)
r += 1
put(ws, r, 1, "cat_meadow", GREY)
put(ws, r, 2, "PRAIRIE DES CHATS", BLUE)
put(ws, r, 3, "", BLUE)
put(ws, r, 4, 2, BLUE, align=Alignment(horizontal="center"))
put(ws, r, 5, 2, BLUE, align=Alignment(horizontal="center"))
put(ws, r, 6, 0, BLUE, align=Alignment(horizontal="center"))
put(ws, r, 7, 280, BLUE, align=Alignment(horizontal="center"))
put(ws, r + 1, 1, "mushroom_zone", GREY)
put(ws, r + 1, 2, "ZONE AUX CHAMPIGNONS", BLUE)
put(ws, r + 1, 3, "347,-65; 250,-79; 135,-195; 176,-373; 117,-472; 79,-626; 85,-799; 172,-989; 250,-1079; 373,-1138; 559,-1156; 589,-1136; 789,-1128; 825,-1089; 840,-1011; 977,-1001; 1135,-1124; 1234,-1166; 1270,-1118; 1367,-1089; 1401,-1054; 1427,-1022; 1413,-896; 1362,-767; 1060,-570; 992,-444; 821,-302; 721,-146; 563,-154", BLUE).alignment = WRAP
put(ws, r + 1, 4, 921, BLUE, align=Alignment(horizontal="center"))
put(ws, r + 1, 5, -528, BLUE, align=Alignment(horizontal="center"))
put(ws, r + 1, 6, 40, BLUE, align=Alignment(horizontal="center"))
ws.row_dimensions[r + 1].height = 60
NEW_ZONES = [("twisted_wood", "BOIS TORTUEUX", "-426,-1794; -425,-1792; -436,-1667; -440,-1650; -506,-1444; -579,-1250; -585,-1236; -696,-1042; -704,-1030; -719,-1010; -729,-998; -761,-979; -1038,-814; -1119,-779; -1157,-765; -1186,-757; -1489,-719; -1578,-710; -1654,-704; -1683,-702; -1739,-700; -1760,-706; -1772,-711; -1774,-715; -1766,-1072; -1733,-1349; -1654,-1721; -1646,-1725; -1628,-1731; -1602,-1735; -1582,-1737; -991,-1792; -482,-1794", -1152, -1191),
             ("wolf_den", "LA COMBE DES LOUPS", "-650,1790; -660,1792; -1442,1792; -1448,1790; -1466,1782; -1469,1772; -1739,824; -1741,816; -1547,741; -1509,735; -1347,735; -1327,737; -1161,767; -1139,771; -1093,785; -981,820; -945,842; -907,876; -892,892; -866,925; -799,1014; -791,1030; -765,1084; -757,1101; -733,1169; -713,1242; -686,1347; -656,1638; -654,1659", -1064, 1147),
             ("boar_wallow", "LA BAUGE DES SANGLIERS", "-47,1169; -47,983; -41,824; -39,797; -37,785; -33,769; 88,607; 100,591; 126,577; 215,539; 221,537; 270,521; 290,518; 428,514; 460,516; 474,518; 1054,644; 1210,765; 1216,773; 1272,852; 1264,866; 1212,947; 1196,965; 1123,1022; 872,1206; 822,1236; 789,1254; 729,1278; 676,1297; 292,1396; 270,1396; 252,1394; 242,1390; -13,1276; -21,1268; -35,1232; -39,1220; -45,1184", 441, 937)]
# bords de la zone 1 (haut niveau) : une zone par famille + une zone mixte (sommet : vers le bord de la carte).
# Contours tracés à ~120 m des lieux des quêtes de bas niveau (Tour de l'est, mine, ruines du nord, cercle du sud, camp du sud-est).
NEW_ZONES += [("edge_north", "LISIÈRE DES ANCIENS", "-360,-1780; 1250,-1780; 1250,-1330; 620,-1330; 560,-1520; 200,-1520; 150,-1330; -360,-1330", 450, -1720),
              ("edge_east", "CRÊTES DU SOUFRE", "1560,-1150; 1770,-1150; 1770,450; 1600,450; 1600,200; 1560,-100", 1710, -350),
              ("edge_south", "VAL DES BRUMES", "-20,1470; 250,1470; 880,1360; 930,1770; -20,1770", 450, 1720),
              ("edge_se", "CONFINS MAUDITS", "1400,620; 1770,620; 1770,1770; 1020,1770; 1000,1640; 1620,1640; 1620,1100; 1400,900", 1700, 1700)]
for j_, (zid, zn, zp, zx, zz) in enumerate(NEW_ZONES):
    rr = r + 2 + j_
    put(ws, rr, 1, zid, GREY)
    put(ws, rr, 2, zn, BLUE)
    put(ws, rr, 3, zp, BLUE).alignment = WRAP
    put(ws, rr, 4, zx, BLUE, align=Alignment(horizontal="center"))
    put(ws, rr, 5, zz, BLUE, align=Alignment(horizontal="center"))
    put(ws, rr, 6, 40, BLUE, align=Alignment(horizontal="center"))
    ws.row_dimensions[rr].height = 60
r += len(NEW_ZONES)
for i_, t_ in enumerate(["Contour : tracé sur la carte (concepts/carte_reperes.png) puis converti en points ; pour une nouvelle zone, envoyer la carte annotée.",
                         "Sommet : là où les monstres de la zone ont leur niveau maximum (ici le sanctuaire de la Sphère Rouge) ; rayon du sommet : niveau max garanti.",
                         "En entrant dans une zone, son nom s'affiche en grand puis reste en haut à gauche de l'écran.",
                         "Sommet des nouvelles zones : leur centre (niveaux les plus hauts au centre, les plus bas sur les bords).",
                         "Cercle : contour vide + rayon = cercle autour du sommet (Prairie des chats : autour de la stèle, même rayon que la zone sans Ronceux, onglet Monstres)."]):
    ws.cell(row=r + 3 + i_, column=1, value=t_).font = NOTE
r += 9
r = section(ws, r, "Qui apparaît où (lu par le jeu) : niveau = min + (max − min) × avancement vers le sommet, ± 1")
table_mark(ws, r, "zone_spawns")
header(ws, r, ["Zone", "Monstre", "Groupes par zone de 128 m (180 % = 1 sûr + 80 % d'un 2e)", "Groupe : min", "Groupe : max", "Niveau min", "Niveau max"])
ZSP = [("mushroom_zone", "champignard", 1.8, 3, 5, 1, 20), ("twisted_wood", "champignard", 0.7, 3, 5, 15, 40),
       ("twisted_wood", "wolf", 0.7, 1, 1, 15, 40), ("twisted_wood", "boar", 0.7, 1, 2, 15, 40),
       ("wolf_den", "wolf", 2.0, 1, 1, 12, 30), ("boar_wallow", "boar", 1.5, 1, 2, 8, 20),
       ("edge_north", "sylvan", 1.2, 1, 1, 30, 45), ("edge_east", "imp", 1.2, 1, 2, 32, 47), ("edge_south", "wraith", 1.2, 1, 2, 35, 50),
       ("edge_se", "sylvan", 0.6, 1, 1, 45, 60), ("edge_se", "imp", 0.6, 1, 2, 45, 60), ("edge_se", "wraith", 0.6, 1, 2, 45, 60)]
for j_, row_v in enumerate(ZSP):
    for c_, v in enumerate(row_v):
        put(ws, r + 1 + j_, c_ + 1, v, GREY if c_ < 2 else BLUE, "0%" if c_ == 2 else None, align=Alignment(horizontal="center") if c_ >= 2 else None)
r += len(ZSP) + 2
ws.cell(row=r, column=1, value="Monstres : champignard, wolf (loup-garou), boar (sanglier-racine), sylvan (arbre ancien), imp (diablotin), wraith (spectre des brumes). Les Ronceux restent partout (moins nombreux dans les zones : onglet Monstres).").font = NOTE
ws.cell(row=r + 1, column=1, value="Ces chances sont ensuite multipliées par la SURPOPULATION de la zone (section suivante) : × 0,5 à 0 %, × 3 à 100 %.").font = NOTE

r += 3
r = section(ws, r, "Surpopulation des zones nommées (lue par le jeu) : overpop.gd — pourcentage affiché sur la grande carte")
r = params(ws, r, [
    ("Surpopulation au début", 30, "sur 100", "Pourcentage de chaque zone (celles du tableau « Qui apparaît où ») au début d'une aventure.", "overpop.start"),
    ("Hausse avec le temps de jeu", 1.5, "points / min", "Chaque minute de jeu (hors donjon), toutes les zones montent d'autant : 0 → 100 % en ~67 min.", "overpop.rise_min"),
    ("Baisse par monstre vaincu", 2, "points", "Un monstre de la zone vaincu dans sa zone fait baisser SA zone d'autant (50 monstres : 100 → 0 %). Pas les boss ni les monstres de donjon.", "overpop.kill_drop"),
    ("Monstres à 0 %", 0.5, "×", "Multiplie le nombre de groupes du tableau ci-dessus quand la zone est à 0 % (zone nettoyée).", "overpop.min_mult"),
    ("Monstres à 100 %", 3.0, "×", "Multiplie le nombre de groupes à 100 % (zone envahie : il faut se frayer un chemin). Entre les deux : proportionnel.", "overpop.max_mult"),
])
ws.cell(row=r, column=1, value="Le nombre de monstres est tiré quand un morceau de forêt (128 m) se charge : l'effet se voit en arrivant dans la zone (ou après s'en être éloigné), pas instantanément autour de toi.").font = NOTE
r += 1

r += 3
r = section(ws, r, "ZONE 2 (volcanique) : apparitions et dangers")
r = params(ws, r, [
    ("Niveau des monstres près de la sphère de la zone 2", 20, "niv.", "Le niveau monte avec la distance à la sphère de la zone 2.", "z2.lv_min"),
    ("Niveau des monstres au plus loin", 40, "niv.", "", "z2.lv_max"),
    ("Distance du niveau maximum", 900, "m", "Au-delà : niveau max (± 1 au hasard).", "z2.lv_dist"),
    ("Chance d'un groupe de monstres par morceau (128 m)", 0.75, "%", "", "z2.spawn_chance"),
    ("Groupes max par morceau", 2, "", "", "z2.groups"),
    ("Pas de monstres autour de la sphère", 60, "m", "", "z2.safe_r"),
    ("Part des slimes de lave", 0.35, "", "Parts relatives des familles.", "z2.w.lavaslime"),
    ("Part des limules de braise", 0.3, "", "", "z2.w.limule"),
    ("Part des ronceux calcinés", 0.2, "", "", "z2.w.charred"),
    ("Part des dragonnets de magma", 0.15, "", "", "z2.w.magmadrake"),
    ("Slimes par groupe (max)", 3, "", "Les autres : 1 ou 2.", "z2.slime_group"),
    ("Lave : dégâts par seconde", 25, "PV/s", "Dans les coulées et les mares de lave.", "z2.lava_dps"),
])


r = section(ws, r, "Ambiances visuelles des zones (lues par le jeu, monde ouvert) : zone_mood.gd")
r = params(ws, r, [
    ("Fondu : commence à (avant la bordure)", 120, "m", "L'ambiance commence à s'installer à cette distance AVANT d'entrer dans la zone.", "mood.fade_out"),
    ("Fondu : complet à (dans la zone)", 160, "m", "Ambiance complète à cette profondeur dans la zone (plus on s'enfonce, plus elle est marquée).", "mood.depth_in"),
    ("Combe des loups : force de la nuit", 1.0, "×", "0 = pas de nuit, 1 = nuit noire (ciel étoilé, lune, lumière bleutée).", "mood.wolf_den.night"),
    ("Combe des loups : lumière dans l'ombre", 0.6, "×", "Lumière ambiante (faces tournées dos à la lune). Avant : 0,32 (trop sombre).", "mood.wolf_den.ambient"),
    ("Combe des loups : exposition", 1.0, "×", "Luminosité générale de l'image dans la combe (avant : 0,88).", "mood.wolf_den.exposure"),
    ("Combe des loups : arbres en plus", 2.0, "×", "Forêt très dense de sapins sombres (pas d'érables) : + cette part d'essais d'arbres et de chance de pousser (0 = comme ailleurs ; 2 = ~3 fois plus d'arbres).", "mood.wolf_den.trees"),
    ("Bois tortueux : épaisseur de la brume", 3.5, "×", "× la densité du brouillard normal (brume verdâtre).", "mood.twisted_wood.fog"),
    ("Bois tortueux : arbres morts par morceau de 128 m", 6, "arbres", "Arbres morts tordus et sombres (ailleurs : un de temps en temps).", "mood.twisted_wood.dead"),
    ("Zone aux champignons : arbres retirés", 0.92, "%", "Part des arbres qui disparaissent au cœur de la zone (moins sur les bords).", "mood.mushroom_zone.replace"),
    ("Zone aux champignons : champignons géants", 0.35, "%", "Part des arbres retirés remplacés par un champignon géant lumineux (3 à 11 m). Le reste : clairière.", "mood.mushroom_zone.giant_share"),
])
r += 1
r = section(ws, r, "Lumière : éblouissement face au soleil (lue par le jeu au lancement de la partie)")
r = params(ws, r, [
    ("Halo autour du soleil", 0.47, "×", "Lueur du ciel autour du soleil (avant : 1, puis 0,55). Moins = moins aveuglant.", "light.sun_halo"),
    ("Disque du soleil", 0.38, "×", "Éclat du disque lui-même (avant : 1, puis 0,45).", "light.sun_disc"),
    ("Bloom : intensité", 0.52, "", "Halo lumineux autour des zones très claires (avant : 0,9, puis 0,6).", "light.glow"),
    ("Bloom : diffusion", 0.04, "", "Voile clair sur toute l'image (avant : 0,12).", "light.bloom"),
    ("Bloom : seuil", 1.1, "", "Luminosité à partir de laquelle ça « bave » (plus haut = moins de bloom ; avant : 0,9).", "light.glow_threshold"),
    ("Brouillard éclairé face au soleil", 0.12, "", "Voile orangé quand on regarde le soleil (avant : 0,35, puis 0,15).", "light.fog_scatter"),
    ("Rayons de lumière : concentration", 0.45, "", "Brouillard volumétrique (graphismes élevés) : plus haut = rayons plus éblouissants face au soleil (avant : 0,7).", "light.vol_aniso"),
    ("Rayons de lumière : force du soleil", 1.3, "×", "Avant : 2,5, puis 1,5.", "light.sun_vol"),
    ("Force de la lumière du soleil / de la lune", 0.92, "×", "Multiplie l'éclairage direct (soleil, et lune la nuit / dans les zones). 1 = comme avant.", "light.sun_energy"),
])

# ================================================================== Coffres
r += 1
r = section(ws, r, "COFFRES DE LA FORÊT : apparition (posés au hasard ; E / X pour ouvrir ; ils reviennent après un long délai)")
r = params(ws, r, [
    ("Chance d'un coffre par zone de 128 m", 0.05, "%", "Rare : environ 1 zone sur 20 (une quarantaine sur la carte). Jamais dans la clairière de la stèle ni sur l'eau.", "chest.chance"),
    ("Délai avant qu'un coffre ouvert revienne", 3600, "s", "Temps réel (enregistré).", "chest.respawn"),
    ("Distance pour l'ouvrir", 2.6, "m", "", "chest.reach"),
])
r = section(ws, r, "Coffres : raretés et contenu (lus par le jeu)")
table_mark(ws, r, "chests")
header(ws, r, ["Rareté", "Chance", "Expérience", "Objet", "Quantité min", "Quantité max", "Identifiant"])
for i, (n, ch, xp, it, lo, hi, ident) in enumerate([
        ("COMMUN", 0.70, 10, "FEUILLE DE CHAT MOUSSE", 4, 8, "common"),
        ("RARE", 0.25, 20, "ÉCORCE LUNAIRE", 2, 4, "rare"),
        ("LÉGENDAIRE", 0.05, 30, "POTION DE SOIN", 1, 2, "legendary")]):
    rr = r + 1 + i
    put(ws, rr, 1, n, BLUE)
    put(ws, rr, 2, ch, BLUE, "0%", align=Alignment(horizontal="center"))
    put(ws, rr, 3, xp, BLUE, align=Alignment(horizontal="center"))
    put(ws, rr, 4, it, BLUE)
    put(ws, rr, 5, lo, BLUE, align=Alignment(horizontal="center"))
    put(ws, rr, 6, hi, BLUE, align=Alignment(horizontal="center"))
    put(ws, rr, 7, ident, GREY)
r += 5
ws.cell(row=r, column=1, value="La somme des chances doit faire 100 %. La rareté est tirée une fois pour chaque emplacement (même coffre à chaque partie).").font = NOTE


# ================================================================== Lieux
r += 2
r = section(ws, r, "LIEUX À DÉCOUVRIR (info seulement : les positions sont dans le code)")
header(ws, r, ["Lieu", "X (m)", "Z (m)", "Distance stèle (m)", "", "Description"])
r0_lieux = r
POIS = [("LE LAC DU MIROIR", 185, -128, "Un vieux ponton s'avance sur l'eau calme."),
        ("LES RUINES DU GUET", -434, 275, "Des colonnes brisées, gravées des mêmes runes que la stèle."),
        ("LA TOUR ABANDONNÉE", 661, 489, "Une tour de guet en bois, désertée depuis longtemps."),
        ("LE CERCLE DE PIERRES", -370, -679, "Au centre, une rune turquoise brille encore faiblement."),
        ("LE CAMP ABANDONNÉ", 150, 420, "Les braises sont encore tièdes... quelqu'un est passé ici."),
        ("LE GRAND ARBRE MORT", -700, -200, "Un arbre immense, foudroyé, au milieu de la forêt."),
        ("LES RUINES DU NORD", 398, -1395, "D'autres colonnes runiques... la stèle n'était pas seule."),
        ("LA TOUR DE L'EST", 1457, 59, "D'ici, on devine la lisière de la forêt."),
        ("LE CERCLE DU SUD", -174, 1610, "Les pierres semblent toutes tournées vers la stèle."),
        ("LE CAMP DE L'OUEST", -1606, 484, "Un campement perché, abandonné à la hâte."),
        ("LE VIEIL ARBRE DU NORD-EST", 1445, -1367, "Foudroyé, comme son frère au cœur de la forêt."),
        ("LES RUINES DU SUD-OUEST", -1262, 1458, "Une arche runique, seule face aux collines."),
        ("LA TOUR DU NORD-OUEST", -1380, -1416, "Une autre tour de guet, tout aussi déserte."),
        ("LE CAMP DU SUD-EST", 1483, 1496, "Des tentes déchirées... par quoi ?"),
        ("LE LAC DE L'OUEST", -1258, -300, "Un ponton oublié au bord d'un lac sombre."),
        ("LE SANCTUAIRE DE LA SPHÈRE ROUGE", 921, -528, "Grand temple en ruine, sphère rouge fendue sur l'autel ; 4 Ronceux rôdent autour."),
        ("LE FORT DES PIONNIERS", -1172, 263, "Enceinte de palissades, porte à deux tours, cabane, tour de guet ; 2 Ronceux."),
        ("LE MOULIN DE L'ÉTANG", 648, 948, "Moulin à eau, sa roue tourne dans un étang."),
        ("LA MINE EFFONDRÉE", 1386, -339, "Entrée de mine adossée à la colline, rails, wagonnet ; 1 Ronceux.")]
for i, (n, x, z, desc) in enumerate(POIS):
    row = r0_lieux + 1 + i
    put(ws, row, 1, n, BOLD)
    put(ws, row, 2, x, align=Alignment(horizontal="center"))
    put(ws, row, 3, z, align=Alignment(horizontal="center"))
    put(ws, row, 4, "=ROUND(SQRT((B%d-2)^2+(C%d-2)^2),0)" % (row, row), BLACK, "#,##0", align=Alignment(horizontal="center"))
    put(ws, row, 6, desc, NOTE)
r = r0_lieux + len(POIS) + 2
ws.cell(row=r, column=1, value="La stèle est en (2, 2). Les grands lieux (en bas) ont des Ronceux attitrés. Donjons : onglet Donjons.").font = NOTE


# ================================================================== Réputation
ws = sheet("Réputation", "RÉPUTATION", "Affichée dans le menu de la sphère. Les gains et les effets restent à définir.",
           [28, 18, 64, 4, 4, 4, 4, 4, 4, 4, 4, 22])
r = section(ws, 4, "Rangs de réputation (lus par le jeu)")
table_mark(ws, r, "reputation")
header(ws, r, ["Rang", "Réputation requise", "Ce que ça apporte"])
REP = [("INCONNU", 0, "Départ. Niveau 1."),
       ("VOYAGEUR", 100, "Rang 1 : niveau max 10, améliorations du pistolet palier 1"),
       ("AMI DE LA FORÊT", 300, "Rang 2 : niveau max 15, améliorations du pistolet palier 2"),
       ("PROTECTEUR", 700, "Rang 3 : niveau max 20"),
       ("GARDIEN DES SPHÈRES", 1500, "Rang 4 : niveau max 25, améliorations du pistolet palier 3 (et fusil d'assaut)"),
       ("HÉROS DES SPHÈRES", 3000, "Rang 5 : niveau max 30, améliorations du pistolet palier 4 (maximum)"),
       ("LÉGENDE DES SPHÈRES", 6000, "Rang 6 : niveau max 35, quête « Rallumer la flamme » (Balthazar l'armurier) puis FLAMME RANIMÉE")]
for i, (n, need, eff) in enumerate(REP):
    row = r + 1 + i
    put(ws, row, 1, n, BLUE)
    put(ws, row, 2, need, BLUE, "#,##0", align=Alignment(horizontal="center"))
    put(ws, row, 3, eff, BLACK, fill=TODO_FILL if "à définir" in eff else None)
r += len(REP) + 3
r = section(ws, r, "Limite actuelle (lue par le jeu)")
r = params(ws, r, [
    ("Rang maximum pour l'instant", 7, "rang", "7 = LÉGENDE DES SPHÈRES (rang 6 de la sphère). 5 = GARDIEN DES SPHÈRES. 2 = VOYAGEUR. Pour passer au rang suivant : réputation au maximum PUIS offrande de passage (ci-dessous).", "rep.rank_cap"),
    ("Perte à la mort", 0.2, "%", "Part de la réputation TOTALE du rang en cours (INCONNU : 20 % de 100 = 20), même si l'on en a moins ; jamais sous 0.", "rep.death_loss"),
])
r = section(ws, r, "Offrande à la sphère : dons (lus par le jeu)")
table_mark(ws, r, "donations")
header(ws, r, ["Objet donné", "Réputation par unité", "Notes"])
for i, (n, v) in enumerate([("FEUILLE DE CHAT MOUSSE", 1), ("ÉCORCE LUNAIRE", 2), ("POTION DE SOIN", 10)]):
    put(ws, r + 1 + i, 1, n, BLUE)
    put(ws, r + 1 + i, 2, v, BLUE, align=Alignment(horizontal="center"))
    put(ws, r + 1 + i, 3, "Les dons ne dépassent pas le maximum du rang." if i == 0 else "", NOTE)
r += 5
r = section(ws, r, "Offrande à la sphère : passage de rang (lu par le jeu)")
table_mark(ws, r, "rankups")
header(ws, r, ["Rang atteint", "Ingrédient 1", "Quantité 1", "Ingrédient 2", "Quantité 2", "Ingrédient 3", "Quantité 3",
               "Récompense : niveau max d'expérience", "Récompense : améliorations d'armes (palier)"])
# Progression graduelle : chaque passage ne demande que ce qu'on obtient avant le plafond de niveau du rang
# en cours (récolte : écorce niveau 1, minerai niveau 10, fleur niveau 20 ; voir onglet Métiers).
#  - AMI DE LA FORÊT (joueur ≤ 10) : récolte niv. 1 + ronceux communs ;
#  - PROTECTEUR (joueur ≤ 15) : minerai (récolte niv. 10) + variantes de ronceux / champignards ;
#  - GARDIEN (joueur ≤ 20) : cœurs (rares, ronceux / champignards) + épine maîtresse (donjon de la ronce) ;
#  - HÉROS (joueur ≤ 25) : cœurs de mycélium, défenses (donjon du sanglier), fleur (récolte niv. 20) ;
#  - LÉGENDE (joueur ≤ 30) : arbres anciens et diablotins (bords, niv. 30+), résine (récolte niv. 30).
# Plafond de niveau : 10 au rang 1, puis +5 par rang. Paliers du pistolet : rangs 1, 2, 4 et 5.
RANKS_UP = [("VOYAGEUR", "FEUILLE DE CHAT MOUSSE", 10, "ÉCORCE LUNAIRE", 3, None, None, 10, 1),
            ("AMI DE LA FORÊT", "FEUILLE DE CHAT MOUSSE", 20, "ÉCORCE LUNAIRE", 10, "RONCE ÉPINEUSE", 5, 15, 2),
            ("PROTECTEUR", "RONCE ÉPINEUSE", 15, "SPORES AZUR", 15, "MINERAI DE BRAISE", 5, 20, None),
            ("GARDIEN DES SPHÈRES", "CŒUR DE RONCE", 3, "CŒUR DE MYCÉLIUM", 2, "ÉPINE MAÎTRESSE", 1, 25, 3),
            ("HÉROS DES SPHÈRES", "CŒUR DE MYCÉLIUM", 4, "DÉFENSE ANCESTRALE", 2, "FLEUR D'AURORE", 8, 30, 4),
            ("LÉGENDE DES SPHÈRES", "ÉCORCE ANCIENNE", 15, "CORNE VERTE", 15, "RÉSINE D'AMBRE", 10, 35, None)]
for i, row_v in enumerate(RANKS_UP):
    for c, v in enumerate(row_v):
        put(ws, r + 1 + i, c + 1, v, BLUE, align=Alignment(horizontal="center") if isinstance(v, int) else None,
            fill=TODO_FILL if (i in (1, 2) and c in (7, 8)) or (i >= 1 and 1 <= c <= 6) else None)
r += len(RANKS_UP) + 2
ws.cell(row=r, column=1, value="Plafonds : 10 au rang 1 (VOYAGEUR), puis +5 par rang jusqu'à 35. Paliers d'améliorations du pistolet aux rangs 1, 2, 4, 5. Coûts provisoires (en jaune), à ajuster. Règle : ne demander que des ressources obtenables sous le plafond du rang en cours (récolte : minerai niv. 10, fleur 20, résine 30...). Possible seulement quand la réputation est au maximum du rang. La réserve des défis est versée au passage. Les récompenses sont affichées dans la confirmation.").font = NOTE
r += 2
r = section(ws, r, "Gagner de la réputation")
header(ws, r, ["Action", "Réputation", "Notes"])
GAINS = [("Vaincre un Ronceux", "5", "Par niveau : onglet Monstres, tableau des niveaux.", None),
         ("Réussir un défi", "voir Défis", "Au-delà du maximum, mis en réserve pour le rang suivant.", None),
         ("Don à la sphère", "voir ci-dessus", "", None),
         ("Caresser un chat mousse", None, "Proposition", TODO_FILL), ("Découvrir un lieu", None, "Proposition", TODO_FILL),
         ("Terminer une étape de quête", None, "Proposition (préparation au combat : onglet Quêtes)", TODO_FILL)]
for i, (a, v, n, fill) in enumerate(GAINS):
    put(ws, r + 1 + i, 1, a)
    put(ws, r + 1 + i, 2, v, fill=fill, align=Alignment(horizontal="center"))
    put(ws, r + 1 + i, 3, n, NOTE)
r += len(GAINS) + 3
r = section(ws, r, "Perdre de la réputation")
header(ws, r, ["Action", "Réputation", "Notes"])
put(ws, r + 1, 1, "Tuer un chat mousse")
put(ws, r + 1, 2, "-1, -2, -3...", align=Alignment(horizontal="center"))
put(ws, r + 1, 3, "Onglet Créatures pacifiques : -1 de plus tous les 15 tués.", NOTE)
put(ws, r + 3, 1, "Mourir")
put(ws, r + 3, 2, "-20 %", align=Alignment(horizontal="center"))
put(ws, r + 3, 3, "De la réputation totale du rang : voir « Perte à la mort » ci-dessus.", NOTE)
put(ws, r + 2, 1, "Tuer un faon lunaire")
put(ws, r + 2, 2, None, fill=TODO_FILL)
put(ws, r + 2, 3, "Proposition", NOTE)

# ================================================================== Créations & ressources
ws = sheet("Créations & ressources", "CRÉATIONS ET RESSOURCES", "Inventaire de l'aventure, table de création (métiers) et menu CRÉATION de la sphère (munitions).",
           [30, 62, 34, 12, 16, 14, 14, 4, 4, 4, 4, 22])
r = section(ws, 4, "Effets")
ws.column_dimensions["A"].width = 40
r = params(ws, r, [("Potion de soin : PV rendus", 10, "PV", "Sans dépasser le maximum. Le texte {soin} des descriptions est remplacé par cette valeur.", "items.potion_heal.heal"),
                   ("Grande potion de soin : PV rendus", 30, "PV", "Recette d'herboriste (métier niveau 20). Le texte {grand_soin} des descriptions est remplacé par cette valeur.", "items.potion_big.heal"),
                   ("Potion de réinitialisation I : niveau maximum", 20, "niv.", "Rend tous les points de caractéristiques investis (caractéristiques remises à 0). Utilisable jusqu'à ce niveau inclus.", "items.potion_reset1.max_level"),
                   ("Potion de réinitialisation II : niveau maximum", 50, "niv.", "Rend tous les points de caractéristiques investis (caractéristiques remises à 0). Utilisable jusqu'à ce niveau inclus.", "items.potion_reset2.max_level"),
                   ("Potion de réinitialisation III : niveau maximum", 100, "niv.", "Rend tous les points de caractéristiques investis (caractéristiques remises à 0). Utilisable jusqu'à ce niveau inclus.", "items.potion_reset3.max_level"),
                   ("Potion de réinitialisation IV : niveau maximum", 150, "niv.", "Rend tous les points de caractéristiques investis (caractéristiques remises à 0). Utilisable jusqu'à ce niveau inclus.", "items.potion_reset4.max_level"),
                   ("Potion de réinitialisation V : niveau maximum", 190, "niv.", "Rend tous les points de caractéristiques investis (caractéristiques remises à 0). Utilisable jusqu'à ce niveau inclus.", "items.potion_reset5.max_level"),
                   ("Potion de réinitialisation VI : niveau maximum", 200, "niv.", "Rend tous les points de caractéristiques investis (caractéristiques remises à 0). Utilisable jusqu'à ce niveau inclus.", "items.potion_reset6.max_level"),
                   ("Potion de résurrection : vie au retour", 0.10, "%", "Activée dans l'inventaire : à la mort, on revit sur place avec cette part de la vie max (pas de retour à la stèle, pas de perte de réputation).", "items.potion_revive.hp"),
                   ("Potion de résurrection : invulnérabilité", 3, "s", "Juste après la résurrection.", "items.potion_revive.invuln"),
                   ("Potion de sphère : délai avant téléportation", 1.5, "s", "Bue dans l'inventaire (confirmation) : on réapparaît devant la sphère après ce délai, PV conservés. Depuis le donjon : il se referme, mais la progression (salles franchies) est gardée pour REPRENDRE plus tard.", "items.potion_orb.cast"),
                   ("Potion de sphère : distance minimale", 15, "m", "Refusée si on est déjà plus près que ça de la sphère (pour ne pas gâcher la potion).", "items.potion_orb.min_dist")])
ws.cell(row=r, column=1, value="Éléments récoltables dans la forêt (chances, repousse, niveau de déblocage, ressource rare) : onglet Métiers, section Récolte.").font = NOTE
r += 2
SHOP = [("FEUILLE DE CHAT MOUSSE", 2, 1), ("RONCE", 3, 2), ("CŒUR DE RONCE", 25, 3), ("ÉCORCE LUNAIRE", 3, 4), ("RONCE ÉPINEUSE", 4, 4),
        ("RONCE ÉCARLATE", 5, 5), ("FLEUR D'AURORE", 4, 5), ("PERLE DE MOUSSE", 40, 6), ("MINERAI DE BRAISE", 5, 6),
        ("BAIES DE CRÉPUSCULE", 4, 7), ("DUVET DE LUCIOLE", 5, 7), ("SPORES DE CHAMPIGNARD", 5, 8), ("RÉSINE D'AMBRE", 5, 8),
        ("PLUME CRÉPUSCULE", 6, 9), ("SPORES AZUR", 6, 9), ("SPORES ROUILLE", 7, 10), ("CHAMPIGNON LUMINESCENT", 6, 10),
        ("LUEUR DE LUCIOLE", 40, 11), ("CŒUR DE MYCÉLIUM", 35, 11), ("VELOURS LUNAIRE", 8, 12), ("RACINE NOUEUSE", 7, 12),
        ("QUARTZ LUNAIRE", 8, 13), ("PLUME D'ÉTOILE", 45, 13), ("RACINE MOUSSUE", 8, 13), ("RACINE CENDRÉE", 9, 14),
        ("TRUFFE NOIRE", 9, 14), ("DÉFENSE ANCESTRALE", 45, 15), ("BOIS DE LUNE", 50, 16), ("CROC D'ÉCORCE", 10, 16),
        ("HERBE DE LUNE", 10, 17), ("BOIS NOUEUX", 11, 18), ("ŒIL D'AMBRE", 55, 18), ("ÉPINE MAÎTRESSE", 80, 20),
        ("PIERRE PONCE", 12, 20), ("CHARBON", 12, 21), ("ÉCLAT D'OBSIDIENNE", 14, 22), ("CENDRE TIÈDE", 13, 22),
        ("RONCE CALCINÉE", 14, 23), ("ÉPINE ARDENTE", 15, 24), ("ÉCAILLE DE MAGMA", 16, 25), ("PLAQUE DE BASALTE", 17, 25),
        ("CŒUR DE CRATÈRE", 70, 26), ("DIAMANT BRUT", 75, 27), ("ÉCORCE ANCIENNE", 20, 28), ("CŒUR DE BRAISE", 80, 28),
        ("BRANCHE CENDRÉE", 22, 29), ("CROC DE LAVE", 85, 29), ("CORNE VERTE", 22, 30), ("CORNE ÉCARLATE", 24, 31),
        ("VOILE SPECTRAL", 24, 31), ("ÉCLAT D'OS", 26, 32), ("GRAINE DU PREMIER ARBRE", 120, 33), ("CŒUR DE DIABLOTIN", 130, 34),
        ("LARME DE BRUME", 140, 35)]
SHOP_OF = {n: (v, lv) for (n, v, lv) in SHOP}
r = section(ws, r, "Ressources et objets (lus par le jeu)")
table_mark(ws, r, "items")
header(ws, r, ["Nom affiché", "Description", "Comment l'obtenir (secours)", "Utilisable", "Identifiant", "Marchand : valeur (glandors)", "Marchand : achat dès le niveau"])
ITEMS = [("FEUILLE DE CHAT MOUSSE", "Offerte par un chat mousse qu'on caresse. Duveteuse et tiède, elle brille un peu dans le noir.",
          "Caresser un chat mousse (1) ou le tuer (3).", "non", "moss_leaf"),
         ("ÉCORCE LUNAIRE", "Une lanière d'écorce argentée, souple, parcourue d'un fil de sève turquoise qui ne sèche jamais.",
          "Bouleau lunaire (arbre argenté qui pèle, sève turquoise).", "non", "bark"),
         ("MINERAI DE BRAISE", "Un éclat de roche bleutée veiné d'orange : il reste tiède, comme une braise qui dort.",
          "Rocher de braise (veines orange luisantes).", "non", "ore"),
         ("FLEUR D'AURORE", "Une grosse fleur en clochette, rose et or, qui garde un peu de la lumière du matin.",
          "Buisson d'aurore (grosses fleurs roses et dorées).", "non", "flower"),
         ("RÉSINE D'AMBRE", "Une goutte de résine dorée, durcie, qui sent le pin chaud. Une minuscule lueur y est prise.",
          "Pin à résine (coulures d'ambre luisantes sur le tronc).", "non", "resin"),
         ("CHAMPIGNON LUMINESCENT", "Un petit champignon au chapeau bleu nuit, piqueté de points qui brillent comme des étoiles.",
          "Cercle de champignons (sous-bois humides).", "non", "mushroom"),
         ("BAIES DE CRÉPUSCULE", "Une grappe de baies violettes, couvertes d'une pruine argentée. Sucrées, un peu acides.",
          "Buisson à baies (lisières et plaines).", "non", "berry"),
         ("QUARTZ LUNAIRE", "Un prisme de quartz laiteux qui capte la lumière de la lune et la rend en reflets bleus.",
          "Rocher de quartz (hauteurs).", "non", "quartz"),
         ("TRUFFE NOIRE", "Une truffe noire et bosselée qui sent le sous-bois après la pluie. Les sangliers se battent pour elles.",
          "Terrier à truffes (uniquement dans la souille des sangliers).", "non", "truffle"),
         ("HERBE DE LUNE", "Une touffe d'herbe argentée aux pointes bleutées ; elle ne pousse que là où les loups hurlent à la lune.",
          "Touffe d'herbe de lune (uniquement dans l'antre du loup).", "non", "moongrass"),
         ("BOIS NOUEUX", "Un morceau de bois sombre tordu sur lui-même, veiné de sève violette qui pulse doucement.",
          "Souche tordue (uniquement dans le bois tordu).", "non", "knotwood"),
         ("POTION DE RÉSURRECTION", "Une fiole ailée de lumière dorée, où flotte une plume de phénix. Activée, elle te relève sur place quand tu tombes, avec un peu de vie.",
          "Pas encore obtenable (menu TEST).", "oui", "potion_revive"),
         ("POTION DE SPHÈRE", "Une fiole ronde où flotte une petite sphère turquoise. À peine bue, la sphère de la stèle t'appelle et tu réapparais devant elle.",
          "Table de création (herboriste niveau 5).", "oui", "potion_orb"),
         ("POTION DE SOIN", "Restaure {soin} PV, sans dépasser le maximum.", "Table de création (herboriste).", "oui", "potion_heal"),
         ("FILET DE CHANVRE", "Un filet de corde tressée, lesté de petites pierres. À équiper en ARME 2 : on le lance (tir) sur un animal pour le capturer. Chances : chat mousse {net_basic_moss}, faon lunaire {net_basic_fawn}, Ronceux {net_basic_bramble}, lapin-luciole {net_basic_bunny}, hibou-boule {net_basic_owl} (moins si le monstre est de haut niveau).",
          "Table de création (bricoleur niveau 1).", "non", "net_basic"),
         ("FILET LUNAIRE", "Un filet fin de velours lunaire, aux mailles qui brillent. À équiper en ARME 2. Chances : chat mousse {net_fine_moss}, faon lunaire {net_fine_fawn}, Ronceux {net_fine_bramble}, lapin-luciole {net_fine_bunny}, hibou-boule {net_fine_owl} (moins si le monstre est de haut niveau).",
          "Table de création (bricoleur niveau 5).", "non", "net_fine"),
         ("PERLE DE MOUSSE", "Une perle verte et tiède, roulée en secret par un chat mousse heureux. Très rare.",
          "Enclos : chat mousse (rare).", "non", "moss_pearl"),
         ("POTION DE RÉINITIALISATION I", "Une fiole au liquide tourbillonnant qui efface ce que ton corps a appris : tous les points de caractéristiques investis te sont rendus. Jusqu'au niveau {reset1}.",
          "Table de création (herboriste niveau 10).", "oui", "potion_reset1"),
         ("POTION DE RÉINITIALISATION II", "Une fiole au liquide tourbillonnant qui efface ce que ton corps a appris : tous les points de caractéristiques investis te sont rendus. Jusqu'au niveau {reset2}.",
          "Pas encore obtenable (menu TEST).", "oui", "potion_reset2"),
         ("POTION DE RÉINITIALISATION III", "Une fiole au liquide tourbillonnant qui efface ce que ton corps a appris : tous les points de caractéristiques investis te sont rendus. Jusqu'au niveau {reset3}.",
          "Pas encore obtenable (menu TEST).", "oui", "potion_reset3"),
         ("POTION DE RÉINITIALISATION IV", "Une fiole au liquide tourbillonnant qui efface ce que ton corps a appris : tous les points de caractéristiques investis te sont rendus. Jusqu'au niveau {reset4}.",
          "Pas encore obtenable (menu TEST).", "oui", "potion_reset4"),
         ("POTION DE RÉINITIALISATION V", "Une fiole au liquide tourbillonnant qui efface ce que ton corps a appris : tous les points de caractéristiques investis te sont rendus. Jusqu'au niveau {reset5}.",
          "Pas encore obtenable (menu TEST).", "oui", "potion_reset5"),
         ("POTION DE RÉINITIALISATION VI", "Une fiole au liquide tourbillonnant qui efface ce que ton corps a appris : tous les points de caractéristiques investis te sont rendus. Jusqu'au niveau {reset6}.",
          "Pas encore obtenable (menu TEST).", "oui", "potion_reset6"),
         ("GRANDE POTION DE SOIN", "Une grande fiole de sève de chat mousse, parfumée de fleur d'aurore. Restaure {grand_soin} PV, sans dépasser le maximum.",
          "Table de création (herboriste niveau 20).", "oui", "potion_big"),
         ("BALLES EN BOIS", "Taillées dans l'écorce lunaire, encore parcourues de sève : elles frappent plus fort que les balles ordinaires. Maintiens R / X pour les choisir.",
          "Création à la sphère (1 écorce lunaire = 10 balles).", "non", "wood_bullet"),
         ("CLÉ DE RONCE", "Une clé de bois noir et de ronces tressées, au cœur rougeoyant. Elle ouvre le passage vers le Domaine de la ronce, près du Grand Arbre Mort.",
          "Table de création (bricoleur niveau 5), ou quête « Infiltrer le domaine des ronces ».", "non", "key_ronce"),
         ("CLÉ DE RONCE ANCESTRALE", "Une clé de ronce cerclée d'écorce lunaire ascendante, qui luit d'un or pâle. Elle ouvre le Domaine de la ronce en MODE ANCESTRAL : trois fois plus de Ronceux, du niveau 5 au niveau 15, deux maîtres, butin doublé.",
          "Table de création (bricoleur niveau 8) : clé de ronce + écorce lunaire ascendante.", "non", "key_ronce_anc"),
         ("BALLES EN ARGENT", "Argent poli gravé de runes lunaires. Un peu plus de dégâts que le bois, et les loups les craignent (×2,5 contre les loups-garous et le Grand méchant loup). Maintiens R / X pour les choisir.",
          "Création à la sphère (recette : quête « Sauver les villageois »).", "non", "silver_bullet")]
# butin des créatures (commun / rare) : 4 premiers monstres + tools/loot_defs.py
ITEMS += [(n, d, "%s (%s)." % (mn, "rare" if rr else "commun"), "non", i) for (i, n, rr, mid, mn, d, en) in LOOT_DEFS]
ITEMS += [(n, d, h, "non", i) for (n, d, h, i) in [('RONCE', 'Une bouture de ronce noire aux épines encore rougies. Souple et coriace.', 'Ronceux (commun).', 'bramble_thorn'), ('CŒUR DE RONCE', "Un cœur d'épines tressées, où bat encore une lueur rouge. Rare.", 'Ronceux (rare).', 'bramble_heart'), ('SPORES DE CHAMPIGNARD', 'Une petite bourse de spores luminescentes. Ne pas respirer.', 'Champignard (commun).', 'spores'), ('CŒUR DE MYCÉLIUM', 'Un noyau de filaments blancs où poussent de minuscules champignons lumineux. Rare.', 'Champignard (rare).', 'mycelium_heart'), ("CROC D'ÉCORCE", "Un croc de bois dur, aussi tranchant qu'une lame.", 'Loup-écorce (commun).', 'bark_fang'), ("ŒIL D'AMBRE", "Une gemme d'ambre en forme d'œil, tiède, qui semble encore regarder. Rare.", 'Loup-écorce (rare).', 'amber_eye'), ('RACINE NOUEUSE', 'Un morceau de racine épais et noueux, encore plein de terre.', 'Sanglier-racine (commun).', 'knotted_root'), ('DÉFENSE ANCESTRALE', 'Une défense de racine polie, veinée de sève dorée et gravée de runes. Rare.', 'Sanglier-racine (rare).', 'ancestral_tusk')]]
# ressources communes des variantes (icônes : teinte de la variante sur l'icône de base, tools/tint_variant_icons.py)
ITEMS += [("RONCE ÉPINEUSE", "Une ronce violette hérissée d'épines fines comme des aiguilles.", "Ronceux épineux (commun).", "non", "bramble_thorn2"),
          ("RONCE ÉCARLATE", "Une ronce rouge vif, brûlante au toucher, qui crépite encore.", "Ronceux écarlate (commun).", "non", "bramble_thorn3"),
          ("SPORES AZUR", "Une bourse de spores bleues qui pétillent comme du givre.", "Champignard azur (commun).", "non", "spores2"),
          ("SPORES ROUILLE", "Une bourse de spores orangées, lourdes et collantes.", "Champignard rouille (commun).", "non", "spores3"),
          ("RACINE MOUSSUE", "Une racine couverte d'une mousse épaisse et humide.", "Sanglier moussu (commun).", "non", "root2"),
          ("RACINE CENDRÉE", "Une racine grise et sèche, qui s'effrite en cendre.", "Sanglier cendré (commun).", "non", "root3")]
# zone 2 (volcanique) : ressources des monstres (icônes assets/ui/loot/)
ITEMS += [(n, d, h, "non", i) for (n, d, h, i) in [
    ("PIERRE PONCE", "Une pierre grise criblée de trous, si légère qu'elle flotte.", "Slime de lave (commun).", "pumice"),
    ("ÉCLAT D'OBSIDIENNE", "Un éclat de verre volcanique noir, plus coupant qu'un rasoir.", "Slime d'obsidienne (commun).", "obsidian_shard"),
    ("CŒUR DE CRATÈRE", "Une bulle de magma figée qui palpite encore, chaude comme une braise. Rare.", "Slime de lave (rare).", "crater_heart"),
    ("CHARBON", "Un bloc de charbon luisant, encore tiède.", "Limule de braise (commun).", "coal"),
    ("CENDRE TIÈDE", "Une poignée de cendre fine qui ne refroidit jamais tout à fait.", "Limule de cendre (commun).", "warm_ash"),
    ("DIAMANT BRUT", "Un diamant brut né sous la carapace d'une limule, sous une chaleur folle. Rare.", "Limule de braise (rare).", "rough_diamond"),
    ("RONCE CALCINÉE", "Une ronce noircie par le feu, dure comme du fer.", "Ronceux calciné (commun).", "charred_thorn"),
    ("ÉPINE ARDENTE", "Une épine incandescente qui fume dès qu'on la touche.", "Ronceux ardent (commun).", "burning_thorn"),
    ("CŒUR DE BRAISE", "Un cœur de ronces brûlées où couve un feu qui ne s'éteint pas. Rare.", "Ronceux calciné (rare).", "ember_heart"),
    ("ÉCAILLE DE MAGMA", "Une écaille rouge sombre, veinée de lave refroidie.", "Dragonnet de magma (commun).", "magma_scale"),
    ("PLAQUE DE BASALTE", "Une plaque de basalte poli tombée du dos d'un dragonnet.", "Dragonnet d'obsidienne (commun).", "basalt_plate"),
    ("CROC DE LAVE", "Un croc de dragonnet, brûlant de l'intérieur. Rare.", "Dragonnet de magma (rare).", "lava_fang")]]
# ressources rares de récolte (« ascendantes ») : icône assets/ui/res/<id>.png (tools/make_ascendant_icons.py)
ASCENDANT = [("bark_asc", "ÉCORCE LUNAIRE ASCENDANTE", "Un ruban d'écorce lunaire qui luit d'un or pâle, comme si la lune y était restée accrochée.", "Bouleau lunaire"),
             ("ore_asc", "MINERAI DE BRAISE ASCENDANT", "Un minerai dont les veines de braise battent d'une lueur dorée, chaud comme un cœur.", "Rocher de braise"),
             ("flower_asc", "FLEUR D'AURORE ASCENDANTE", "Une fleur d'aurore éclose dans un rayon de soleil levant : ses pétales scintillent.", "Buisson d'aurore"),
             ("resin_asc", "RÉSINE D'AMBRE ASCENDANTE", "Une larme de résine si pure qu'une petite étoile semble flotter dedans.", "Pin à résine"),
             ("mushroom_asc", "CHAMPIGNON LUMINESCENT ASCENDANT", "Un champignon dont la lueur dorée éclaire tout autour de lui.", "Cercle de champignons"),
             ("berry_asc", "BAIES DE CRÉPUSCULE ASCENDANTES", "Des baies cueillies à l'instant exact du crépuscule : elles brillent encore.", "Buisson à baies"),
             ("quartz_asc", "QUARTZ LUNAIRE ASCENDANT", "Un quartz traversé d'une lumière blanche et dorée qui ne s'éteint jamais.", "Rocher de quartz"),
             ("truffle_asc", "TRUFFE NOIRE ASCENDANTE", "Une truffe noire parsemée de paillettes d'or : les sangliers en rêvent.", "Terrier à truffes"),
             ("moongrass_asc", "HERBE DE LUNE ASCENDANTE", "Une touffe d'herbe de lune qui ondule toute seule, nimbée d'argent doré.", "Touffe d'herbe de lune"),
             ("knotwood_asc", "BOIS NOUEUX ASCENDANT", "Un nœud de bois tordu où pulse une sève dorée, vieille de mille ans.", "Souche tordue")]
ITEMS += [(n, d + " Rare : pour l'instant, sert surtout à gagner beaucoup d'expérience de RÉCOLTE.", "%s (rare, récolte)." % w, "non", i) for (i, n, d, w) in ASCENDANT]
# objets de quête (icône assets/ui/quest/<id>.png)
ITEMS += [("GLANDOR", "La monnaie de la forêt : un gland d'or frappé de la rune de la stèle. Les marchands ne jurent que par lui.",
           "Quêtes, vente au marchand (près de la sphère).", "non", "glandor")]
ITEMS += [("CŒUR DE RONCEUX APAISÉ", "Un cœur de ronce rendu au calme : sa lueur rouge est devenue d'un vert tendre, et il bat doucement.",
           "Quête « Un ronceux qui a du cœur » : le Ronceux au cœur, contre un cœur de ronce.", "non", "bramble_heart_calm"),
          ("MÛRE", "Une grosse mûre noire et luisante, la première du Grand Roncier depuis bien longtemps. Sert à créer la cape de ronces noires.",
           "Quête « Un ronceux qui a du cœur » : autel du Grand Roncier.", "non", "blackberry")]
ITEMS += [("CLÉ DE LA BAUGE", "Une lourde clé taillée dans une défense de sanglier, cerclée de racines. Elle ouvre la Bauge du Grand Sanglier.",
           "Table de création (bricoleur niveau 12), ou quête « Infiltrer la bauge ».", "non", "key_boar"),
          ("CLÉ MYCÉLIENNE", "Une clé de pied de champignon, coiffée d'un chapeau violet constellé de points lumineux. Elle ouvre la Champignonnière profonde.",
           "Table de création (bricoleur niveau 20), ou quête « Infiltrer la champignonnière ».", "non", "key_champi"),
          ("CLÉ DE LA SOUCHE", "Une vieille clé taillée dans une racine noueuse ; au creux de son anneau feuillu bat une graine dorée. Elle ouvre le Cœur de la souche.",
           "Table de création (bricoleur niveau 38), ou quête « Infiltrer le Cœur de la souche ».", "non", "key_sylvan"),
          ("CLÉ DU SOUFRE", "Une lourde clé de fer noir, coiffée d'une tête de diablotin qui ricane entre de petites flammes vertes. Elle ouvre la Fournaise des diablotins.",
           "Table de création (bricoleur niveau 42), ou quête « Infiltrer la Fournaise ».", "non", "key_imp"),
          ("RECETTE DES BALLES EN ARGENT (1/3)", "Un morceau de parchemin déchiré : le début d'une recette, une balle et un croissant de lune.",
           "Quête « Sauver les villageois » : le Vieux puits.", "non", "silver_recipe_1"),
          ("RECETTE DES BALLES EN ARGENT (2/3)", "Un morceau de parchemin déchiré : le milieu d'une recette, des proportions de minerai.",
           "Quête « Sauver les villageois » : la Souche creuse.", "non", "silver_recipe_2"),
          ("RECETTE DES BALLES EN ARGENT (3/3)", "Un morceau de parchemin déchiré : la fin d'une recette, une fleur et une tête de loup.",
           "Quête « Sauver les villageois » : le Cairn du chasseur.", "non", "silver_recipe_3"),
          ("RECETTE DES BALLES EN ARGENT", "Les trois morceaux réunis : la recette complète des balles en argent, scellée de cire rouge. À rapporter au hameau.",
           "Quête « Sauver les villageois » : les trois fragments réunis.", "non", "silver_recipe")]
ITEMS += [(n, d, "Table de création, bricoleur (%s)." % [st[1] for st in EQ_SETS if st[0] == pn][0].lower(), "non", i) for (i, n, pn, sl, c1, v1, c2, v2, d, rec) in EQUIP]
for i, (n, desc, how, use, ident) in enumerate(ITEMS):
    row = r + 1 + i
    put(ws, row, 1, n, BLUE)
    put(ws, row, 2, desc, BLUE).alignment = WRAP
    put(ws, row, 3, how, NOTE).alignment = WRAP
    put(ws, row, 4, use, BLACK, align=Alignment(horizontal="center"))
    put(ws, row, 5, ident, GREY)
    sv = SHOP_OF.get(n.upper(), ("", ""))
    put(ws, row, 6, sv[0], BLUE, align=Alignment(horizontal="center"))
    put(ws, row, 7, sv[1], BLUE, align=Alignment(horizontal="center"))
assert all(any(x[0].upper() == n for x in ITEMS) for n in SHOP_OF), "SHOP : ressource absente du tableau des objets"
r += len(ITEMS) + 2
for t in ["Comment l'obtenir : texte de secours. Le jeu affiche d'abord la provenance calculée (butin, récolte, caresse, enclos, recettes, marchand...).",
          "Marchand : une valeur vide = la ressource ne s'achète pas (vente : onglet Marchand, « Valeur des autres objets » ou valeur calculée)."]:
    ws.cell(row=r, column=1, value=t).font = NOTE
    r += 1
ws.cell(row=r, column=1, value="Ajouter une ressource demande aussi une icône et du code (je m'en charge) : la ligne seule ne suffit pas.").font = NOTE
r += 2
r = section(ws, r, "Recettes (lues par le jeu) : à la table de création (métiers bricoleur et herboriste) ou à la sphère (sans métier : munitions du pistolet)")
table_mark(ws, r, "recipes")
header(ws, r, ["Objet créé", "Ingrédient 1", "Quantité 1", "Ingrédient 2", "Quantité 2", "Quantité produite", "Débloquée par",
               "Métier", "Niveau du métier", "XP du métier", "Équipement fourni (×1)"])
# Équipements améliorés : la recette demande en plus la pièce du même emplacement d'une panoplie plus basse
# (consommée : l'exemplaire le moins avancé ; on peut en refabriquer un). Panoplie -> panoplie fournie.
def craft_xp(lv):   # bricoleur : plus l'objet est haut niveau, plus il rapporte (niveau 1 : 3 XP, 20 : 18, 60 : 50)
    return int(round(2 + 0.8 * lv))


EQ_FROM = {"ermite": "faon", "chasseur": "voyageur", "sylve": "ronce", "diable": "chasseur", "brume": "myc"}
for i, (res, i1, q1, n_out) in enumerate([("POTION DE SOIN", "FEUILLE DE CHAT MOUSSE", 5, 1), ("BALLES EN BOIS", "ÉCORCE LUNAIRE", 1, 10)]):
    put(ws, r + 1 + i, 7, "quête : préparation au combat" if i == 1 else "", BLUE)
    put(ws, r + 1 + i, 1, res, BLUE)
    put(ws, r + 1 + i, 2, i1, BLUE)
    put(ws, r + 1 + i, 3, q1, BLUE, align=Alignment(horizontal="center"))
    put(ws, r + 1 + i, 4, None, BLUE)
    put(ws, r + 1 + i, 5, None, BLUE)
    put(ws, r + 1 + i, 6, n_out, BLUE, align=Alignment(horizontal="center"))
    if i == 0:   # potion de soin : recette d'herboriste (coût réduit avec le métier, expérience)
        for c_, v in enumerate(["herboriste", 1, 1]):
            put(ws, r + 1 + i, 8 + c_, v, BLUE, align=Alignment(horizontal="center"))
for j, (i_, n_, pn, sl, c1, v1, c2, v2, d_, rec) in enumerate(EQUIP):
    rr = r + 3 + j
    put(ws, rr, 1, n_, BLUE)
    put(ws, rr, 2, rec[0], BLUE)
    put(ws, rr, 3, rec[1], BLUE, align=Alignment(horizontal="center"))
    put(ws, rr, 4, rec[2], BLUE)
    put(ws, rr, 5, rec[3], BLUE, align=Alignment(horizontal="center"))
    put(ws, rr, 6, 1, BLUE, align=Alignment(horizontal="center"))
    put(ws, rr, 7, "", BLUE)
    for c_, v in enumerate(["bricoleur", EQ_REQ[pn] + SLOT_ORDER.index(sl), craft_xp(EQ_REQ[pn] + SLOT_ORDER.index(sl))]):   # niveau de bricoleur = niveau requis de l'objet
        put(ws, rr, 8 + c_, v, BLUE, align=Alignment(horizontal="center"))
    if pn in EQ_FROM:
        put(ws, rr, 11, [e[1] for e in EQUIP if e[2] == EQ_FROM[pn] and e[3] == sl][0], BLUE)
rr = r + 3 + len(EQUIP)
for c_, v in enumerate(["CLÉ DE RONCE", "RONCE", 3, "ÉCORCE LUNAIRE", 2, 1, "", "bricoleur", 5, craft_xp(5)]):
    put(ws, rr, c_ + 1, v, BLUE, align=Alignment(horizontal="center") if c_ in (2, 4, 5, 8, 9) else None)
for c_, v in enumerate(["BALLES EN ARGENT", "MINERAI DE BRAISE", 2, "FLEUR D'AURORE", 1, 10, "quête : sauver les villageois"]):
    put(ws, rr + 1, c_ + 1, v, BLUE, align=Alignment(horizontal="center") if c_ in (2, 4, 5) else None)
for c_, v in enumerate(["GRANDE POTION DE SOIN", "FEUILLE DE CHAT MOUSSE", 4, "FLEUR D'AURORE", 2, 1, "", "herboriste", 20, 3]):
    put(ws, rr + 2, c_ + 1, v, BLUE, align=Alignment(horizontal="center") if c_ in (2, 4, 5, 8, 9) else None)
for c_, v in enumerate(["FILET DE CHANVRE", "ÉCORCE LUNAIRE", 2, "FEUILLE DE CHAT MOUSSE", 3, 1, "", "bricoleur", 1, craft_xp(1)]):
    put(ws, rr + 3, c_ + 1, v, BLUE, align=Alignment(horizontal="center") if c_ in (2, 4, 5, 8, 9) else None)
for c_, v in enumerate(["FILET LUNAIRE", "VELOURS LUNAIRE", 2, "ÉCORCE LUNAIRE", 3, 1, "", "bricoleur", 5, craft_xp(5)]):
    put(ws, rr + 4, c_ + 1, v, BLUE, align=Alignment(horizontal="center") if c_ in (2, 4, 5, 8, 9) else None)
for c_, v in enumerate(["CLÉ DE LA BAUGE", "RACINE NOUEUSE", 4, "DÉFENSE ANCESTRALE", 1, 1, "", "bricoleur", 12, craft_xp(12)]):
    put(ws, rr + 5, c_ + 1, v, BLUE, align=Alignment(horizontal="center") if c_ in (2, 4, 5, 8, 9) else None)
for c_, v in enumerate(["CLÉ MYCÉLIENNE", "SPORES DE CHAMPIGNARD", 6, "CŒUR DE MYCÉLIUM", 1, 1, "", "bricoleur", 20, craft_xp(20)]):
    put(ws, rr + 6, c_ + 1, v, BLUE, align=Alignment(horizontal="center") if c_ in (2, 4, 5, 8, 9) else None)
for c_, v in enumerate(["POTION DE SPHÈRE", "FEUILLE DE CHAT MOUSSE", 6, "ÉCORCE LUNAIRE", 2, 1, "", "herboriste", 5, 2]):
    put(ws, rr + 7, c_ + 1, v, BLUE, align=Alignment(horizontal="center") if c_ in (2, 4, 5, 8, 9) else None)
for c_, v in enumerate(["POTION DE RÉINITIALISATION I", "CŒUR DE RONCE", 1, "FEUILLE DE CHAT MOUSSE", 8, 1, "", "herboriste", 10, 4]):
    put(ws, rr + 8, c_ + 1, v, BLUE, align=Alignment(horizontal="center") if c_ in (2, 4, 5, 8, 9) else None)
for c_, v in enumerate(["CLÉ DE LA SOUCHE", "ÉCORCE ANCIENNE", 10, "GRAINE DU PREMIER ARBRE", 1, 1, "", "bricoleur", 38, craft_xp(38)]):
    put(ws, rr + 9, c_ + 1, v, BLUE, align=Alignment(horizontal="center") if c_ in (2, 4, 5, 8, 9) else None)
for c_, v in enumerate(["CLÉ DU SOUFRE", "CORNE ÉCARLATE", 10, "CŒUR DE DIABLOTIN", 1, 1, "", "bricoleur", 42, craft_xp(42)]):
    put(ws, rr + 10, c_ + 1, v, BLUE, align=Alignment(horizontal="center") if c_ in (2, 4, 5, 8, 9) else None)
for c_, v in enumerate(["CLÉ DE RONCE ANCESTRALE", "CLÉ DE RONCE", 1, "ÉCORCE LUNAIRE ASCENDANTE", 1, 1, "", "bricoleur", 8, craft_xp(8)]):
    put(ws, rr + 11, c_ + 1, v, BLUE, align=Alignment(horizontal="center") if c_ in (2, 4, 5, 8, 9) else None)
r += 16 + len(EQUIP)
ws.cell(row=r, column=1, value="Métier « herboriste » (potions) ou « bricoleur » (filets, équipements, clé) : recette fabriquée à la TABLE DE CRÉATION, rangée par métier ; « Niveau du métier » : niveau requis ; « XP du métier » : expérience par exemplaire fabriqué. Sans métier : à la sphère (munitions du pistolet).").font = NOTE
r += 1
ws.cell(row=r, column=1, value="Équipements : niveau de bricoleur = niveau requis de l'objet (onglet Équipements). Herboriste : la recette coûte moins cher avec le niveau (onglet Métiers).").font = NOTE
r += 1
ws.cell(row=r, column=1, value="Les noms doivent être ceux du tableau des ressources. Chats mousse à caresser pour une potion = quantité ÷ feuilles par caresse.").font = NOTE

# ================================================================== Métiers
ws = sheet("Métiers", "MÉTIERS", "Onglet MÉTIERS de l'inventaire (entre PERSONNAGE et BESTIAIRE). Chaque métier monte en niveau avec l'expérience de son activité.",
           [46, 16, 10, 70, 26, 4, 4, 4, 4, 4, 4, 22])
r = section(ws, 4, "Expérience (tous les métiers)")
r = params(ws, r, [
    ("Expérience pour passer du niveau 1 au 2", 3, "pts", "Premier niveau du tableau ci-dessous.", "jobs.xp_first"),
    ("Multiplicateur de la courbe", 3, "× N²", "Niveau N → N+1 : expérience du niveau N−1 + ce nombre × N² (niveau 2 : 3 + 3 × 4 = 15). Tableau ci-dessous, modifiable ligne par ligne.", "jobs.xp_mult"),
])
table_mark(ws, r, "job_xp_levels")
header(ws, r, ["Niveau", "Expérience pour passer au suivant", "", "Total depuis le niveau 1"])
JOB_CURVE = "'%s'!$B$%d:$B$%d" % (ws.title, r + 1, r + 70)   # pour l'XP des recettes du bricoleur
for i_ in range(70):
    row = r + 1 + i_
    put(ws, row, 1, i_ + 1, BLUE, align=Alignment(horizontal="center"))
    put(ws, row, 2, ("=" + REF["jobs.xp_first"]) if i_ == 0 else "=B%d+%s*A%d^2" % (row - 1, REF["jobs.xp_mult"], row), BLACK, "#,##0", align=Alignment(horizontal="center"))
    put(ws, row, 4, "=SUM($B$%d:B%d)" % (r + 1, row), BLACK, "#,##0", align=Alignment(horizontal="center"))
r += 72
r = section(ws, r, "Récolte")
r = params(ws, r, [
    ("Niveau maximum", 70, "niv.", "", "jobs.harvest.max"),
    ("Ressource rare : expérience × ", 10, "×", "XP selon les quantités : chaque ressource obtenue donne son XP (3 écorces lunaires à 1 XP = 3 XP ; 2 minerais de braise à 5 XP = 10 XP), chaque ressource rare obtenue (ascendante, ou ressource 2 d'une caresse) donne XP × ce nombre (minerai de braise ascendant : 5 × 10 = 50, + 5 ou 10 pour les minerais normaux).", "jobs.harvest.rare_xp_mult"),
    ("Bonus de taux par niveau gagné", 0.06, "%", "Ajouté au taux d'obtention de la ressource (100 % → 106 % → ...), à partir de son niveau de déblocage, SANS PLAFOND. La chance de ressource rare est multipliée d'autant : 5 % × (1 + bonus) ; +100 % → 10 %.", "jobs.harvest.bonus"),
    ("Bonus de taux par niveau gagné (caresses)", 0.06, "%", "Comme les récoltes : ressource 1 = taux + 6 % par niveau au-delà du niveau de l'animal ; ressource 2 (rare) = taux × (1 + bonus). On ne peut pas caresser avant ce niveau. Au-delà de 100 % : une sûre + la chance d'une de plus.", "jobs.harvest.pet_bonus"),
])
JOB_HARVEST = [("ÉCORCE LUNAIRE", 1), ("MINERAI DE BRAISE", 5), ("FLEUR D'AURORE", 20), ("RÉSINE D'AMBRE", 30),
               ("BAIES DE CRÉPUSCULE", 35), ("CHAMPIGNON LUMINESCENT", 15), ("QUARTZ LUNAIRE", 40),
               ("TRUFFE NOIRE", 10), ("HERBE DE LUNE", 20), ("BOIS NOUEUX", 25)]   # niveaux du joueur (classeur du 18/12)
ASC_OF = {"ÉCORCE LUNAIRE": "bark_asc", "MINERAI DE BRAISE": "ore_asc", "FLEUR D'AURORE": "flower_asc", "RÉSINE D'AMBRE": "resin_asc",
          "BAIES DE CRÉPUSCULE": "berry_asc", "CHAMPIGNON LUMINESCENT": "mushroom_asc", "QUARTZ LUNAIRE": "quartz_asc",
          "TRUFFE NOIRE": "truffle_asc", "HERBE DE LUNE": "moongrass_asc", "BOIS NOUEUX": "knotwood_asc"}
ASC_NAME = {i: n for (i, n, d, w) in ASCENDANT}
JOB_LV = dict(JOB_HARVEST)
HARVEST = [
    ("bark", "BOULEAU LUNAIRE", "ÉCORCE LUNAIRE", 0.55, 1.0, 600, "En forêt, au sec, loin des chemins.", "arbre"),
    ("ore", "ROCHER DE BRAISE", "MINERAI DE BRAISE", 0.40, 1.0, 900, "Pentes et hauteurs.", "rocher"),
    ("flower", "BUISSON D'AURORE", "FLEUR D'AURORE", 0.60, 1.0, 480, "Plaines et bords de l'eau.", "fleur"),
    ("resin", "PIN À RÉSINE", "RÉSINE D'AMBRE", 0.40, 1.0, 720, "Forêt, pentes douces.", "arbre"),
    ("mushroom", "CERCLE DE CHAMPIGNONS", "CHAMPIGNON LUMINESCENT", 0.9, 1.0, 540, "Zone aux champignons.", "fleur", "mushroom_zone"),
    ("berry", "BUISSON À BAIES", "BAIES DE CRÉPUSCULE", 0.50, 1.0, 480, "Lisières et plaines.", "fleur"),
    ("quartz", "ROCHER DE QUARTZ", "QUARTZ LUNAIRE", 0.30, 1.0, 1200, "Hauteurs et montagnes.", "rocher"),
    ("truffle", "TERRIER À TRUFFES", "TRUFFE NOIRE", 0.9, 1.0, 600, "Souille des sangliers.", "fleur", "boar_wallow"),
    ("moongrass", "TOUFFE D'HERBE DE LUNE", "HERBE DE LUNE", 0.9, 1.0, 600, "Antre du loup.", "fleur", "wolf_den"),
    ("knotwood", "SOUCHE TORDUE", "BOIS NOUEUX", 0.8, 1.0, 720, "Bois tordu.", "arbre", "twisted_wood"),
]
ws.cell(row=r, column=40, value="table:harvest").font = GREY   # tableau large (13 colonnes) : repère en colonne 40
header(ws, r, ["Identifiant", "Élément", "Ressource obtenue", "Chance par zone de 128 m", "Taux d'obtention", "Repousse (s)", "Où le trouver",
               "Famille", "Zone", "Niveau de déblocage", "XP par récolte", "Ressource rare", "Chance rare (base)"])
for i_, row_v in enumerate(HARVEST):
    rr = r + 1 + i_
    row_v = tuple(row_v) + ("",) * (9 - len(row_v))
    for c_, v in enumerate(row_v):
        put(ws, rr, c_ + 1, v, GREY if c_ in (0, 7) else BLUE, "0%" if c_ in (3, 4) else None,
            align=Alignment(horizontal="center") if c_ in (3, 4, 5) else None)
    put(ws, rr, 10, JOB_LV[row_v[2]], BLUE, align=Alignment(horizontal="center"))
    put(ws, rr, 11, "=J%d" % rr, BLACK, "0", align=Alignment(horizontal="center"))   # XP = niveau de déblocage (formule ; remplaçable par un nombre)
    put(ws, rr, 12, ASC_NAME[ASC_OF[row_v[2]]], BLUE)
    put(ws, rr, 13, 0.05, BLUE, "0.#%", align=Alignment(horizontal="center"))
r += len(HARVEST) + 2
for t in ["Taux d'obtention : chance d'obtenir la ressource à chaque récolte AU NIVEAU DE DÉBLOCAGE (100 % : dès qu'on peut la récolter, on en obtient au moins une), puis + jobs.harvest.bonus par niveau, × CHANCE (points d'eau). Au-delà de 100 % : 1 sûre + chance d'une de plus (110 % = 1 + 10 % ; 300 % = 3).",
          "Récolte ratée : l'élément repousse quand même. Famille (arbre / fleur / rocher) : onglet RESSOURCES de l'inventaire. Zone : identifiant d'une zone (onglet Carte) ; vide = partout.",
          "Niveau de déblocage : niveau de RÉCOLTE requis (avant, l'élément affiche le niveau requis et ne se récolte pas).",
          "XP par ressource obtenue : multipliée par le nombre obtenu (3 écorces = 3 × l'XP). Chaque ressource rare obtenue : + XP × jobs.harvest.rare_xp_mult.",
          "Chance rare : tirée à chaque récolte, en plus de la ressource ; × (1 + bonus du métier) × CHANCE (points d'eau, équipements).",
          "ATTENTION : le minerai de braise est demandé tôt (amélioration MANIEMENT 1, balles en argent) : un niveau de déblocage élevé le rend long à obtenir."]:
    ws.cell(row=r, column=1, value=t).font = NOTE
    r += 1
r += 1
r = section(ws, r, "Récolte : caresses des animaux (lu par le jeu) : niveau de départ, XP, ressources obtenues")
table_mark(ws, r, "pet_caress")
header(ws, r, ["Identifiant", "Animal", "Nom au pluriel", "À partir du niveau", "XP par caresse", "Ressource 1", "Chance 1", "Ressource 2 (rare)", "Chance 2"])
PET_CARESS = [("moss", "CHAT MOUSSE", "CHATS MOUSSE", 1, 1, "FEUILLE DE CHAT MOUSSE", 1.0, "PERLE DE MOUSSE", 0.01),
              ("bunny", "LAPIN-LUCIOLE", "LAPINS-LUCIOLES", 5, 5, "DUVET DE LUCIOLE", 0.5, "LUEUR DE LUCIOLE", 0.06),
              ("fawn", "FAON LUNAIRE", "FAONS LUNAIRES", 11, 11, "VELOURS LUNAIRE", 1.0, "BOIS DE LUNE", 0.10),
              ("owl", "HIBOU-BOULE", "HIBOUX-BOULES", 15, 15, "PLUME CRÉPUSCULE", 0.4, "PLUME D'ÉTOILE", 0.04)]
for i_, row_v in enumerate(PET_CARESS):
    for c_, v in enumerate(row_v):
        put(ws, r + 1 + i_, c_ + 1, v, GREY if c_ == 0 else BLUE, "0%" if c_ in (6, 8) else None,
            align=Alignment(horizontal="center") if c_ in (3, 4, 6, 8) else None)
r += len(PET_CARESS) + 2
for t in ["Une caresse par animal (chat mousse : de nouveau après moss.pet_again s). Chance > 100 % : 1 sûre + chance d'une de plus (150 % = 1 + 50 %).",
          "Bonus b = (niveau de RÉCOLTE − niveau de départ) × jobs.harvest.pet_bonus, sans plafond. Ressource 1 : chance + b (comme une récolte). Ressource 2 : chance × (1 + b). Puis × CHANCE. Pas de caresse avant le niveau de départ.",
          "XP par ressource obtenue en caressant : × le nombre obtenu ; chaque ressource 2 (rare) : + XP × jobs.harvest.rare_xp_mult."]:
    ws.cell(row=r, column=1, value=t).font = NOTE
    r += 1
r += 1
ws.cell(row=r, column=1, value="Ami des animaux (élevage) : onglet Animaux.").font = NOTE
r += 2
r = section(ws, r, "Bricoleur")
r = params(ws, r, [
    ("Niveau maximum", 50, "niv.", "Filets, équipements, clé de ronce : recettes « bricoleur » (onglet Créations & ressources, colonnes Métier).", "jobs.craft.max"),
    ("XP d'un équipement : part du niveau (bas niveau)", 1.0, "%", "XP d'un équipement = expérience pour passer le niveau de l'objet (tableau ci-dessus) × cette part. 100 % : au niveau 1, un équipement = un niveau.", "jobs.craft.eq_lo"),
    ("XP d'un équipement : part pleine jusqu'au niveau", 10, "niv.", "Jusqu'à ce niveau d'objet : un équipement = un niveau de bricoleur (fabriqué à son niveau).", "jobs.craft.eq_plateau"),
    ("XP d'un équipement : part du niveau (niveau maximum)", 0.3, "%", "Après le palier, la part baisse en ligne droite jusqu'au niveau maximum du métier : niveau 20 ≈ 82 %, 30 ≈ 65 %, 40 ≈ 47 %, 50 → 30 % (environ 3 équipements par niveau).", "jobs.craft.eq_hi"),
    ("XP d'un filet : part du niveau", 0.12, "%", "Petite : filet de chanvre (niveau 1) → 2 XP minimum, filet lunaire (niveau 5) → 20 XP. Plus le filet est haut niveau, plus il rapporte.", "jobs.craft.net"),
    ("XP d'une clé de donjon : part du niveau", 0.3, "%", "", "jobs.craft.key"),
    ("XP minimum d'une recette", 2, "XP", "", "jobs.craft.min"),
])
# XP des recettes du bricoleur (onglet Créations & ressources, colonne « XP du métier ») : formules liées à la courbe
# des métiers et aux parts ci-dessus (modifiables ici, ou écrasables ligne par ligne).
_wr = wb["Créations & ressources"] if "Créations & ressources" in wb.sheetnames else None
if _wr is not None:
    for _row in range(1, _wr.max_row + 1):
        if _wr.cell(row=_row, column=8).value != "bricoleur":
            continue
        _name = str(_wr.cell(row=_row, column=1).value or "")
        _lv = "I%d" % _row
        if _name.startswith("FILET"):
            _part = REF["jobs.craft.net"]
        elif _name.startswith("CLÉ"):
            _part = REF["jobs.craft.key"]
        else:
            _pl = REF["jobs.craft.eq_plateau"]
            _part = "(%s+(%s-%s)*MIN(1,MAX(0,(%s-%s)/MAX(1,%s-%s))))" % (REF["jobs.craft.eq_lo"], REF["jobs.craft.eq_hi"], REF["jobs.craft.eq_lo"], _lv, _pl, REF["jobs.craft.max"], _pl)
        _wr.cell(row=_row, column=10).value = "=MAX(%s,ROUND(INDEX(%s,MIN(70,%s))*%s,0))" % (REF["jobs.craft.min"], JOB_CURVE, _lv, _part)
r = section(ws, r, "Herboriste")
r = params(ws, r, [
    ("Niveau maximum", 30, "niv.", "", "jobs.herb.max"),
    ("Réduction : tous les", 5, "niv.", "Paliers aux niveaux 5, 10, 15... au-delà du niveau requis de la recette (grande potion, niveau 20 : 25, 30).", "jobs.herb.every"),
    ("Réduction par palier", 0.15, "%", "Coût × (1 − paliers × ce taux), arrondi à l'inférieur, jamais sous 1. Potion de soin (5 feuilles) : 4, 3, 2...", "jobs.herb.cut"),
])
ws.cell(row=r, column=1, value="Recettes d'herboriste, niveau requis et expérience par fabrication : onglet Créations & ressources (colonnes Métier).").font = NOTE

# ================================================================== Animaux (filets, compagnons, enclos)
ws = sheet("Animaux", "ANIMAUX : CAPTURE, COMPAGNONS ET ENCLOS", "Filets (arme 2), animaux capturés (onglet ANIMAUX de l'inventaire), compagnon (case COMPAGNON), enclos près de la sphère.",
           [46, 16, 10, 70, 26, 4, 4, 4, 4, 4, 4, 22])
r = section(ws, 4, "Filets de capture (à équiper en ARME 2, se lancent avec le tir)")
r = params(ws, r, [
    ("Filet de chanvre : chance sur un chat mousse", 0.5, "%", "", "nets.net_basic.moss"),
    ("Filet de chanvre : chance sur un faon lunaire", 0.15, "%", "", "nets.net_basic.fawn"),
    ("Filet lunaire : chance sur un chat mousse", 1.0, "%", "", "nets.net_fine.moss"),
    ("Filet lunaire : chance sur un faon lunaire", 0.5, "%", "", "nets.net_fine.fawn"),
    ("Filet de chanvre : chance sur un Ronceux", 0.15, "%", "Toute variante, sauf le boss (Ronceux alpha). Le Ronceux capturé est un simple RONCEUX (pas de variante).", "nets.net_basic.bramble"),
    ("Filet lunaire : chance sur un Ronceux", 0.3, "%", "", "nets.net_fine.bramble"),
    ("Filet de chanvre : chance sur un lapin-luciole", 0.4, "%", "", "nets.net_basic.bunny"),
    ("Filet lunaire : chance sur un lapin-luciole", 0.8, "%", "", "nets.net_fine.bunny"),
    ("Filet de chanvre : chance sur un hibou-boule", 0.2, "%", "", "nets.net_basic.owl"),
    ("Filet lunaire : chance sur un hibou-boule", 0.5, "%", "", "nets.net_fine.owl"),
    ("Filet de chanvre : chance sur un champignard", 0.12, "%", "", "nets.net_basic.champi"),
    ("Filet lunaire : chance sur un champignard", 0.25, "%", "", "nets.net_fine.champi"),
    ("Filet de chanvre : chance sur un sanglier-racine", 0.08, "%", "", "nets.net_basic.boar"),
    ("Filet lunaire : chance sur un sanglier-racine", 0.15, "%", "", "nets.net_fine.boar"),
    ("Filet de chanvre : chance sur un loup-garou", 0.06, "%", "", "nets.net_basic.wolf"),
    ("Filet lunaire : chance sur un loup-garou", 0.12, "%", "", "nets.net_fine.wolf"),
    ("Filet de chanvre : chance sur un slime de lave", 0.05, "%", "", "nets.net_basic.lavaslime"),
    ("Filet lunaire : chance sur un slime de lave", 0.1, "%", "", "nets.net_fine.lavaslime"),
    ("Filet de chanvre : chance sur une limule de braise", 0.05, "%", "", "nets.net_basic.limule"),
    ("Filet lunaire : chance sur une limule de braise", 0.1, "%", "", "nets.net_fine.limule"),
    ("Filet de chanvre : chance sur un Ronceux calciné", 0.045, "%", "", "nets.net_basic.charred"),
    ("Filet lunaire : chance sur un Ronceux calciné", 0.09, "%", "", "nets.net_fine.charred"),
    ("Filet de chanvre : chance sur un dragonnet de magma", 0.04, "%", "", "nets.net_basic.magmadrake"),
    ("Filet lunaire : chance sur un dragonnet de magma", 0.08, "%", "", "nets.net_fine.magmadrake"),
    ("Filet de chanvre : chance sur un arbre ancien", 0.03, "%", "", "nets.net_basic.sylvan"),
    ("Filet lunaire : chance sur un arbre ancien", 0.05, "%", "", "nets.net_fine.sylvan"),
    ("Filet de chanvre : chance sur un diablotin", 0.03, "%", "", "nets.net_basic.imp"),
    ("Filet lunaire : chance sur un diablotin", 0.05, "%", "", "nets.net_fine.imp"),
    ("Filet de chanvre : chance sur un spectre des brumes", 0.025, "%", "", "nets.net_basic.wraith"),
    ("Filet lunaire : chance sur un spectre des brumes", 0.045, "%", "", "nets.net_fine.wraith"),
    ("Monstres : malus de capture par niveau", 0.02, "%", "Chance × (1 − ce nombre × (niveau du monstre − niveau de référence de l'espèce, tableau de l'enclos)) : arbre ancien niveau 55 (référence 30) → × 0,5 = 1,5 % au filet de chanvre, 2,5 % au filet lunaire.", "nets.level_pen"),
    ("Monstres : malus de capture plancher", 0.5, "%", "La chance n'est jamais multipliée par moins que ça (monstres de très haut niveau).", "nets.level_min"),
    ("Vitesse du filet lancé", 16, "m/s", "Il retombe en cloche (gravité).", "nets.speed"),
    ("Rayon de prise", 1.3, "m", "Un animal à moins de cette distance du filet quand il touche est pris (ou s'échappe).", "nets.radius"),
    ("Délai entre deux lancers", 0.9, "s", "", "nets.cd"),
    ("Durée de vol maximale", 2.5, "s", "", "nets.life"),
])
r = section(ws, r, "Animaux capturés et compagnon")
r = params(ws, r, [
    ("Places pour les animaux", 30, "places", "Onglet ANIMAUX de l'inventaire (enclos compris). Plein : la capture est refusée.", "pets.slots"),
    ("Niveau maximum d'un animal", 100, "niv.", "Capturé au niveau 1. Équipé en COMPAGNON, il gagne autant d'expérience que toi (courbe propre aux animaux, ci-dessous).", "pets.max_level"),
    ("XP du niveau 1 au niveau 2 (animal)", 20, "XP", "Premier niveau du tableau des animaux (plus bas).", "pets.xp_first"),
    ("Multiplicateur de la courbe (animal)", 2, "× N²", "Niveau N → N+1 : XP du niveau N−1 + ce nombre × N² (niveau 2 : 20 + 2 × 4 = 28). Tableau « Expérience des animaux » plus bas, modifiable ligne par ligne.", "pets.xp_mult"),
    ("Chat mousse : PV par niveau", 1, "PV", "Compagnon : + ce nombre × (niveau − 1) PV maximum (niveau 2 : +1 ... niveau 100 : +99).", "pets.moss.hp"),
    ("Faon lunaire : butin par niveau", 0.2, "% butin", "Compagnon : + ce nombre × (niveau − 1) % de butin.", "pets.fawn.loot"),
    ("Ronceux : niveaux par bonus", 5, "niv.", "Compagnon : +1 dommage fixe et +1 renvoi de dommages tous les ce nombre de niveaux (niveau 5 : +1, niveau 100 : +20).", "pets.bramble.lv_step"),
    ("Ronceux (enclos) : chance de RONCE", 0.5, "%", "Chaque production de Ronceux est une ronce : RONCE, ÉPINEUSE ou ÉCARLATE selon ces chances (total 100 %).", "pets.bramble.thorn1"),
    ("Ronceux (enclos) : chance de RONCE ÉPINEUSE", 0.3, "%", "", "pets.bramble.thorn2"),
    ("Ronceux (enclos) : chance de RONCE ÉCARLATE", 0.2, "%", "", "pets.bramble.thorn3"),
    ("Taille du Ronceux apprivoisé", 0.55, "×", "× la taille du Ronceux sauvage (compagnon et enclos).", "pets.bramble.model_scale"),
    ("Lapin-luciole : résistance par niveau", 0.15, "% rés.", "Compagnon : + ce nombre × (niveau − 1) % de résistance (niveau 100 : +15 %).", "pets.bunny.res"),
    ("Hibou-boule : dégâts critiques par niveau", 0.5, "% crit.", "Compagnon : + ce nombre × (niveau − 1) % de dégâts critiques (niveau 100 : +50 %).", "pets.owl.crit_dmg"),
    ("Faon lunaire : points de panoplie du faon", 1, "pts", "Compagnon : compte comme ce nombre de points dans la panoplie du faon lunaire (quel que soit son niveau).", "pets.fawn.set_points"),
])
r = section(ws, r, "Expérience des animaux (compagnon) : par niveau")
table_mark(ws, r, "pet_xp_levels")
header(ws, r, ["Niveau", "Expérience pour passer au suivant", "", "Total depuis le niveau 1"])
for i_ in range(100):
    row = r + 1 + i_
    put(ws, row, 1, i_ + 1, BLUE, align=Alignment(horizontal="center"))
    put(ws, row, 2, ("=" + REF["pets.xp_first"]) if i_ == 0 else "=B%d+%s*A%d^2" % (row - 1, REF["pets.xp_mult"], row), BLACK, "#,##0", align=Alignment(horizontal="center"))
    put(ws, row, 4, "=SUM($B$%d:B%d)" % (r + 1, row), BLACK, "#,##0", align=Alignment(horizontal="center"))
r += 102
r = section(ws, r, "Compagnon qui te suit (visuel seulement : ni PV, ni collision, pas attaquable)")
r = params(ws, r, [
    ("Écart sur le côté", 1.8, "m", "Place du compagnon à ta droite.", "pets.follow.side"),
    ("Écart vers l'avant", 2.6, "m", "À l'arrêt, il se place un peu devant toi, à droite (visible en vue à la 1re personne) ; en marchant il traîne un peu derrière.", "pets.follow.ahead"),
    ("Vitesse de rattrapage", 3.0, "×", "Plus c'est haut, plus il te rattrape vite (proportionnel à la distance).", "pets.follow.speed"),
    ("Téléportation au-delà de", 14, "m", "Trop loin (voyage, donjon, chute) : il réapparaît à côté de toi.", "pets.follow.teleport"),
    ("Taille du chat mousse", 1.5, "×", "Taille du modèle (compagnon et enclos).", "pets.moss.model_scale"),
    ("Taille du faon lunaire", 0.8, "×", "× la taille du faon sauvage (compagnon et enclos).", "pets.fawn.model_scale"),
    ("Taille du lapin-luciole", 0.8, "×", "× la taille du lapin sauvage (compagnon et enclos).", "pets.bunny.model_scale"),
    ("Taille du hibou-boule", 0.8, "×", "× la taille du hibou sauvage (compagnon et enclos).", "pets.owl.model_scale"),
    ("Taille des monstres apprivoisés", 0.6, "×", "× la taille du monstre sauvage de niveau 1 (champignard, sanglier, loup, monstres des bords et de la zone 2).", "pets.monster_scale"),
])
r = section(ws, r, "Enclos (près de la sphère)")
r = params(ws, r, [
    ("Places dans l'enclos", 3, "places", "Un animal de l'enclos ne peut pas être compagnon en même temps.", "pen.slots"),
])
r = section(ws, r, "Métier AMI DES ANIMAUX (élevage) : niveau max, XP rare (courbe d'XP : onglet Métiers)")
r = params(ws, r, [
    ("Niveau maximum", 50, "niv.", "", "jobs.pet.max"),
    ("Expérience d'une ressource rare de l'enclos", 5, "pts", "L'XP d'une capture et d'une ressource commune dépend de l'espèce (onglet Animaux, tableau de l'enclos).", "jobs.pet.xp_rare"),
])
ws.cell(row=r, column=40, value="table:pets").font = GREY   # tableau large : repère en colonne 40
header(ws, r, ["Identifiant", "Animal", "Ressource produite", "Temps de production (s)", "Ressource rare", "Chance rare par production",
               "Accélération par niveau", "% drop en plus par niveau à partir du niveau d'obtention", "Niveau AMI DES ANIMAUX pour l'enclos",
               "XP du métier par ressource produite", "XP du métier par capture", "Niveau de référence (capture)",
               "Compagnon : caractéristique", "Compagnon : par niveau"])
# palier : chat mousse < Ronceux < lapin < hibou < champignard < faon < sanglier < loup < zone 2 < bords de la zone 1
# (plus rare et plus dur à attraper = production plus lente, mais plus d'XP par ressource et par capture)
# compagnon : vide = bonus réglé plus haut (chat mousse, faon, Ronceux, lapin, hibou) ; sinon identifiant d'une
# caractéristique d'équipement (onglet Équipements) : + « par niveau » × (niveau − 1).
PETS = [('moss', 'CHAT MOUSSE', 'FEUILLE DE CHAT MOUSSE', 60, 'PERLE DE MOUSSE', 0.001, 0, 0.2, 1, 1, 5, 1, '', 0),
        ('bramble', 'RONCEUX', 'RONCE', 90, 'CŒUR DE RONCE', 0.008, 0, 0.05, 3, 2, 10, 1, '', 0),
        ('bunny', 'LAPIN-LUCIOLE', 'DUVET DE LUCIOLE', 150, 'LUEUR DE LUCIOLE', 0.008, 0, 0.15, 5, 5, 15, 1, '', 0),
        ('owl', 'HIBOU-BOULE', 'PLUME CRÉPUSCULE', 200, "PLUME D'ÉTOILE", 0.006, 0, 0.15, 18, 15, 40, 1, '', 0),
        ('champi', 'CHAMPIGNARD', 'SPORES DE CHAMPIGNARD', 220, 'CŒUR DE MYCÉLIUM', 0.007, 0, 0.04, 15, 10, 30, 1, 'poison', 0.05),
        ('fawn', 'FAON LUNAIRE', 'VELOURS LUNAIRE', 240, 'BOIS DE LUNE', 0.005, 0, 0.1, 10, 15, 100, 1, '', 0),
        ('boar', 'SANGLIER-RACINE', 'RACINE NOUEUSE', 220, 'DÉFENSE ANCESTRALE', 0.007, 0, 0.04, 13, 10, 30, 8, 'flat_res', 0.05),
        ('wolf', 'LOUP-GAROU', "CROC D'ÉCORCE", 300, "ŒIL D'AMBRE", 0.006, 0, 0.03, 20, 20, 50, 12, 'crit', 0.1),
        ('lavaslime', 'SLIME DE LAVE', 'PIERRE PONCE', 330, 'CŒUR DE CRATÈRE', 0.004, 0, 0.02, 29, 40, 500, 20, 'st_fire', 0.2),
        ('limule', 'LIMULE DE BRAISE', 'CHARBON', 345, 'DIAMANT BRUT', 0.004, 0, 0.02, 31, 40, 500, 20, 'st_water', 0.2),
        ('charred', 'RONCEUX CALCINÉ', 'RONCE CALCINÉE', 360, 'CŒUR DE BRAISE', 0.004, 0, 0.02, 33, 40, 500, 20, 'st_earth', 0.2),
        ('magmadrake', 'DRAGONNET DE MAGMA', 'ÉCAILLE DE MAGMA', 390, 'CROC DE LAVE', 0.004, 0, 0.02, 36, 40, 500, 20, 'st_air', 0.2),
        ('sylvan', 'ARBRE ANCIEN', 'ÉCORCE ANCIENNE', 350, 'GRAINE DU PREMIER ARBRE', 0.004, 0, 0.02, 28, 30, 100, 30, 'hp', 2),
        ('imp', 'DIABLOTIN', 'CORNE VERTE', 320, 'CŒUR DE DIABLOTIN', 0.005, 0, 0.03, 22, 25, 70, 32, 'flat_dmg', 0.05),
        ('wraith', 'SPECTRE DES BRUMES', 'VOILE SPECTRAL', 320, 'LARME DE BRUME', 0.005, 0, 0.03, 25, 25, 70, 35, 'thorns', 0.1)]
for i_, row_v in enumerate(PETS):
    for c_, v in enumerate(row_v):
        put(ws, r + 1 + i_, c_ + 1, v, GREY if c_ == 0 else BLUE, align=Alignment(horizontal="center") if c_ not in (1, 2, 4) else None,
            fmt="0.###%" if c_ == 5 else ("0%" if c_ in (6, 7) else None))
r += len(PETS) + 2
for t in ["Capture : possible quel que soit le niveau du métier ; mise en ENCLOS seulement à partir du niveau AMI DES ANIMAUX indiqué.",
          "Production : taux de 100 % au niveau d'obtention (colonne I), puis + « % drop en plus par niveau » (colonne H) à chaque niveau AMI DES ANIMAUX au-delà (chat mousse, 20 % : 100 % au niveau 1, 120 % au niveau 2 = 1 sûre + 20 % d'une 2e, 200 % au niveau 6).",
          "La chance de ressource rare est multipliée de la même façon : × (1 + bonus de la colonne H).",
          "Temps réel de production = temps ÷ (1 + accélération × (niveau de l'animal − 1)) : niveau 100 avec 1 % → 2 fois plus vite.",
          "Ressource rare : tirée à chaque production, en plus de la ressource commune.",
          "La production ne compte que pendant que l'on joue. Champignard : la ressource produite est tirée parmi ses 3 variantes (comme les ronces du Ronceux).",
          "Les ressources s'accumulent dans le COFFRE de l'enclos (à récupérer dans son interface)."]:
    ws.cell(row=r, column=1, value=t).font = NOTE
    r += 1

# ================================================================== Marchand
ws = sheet("Marchand", "MARCHAND ET GLANDORS", "Le marchand (étal près de la sphère) rachète tout contre des GLANDORS et vend les ressources du jeu, débloquées avec ton niveau.",
           [40, 14, 14, 70, 26, 4, 4, 4, 4, 4, 4, 22])
r = section(ws, 4, "Prix")
r = params(ws, r, [
    ("Prix d'achat au marchand", 3.0, "× valeur", "Acheter une ressource coûte sa valeur × ce nombre (le marchand fait son bénéfice).", "shop.buy_mult"),
    ("Équipement : valeur de base", 20, "glandors", "Valeur d'un équipement = base + par niveau × niveau requis de l'objet.", "shop.equip_base"),
    ("Équipement : valeur par niveau requis", 8, "glandors", "Anneau de niveau 10 : 20 + 80 = 100 glandors à la vente.", "shop.equip_lv"),
    ("Objets fabriqués : part de la valeur des ingrédients", 0.8, "%", "Potions, filets, clés, balles : valeur = somme des valeurs des ingrédients × ce nombre ÷ quantité produite.", "shop.craft_ratio"),
    ("Valeur des autres objets", 10, "glandors", "Objets sans recette ni ligne dans le tableau (ex. potion de résurrection).", "shop.default"),
])
ws.cell(row=r, column=1, value="Vente : tout ce que tu possèdes (ressources, équipements en double ou non portés, potions, filets, clés...), sauf les objets de quête. Achat : seulement les ressources du tableau.").font = NOTE
r += 2
ws.cell(row=r, column=1, value="Valeur (prix de vente) et niveau du personnage pour acheter chaque ressource : onglet Créations & ressources, tableau des ressources (colonnes F et G).").font = NOTE
r += 2
for t in ["Ordre de déblocage : du plus commun (feuille de chat mousse, niveau 1) au plus rare (larme de brume, niveau 35).",
          "Une ressource sans valeur dans le tableau ne s'achète pas ; elle se vend à « Valeur des autres objets »."]:
    ws.cell(row=r, column=1, value=t).font = NOTE
    r += 1

for w in wb.worksheets:
    w.freeze_panes = None
wb.save(out)
print("écrit :", out)
