"""Personagens da Cena 1 (Clara e Julian), gerados com o MPFB (MakeHuman para Blender).

Uso:  PERSONAGEM=clara|julian python art/blender/personagens.py <mpfb2/src> <makehuman/data>
  - mpfb2/src: código do MPFB (github.com/makehumancommunity/mpfb2)
  - makehuman/data: dados do MakeHuman (github.com/makehumancommunity/makehuman), usado para os olhos
  - PREVIEW_DIR (opcional): pasta onde salvar uma imagem de prévia

Saída: assets/models/clara.glb (com esqueleto Mixamo e animações idle/walk) e assets/models/julian.glb (pose de morto).
Roupas e cabelo são modelados aqui a partir do próprio corpo, porque o pacote de roupas do MakeHuman não está acessível.
"""
import importlib, math, os, shutil, sys
import bpy
import addon_utils  # só existe depois de importar o bpy
import bmesh
from mathutils import Matrix

MPFB_SRC, MH_DATA = sys.argv[-2], sys.argv[-1]
RAIZ = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUT = os.path.join(RAIZ, "assets", "models")
PREVIEW = os.environ.get("PREVIEW_DIR", "")
bpy.ops.wm.read_factory_settings(use_empty=True)

destino = os.path.join(bpy.utils.user_resource("EXTENSIONS", path="user_default"), "mpfb")
if not os.path.isdir(destino):
    shutil.copytree(os.path.join(MPFB_SRC, "mpfb"), destino)
bpy.ops.extensions.repo_refresh_all()
addon_utils.enable("bl_ext.user_default.mpfb", default_set=True)
HumanService = importlib.import_module("bl_ext.user_default.mpfb.services.humanservice").HumanService
TargetService = importlib.import_module("bl_ext.user_default.mpfb.services.targetservice").TargetService
TARGETS = os.path.join(destino, "data", "targets")

TORSO = ("mixamorig:Hips", "mixamorig:Spine", "mixamorig:Spine1", "mixamorig:Spine2")
PES = ("mixamorig:LeftFoot", "mixamorig:RightFoot", "mixamorig:LeftToeBase", "mixamorig:RightToeBase")
CABECA = ("mixamorig:Head", "mixamorig:Neck", "mixamorig:HeadTop_End", "mixamorig:LeftEye", "mixamorig:RightEye")
R = lambda eixo, g: Matrix.Rotation(math.radians(g), 3, eixo)


# ---------------------------------------------------------------- utilidades
def mat(name, rgb, rough=0.5, sss=0.0, sheen=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    if sss:
        b.inputs["Subsurface Weight"].default_value = sss
        b.inputs["Subsurface Radius"].default_value = (1.0, 0.35, 0.2)
        b.inputs["Subsurface Scale"].default_value = 0.01
    if sheen:
        b.inputs["Sheen Weight"].default_value = sheen
    return m


def ativo(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def pesos(obj, v):
    return {obj.vertex_groups[g.group].name: g.weight for g in v.groups}


def soma(w, nomes):
    return sum(w.get(n, 0.0) for n in nomes)


def recorte(fonte, nome, criterio, deslocamento, material, espessura=0.0):
    """Copia as faces do corpo que satisfazem o critério e infla ao longo da normal (roupa justa).
    Os pesos dos ossos vêm junto, porque é uma cópia da malha do corpo."""
    me = fonte.data.copy()
    o = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(o)
    o.matrix_world = fonte.matrix_world
    for g in fonte.vertex_groups:
        o.vertex_groups.new(name=g.name)
    nomes = [g.name for g in fonte.vertex_groups]
    bm = bmesh.new()
    bm.from_mesh(me)
    dl = bm.verts.layers.deform.active
    apagar = []
    for f in bm.faces:
        for v in f.verts:
            w = {nomes[i]: x for i, x in v[dl].items()} if dl else {}
            if not criterio(v.co, w):
                apagar.append(f)
                break
    bmesh.ops.delete(bm, geom=apagar, context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * deslocamento
    bm.to_mesh(me)
    bm.free()
    me.materials.clear()
    me.materials.append(material)
    for p in me.polygons:
        p.material_index = 0
        p.use_smooth = True
    if espessura:
        s = o.modifiers.new("esp", "SOLIDIFY")
        s.thickness = espessura
        s.offset = 1.0
    return o


def prender(obj, rig):
    obj.parent = rig
    a = obj.modifiers.new("Armature", "ARMATURE")
    a.object = rig


def criar_humano(nome, macro, alvos, cor_pele):
    h = HumanService.create_human(macro_detail_dict=macro)
    h.name = nome
    for rel, peso in alvos:
        TargetService.load_target(h, os.path.join(TARGETS, rel), weight=peso)
    rig = HumanService.add_builtin_rig(h, "mixamo")
    rig.name = nome + "Rig"
    olhos = HumanService.add_mhclo_asset(os.path.join(MH_DATA, "eyes", "high-poly", "high-poly.mhclo"), h, asset_type="Eyes", material_type="MAKESKIN")
    olhos.name = nome + "Olhos"
    for o in (h, olhos):
        ativo(o)
        if o.data.shape_keys:
            bpy.ops.object.shape_key_remove(all=True, apply_mix=True)
        for md in list(o.modifiers):
            if md.type == "SUBSURF":
                o.modifiers.remove(md)
    ativo(h)
    for md in list(h.modifiers):
        if md.type == "MASK":
            bpy.ops.object.modifier_apply(modifier=md.name)
    # materiais criados só aqui: o MPFB apaga materiais órfãos ao montar o humano
    pele = mat(nome + "Pele", cor_pele[0], cor_pele[1], sss=cor_pele[2])
    h.data.materials.clear()
    h.data.materials.append(pele)
    base = cor_pele[0]
    h.data.materials.append(mat(nome + "Labios", (base[0] * 0.72, base[1] * 0.5, base[2] * 0.52), 0.35, 0.2))
    gl = h.vertex_groups.get("lips")
    for p in h.data.polygons:
        p.use_smooth = True
        p.material_index = 0
        if gl and all(any(g.group == gl.index and g.weight > 0.5 for g in h.data.vertices[i].groups) for i in p.vertices):
            p.material_index = 1
    return h, rig, olhos


def info_corpo(h):
    vs = [h.matrix_world @ v.co for v in h.data.vertices]
    gs = h.vertex_groups.get("scalp")
    sc = [h.matrix_world @ v.co for v in h.data.vertices if any(g.group == gs.index and g.weight > 0.5 for g in v.groups)]
    return {"topo": max(v.z for v in vs), "scalp": sc,
            "cx": sum(v.x for v in sc) / len(sc), "cy": sum(v.y for v in sc) / len(sc),
            "zmin_scalp": min(v.z for v in sc)}


def malha(nome, vs, fs, material):
    me = bpy.data.meshes.new(nome)
    me.from_pydata(vs, [], fs)
    o = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(o)
    me.materials.append(material)
    for p in me.polygons:
        p.use_smooth = True
    return o


# ---------------------------------------------------------------- Clara
def clara():
    macro = TargetService.get_default_macro_info_dict()
    macro.update({"gender": 0.0, "age": 0.48, "muscle": 0.42, "weight": 0.38, "height": 0.58, "proportions": 0.75, "cupsize": 0.45})
    macro["race"] = {"caucasian": 0.8, "african": 0.05, "asian": 0.15}
    h, rig, olhos = criar_humano("Clara", macro, [("head/head-oval.target.gz", 0.6)], ((0.78, 0.66, 0.62), 0.42, 0.18))
    inf = info_corpo(h)
    vinho = mat("Vestido", (0.25, 0.015, 0.04), 0.42, sheen=0.6)
    preto = mat("Sapato", (0.01, 0.01, 0.01), 0.2)
    cabelo_m = mat("Cabelo", (0.018, 0.012, 0.01), 0.38, sheen=0.3)
    topo = inf["topo"]

    # corpete tomara-que-caia
    corpete = recorte(h, "Corpete", lambda co, w: soma(w, TORSO) > 0.55 and topo * 0.5 < co.z < topo * 0.795, 0.006, vinho, 0.003)
    # saia evasê até abaixo do joelho
    zq = min(v.co.z for v in corpete.data.vertices) + 0.03
    anel = [h.matrix_world @ v.co for v in h.data.vertices if abs((h.matrix_world @ v.co).z - zq) < 0.02 and soma(pesos(h, v), TORSO) > 0.3]
    rx = max(abs(v.x) for v in anel) + 0.012
    y0, y1 = min(v.y for v in anel), max(v.y for v in anel)
    cyq, ry = (y0 + y1) / 2, (y1 - y0) / 2 + 0.012
    zbaixo = topo * 0.27
    seg, an = 56, 18
    vs, fs = [], []
    for j in range(an + 1):
        t = j / an
        z = zq + 0.02 - t * (zq + 0.02 - zbaixo)
        abre = 1.0 + 0.85 * t ** 1.3
        for i in range(seg):
            a = i / seg * math.tau
            dobra = 1.0 + 0.05 * t * math.sin(a * 9)
            vs.append((math.cos(a) * rx * abre * dobra, cyq + math.sin(a) * ry * abre * dobra, z))
    for j in range(an):
        for i in range(seg):
            a, b = j * seg + i, j * seg + (i + 1) % seg
            fs.append((a, b, b + seg, a + seg))
    saia = malha("Saia", vs, fs, vinho)
    saia.modifiers.new("esp", "SOLIDIFY").thickness = 0.004
    lado_esq = 1.0 if rig.data.bones["mixamorig:LeftUpLeg"].head_local.x > 0 else -1.0
    for n in ("mixamorig:Hips", "mixamorig:LeftUpLeg", "mixamorig:RightUpLeg"):
        saia.vertex_groups.new(name=n)
    for k, v in enumerate(saia.data.vertices):
        t = (k // seg) / an
        perna = 0.55 * t
        e = min(1.0, max(0.0, 0.5 + v.co.x * lado_esq / (rx * 1.2)))
        saia.vertex_groups["mixamorig:Hips"].add([k], 1.0 - perna, "REPLACE")
        saia.vertex_groups["mixamorig:LeftUpLeg"].add([k], perna * e, "REPLACE")
        saia.vertex_groups["mixamorig:RightUpLeg"].add([k], perna * (1 - e), "REPLACE")
    sapatos = recorte(h, "Sapatos", lambda co, w: soma(w, PES) > 0.5, 0.006, preto, 0.004)

    # cabelo: calota sobre o couro cabeludo + cortina longa pelas costas
    calota = recorte(h, "CabeloCalota", lambda co, w: w.get("scalp", 0) > 0.3, 0.012, cabelo_m, 0.012)
    cx, cy = inf["cx"], inf["cy"]
    zini, zfim = inf["zmin_scalp"] + 0.02, topo * 0.66
    raio_c = max(max(abs(v.x - cx) for v in inf["scalp"]), 0.08) + 0.012
    seg, an = 40, 24
    vs, fs = [], []
    for j in range(an + 1):
        t = j / an
        z = zini - t * (zini - zfim)
        r = raio_c * (1.0 + 0.45 * t)
        prof = 0.03 + 0.06 * t
        for i in range(seg + 1):
            a = math.radians(-115 + 230 * i / seg)  # arco de trás (+y): não cobre o rosto
            onda = 0.006 * math.sin(i * 1.7 + j * 0.5) + 0.004 * math.sin(i * 4.3)
            vs.append((cx + math.sin(a) * (r + onda), cy + math.cos(a) * (r + onda) + prof * math.cos(a) ** 2, z))
    for j in range(an):
        for i in range(seg):
            a = j * (seg + 1) + i
            fs.append((a, a + 1, a + seg + 2, a + seg + 1))
    longo = malha("CabeloLongo", vs, fs, cabelo_m)
    longo.modifiers.new("esp", "SOLIDIFY").thickness = 0.01
    for n in ("mixamorig:Head", "mixamorig:Neck", "mixamorig:Spine2"):
        longo.vertex_groups.new(name=n)
    for k in range(len(longo.data.vertices)):
        t = (k // (seg + 1)) / an
        longo.vertex_groups["mixamorig:Head"].add([k], max(0.0, 1 - t * 1.6), "REPLACE")
        longo.vertex_groups["mixamorig:Neck"].add([k], min(1.0, t * 1.6) * (1 - t), "REPLACE")
        longo.vertex_groups["mixamorig:Spine2"].add([k], t * t, "REPLACE")
    for o in (corpete, saia, sapatos, calota, longo):
        prender(o, rig)
    animar(rig)
    return rig, [h, olhos, corpete, saia, sapatos, calota, longo]


# ---------------------------------------------------------------- animações provisórias
def girar_osso(rig, nome, rot_arm, quadro):
    """Rotação dada no espaço do esqueleto (em repouso), convertida para o osso, com quadro-chave."""
    pb = rig.pose.bones[nome]
    ml = pb.bone.matrix_local.to_3x3()
    pb.rotation_mode = "QUATERNION"
    pb.rotation_quaternion = (ml.inverted() @ rot_arm @ ml).to_quaternion()
    pb.keyframe_insert("rotation_quaternion", frame=quadro)


def angulo_braco(rig):
    b = rig.data.bones["mixamorig:LeftArm"]
    d = (b.tail_local - b.head_local).normalized()
    return math.degrees(math.atan2(abs(d.x), -d.z if d.z < 0 else 0.001)), (1.0 if d.x > 0 else -1.0)


def animar(rig):
    """Animações provisórias (idle e walk) até chegarem as do Mixamo."""
    bpy.context.scene.render.fps = 30
    rig.animation_data_create()
    ang, se = angulo_braco(rig)
    baixar = ang - 8
    for nome_acao, quadros in (("idle", 60), ("walk", 30)):
        acao = bpy.data.actions.new(nome_acao)
        acao.use_fake_user = True
        rig.animation_data.action = acao
        for f in range(0, quadros + 1, 3):
            ph = f / quadros * math.tau
            if nome_acao == "idle":
                resp = math.sin(ph) * 1.2
                girar_osso(rig, "mixamorig:Spine1", R("X", -resp), f)
                for lado, s in (("Left", se), ("Right", -se)):
                    girar_osso(rig, "mixamorig:%sArm" % lado, R("Y", s * baixar) @ R("X", resp * 0.5), f)
                    girar_osso(rig, "mixamorig:%sForeArm" % lado, R("X", -6), f)
                    girar_osso(rig, "mixamorig:%sUpLeg" % lado, R("X", 0), f)
                    girar_osso(rig, "mixamorig:%sLeg" % lado, R("X", 0), f)
                    girar_osso(rig, "mixamorig:%sFoot" % lado, R("X", 0), f)
                girar_osso(rig, "mixamorig:Head", R("Z", math.sin(ph * 0.5) * 3), f)
            else:
                for lado, s, fase in (("Left", se, 0.0), ("Right", -se, math.pi)):
                    sw = math.sin(ph + fase)
                    girar_osso(rig, "mixamorig:%sUpLeg" % lado, R("X", -sw * 24), f)
                    girar_osso(rig, "mixamorig:%sLeg" % lado, R("X", max(0.0, math.sin(ph + fase + 1.6)) * 42), f)
                    girar_osso(rig, "mixamorig:%sFoot" % lado, R("X", -sw * 8), f)
                    girar_osso(rig, "mixamorig:%sArm" % lado, R("X", sw * 16) @ R("Y", s * baixar), f)
                    girar_osso(rig, "mixamorig:%sForeArm" % lado, R("X", -12), f)
                girar_osso(rig, "mixamorig:Spine1", R("Z", math.sin(ph) * 3), f)
                girar_osso(rig, "mixamorig:Head", R("Z", 0), f)
        rig.animation_data.action = None
    rig.animation_data.action = bpy.data.actions["idle"]


# ---------------------------------------------------------------- Julian
def julian():
    macro = TargetService.get_default_macro_info_dict()
    macro.update({"gender": 1.0, "age": 0.62, "muscle": 0.5, "weight": 0.55, "height": 0.62})
    macro["race"] = {"caucasian": 0.9, "african": 0.05, "asian": 0.05}
    h, rig, olhos = criar_humano("Julian", macro, [("head/head-square.target.gz", 0.5)], ((0.62, 0.56, 0.53), 0.5, 0.08))
    inf = info_corpo(h)
    terno = mat("Terno", (0.03, 0.03, 0.035), 0.55)
    camisa = mat("Camisa", (0.8, 0.79, 0.76), 0.7)
    gravata = mat("Gravata", (0.2, 0.02, 0.03), 0.4)
    preto = mat("SapatoJulian", (0.01, 0.01, 0.01), 0.2)
    maos = tuple("mixamorig:%sHand%s" % (l, d) for l in ("Left", "Right") for d in
                 ("", "Thumb1", "Thumb2", "Thumb3", "Index1", "Index2", "Index3", "Middle1", "Middle2", "Middle3", "Ring1", "Ring2", "Ring3", "Pinky1", "Pinky2", "Pinky3"))
    fora = CABECA + PES + maos
    pesc = inf["topo"] * 0.84
    roupa = recorte(h, "Terno", lambda co, w: soma(w, fora) < 0.5 and co.z < pesc, 0.012, terno, 0.004)
    roupa.data.materials.append(camisa)
    roupa.data.materials.append(gravata)
    zc = inf["topo"] * 0.70
    frente = min(v.co.y for v in roupa.data.vertices)
    for p in roupa.data.polygons:
        c = p.center
        if c.y < frente + 0.09 and c.z > zc:
            if abs(c.x) < 0.017:
                p.material_index = 2
            elif abs(c.x) < (c.z - zc) * 0.55 + 0.015:
                p.material_index = 1
    sap = recorte(h, "SapatosJulian", lambda co, w: soma(w, PES) > 0.5, 0.008, preto, 0.004)
    cab = recorte(h, "CabeloJulian", lambda co, w: w.get("scalp", 0) > 0.3, 0.008, mat("CabeloJulian", (0.12, 0.09, 0.07), 0.5), 0.01)
    for o in (roupa, sap, cab):
        prender(o, rig)
    # pose de morto: braços ao lado do corpo, cabeça virada
    ang, s = angulo_braco(rig)
    girar_osso(rig, "mixamorig:LeftArm", R("Y", s * (ang - 5)), 1)
    girar_osso(rig, "mixamorig:RightArm", R("Y", -s * (ang - 5)) @ R("X", -10), 1)
    girar_osso(rig, "mixamorig:Head", R("Z", 25) @ R("X", 8), 1)
    bpy.context.scene.frame_set(1)
    return rig, [h, olhos, roupa, sap, cab]


# ---------------------------------------------------------------- exportação e prévia
def exportar(nome, rig, partes, animado):
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    for o in partes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = rig
    path = os.path.join(OUT, nome + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                              export_animations=animado, export_animation_mode="ACTIONS", export_skins=True,
                              export_image_format="JPEG")
    print("OK", path, round(os.path.getsize(path) / 1e6, 2), "MB")


def previa(nome, alvo_z=1.0, dist=2.6):
    if not PREVIEW:
        return
    sc = bpy.context.scene
    bpy.ops.object.empty_add(location=(0, 0, alvo_z))
    alvo = bpy.context.object
    bpy.ops.object.camera_add(location=(dist * 0.55, -dist, alvo_z + 0.1))
    cam = bpy.context.object
    sc.camera = cam
    cam.constraints.new("TRACK_TO").target = alvo
    cam.data.lens = 50
    for loc, e, c in (((2, -2, 3), 300, (1, 0.8, 0.65)), ((-3, 1, 2), 150, (0.5, 0.6, 1.0))):
        bpy.ops.object.light_add(type="AREA", location=loc)
        L = bpy.context.object
        L.data.energy, L.data.color, L.data.size = e, c, 2
        L.constraints.new("TRACK_TO").target = alvo
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.02, 0.02, 0.03, 1)
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 32
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = 720, 900
    sc.view_settings.view_transform = "AgX"
    sc.render.filepath = os.path.join(PREVIEW, nome + ".png")
    bpy.ops.render.render(write_still=True)


os.makedirs(OUT, exist_ok=True)
if os.environ.get("PERSONAGEM", "clara") == "clara":
    rig, partes = clara()
    bpy.context.scene.frame_set(15)
    exportar("clara", rig, partes, True)
    previa("clara")
else:
    rig, partes = julian()
    exportar("julian", rig, partes, False)
    previa("julian")
