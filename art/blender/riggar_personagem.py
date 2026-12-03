"""Rigga um personagem humano de peça única, em T-pose (gerado na Tripo/Meshy).

Uso:
    blender -b -P art/blender/riggar_personagem.py -- <entrada.glb|.fbx> <saida.glb> [altura_m] [pasta_fotos]

O que faz:
  1. importa, junta as peças, solda vértices repetidos, põe na altura pedida com os pés no chão;
  2. acha as juntas medindo o formato: ponta dos dedos, punho, ombro (onde o braço encontra o
     tronco), cotovelo, joelho, tornozelo (parte mais fina da perna), quadril, pescoço e cabeça;
  3. acha os dedos (4 grupos na frente-trás da mão + polegar) quando a malha tem dedos separados;
  4. cria um esqueleto com os nomes do Mixamo (mixamorig:Hips, LeftArm, LeftHandIndex1...);
  5. pesa a pele nos ossos (pesos automáticos; se falharem, calcula numa cópia "fechada" da malha
     e copia os pesos), suaviza e limita a 4 ossos por vértice;
  6. exporta .glb (e .blend ao lado da entrada, para editar) e tira fotos de conferência.
Convenção: Z para cima, o personagem olha para -Y, o lado esquerdo dele é +X.
"""
import bpy, os, sys, math
import numpy as np
from mathutils import Vector, Matrix

a = sys.argv[sys.argv.index("--") + 1:]
ENT, SAI = a[0], a[1]
ALTURA = float(a[2]) if len(a) > 2 else 1.70
FOTOS = a[3] if len(a) > 3 else None

bpy.ops.wm.read_factory_settings(use_empty=True)
if ENT.lower().endswith(".fbx"):
    bpy.ops.import_scene.fbx(filepath=ENT)
else:
    bpy.ops.import_scene.gltf(filepath=ENT)
ms = [o for o in bpy.data.objects if o.type == "MESH"]
for o in [o for o in bpy.data.objects if o.type != "MESH"]:
    bpy.data.objects.remove(o)
bpy.ops.object.select_all(action="DESELECT")
for o in ms:
    o.parent = None
    o.select_set(True)
bpy.context.view_layer.objects.active = ms[0]
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
if len(ms) > 1:
    bpy.ops.object.join()
corpo = bpy.context.view_layer.objects.active
corpo.name = os.path.splitext(os.path.basename(SAI))[0]
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.remove_doubles(threshold=1e-5)
bpy.ops.object.mode_set(mode="OBJECT")


def pts(o):
    n = len(o.data.vertices)
    x = np.empty(n * 3)
    o.data.vertices.foreach_get("co", x)
    return x.reshape(n, 3)


P = pts(corpo)
k = ALTURA / np.ptp(P[:, 2])
c = np.array([(P[:, 0].min() + P[:, 0].max()) / 2, (P[:, 1].min() + P[:, 1].max()) / 2, P[:, 2].min()])
corpo.data.transform(Matrix.Scale(k, 4) @ Matrix.Translation(Vector(-c)))
corpo.data.update()
for p in corpo.data.polygons:
    p.use_smooth = True
P = pts(corpo)
H = ALTURA
XMAX = np.abs(P[:, 0]).max()
print("altura", H, "envergadura", round(2 * XMAX, 3), "vertices", len(P))


def fatia_x(x0, x1, lado):
    m = (lado * P[:, 0] > x0) & (lado * P[:, 0] < x1)
    return P[m]


def fatia_z(z, faixa, extra=None):
    m = np.abs(P[:, 2] - z) < faixa
    if extra is not None:
        m &= extra
    return P[m]


# ------------------------------------------------------------------ braços (T-pose: ao longo de X)
juntas = {}
for lado in (1, -1):
    ponta = XMAX
    # do fim da mão para dentro: enquanto a fatia em X for "baixa" (só braço), ainda é braço
    perfil = []
    for x in np.arange(ponta - 0.005, 0.0, -0.01):
        Q = fatia_x(x - 0.005, x + 0.005, lado)
        if len(Q) < 3:
            continue
        perfil.append((x, np.ptp(Q[:, 2]), Q[:, 1].mean(), Q[:, 2].mean()))
    # ombro: primeiro x (vindo de fora) em que a altura da fatia passa de 0,2 H (encontrou o tronco)
    x_tronco = next(x for x, hz, y, z in perfil if hz > 0.2 * H)
    braco = [(x, y, z) for x, hz, y, z in perfil if x > x_tronco + 0.01]
    z_braco = np.median([z for x, y, z in braco])

    def no_braco(x):
        Q = fatia_x(x - 0.008, x + 0.008, lado)
        Q = Q[np.abs(Q[:, 2] - z_braco) < 0.08]
        return Vector(Q.mean(axis=0))

    # a junta do ombro fica um pouco DENTRO do tronco (acima da axila), não no braço:
    # longe demais, o ombro incha e deforma quando o braço desce
    ombro = no_braco(x_tronco + 0.01)
    ombro.x -= lado * 0.025
    comp_mao = 0.108 * H
    punho = no_braco(ponta - comp_mao)
    cot = no_braco(abs(ombro.x + punho.x) / 2)
    cot.y += 0.012                    # o cotovelo fica um pouco para trás
    juntas[lado] = dict(ombro=ombro, cotovelo=cot, punho=punho, ponta=ponta, x_tronco=x_tronco, z_braco=z_braco)
    print("braco", lado, "ombro", tuple(round(v, 3) for v in ombro), "punho", tuple(round(v, 3) for v in punho))

# ------------------------------------------------------------------ pernas
z_quadril = 0.505 * H
for lado in (1, -1):
    ld = np.sign(P[:, 0]) == lado
    # tornozelo: a parte mais fina da perna entre 2% e 12% da altura
    melhor = None
    for z in np.arange(0.02 * H, 0.12 * H, 0.005):
        Q = fatia_z(z, 0.004, ld & (np.abs(P[:, 0]) < 0.25 * H))
        if len(Q) < 6:
            continue
        w = np.ptp(Q[:, 0]) + np.ptp(Q[:, 1])
        if melhor is None or w < melhor[0]:
            melhor = (w, z, Q.mean(axis=0))
    tor = Vector(melhor[2])
    tor.y += 0.01
    z_joelho = tor.z + (z_quadril - tor.z) * 0.47
    jo = Vector(fatia_z(z_joelho, 0.01, ld & (np.abs(P[:, 0]) < 0.25 * H)).mean(axis=0))
    jo.y -= 0.01                      # joelho um pouco para a frente (-Y)
    pe = P[ld & (P[:, 2] < tor.z)]
    frente = Vector(pe[pe[:, 1] < pe[:, 1].min() + 0.01].mean(axis=0))
    up = Vector((lado * max(abs(jo.x), 0.05 * H), jo.y + 0.01, z_quadril))
    juntas[lado].update(upleg=up, joelho=jo, tornozelo=tor, frente=frente)
    print("perna", lado, "joelho", tuple(round(v, 3) for v in jo), "tornozelo", tuple(round(v, 3) for v in tor))

# ------------------------------------------------------------------ tronco e cabeça
z_ombro = (juntas[1]["ombro"].z + juntas[-1]["ombro"].z) / 2
centro = fatia_z(0.6 * H, 0.02, np.abs(P[:, 0]) < 0.12 * H)
y_tronco = (centro[:, 1].max() + centro[:, 1].min()) / 2
# pescoço: a fatia mais estreita (em X) entre o ombro e 92% da altura
melhor = None
for z in np.arange(z_ombro, 0.93 * H, 0.004):
    Q = fatia_z(z, 0.003, np.abs(P[:, 0]) < 0.12 * H)
    if len(Q) < 6:
        continue
    if melhor is None or np.ptp(Q[:, 0]) < melhor[0]:
        melhor = (np.ptp(Q[:, 0]), z, Q[:, 1].mean())
z_pesc, y_pesc = melhor[1], melhor[2]
print("pescoco z", round(z_pesc, 3), "ombro z", round(z_ombro, 3))


# ------------------------------------------------------------------ dedos (se a malha tiver dedos separados)
def achar_dedos(lado):
    j = juntas[lado]
    ponta = j["ponta"]
    F = fatia_x(ponta - 0.045 * H, ponta, lado)
    F = F[np.abs(F[:, 2] - j["punho"].z) < 0.06]
    if len(F) < 40:
        return None
    ys = F[:, 1]
    cs = np.quantile(ys, [0.125, 0.375, 0.625, 0.875])
    for _ in range(25):
        g = np.argmin(np.abs(ys[:, None] - cs[None, :]), axis=1)
        if any((g == i).sum() == 0 for i in range(4)):
            return None
        cs = np.array([ys[g == i].mean() for i in range(4)])
    if np.min(np.diff(np.sort(cs))) < 0.006:
        print("dedos", lado, "grudados: sem ossos de dedo")
        return None
    ordem = np.argsort(cs)              # -Y é a frente: o indicador é o mais à frente (o polegar também)
    res = {}
    for nome, i in zip(("Index", "Middle", "Ring", "Pinky"), ordem):
        G = F[g == i]
        tip = G[np.argsort(-lado * G[:, 0])[:5]].mean(axis=0)      # os 5 pontos mais na ponta
        base = G[np.argsort(lado * G[:, 0])[:5]].mean(axis=0)
        base = base - np.array([lado * 0.012, 0, 0])   # a junta da base fica dentro da palma
        res[nome] = [Vector(base), Vector(base + (tip - base) * 0.45), Vector(base + (tip - base) * 0.75), Vector(tip)]
    # polegar: o que fica à frente do indicador, entre o punho e os nós dos dedos
    x0, x1 = lado * j["punho"].x, ponta - 0.045 * H
    T = fatia_x(x0, x1 + 0.03, lado)
    T = T[(T[:, 1] < cs[ordem[0]] - 0.012) & (np.abs(T[:, 2] - j["punho"].z) < 0.06)]
    if len(T) > 10:
        tip = T[np.argsort(T[:, 1])[:5]].mean(axis=0)
        raiz = np.array(j["punho"]) + np.array([lado * 0.02, -0.01, -0.005])
        res["Thumb"] = [Vector(raiz), Vector(raiz + (tip - raiz) * 0.4), Vector(raiz + (tip - raiz) * 0.7), Vector(tip)]
    print("dedos", lado, sorted(res))
    return res


dedos = {lado: achar_dedos(lado) for lado in (1, -1)}

# ------------------------------------------------------------------ esqueleto
arm = bpy.data.armatures.new("Esqueleto")
rig = bpy.data.objects.new("Esqueleto", arm)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
EB = arm.edit_bones


def osso(nome, h, t, pai=None):
    b = EB.new("mixamorig:" + nome)
    b.head, b.tail = Vector(h), Vector(t)
    if pai:
        b.parent = EB["mixamorig:" + pai]
        b.use_connect = (b.parent.tail - b.head).length < 1e-4
    return b


quadril = Vector((0, y_tronco, z_quadril + 0.03 * H))
peito = Vector((0, y_tronco, z_ombro - 0.07 * H))
base_pesc = Vector((0, y_pesc, z_ombro + 0.01 * H))
osso("Hips", quadril, quadril + Vector((0, 0, 0.06 * H)))
osso("Spine", quadril + Vector((0, 0, 0.06 * H)), quadril.lerp(peito, 0.6), "Hips")
osso("Spine1", quadril.lerp(peito, 0.6), peito, "Spine")
osso("Spine2", peito, base_pesc, "Spine1")
osso("Neck", base_pesc, Vector((0, y_pesc, z_pesc + 0.01 * H)), "Spine2")
osso("Head", Vector((0, y_pesc, z_pesc + 0.01 * H)), Vector((0, y_pesc, z_pesc + 0.1 * H)), "Neck")
osso("HeadTop_End", Vector((0, y_pesc, z_pesc + 0.1 * H)), Vector((0, y_pesc, H)), "Head")
for lado, L in ((1, "Left"), (-1, "Right")):
    j = juntas[lado]
    clav = Vector((lado * 0.025 * H, y_tronco - 0.01, z_ombro - 0.005))
    osso(L + "Shoulder", clav, j["ombro"], "Spine2")
    osso(L + "Arm", j["ombro"], j["cotovelo"], L + "Shoulder")
    osso(L + "ForeArm", j["cotovelo"], j["punho"], L + "Arm")
    dd = dedos[lado]
    fim_mao = dd["Middle"][0] if dd else j["punho"] + Vector((lado * 0.05 * H, 0, 0))
    osso(L + "Hand", j["punho"], fim_mao, L + "ForeArm")
    if dd:
        for nome, js in dd.items():
            osso(L + "Hand" + nome + "1", js[0], js[1], L + "Hand")
            osso(L + "Hand" + nome + "2", js[1], js[2], L + "Hand" + nome + "1")
            osso(L + "Hand" + nome + "3", js[2], js[3], L + "Hand" + nome + "2")
    osso(L + "UpLeg", j["upleg"], j["joelho"], "Hips")
    osso(L + "Leg", j["joelho"], j["tornozelo"], L + "UpLeg")
    t = j["tornozelo"]
    f = j["frente"]
    bola = Vector((t.x + (f.x - t.x) * 0.7, t.y + (f.y - t.y) * 0.7, max(0.015, f.z)))
    osso(L + "Foot", t, bola, L + "Leg")
    osso(L + "ToeBase", bola, f, L + "Foot")
bpy.ops.object.mode_set(mode="OBJECT")
print("ossos", len(arm.bones))

# ------------------------------------------------------------------ pesos
bpy.ops.object.select_all(action="DESELECT")
corpo.select_set(True)
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
vazios = sum(1 for v in corpo.data.vertices if not v.groups)
print("pesos automaticos: sem osso", vazios, "de", len(corpo.data.vertices))
if vazios > 0.02 * len(corpo.data.vertices):
    # a malha tem buracos/pedaços soltos: calcula os pesos numa cópia "fechada" e copia de volta
    print("usando copia fechada (voxel) para os pesos")
    for g in list(corpo.vertex_groups):
        corpo.vertex_groups.remove(g)
    bpy.ops.object.select_all(action="DESELECT")
    corpo.select_set(True)
    bpy.context.view_layer.objects.active = corpo
    bpy.ops.object.duplicate()
    copia = bpy.context.object
    copia.modifiers.clear()
    copia.parent = None
    r = copia.modifiers.new("fecha", "REMESH")
    r.mode = "VOXEL"
    r.voxel_size = 0.008
    bpy.ops.object.modifier_apply(modifier=r.name)
    bpy.ops.object.select_all(action="DESELECT")
    copia.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    dt = corpo.modifiers.new("pesos", "DATA_TRANSFER")
    dt.object = copia
    dt.use_vert_data = True
    dt.data_types_verts = {"VGROUP_WEIGHTS"}
    dt.vert_mapping = "POLYINTERP_NEAREST"
    dt.layers_vgroup_select_src = "ALL"
    dt.layers_vgroup_select_dst = "NAME"
    bpy.context.view_layer.objects.active = corpo
    bpy.ops.object.datalayout_transfer(modifier="pesos")
    bpy.ops.object.modifier_move_to_index(modifier="pesos", index=0)
    bpy.ops.object.modifier_apply(modifier="pesos")
    bpy.data.objects.remove(copia)
    print("depois da copia: sem osso", sum(1 for v in corpo.data.vertices if not v.groups))
bpy.ops.object.select_all(action="DESELECT")
corpo.select_set(True)
bpy.context.view_layer.objects.active = corpo
bpy.ops.object.mode_set(mode="WEIGHT_PAINT")
bpy.ops.object.vertex_group_smooth(group_select_mode="ALL", factor=0.5, repeat=3)
bpy.ops.object.mode_set(mode="OBJECT")


def pesar(v, pesos):
    """Troca todos os pesos de um vértice pelos dados ({osso: peso})."""
    for g in list(v.groups):
        corpo.vertex_groups[g.group].remove([v.index])
    for nome, w in pesos.items():
        if w > 0:
            corpo.vertex_groups["mixamorig:" + nome].add([v.index], w, "REPLACE")


# Cabeça e cabelo inteiros no osso Head: senão, ao virar a cabeça, parte do rosto fica presa ao
# pescoço e a cara entorta. Só uma faixa curta do pescoço mistura Neck e Head.
z_head = rig.data.bones["mixamorig:Head"].head_local.z
r_pesc = np.median(np.abs(fatia_z(z_pesc, 0.004, np.abs(P[:, 0]) < 0.12 * H)[:, 0]))
for v in corpo.data.vertices:
    x, y, z = P[v.index]
    dist = math.hypot(x, y - y_pesc)
    if z > z_head + 0.02 and dist < 0.16 * H * 0.75:
        pesar(v, {"Head": 1.0})
    elif z > z_head - 0.03 and dist < r_pesc + 0.012:
        t = (z - (z_head - 0.03)) / 0.05
        pesar(v, {"Head": t, "Neck": 1 - t})
    elif z > z_head - 0.03 and dist > r_pesc + 0.02 and dist < 0.1 * H and abs(x) < 0.09 * H:
        pesar(v, {"Head": 1.0})      # pontas do cabelo caindo ao lado do pescoço

# Saia: se há tecido entre as pernas (vértices perto de x = 0 abaixo do quadril), a saia segue
# em parte o quadril, mais perto da barra; só com pesos das coxas ela rasgaria ao meio no passo.
z_barra = None
for z in np.arange(0.2 * H, z_quadril, 0.005):
    if ((np.abs(P[:, 0]) < 0.01) & (np.abs(P[:, 2] - z) < 0.004)).sum() > 2:
        z_barra = z
        break
if z_barra is not None and z_barra < z_quadril - 0.05:
    print("saia: barra em z", round(z_barra, 3))
    hips = corpo.vertex_groups["mixamorig:Hips"]
    for v in corpo.data.vertices:
        z = P[v.index, 2]
        if z_barra - 0.01 < z < z_quadril:
            f = 0.4 * min(1.0, (z_quadril - z) / (z_quadril - z_barra))
            for g in v.groups:
                g.weight *= (1 - f)
            hips.add([v.index], f, "ADD")

bpy.ops.object.mode_set(mode="WEIGHT_PAINT")
bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
bpy.ops.object.vertex_group_normalize_all(lock_active=False)
bpy.ops.object.mode_set(mode="OBJECT")

# ------------------------------------------------------------------ salvar
os.makedirs(os.path.dirname(SAI), exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.splitext(ENT)[0] + "_rig.blend")
bpy.ops.export_scene.gltf(filepath=SAI, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=90,
                          export_skins=True, export_animations=False, export_lights=False, export_cameras=False)
corpo.data.calc_loop_triangles()
print("OK", SAI, "triangulos", len(corpo.data.loop_triangles), "MB", round(os.path.getsize(SAI) / 1e6, 2))

# ------------------------------------------------------------------ fotos
if FOTOS:
    os.makedirs(FOTOS, exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 16
    sc.render.resolution_x, sc.render.resolution_y = 420, 640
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

    def foto(nome, ang, dist=3.6, z=1.0, foco=Vector((0, 0, 0.88))):
        r = math.radians(ang)
        cam.location = foco + Vector((math.sin(r) * dist, -math.cos(r) * dist, z - foco.z))
        cam.rotation_euler = (foco - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(FOTOS, nome + ".png")
        bpy.ops.render.render(write_still=True)

    foto("tpose", 25)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    pb = rig.pose.bones

    def girar(nome, eixo, graus):
        if "mixamorig:" + nome not in pb:
            return
        b = pb["mixamorig:" + nome]
        b.rotation_mode = "QUATERNION"
        b.rotation_quaternion = Matrix.Rotation(math.radians(graus), 4, eixo).to_quaternion()

    # braços para baixo (girando em torno do eixo Y local do mundo convertido para o osso)
    for lado, L in ((1, "Left"), (-1, "Right")):
        bone = rig.data.bones["mixamorig:%sArm" % L]
        eixo_mundo = Vector((0, 1, 0)) if lado > 0 else Vector((0, -1, 0))   # gira para baixo
        eixo_local = bone.matrix_local.to_3x3().inverted() @ eixo_mundo
        girar(L + "Arm", eixo_local, 70)
        boneF = rig.data.bones["mixamorig:%sForeArm" % L]
        girar(L + "ForeArm", boneF.matrix_local.to_3x3().inverted() @ Vector((0, 0, 1)) * lado, 25)
    # passo: coxa esquerda para a frente, direita para trás, joelho dobrando
    for L, g in (("Left", -30), ("Right", 18)):
        bone = rig.data.bones["mixamorig:%sUpLeg" % L]
        girar(L + "UpLeg", bone.matrix_local.to_3x3().inverted() @ Vector((1, 0, 0)), g)
        boneL = rig.data.bones["mixamorig:%sLeg" % L]
        girar(L + "Leg", boneL.matrix_local.to_3x3().inverted() @ Vector((1, 0, 0)), 25)
    bone = rig.data.bones["mixamorig:Head"]
    girar("Head", bone.matrix_local.to_3x3().inverted() @ Vector((0, 0, 1)), 25)
    # dedos levemente dobrados (mão relaxada): cada falange gira 15 graus para dentro da palma,
    # em torno do eixo que cruza a mão (Y do mundo, com o sinal do lado)
    for lado, L in ((1, "Left"), (-1, "Right")):
        for nome in ("Index", "Middle", "Ring", "Pinky"):
            for jn in (1, 2, 3):
                n = "%sHand%s%d" % (L, nome, jn)
                if "mixamorig:" + n in pb:
                    bone = rig.data.bones["mixamorig:" + n]
                    girar(n, bone.matrix_local.to_3x3().inverted() @ Vector((0, lado, 0)), 15)
    bpy.ops.object.mode_set(mode="OBJECT")
    foto("pose_frente", 15)
    foto("pose_lado", 90)
    foto("rosto", 10, dist=0.8, z=1.55, foco=Vector((0, 0, 1.53)))
