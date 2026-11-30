"""Monte la cinématique d'intro à partir des clips (OpenArt / Kling) et l'exporte en Ogg Theora
pour Godot.
Usage : python3 assemble_intro.py <dossier_clips> <sortie.ogv>
Le dossier contient les clips nommés comme dans ORDER (mp4). Chaque raccord est un fondu
enchaîné court ; après « foret_flash » on passe par un blanc complet (l'éclair) avant le réveil."""
import json
import subprocess
import sys

src, out = sys.argv[1], sys.argv[2]
# (nom du clip, transition vers le suivant : "fade" = fondu enchaîné, "white" = éclair blanc)
ORDER = [("01_village", "fade"), ("02_culte", "fade"), ("03_pere_fils", "fade"), ("04_crepuscule", "fade"),
         ("05_toucher", "white"), ("06_foret_rouge", "fade"), ("07_volcan", "fade"), ("08_ciel", "fade"),
         ("09_foret_flash", "white"), ("10_reveil", "fade"), ("11_pistolet", None)]
XF = 0.6          # durée d'un fondu enchaîné
WHITE = 1.2       # durée d'un passage par le blanc
W, H, FPS = 1280, 720, 24


def dur(path):
    o = subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "json", path])
    return float(json.loads(o)["format"]["duration"])


inputs, vf, af = [], [], []
for i, (name, _) in enumerate(ORDER):
    inputs += ["-i", f"{src}/{name}.mp4"]
    vf.append(f"[{i}:v]scale={W}:{H}:force_original_aspect_ratio=increase,crop={W}:{H},fps={FPS},format=yuv420p,setsar=1[v{i}]")
    af.append(f"[{i}:a]aresample=44100,aformat=channel_layouts=stereo[a{i}]")
durs = [dur(f"{src}/{n}.mp4") for n, _ in ORDER]

# chaîne xfade : offset = longueur cumulée du montage - durée de la transition
cur_v, cur_a, length = "v0", "a0", durs[0]
for i in range(1, len(ORDER)):
    kind = ORDER[i - 1][1]
    d = WHITE if kind == "white" else XF
    trans = "fadewhite" if kind == "white" else "fade"
    off = length - d
    vf.append(f"[{cur_v}][v{i}]xfade=transition={trans}:duration={d}:offset={off:.3f}[x{i}]")
    af.append(f"[{cur_a}][a{i}]acrossfade=d={d}[y{i}]")
    cur_v, cur_a = f"x{i}", f"y{i}"
    length = length + durs[i] - d
# fondu au noir final (1 s)
vf.append(f"[{cur_v}]fade=t=out:st={length - 1.0:.3f}:d=1.0[vout]")
af.append(f"[{cur_a}]afade=t=out:st={length - 1.0:.3f}:d=1.0[aout]")

cmd = ["ffmpeg", "-y", "-v", "error", *inputs, "-filter_complex", ";".join(vf + af), "-map", "[vout]", "-map", "[aout]",
       "-c:v", "libtheora", "-q:v", "8", "-c:a", "libvorbis", "-q:a", "5", out]
subprocess.check_call(cmd)
# heures de début de chaque plan dans le montage (pour caler les sous-titres)
t, starts = 0.0, []
for i, (n, k) in enumerate(ORDER):
    starts.append((n, round(t, 2)))
    d = (WHITE if k == "white" else XF) if k else 0
    t += durs[i] - d
print(json.dumps({"length": round(length, 2), "starts": starts}))
