"""Squelette automatique pour un petit quadrupède Meshy (faon...) : un os de corps, quatre pattes
(épaule / hanche -> sabot) et un cou, avec poids calculés à partir de la position des sommets.
Le modèle est d'abord mis à la hauteur voulue, pieds en z = 0, tête vers +Y (= -Z dans Godot,
c'est-à-dire « vers l'avant »).
Usage : python3 rig_quadruped.py <entrée.glb> <sortie.glb> <hauteur_m> [taille_texture] [yaw_deg]
  yaw_deg : rotation supplémentaire autour de Z si la détection de l'avant se trompe.
Os créés : body, leg_fl, leg_fr, leg_bl, leg_br, neck (lus par scripts/creature_fawn.gd)."""
import sys
import math
import bpy
import numpy as np
from mathutils import Vector, Matrix

src, out, height = sys.argv[1], sys.argv[2], float(sys.argv[3])
tex = int(sys.argv[4]) if len(sys.argv) > 4 else 1024
extra_yaw = float(sys.argv[5]) if len(sys.argv) > 5 else 0.0
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.data.objects if o.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1:
    bpy.ops.object.join()
obj = bpy.context.view_layer.objects.active
for o in list(bpy.data.objects):
    if o != obj and o.type != "MESH":
        bpy.data.objects.remove(o)
obj.parent = None
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = obj.data
co = np.array([v.co[:] for v in me.vertices])

# --- orientation : axe du corps = plus grande dimension horizontale ; la tête est du côté
#     où se trouvent les sommets les plus hauts (tête + oreilles + bois)
ext = co.max(0) - co.min(0)
axis = 0 if ext[0] >= ext[1] else 1
zt = np.percentile(co[:, 2], 90)
top = co[co[:, 2] >= zt]
mid = (co[:, axis].max() + co[:, axis].min()) / 2
sign = 1.0 if top[:, axis].mean() > mid else -1.0
# rotation pour amener la tête vers +Y
if axis == 0:
    yaw = -90.0 if sign > 0 else 90.0
else:
    yaw = 0.0 if sign > 0 else 180.0
yaw += extra_yaw
R = Matrix.Rotation(math.radians(yaw), 4, "Z")
me.transform(R)
co = np.array([v.co[:] for v in me.vertices])
mn, mx = co.min(0), co.max(0)
k = height / (mx[2] - mn[2])
co = (co - np.array([(mn[0] + mx[0]) / 2, (mn[1] + mx[1]) / 2, mn[2]])) * k
for v, c in zip(me.vertices, co):
    v.co = Vector(c)
mn, mx = co.min(0), co.max(0)
H = mx[2]
print("taille", np.round(mx - mn, 2), "yaw", yaw)

# --- pattes : sommets bas (sous ~42 % de la hauteur), répartis en 4 quadrants
leg_top = 0.42 * H
low = co[:, 2] < leg_top
cy = np.median(co[low, 1])
cx = np.median(co[low, 0])
quads = {"leg_fl": (co[:, 1] > cy) & (co[:, 0] < cx), "leg_fr": (co[:, 1] > cy) & (co[:, 0] >= cx),
         "leg_bl": (co[:, 1] <= cy) & (co[:, 0] < cx), "leg_br": (co[:, 1] <= cy) & (co[:, 0] >= cx)}
hips = {}
for n, q in quads.items():
    sel = co[low & q]
    hips[n] = Vector((float(np.median(sel[:, 0])), float(np.median(sel[:, 1])), leg_top + 0.05 * H))
front_y = max(hips["leg_fl"].y, hips["leg_fr"].y)
neck_base = Vector((0.0, front_y + 0.02 * H, 0.62 * H))
head_top = co[co[:, 1] > front_y]
head = Vector((0.0, float(head_top[:, 1].max()) * 0.85, float(np.percentile(head_top[:, 2], 80)) if len(head_top) else H))

# --- armature
arm = bpy.data.armatures.new("rig")
ao = bpy.data.objects.new("rig", arm)
bpy.context.scene.collection.objects.link(ao)
bpy.context.view_layer.objects.active = ao
bpy.ops.object.mode_set(mode="EDIT")
body = arm.edit_bones.new("body")
body.head = Vector((0, float(np.median(co[low, 1])) - 0.2 * H, 0.55 * H))
body.tail = Vector((0, front_y, 0.55 * H))
for n, hp in hips.items():
    b = arm.edit_bones.new(n)
    b.head = hp
    b.tail = Vector((hp.x, hp.y, 0.0))
    b.parent = body
nb = arm.edit_bones.new("neck")
nb.head = neck_base
nb.tail = head
nb.parent = body
bpy.ops.object.mode_set(mode="OBJECT")

# --- poids
groups = {n: obj.vertex_groups.new(name=n) for n in ["body", "leg_fl", "leg_fr", "leg_bl", "leg_br", "neck"]}
for i, c in enumerate(co):
    z = c[2]
    w_leg = float(np.clip((leg_top + 0.06 * H - z) / (0.12 * H), 0.0, 1.0))
    if w_leg > 0.0:
        best = min(hips, key=lambda n: (hips[n].x - c[0]) ** 2 + (hips[n].y - c[1]) ** 2)
        groups[best].add([i], w_leg, "REPLACE")
    w_neck = float(np.clip((c[1] - (front_y - 0.02 * H)) / (0.1 * H), 0.0, 1.0)) * float(np.clip((z - 0.5 * H) / (0.1 * H), 0.0, 1.0))
    # tête, oreilles et bois (tout ce qui est haut) suivent entièrement le cou
    w_neck = max(w_neck, float(np.clip((z - 0.7 * H) / (0.06 * H), 0.0, 1.0)))
    if w_neck > 0.0:
        groups["neck"].add([i], w_neck, "REPLACE")
    rest = max(0.0, 1.0 - w_leg - w_neck)
    if rest > 0.0:
        groups["body"].add([i], rest, "REPLACE")
obj.parent = ao
mod = obj.modifiers.new("arm", "ARMATURE")
mod.object = ao

# --- matériaux : mats, textures réduites
for mat in me.materials:
    nt = mat.node_tree
    for n in nt.nodes:
        if n.type == "BSDF_PRINCIPLED":
            n.inputs["Roughness"].default_value = 0.9
            if not n.inputs["Metallic"].links:
                n.inputs["Metallic"].default_value = 0.0
        if n.type == "TEX_IMAGE" and n.image and n.image.size[0] > tex:
            n.image.scale(tex, tex)
    # parties turquoise (champignons, runes) : texture d'émission
    bsdf = [n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"][0]
    if bsdf.inputs["Base Color"].links:
        img = bsdf.inputs["Base Color"].links[0].from_node.image
        w, h = img.size
        px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[..., :3]
        r, g, b = px[..., 0], px[..., 1], px[..., 2]
        mxc = px.max(-1)
        sat = (mxc - px.min(-1)) / (mxc + 1e-5)
        glow = ((g > r * 1.5 + 0.08) & (b > r * 1.3 + 0.05) & (sat > 0.4) & (mxc > 0.3)).astype(np.float32)
        if glow.mean() > 0.0005:
            em = np.zeros((h, w, 4), np.float32)
            em[..., 0] = glow * 0.25
            em[..., 1] = glow * 0.95
            em[..., 2] = glow * 0.85
            em[..., 3] = 1.0
            ei = bpy.data.images.new(mat.name + "_emission", w, h)
            ei.pixels[:] = em.ravel()
            ei.pack()
            tn = nt.nodes.new("ShaderNodeTexImage")
            tn.image = ei
            nt.links.new(tn.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = 1.4
        print("lueur :", round(float(glow.mean()) * 100, 2), "%")
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_image_format="JPEG",
                          export_image_quality=88, export_skins=True, export_animations=False)
print("ok", out, "hanches", {n: tuple(round(x, 2) for x in v) for n, v in hips.items()}, "tête", tuple(round(x, 2) for x in head))
