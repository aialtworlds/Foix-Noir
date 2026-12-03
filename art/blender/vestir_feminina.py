"""Veste a base feminina com o vestido midi (Meshy), dá cor e rigga o vestido.

Uso:  blender -b -P art/blender/vestir_feminina.py -- [pasta_de_fotos]
Precisa antes: art/blender/montar_feminina.py (gera base_feminina.blend) e
               art/blender/vestido_leve.py (gera vestido_leve.glb, 12 mil triângulos).
Saída: assets/personagens/base_feminina_vestido.glb  (+ .blend em 02_personagens/Roupas/)

Passos: ajusta altura (alça no ombro, barra no meio da canela) e largura (nunca mais estreito
que o corpo), empurra para fora o que ainda atravessa a pele, pinta de cetim vinho, copia os
pesos do corpo para o vestido (a saia segue um pouco o quadril, para não rasgar entre as pernas).
"""
import bpy, os, sys, math
import numpy as np
from mathutils import Vector, Matrix

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", ".."))
BASE = os.path.join(RAIZ, "02_personagens", "Tripo_Feminina", "base_feminina.blend")
ROUPA = os.path.join(RAIZ, "02_personagens", "Roupas", "Draped_Midi_Dress")
SAIDA = os.path.join(RAIZ, "assets", "personagens", "base_feminina_vestido.glb")
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
FOTOS = args[0] if args else None

bpy.ops.wm.open_mainfile(filepath=BASE)
rig = bpy.data.objects["Esqueleto"]
corpo = bpy.data.objects["corpo"]
antes = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=os.path.join(ROUPA, "vestido_leve.glb"))
vest = [o for o in bpy.data.objects if o not in antes and o.type == "MESH"][0]
for o in [o for o in bpy.data.objects if o not in antes and o.type != "MESH"]:
    bpy.data.objects.remove(o)
vest.parent = None
bpy.ops.object.select_all(action="DESELECT")
vest.select_set(True)
bpy.context.view_layer.objects.active = vest
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
vest.name = "Vestido"


def pts(o):
    n = len(o.data.vertices)
    a = np.empty(n * 3)
    o.data.vertices.foreach_get("co", a)
    P = a.reshape(n, 3)
    M = np.array(o.matrix_world)
    return P @ M[:3, :3].T + M[:3, 3]


def mover(o, M):
    o.data.transform(M)
    o.data.update()


ossos = rig.data.bones
z_ombro = ossos["mixamorig:LeftArm"].head_local.z
z_virilha = ossos["mixamorig:LeftUpLeg"].head_local.z - 0.05
z_joelho = ossos["mixamorig:LeftLeg"].head_local.z
z_torn = ossos["mixamorig:LeftFoot"].head_local.z

# vértices do corpo que são braço (o maior peso é de um osso de braço/mão): ficam de fora das medidas
B = pts(corpo)
nomes = {g.index: g.name for g in corpo.vertex_groups}
braco = np.zeros(len(B), bool)
for v in corpo.data.vertices:
    if v.groups:
        gmax = max(v.groups, key=lambda g: g.weight)
        n = nomes[gmax.group]
        braco[v.index] = any(k in n for k in ("Arm", "Shoulder", "Hand"))
T = B[~braco]

# 1. altura: topo da alça um pouco acima do ombro, barra no meio da canela
D = pts(vest)
topo, barra = z_ombro + 0.012, (z_joelho + z_torn) / 2
s = (topo - barra) / (D[:, 2].max() - D[:, 2].min())
mover(vest, Matrix.Translation(Vector((0, 0, barra))) @ Matrix.Scale(s, 4) @ Matrix.Translation(Vector((0, 0, -D[:, 2].min()))))

# 2. centro: o vestido fica centrado no tronco na altura da cintura
D = pts(vest)
z_cint = barra + (topo - barra) * 0.62
mb = np.abs(T[:, 2] - z_cint) < 0.02
md = np.abs(D[:, 2] - z_cint) < 0.02
cb = T[mb].mean(axis=0)
desl = Vector((cb[0] - D[md, 0].mean(), (T[mb, 1].max() + T[mb, 1].min()) / 2 - (D[md, 1].max() + D[md, 1].min()) / 2, 0))
mover(vest, Matrix.Translation(desl))

# 3. largura: em cada altura do tronco, o vestido tem de ser pelo menos 3% mais largo que o corpo
D = pts(vest)
kx, ky = 0.0, 0.0
for z in np.arange(z_virilha, z_ombro - 0.05, 0.03):
    mb = np.abs(T[:, 2] - z) < 0.012
    md = np.abs(D[:, 2] - z) < 0.012
    if mb.sum() < 10 or md.sum() < 10:
        continue
    kx = max(kx, 1.03 * np.ptp(T[mb, 0]) / np.ptp(D[md, 0]))
    ky = max(ky, 1.03 * np.ptp(T[mb, 1]) / np.ptp(D[md, 1]))
kx, ky = min(max(kx, 0.8), 1.5), min(max(ky, 0.8), 1.5)
print("largura: x", round(kx, 3), "y", round(ky, 3))
c = Vector((cb[0], (T[:, 1].max() + T[:, 1].min()) / 2, 0))
mover(vest, Matrix.Translation(c) @ Matrix.Diagonal((kx, ky, 1, 1)) @ Matrix.Translation(-c))

# 4. o que ainda atravessa a pele é empurrado para fora (4 mm)
sw = vest.modifiers.new("fora", "SHRINKWRAP")
sw.target = corpo
sw.wrap_method = "NEAREST_SURFACEPOINT"
sw.wrap_mode = "OUTSIDE"
sw.offset = 0.006
bpy.context.view_layer.objects.active = vest
bpy.ops.object.modifier_apply(modifier=sw.name)
sm = vest.modifiers.new("liso", "CORRECTIVE_SMOOTH")
sm.factor = 0.5
sm.iterations = 3
bpy.ops.object.modifier_apply(modifier=sm.name)

# 5. cor: cetim vinho escuro (combina com a luz noir)
m = bpy.data.materials.new("CetimVinho")
m.use_nodes = True
bs = m.node_tree.nodes["Principled BSDF"]
bs.inputs["Base Color"].default_value = (0.20, 0.012, 0.03, 1)
bs.inputs["Roughness"].default_value = 0.58
bs.inputs["Specular IOR Level"].default_value = 0.3
bs.inputs["Sheen Weight"].default_value = 0.35
bs.inputs["Sheen Tint"].default_value = (0.9, 0.5, 0.55, 1)
vest.data.materials.clear()
vest.data.materials.append(m)
for p in vest.data.polygons:
    p.use_smooth = True

# 5b. pele escondida: o pedaço do corpo que fica coberto pelo vestido é apagado nesta versão
# vestida (assim ele não "vaza" pelo tecido quando ela se mexe). Um ponto da pele está coberto
# se uma linha saindo dele, para fora, bate no vestido a menos de 6 cm. A pele da fenda e dos
# braços fica (a linha passa pelo vão ou o braço não está sob o tecido).
# (feito no fim, depois de copiar os pesos do corpo para o vestido)
import bmesh
from mathutils.bvhtree import BVHTree


def esconder_pele():
    dg = bpy.context.evaluated_depsgraph_get()
    bvh = BVHTree.FromObject(vest, dg)
    mw = corpo.matrix_world
    coberto = set()
    for v in corpo.data.vertices:
        if braco[v.index]:
            continue
        p = mw @ v.co
        n = (mw.to_3x3() @ v.normal).normalized()
        hit = bvh.ray_cast(p + n * 0.001, n, 0.06)
        if hit[0] is not None:
            coberto.add(v.index)
    bm = bmesh.new()
    bm.from_mesh(corpo.data)
    bm.verts.ensure_lookup_table()
    apagar = [f for f in bm.faces if all(v.index in coberto for v in f.verts)]
    bmesh.ops.delete(bm, geom=apagar, context="FACES_ONLY")
    bm.to_mesh(corpo.data)
    bm.free()
    corpo.data.update()
    print("pele escondida:", len(apagar), "faces")

# 6. pesos: copiados do corpo (ponto mais perto da pele)
bpy.ops.object.select_all(action="DESELECT")
vest.select_set(True)
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.parent_set(type="ARMATURE_NAME")
dt = vest.modifiers.new("pesos", "DATA_TRANSFER")
dt.object = corpo
dt.use_vert_data = True
dt.data_types_verts = {"VGROUP_WEIGHTS"}
dt.vert_mapping = "POLYINTERP_NEAREST"
dt.layers_vgroup_select_src = "ALL"
dt.layers_vgroup_select_dst = "NAME"
bpy.context.view_layer.objects.active = vest
bpy.ops.object.modifier_move_to_index(modifier="pesos", index=0)
bpy.ops.object.modifier_apply(modifier="pesos")

# a saia abaixo da virilha segue em parte o quadril: com pesos só das pernas, ela rasgaria ao meio
hips = vest.vertex_groups["mixamorig:Hips"]
P = pts(vest)
for v in vest.data.vertices:
    z = P[v.index, 2]
    if z >= z_virilha:
        continue
    f = 0.45 * min(1.0, (z_virilha - z) / 0.25)     # até 45% no quadril, mais perto da barra
    for gr in v.groups:
        gr.weight *= (1 - f)
    hips.add([v.index], f, "ADD")
bpy.ops.object.select_all(action="DESELECT")
vest.select_set(True)
bpy.context.view_layer.objects.active = vest
bpy.ops.object.mode_set(mode="WEIGHT_PAINT")
bpy.ops.object.vertex_group_smooth(group_select_mode="ALL", factor=0.5, repeat=4)
bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
bpy.ops.object.vertex_group_normalize_all(lock_active=False)
bpy.ops.object.mode_set(mode="OBJECT")
print("pesos do vestido: sem osso", sum(1 for v in vest.data.vertices if not v.groups), "de", len(vest.data.vertices))

esconder_pele()

# 7. salvar
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROUPA, "base_feminina_vestido.blend"))
bpy.ops.export_scene.gltf(filepath=SAIDA, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=88,
                          export_skins=True, export_animations=False, export_lights=False, export_cameras=False)
print("OK", SAIDA, "MB", round(os.path.getsize(SAIDA) / 1e6, 2))

# 8. fotos: em pé, andando, sentada
if FOTOS:
    os.makedirs(FOTOS, exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 16
    sc.render.resolution_x, sc.render.resolution_y = 420, 640
    for o in [o for o in bpy.data.objects if o.type in ("LIGHT", "CAMERA")]:
        bpy.data.objects.remove(o)
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.color = (0.3, 0.3, 0.33)
    for rot, e in (((55, 0, 30), 3.0), ((60, 0, 210), 1.2)):
        sl = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
        sl.data.energy = e
        sl.rotation_euler = tuple(math.radians(x) for x in rot)
        sc.collection.objects.link(sl)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam

    def foto(nome, ang, dist=3.4, z=0.95, foco=Vector((0, 0, 0.86))):
        a = math.radians(ang)
        cam.location = foco + Vector((math.sin(a) * dist, -math.cos(a) * dist, z - foco.z))
        cam.rotation_euler = (foco - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(FOTOS, nome + ".png")
        bpy.ops.render.render(write_still=True)

    foto("vestida_frente", 0)
    foto("vestida_34", 35)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    pb = rig.pose.bones

    def girar(nome, x=0, y=0, z=0):
        b = pb["mixamorig:" + nome]
        b.rotation_mode = "XYZ"
        b.rotation_euler = (math.radians(x), math.radians(y), math.radians(z))

    # passo de caminhada
    girar("LeftUpLeg", -30)
    girar("LeftLeg", 15)
    girar("RightUpLeg", 20)
    girar("RightLeg", 25)
    girar("LeftArm", 20)
    girar("RightArm", -20)
    bpy.ops.object.mode_set(mode="OBJECT")
    foto("vestida_andando", 70)
    bpy.ops.object.mode_set(mode="POSE")
    for L in ("Left", "Right"):
        girar(L + "UpLeg", -85)
        girar(L + "Leg", 90)
    girar("LeftArm")
    girar("RightArm")
    bpy.ops.object.mode_set(mode="OBJECT")
    foto("vestida_sentada", 55, dist=2.6, z=0.8, foco=Vector((0, 0, 0.6)))
