"""Ajoute (ou régénère) dans le classeur d'équilibrage les onglets « Squelettes », « Vagues et temps »
et « Zones et récolte », remplis avec les valeurs actuelles du jeu.
Usage : python3 balance_sheets.py <classeur.xlsx>

Le classeur est modifié sur place. openpyxl supprime les listes déroulantes « x14 » (comparateur
d'armes) : on les réinjecte telles quelles depuis le fichier d'origine après l'enregistrement.
Les libellés de la colonne A sont relus par xlsx_to_balance.py : ne pas les renommer."""
import re
import shutil
import sys
import tempfile
import zipfile
from openpyxl import load_workbook
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
from openpyxl.utils import get_column_letter

# ------------------------------------------------------------------ valeurs par défaut (= le jeu)
HP_ANCHORS = [  # (niveau, PV) : entre deux repères, progression géométrique
    (1, 40, "zone 1, vague 1"), (5, 105, ""), (10, 186, ""), (13, 300, "zone 1, vague 10 (niveau max)"),
    (21, 2000, "sphère 2, vague 10 / volcan, vague 1"), (28, 7545, "volcan, vague 8"),
    (30, 10000, "volcan, vague 10"), (38, 20000, "île des nuages, vague 10")]
HP_GROWTH = 0.03
ENEMY_PARAMS = [
    ("PV des squelettes au-delà du dernier repère (+ par niveau)", HP_GROWTH, "%", "défense sans fin"),
    ("Boss : multiplicateur de PV", 14, "x", "par rapport à un squelette du même niveau"),
    ("Boss : multiplicateur de vitesse", 0.675, "x", ""),
    ("Boss : multiplicateur de dégâts", 3, "x", ""),
    ("Archer : multiplicateur de PV", 0.6, "x", ""),
    ("Ange : multiplicateur de PV", 4, "x", "très vulnérables à la tête"),
    ("Titan de lave : PV", 30000, "n", "boss entre la sphère 2 et la sphère 3"),
    ("Colosse des nuages : PV", 45000, "n", "boss entre la sphère 3 et la sphère 4"),
    ("Titan / colosse : multiplicateur de PV à deux joueurs", 1.6, "x", ""),
]
GUARDS = [("Zone 1", 4, 90, 2.6), ("Zone 2", 12, 220, 3.2), ("Zone volcanique", 20, 330, 3.4)]

TIME_PARAMS = [
    ("Temps avant la défense de la sphère 1 (s)", 180, "n", "décompte du début de partie"),
    ("Temps entre la sphère 1 et la sphère 2 (s)", 180, "n", ""),
    ("Temps pour rejoindre le titan ou le colosse (s)", 180, "n", "après la sphère 2 et après la sphère 3"),
    ("Temps entre le titan et la sphère 3 (s)", 180, "n", ""),
    ("Temps entre le colosse et la sphère 4 (s)", 180, "n", ""),
    ("Part du temps restant reportée quand on lance (%)", 0.5, "%", "bouton « lancer » de la sphère"),
    ("Attente de réapparition sans vie (s)", 5, "n", ""),
    ("Attente supplémentaire à chaque nouvelle mort sans vie (s)", 2, "n", ""),
]
BREAKS = [60, 60, 80, 80, 100, 100, 120, 120, 120]
SPAWN_PARAMS = [
    ("Délai avant le premier squelette (s)", 1.5, "n", ""),
    ("Intervalle entre deux apparitions, difficulté 1 (s)", 1.5, "n", "= début de la défense sans fin"),
    ("Intervalle entre deux apparitions, difficulté max (s)", 1.125, "n", "= défense sans fin à 2 min 30"),
    ("Difficulté max", 25, "n", "île des nuages, vague 10"),
    ("Squelettes en même temps, difficulté 1", 13, "n", "on attend qu'il en meure avant d'en faire venir"),
    ("Squelettes en même temps, difficulté max", 18, "n", ""),
    ("Boss : un tous les N vagues", 5, "n", "vague 5 : 1 boss, vague 10 : 2 boss"),
]
# sphère : difficulté vague 1, niveau max vague 1, +niveau/vague, squelettes base, +/difficulté, mult,
#          archers base, archers/vague, anges base, anges/vague, anges max
SPHERES = [
    ("Sphère 1 (forêt)", 1, 1.3, 1.3, 3, 2, 1, 0, 0, 0, 0, 0),
    ("Sphère 2 (érables)", 8, 12, 1, 5, 3, 0.5333, 1, 0.5, 0, 0, 0),
    ("Sphère 3 (volcan)", 13, 21, 1, 5, 3, 0.5333, 2, 0.6, 0, 0, 0),
    ("Sphère 4 (nuages)", 16, 29, 1, 5, 3, 0.4333, 3, 0.7, 2, 0.5, 7),
]
SPHERE_HDR = ["Sphère", "Difficulté de la vague 1", "Niveau max vague 1", "Niveau max + par vague",
              "Squelettes (base)", "Squelettes + par difficulté", "Multiplicateur du nombre",
              "Archers (base)", "Archers + par vague", "Anges (base)", "Anges + par vague", "Anges (max)"]
ENDLESS_PARAMS = [
    ("Niveau des squelettes au départ", 36, "n", ""),
    ("+1 niveau toutes les (s)", 12, "n", ""),
    ("Intervalle entre deux apparitions au départ (s)", 1.5, "n", ""),
    ("Intervalle minimum (s)", 1.0, "n", "les apparitions ne vont jamais plus vite"),
    ("Temps pour atteindre l'intervalle minimum (s)", 600, "n", ""),
    ("Squelettes en même temps au départ", 13, "n", ""),
    ("+1 squelette en même temps toutes les (s)", 30, "n", ""),
    ("Squelettes en même temps (max)", 22, "n", ""),
    ("Premier boss au bout de (s)", 50, "n", ""),
    ("Boss : intervalle au départ (s)", 60, "n", ""),
    ("Boss : intervalle minimum (s)", 25, "n", ""),
    ("Boss : intervalle réduit de 1 s toutes les (s)", 30, "n", ""),
    ("Part d'archers (%)", 0.2, "%", ""),
    ("Part d'anges (%)", 0.1, "%", ""),
    ("Anges en même temps (max)", 6, "n", ""),
]
ZONES = [("Zone 1 (forêt)", 0, 0, ""), ("Zone 2 (érables)", 0.5, 0, ""),
         ("Zone volcanique", 1.0, 0.5, "pas cumulé avec la zone 2")]
CLOUD_PARAMS = [
    ("Nuages au sol par zone", 45, "n", ""),
    ("Nuages en l'air par zone", 25, "n", ""),
    ("Chance qu'un nuage soit magique (%)", 0.06, "%", ""),
    ("Chance qu'un nuage soit super magique (%)", 0.01, "%", "arc-en-ciel"),
    ("Chance que la récompense soit du bois (%)", 0.65, "%", "sinon de la pierre"),
    ("Bois par nuage (min)", 1, "n", "avant bonus de la hache et des compétences"),
    ("Bois par nuage (max)", 4, "n", ""),
    ("Pierre par nuage (min)", 1, "n", ""),
    ("Pierre par nuage (max)", 2, "n", ""),
    ("Nuages gagnés par nuage récolté", 10, "n", ""),
]

# ------------------------------------------------------------------ styles (ceux du classeur)
BLUE = Font(color="FF0000FF")
BLACK = Font(color="FF000000")
BOLD = Font(bold=True)
TITLE = Font(bold=True, size=14)
HDR_FONT = Font(bold=True, color="FFFFFFFF")
HDR_FILL = PatternFill("solid", fgColor="FF3B2F63")
THIN = Side(style="thin", color="FFBFBFBF")
BOX = Border(left=THIN, right=THIN, top=THIN, bottom=THIN)
FMT = {"%": "0.0%", "x": "0.###", "n": "#,##0.###"}


def hdr(ws, r, labels):
    for i, t in enumerate(labels):
        c = ws.cell(r, i + 1, t)
        c.font, c.fill, c.border = HDR_FONT, HDR_FILL, BOX
        c.alignment = Alignment(wrap_text=True, vertical="center")


def cell(ws, r, c, v, font=BLACK, fmt=None):
    x = ws.cell(r, c, v)
    x.font, x.border = font, BOX
    if fmt:
        x.number_format = fmt
    return x


def params(ws, r, title, rows):
    ws.cell(r, 1, title).font = BOLD
    hdr(ws, r + 1, ["Paramètre", "Valeur", "Remarque"])
    r += 2
    for label, v, kind, note in rows:
        cell(ws, r, 1, label)
        cell(ws, r, 2, v, BLUE, FMT[kind])
        cell(ws, r, 3, note or None)
        r += 1
    return r + 1


def widths(ws, w):
    for i, x in enumerate(w):
        ws.column_dimensions[get_column_letter(i + 1)].width = x


def sheet(wb, name, after):
    if name in wb.sheetnames:
        del wb[name]
    ws = wb.create_sheet(name, wb.sheetnames.index(after) + 1)
    return ws


def build(wb):
    # -------------------------------------------------------------- Squelettes
    ws = sheet(wb, "Squelettes", "Personnage")
    ws["A1"] = "Squelettes : points de vie, boss et gardiens"
    ws["A1"].font = TITLE
    ws["A2"] = ("Les PV d'un niveau sont calculés entre deux repères (progression régulière en %). "
                "Ajoute ou retire des lignes de repères librement (niveaux croissants).")
    r = 4
    ws.cell(r, 1, "PV par niveau (repères)").font = BOLD
    hdr(ws, r + 1, ["Niveau", "PV", "Remarque"])
    a0 = r + 2
    for i, (lv, hp, note) in enumerate(HP_ANCHORS):
        cell(ws, a0 + i, 1, lv, BLUE, "0")
        cell(ws, a0 + i, 2, hp, BLUE, "#,##0")
        cell(ws, a0 + i, 3, note or None)
    a1 = a0 + len(HP_ANCHORS) - 1
    # réserve pour 6 repères de plus (lignes vides encadrées) : la lecture s'arrête à la première vide
    for i in range(1, 7):
        for c in (1, 2, 3):
            cell(ws, a1 + i, c, None, BLUE if c < 3 else BLACK)
    a_end = a1 + 6
    r = a_end + 2
    r = params(ws, r, "Multiplicateurs et boss", ENEMY_PARAMS)
    growth_row = r - 1 - len(ENEMY_PARAMS)  # ligne du « + par niveau »
    ws.cell(r, 1, "Gardiens des coffres").font = BOLD
    hdr(ws, r + 1, ["Zone", "Niveau", "PV", "Vitesse (m/s)"])
    r += 2
    for z, lv, hp, sp in GUARDS:
        cell(ws, r, 1, z)
        cell(ws, r, 2, lv, BLUE, "0")
        cell(ws, r, 3, hp, BLUE, "#,##0")
        cell(ws, r, 4, sp, BLUE, "0.0#")
        r += 1
    # aperçu calculé : PV par niveau (colonnes F-G)
    LV = f"$A${a0}:$A${a_end}"
    HP = f"$B${a0}:$B${a_end}"
    G = f"$B${growth_row}"
    ws["F4"] = "Aperçu (calculé, ne pas modifier)"
    ws["F4"].font = BOLD
    hdr(ws, 5, [None] * 5 + ["Niveau", "PV d'un squelette"])
    for i in range(1, 201):
        rr = 5 + i
        cell(ws, rr, 6, i, BLACK, "0")
        last_lv = f"LOOKUP(9.9E+307,{LV})"
        last_hp = f"LOOKUP(9.9E+307,{HP})"
        k = f"MATCH(F{rr},{LV},1)"
        f = (f"=ROUND(IF(F{rr}>={last_lv},{last_hp}*(1+{G})^(F{rr}-{last_lv}),"
             f"IF(F{rr}<=$A${a0},$B${a0},INDEX({HP},{k})*(INDEX({HP},{k}+1)/INDEX({HP},{k}))"
             f"^((F{rr}-INDEX({LV},{k}))/(INDEX({LV},{k}+1)-INDEX({LV},{k}))))),0)")
        cell(ws, rr, 7, f, BLACK, "#,##0")
    widths(ws, [58, 12, 42, 14, 4, 10, 18])

    # -------------------------------------------------------------- Vagues et temps
    ws = sheet(wb, "Vagues et temps", "Squelettes")
    ws["A1"] = "Vagues, apparitions et temps"
    ws["A1"].font = TITLE
    ws["A2"] = ("Difficulté d'une vague = difficulté de la vague 1 de la sphère + (vague - 1). "
                "Niveau max = arrondi(niveau max vague 1 + par vague × (vague - 1)) ; les autres squelettes "
                "sont 1 à 10 niveaux en dessous.")
    r = params(ws, 4, "Temps", TIME_PARAMS)
    ws.cell(r, 1, "Pause entre deux manches").font = BOLD
    hdr(ws, r + 1, ["Après la manche", "Pause (s)", "Remarque"])
    r += 2
    for i, b in enumerate(BREAKS):
        cell(ws, r, 1, i + 1, BLACK, "0")
        cell(ws, r, 2, b, BLUE, "0")
        cell(ws, r, 3, "la dernière valeur sert aussi au-delà" if i == len(BREAKS) - 1 else None)
        r += 1
    r += 1
    spawn_row = r + 2
    r = params(ws, r, "Apparition des squelettes pendant les vagues", SPAWN_PARAMS)
    ws.cell(r, 1, "Sphères").font = BOLD
    hdr(ws, r + 1, SPHERE_HDR)
    r += 2
    sph0 = r
    for row in SPHERES:
        cell(ws, r, 1, row[0])
        for j, v in enumerate(row[1:]):
            cell(ws, r, j + 2, v, BLUE, "0.####")
        r += 1
    r += 1
    end_row = r + 2
    r = params(ws, r, "Défense sans fin", ENDLESS_PARAMS)
    # aperçu des vagues
    ws.cell(r, 1, "Aperçu des vagues (calculé, ne pas modifier)").font = BOLD
    hdr(ws, r + 1, ["Sphère", "Vague", "Difficulté", "Niveau max", "PV du plus fort", "Squelettes", "Archers",
                    "Anges", "Intervalle (s)", "En même temps"])
    r += 2
    sp = {k: f"$B${spawn_row + i}" for i, k in enumerate(["first", "i1", "i2", "dmax", "c1", "c2", "boss"])}
    for si, row in enumerate(SPHERES):
        s = sph0 + si
        for w in range(1, 11):
            cell(ws, r, 1, row[0])
            cell(ws, r, 2, w, BLACK, "0")
            cell(ws, r, 3, f"=$B${s}+B{r}-1", BLACK, "0")
            cell(ws, r, 4, f"=MAX(1,ROUND($C${s}+$D${s}*(B{r}-1),0))", BLACK, "0")
            cell(ws, r, 5, f"=INDEX(Squelettes!$G$6:$G$205,D{r})", BLACK, "#,##0")
            cell(ws, r, 6, f"=ROUND(($E${s}+$F${s}*(C{r}-1))*$G${s},0)", BLACK, "0")
            cell(ws, r, 7, f"=INT($H${s}+$I${s}*B{r})", BLACK, "0")
            cell(ws, r, 8, f"=MIN($L${s},INT($J${s}+$K${s}*B{r}))", BLACK, "0")
            t = f"MIN(1,MAX(0,(C{r}-1)/({sp['dmax']}-1)))"
            cell(ws, r, 9, f"={sp['i1']}+({sp['i2']}-{sp['i1']})*{t}", BLACK, "0.00")
            cell(ws, r, 10, f"=ROUND({sp['c1']}+({sp['c2']}-{sp['c1']})*{t},0)", BLACK, "0")
            r += 1
    r += 1
    e = {k: f"$B${end_row + i}" for i, k in enumerate(
        ["lv0", "lvevery", "i0", "imin", "itime", "c0", "cevery", "cmax"])}
    ws.cell(r, 1, "Aperçu de la défense sans fin (calculé, ne pas modifier)").font = BOLD
    hdr(ws, r + 1, ["Temps tenu (min)", "Niveau max", "PV du plus fort", "Intervalle (s)", "En même temps"])
    r += 2
    for m in [0, 1, 2, 2.5, 3, 4, 5, 6, 8, 10, 12, 15, 20]:
        cell(ws, r, 1, m, BLACK, "0.#")
        cell(ws, r, 2, f"={e['lv0']}+INT(A{r}*60/{e['lvevery']})", BLACK, "0")
        cell(ws, r, 3, f"=INDEX(Squelettes!$G$6:$G$205,MIN(200,B{r}))", BLACK, "#,##0")
        cell(ws, r, 4, f"=MAX({e['imin']},{e['i0']}-({e['i0']}-{e['imin']})*A{r}*60/{e['itime']})", BLACK, "0.00")
        cell(ws, r, 5, f"=MIN({e['cmax']},{e['c0']}+INT(A{r}*60/{e['cevery']}))", BLACK, "0")
        r += 1
    widths(ws, [58, 12, 40, 12, 14, 13, 13, 12, 12, 12, 12, 12])

    # -------------------------------------------------------------- Zones et récolte
    ws = sheet(wb, "Zones et récolte", "Vagues et temps")
    ws["A1"] = "Zones et récolte"
    ws["A1"].font = TITLE
    ws.cell(3, 1, "Bonus de récolte selon la zone de l'arbre / du rocher").font = BOLD
    hdr(ws, 4, ["Zone", "Bois en plus (%)", "Pierre en plus (%)", "Remarque"])
    r = 5
    for z, w, s, note in ZONES:
        cell(ws, r, 1, z)
        cell(ws, r, 2, w, BLUE, "0%")
        cell(ws, r, 3, s, BLUE, "0%")
        cell(ws, r, 4, note or None)
        r += 1
    r += 1
    params(ws, r, "Nuages (île des nuages)", CLOUD_PARAMS)
    widths(ws, [52, 16, 18, 34])

    # -------------------------------------------------------------- Lisez-moi
    ws = wb["Lisez-moi"]
    lines = [c.value for c in ws["A"]]
    if not any(str(v).startswith("Squelettes :") for v in lines if v):
        idx = next(i for i, v in enumerate(lines) if v and str(v).startswith("Personnage :")) + 2
        ws.insert_rows(idx, 3)
        ws.cell(idx, 1, "Squelettes : PV par niveau (repères), boss, archers, anges, titans, gardiens des coffres.")
        ws.cell(idx + 1, 1, "Vagues et temps : décomptes, pauses entre manches, rythme d'apparition, nombre de "
                            "squelettes et niveaux par sphère, défense sans fin, avec un aperçu calculé.")
        ws.cell(idx + 2, 1, "Zones et récolte : bonus de bois / pierre par zone, nuages de l'île.")


def reinject_ext(orig, saved):
    """Remet les <extLst> (listes déroulantes x14) des onglets d'origine dans le fichier enregistré."""
    def sheet_files(z):
        wbx = z.read("xl/workbook.xml").decode()
        rels = z.read("xl/_rels/workbook.xml.rels").decode()
        rid = dict(re.findall(r'<Relationship[^>]*Id="([^"]+)"[^>]*Target="([^"]+)"', rels))
        rid.update({k: v for v, k in re.findall(r'<Relationship[^>]*Target="([^"]+)"[^>]*Id="([^"]+)"', rels)})
        out = {}
        for name, r in re.findall(r'<sheet [^>]*name="([^"]+)"[^>]*r:id="([^"]+)"', wbx):
            t = rid[r].lstrip("/")
            out[name] = t if t.startswith("xl/") else "xl/" + t
        return out
    zo = zipfile.ZipFile(orig)
    so = sheet_files(zo)
    ext = {}
    for name, f in so.items():
        m = re.search(r"<extLst>.*</extLst>", zo.read(f).decode(), re.S)
        if m:
            ext[name] = m.group(0)
    if not ext:
        return
    zs = zipfile.ZipFile(saved)
    ss = sheet_files(zs)
    targets = {ss[n]: x for n, x in ext.items() if n in ss}
    tmp = saved + ".tmp"
    with zipfile.ZipFile(tmp, "w", zipfile.ZIP_DEFLATED) as zout:
        for item in zs.infolist():
            data = zs.read(item.filename)
            if item.filename in targets:
                xml = data.decode()
                xml = re.sub(r"<extLst>.*</extLst>", "", xml, flags=re.S)
                x = targets[item.filename]
                if "xr:" in x and "xmlns:xr=" not in xml.split(">", 2)[1]:
                    xml = xml.replace("<worksheet ", '<worksheet xmlns:xr="http://schemas.microsoft.com/office/'
                                      'spreadsheetml/2014/revision" ', 1)
                xml = xml.replace("</worksheet>", x + "</worksheet>")
                data = xml.encode()
            zout.writestr(item, data)
    zs.close()
    shutil.move(tmp, saved)


if __name__ == "__main__":
    path = sys.argv[1]
    keep = tempfile.mktemp(suffix=".xlsx")
    shutil.copy(path, keep)
    wb = load_workbook(path)
    build(wb)
    wb.save(path)
    reinject_ext(keep, path)
    print("ok", path)
