"""Prépare un décor Meshy du monde ouvert (colonne, arche, menhir, tour, tente, lutrin...) :
pied posé en z = 0 et centré, mis à la hauteur voulue, textures réduites, et texture d'émission
tirée des runes turquoise de la texture (elles brillent doucement dans le jeu).
Usage : python3 finalize_prop.py <entrée.glb> <sortie.glb> <hauteur_m> [taille_texture] [force_émission] [rune|rouge|orange|fleur]
(« rouge » : parties rouges vives (sphère corrompue) ; « orange » : veines de minerai ;
« fleur » : parties claires roses / dorées, qui brillent de leur propre couleur.)
Puis : python3 tools/clean_glb_jpeg.py <sortie.glb>  (Godot 4.7 refuse certains en-têtes JPEG)."""
import sys
import bpy
import numpy as np
from mathutils import Vector
from PIL import Image, ImageFilter

src, out, height = sys.argv[1], sys.argv[2], float(sys.argv[3])
tex = int(sys.argv[4]) if len(sys.argv) > 4 else 1024
glow = float(sys.argv[5]) if len(sys.argv) > 5 else 1.6
mode = sys.argv[6] if len(sys.argv) > 6 else "rune"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
pts = [v.co for o in meshes for v in o.data.vertices]
mn = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
mx = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
k = height / (mx.z - mn.z)
for o in meshes:
    for v in o.data.vertices:
        v.co = Vector(((v.co.x - (mn.x + mx.x) / 2) * k, (v.co.y - (mn.y + mx.y) / 2) * k, (v.co.z - mn.z) * k))
print("taille", tuple(round((mx[i] - mn[i]) * k, 2) for i in range(3)))
for o in meshes:
    for mat in o.data.materials:
        nt = mat.node_tree
        bsdf = [n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"][0]
        bsdf.inputs["Roughness"].default_value = 0.9
        if "Metallic" in bsdf.inputs and not bsdf.inputs["Metallic"].links:
            bsdf.inputs["Metallic"].default_value = 0.0
        links = bsdf.inputs["Base Color"].links
        if not links:
            continue
        img = links[0].from_node.image
        if img.size[0] > tex:
            img.scale(tex, tex)
        w, h = img.size
        px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[..., :3]
        r, g, b = px[..., 0], px[..., 1], px[..., 2]
        mxc = px.max(-1)
        sat = (mxc - px.min(-1)) / (mxc + 1e-5)
        # runes turquoise : vert et bleu nettement au-dessus du rouge, saturées et claires
        if mode == "rouge":
            rune = ((r > g * 1.8 + 0.1) & (r > b * 1.3 + 0.05) & (sat > 0.5) & (r > 0.4)).astype(np.float32)
        elif mode == "orange":
            rune = ((r > g * 1.25 + 0.05) & (g > b * 1.3) & (sat > 0.5) & (r > 0.6)).astype(np.float32)
        elif mode == "fleur":
            rune = ((mxc > 0.6) & (r >= g * 0.95) & (r > b * 1.05) & (sat > 0.2)).astype(np.float32)
        else:
            rune = ((g > r * 1.5 + 0.08) & (b > r * 1.4 + 0.08) & (sat > 0.45) & (mxc > 0.35)).astype(np.float32)
        m = Image.fromarray((rune * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))
        rune = np.asarray(m).astype(np.float32) / 255
        share = float((rune > 0.3).mean())
        if share > 0.0005:
            em = np.zeros((h, w, 4), np.float32)
            col = {"rouge": (1.0, 0.12, 0.1), "orange": (1.0, 0.5, 0.12)}.get(mode, (0.25, 0.92, 0.86))
            if mode == "fleur":   # les fleurs brillent de leur propre couleur
                for c in range(3):
                    em[..., c] = rune * px[..., c]
            else:
                em[..., 0] = rune * col[0]
                em[..., 1] = rune * col[1]
                em[..., 2] = rune * col[2]
            em[..., 3] = 1.0
            ei = bpy.data.images.new(mat.name + "_emission", w, h)
            ei.pixels[:] = em.ravel()
            ei.pack()
            tn = nt.nodes.new("ShaderNodeTexImage")
            tn.image = ei
            nt.links.new(tn.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = glow
        print("runes :", round(share * 100, 2), "% de la texture")
        for n in nt.nodes:
            if n.type == "TEX_IMAGE" and n.image and n.image.size[0] > tex:
                n.image.scale(tex, tex)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_image_format="JPEG", export_image_quality=88)
print("ok", out)
# Godot 4.7 refuse les JPEG de Blender avec balises de métadonnées (modèles tout blancs) : on les retire
# de tout le dossier assets après chaque export.
import subprocess as _sp, os as _os
_here = _os.path.dirname(_os.path.abspath(__file__))
_sp.run(["python3", _os.path.join(_here, "..", "clean_glb_jpeg.py"), _os.path.join(_here, "..", "..", "assets")])
