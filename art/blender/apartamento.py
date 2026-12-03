"""Cobertura de Julian Thibodeaux (Cena 1). Gera assets/models/apartamento.glb.

Rodar com o Blender 4.2 (ou o módulo Python bpy 4.2):
    blender -b -P art/blender/apartamento.py
    python art/blender/apartamento.py            (com o pacote bpy instalado)

A planta vem de data/cena01_layout.json, a mesma que o Godot usa para as colisões.
As funções recebem coordenadas do Godot (x direita, y cima, z sul); g2b converte para o Blender.
Objetos com nome fixo que o jogo manipula: Mancha, Bolsa, TacaBatom e as portas Porta_<id>
(uma por item de "doors" na planta; saem fechadas e o Godot gira cada uma na dobradiça).
"""
import bpy, bmesh, json, math, os, random, sys
from mathutils import Vector, Matrix

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", ".."))
sys.path.insert(0, AQUI)


def texturas_prontas():
    """Sem o Pillow (o Python do Blender não traz), reaproveita as texturas que o Godot
    já extraiu do modelo anterior em assets/models/apartamento_*.jpg."""
    import shutil
    d = os.path.join(RAIZ, "assets", "models")
    tmp = os.path.join(AQUI, "_texturas")  # ignorada pelo git
    os.makedirs(tmp, exist_ok=True)

    def f(n):
        # copia com o nome original (o exportador nomeia a imagem pelo arquivo)
        dst = os.path.join(tmp, n + ".jpg")
        shutil.copyfile(os.path.join(d, "apartamento_%s.jpg" % n), dst)
        return dst

    t = {k: f(k) for k in ("piso_suite", "piso_sala", "piso_escritorio", "piso_hall", "piso_banho", "piso_sacada",
                           "parede_suite", "parede_sala", "parede_escritorio", "parede_hall", "parede_banho", "parede_ext", "teto")}
    t.update(tapete=f("tapete_persa"), aco=f("aco_escovado"), cftv=f("tela_cftv"), elodie=f("quadro_elodie"),
             abstrato=[f("abstrato_%d" % i) for i in range(5)])
    return t


L = json.load(open(os.path.join(RAIZ, "data", "cena01_layout.json")))
H, T = L["H"], L["T"]
random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
try:
    import texturas  # noqa: E402  (gera as texturas do zero; precisa de numpy e Pillow)
    TEX = texturas.todas()
except ImportError:
    TEX = texturas_prontas()
DINAMICOS = {"Mancha", "Bolsa", "TacaBatom"} | {"Porta_" + d["id"] for d in L["doors"]}


OFF = [0.0, 0.0]  # deslocamento (x, z) aplicado a tudo que for criado: move um grupo de móveis inteiro


def desloc(dx=0.0, dz=0.0):
    OFF[0], OFF[1] = dx, dz


def g2b(x, y, z):
    return Vector((x + OFF[0], -(z + OFF[1]), y))


# ---------------------------------------------------------------- materiais
_MATS = {}


def mat(name, rgb=(0.5, 0.5, 0.5), rough=0.6, metal=0.0, tex=None, emit=0.0, alpha=1.0, sheen=0.0):
    if name in _MATS:
        return _MATS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if sheen:
        b.inputs["Sheen Weight"].default_value = sheen
    if tex:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(tex)
        nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
        if emit:
            nt.links.new(t.outputs["Color"], b.inputs["Emission Color"])
    elif emit:
        b.inputs["Emission Color"].default_value = (*rgb, 1)
    if emit:
        b.inputs["Emission Strength"].default_value = emit
    if alpha < 1.0:
        b.inputs["Alpha"].default_value = alpha
        m.surface_render_method = "BLENDED"
    _MATS[name] = m
    return m


# ---------------------------------------------------------------- texturas reais (AmbientCG, CC0)
# Baixadas em 04_texturas/AmbientCG/<ID>/ (1K, JPG): cor, relevo (NormalGL) e aspereza.
# As paredes usam um reboco tingido com a cor média da textura antiga de cada cômodo, para manter
# o clima de cada ambiente. Sem a pasta (computador novo), cai nas texturas procedurais antigas.
ACG = os.path.join(RAIZ, "04_texturas", "AmbientCG")
SAIDA_TEX = os.path.join(AQUI, "_texturas")


def _acg(acg_id, mapa):
    f = os.path.join(ACG, acg_id, "%s_1K-JPG_%s.jpg" % (acg_id, mapa))
    return f if os.path.exists(f) else None


def _cor_media(caminho):
    img = bpy.data.images.load(caminho)
    import numpy as np
    px = np.array(img.pixels[:]).reshape(-1, 4)[:, :3]
    m = px.mean(axis=0)
    bpy.data.images.remove(img)
    return m


def _tingir(acg_id, cor, nome):
    """Cópia da textura de cor com o brilho médio levado para 'cor' (valores sRGB 0..1)."""
    import numpy as np
    img = bpy.data.images.load(_acg(acg_id, "Color"))
    w, h = img.size
    px = np.array(img.pixels[:]).reshape(-1, 4)
    lum = px[:, :3].mean()
    px[:, :3] = np.clip(px[:, :3] / max(lum, 1e-3) * np.array(cor) * 0.9 + np.array(cor) * 0.1, 0, 1)
    out = bpy.data.images.new(nome, w, h)
    out.pixels = px.ravel()
    os.makedirs(SAIDA_TEX, exist_ok=True)
    out.filepath_raw = os.path.join(SAIDA_TEX, nome + ".jpg")
    out.file_format = "JPEG"
    out.save()
    bpy.data.images.remove(img)
    bpy.data.images.remove(out)
    return os.path.join(SAIDA_TEX, nome + ".jpg")


def pbr(nome, acg_id, cor=None, rough=None, relevo=1.0, reserva=None, escala=1.0, sheen=0.0):
    """Material com textura real: cor (tingida se 'cor'), relevo e aspereza.
    rough: multiplica a aspereza do mapa (menos = mais brilho).
    escala: repete a textura mais vezes (tecido e couro têm trama fina; os objetos usam
    o mesmo mapeamento de 2 m dos pisos). Vai para o glTF como KHR_texture_transform."""
    if _acg(acg_id, "Color") is None:
        return reserva
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    if sheen:
        b.inputs["Sheen Weight"].default_value = sheen
    mapa = None
    if abs(escala - 1.0) > 1e-3:
        uv = nt.nodes.new("ShaderNodeTexCoord")
        mapa = nt.nodes.new("ShaderNodeMapping")
        mapa.inputs["Scale"].default_value = (escala, escala, 1.0)
        nt.links.new(uv.outputs["UV"], mapa.inputs["Vector"])

    def img_node(caminho, dados=False):
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(caminho)
        if dados:
            t.image.colorspace_settings.name = "Non-Color"
        if mapa is not None:
            nt.links.new(mapa.outputs["Vector"], t.inputs["Vector"])
        return t

    tc = img_node(_tingir(acg_id, cor, nome) if cor is not None else _acg(acg_id, "Color"))
    nt.links.new(tc.outputs["Color"], b.inputs["Base Color"])
    f = _acg(acg_id, "Roughness")
    if f:
        tr = img_node(f, True)
        tr.image.scale(512, 512)   # aspereza não precisa de 1K
        tr.image.pack()
        if rough is not None and abs(rough - 1.0) > 1e-3:
            mm = nt.nodes.new("ShaderNodeMath")
            mm.operation = "MULTIPLY"
            mm.inputs[1].default_value = rough
            nt.links.new(tr.outputs["Color"], mm.inputs[0])
            nt.links.new(mm.outputs[0], b.inputs["Roughness"])
        else:
            nt.links.new(tr.outputs["Color"], b.inputs["Roughness"])
    f = _acg(acg_id, "NormalGL")
    if f and relevo > 0:
        tn = img_node(f, True)
        tn.image.scale(512, 512)   # relevo em 512: de longe não se nota, e o arquivo fica bem menor
        tn.image.pack()
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nm.inputs["Strength"].default_value = relevo
        nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    _MATS[nome] = m
    return m


def _lin2srgb(c):
    return tuple(x ** (1 / 2.2) for x in c)


ANTIGOS = {
    "suite": mat("ParedeSuite", tex=TEX["parede_suite"], rough=0.85),
    "sala": mat("ParedeSala", tex=TEX["parede_sala"], rough=0.9),
    "escritorio": mat("ParedeEscritorio", tex=TEX["parede_escritorio"], rough=0.55),
    "hall": mat("ParedeHall", tex=TEX["parede_hall"], rough=0.25),
    "ext": mat("ParedeExterna", tex=TEX["parede_ext"], rough=0.9),
    "corredor": mat("ParedeCorredor", (0.3, 0.27, 0.22), 0.8),
}
M = {
    "piso_suite": pbr("PisoSuiteACG", "WoodFloor064", rough=0.8, reserva=mat("PisoSuite", tex=TEX["piso_suite"], rough=0.45)),
    "piso_sala": pbr("PisoSalaACG", "WoodFloor051", cor=(0.30, 0.16, 0.09), rough=0.8, reserva=mat("PisoSala", tex=TEX["piso_sala"], rough=0.4)),
    "piso_escritorio": pbr("PisoEscritorioACG", "WoodFloor043", reserva=mat("PisoEscritorio", tex=TEX["piso_escritorio"], rough=0.5)),
    "piso_hall": pbr("PisoHallACG", "Tiles074", rough=0.6, reserva=mat("PisoHall", tex=TEX["piso_hall"], rough=0.15)),
    "piso_banho": pbr("PisoBanhoACG", "Tiles138", reserva=mat("PisoBanho", tex=TEX["piso_banho"], rough=0.25)),
    "piso_sacada": pbr("PisoSacadaACG", "Tiles141", reserva=mat("PisoSacada", tex=TEX["piso_sacada"], rough=0.1)),
    "piso_corredor": pbr("CarpeteCorredorACG", "Carpet015", cor=(0.38, 0.09, 0.09), reserva=mat("CarpeteCorredor", (0.11, 0.035, 0.035), 0.95)),
    "banho": pbr("ParedeBanhoACG", "Tiles107", cor=(0.6, 0.6, 0.56), reserva=mat("ParedeBanho", tex=TEX["parede_banho"], rough=0.2)),
    "teto": pbr("TetoACG", "Plaster007", cor=(0.36, 0.34, 0.32), relevo=0.5, reserva=mat("Teto", tex=TEX["teto"], rough=0.95)),
}
# paredes: reboco tingido com a cor de cada cômodo (a cor média da textura antiga)
for chave, base in (("suite", "Plaster001"), ("sala", "Plaster001"), ("escritorio", "Plaster001"),
                    ("hall", "Plaster001"), ("ext", "Concrete034"), ("corredor", "Plaster001")):
    antigo = ANTIGOS[chave]
    if chave == "corredor":
        cor = _lin2srgb((0.3, 0.27, 0.22))
    else:
        cor = tuple(_cor_media(TEX["parede_" + chave]))
    M[chave] = pbr("Parede%sACG" % chave.capitalize(), base, cor=cor, relevo=0.7, reserva=antigo)
    print("parede", chave, "cor", tuple(round(c, 2) for c in cor))
# móveis: texturas reais tingidas com a cor que cada material já tinha (escala = repetição)
MADEIRA = pbr("MadeiraEscuraACG", "Wood051", cor=_lin2srgb((0.05, 0.025, 0.015)), rough=0.6, escala=2.0,
              reserva=mat("MadeiraEscura", (0.05, 0.025, 0.015), 0.35))
MADEIRA_CLARA = pbr("TecaACG", "Wood049", cor=_lin2srgb((0.22, 0.12, 0.06)), escala=2.0,
                    reserva=mat("Teca", (0.22, 0.12, 0.06), 0.6))
RODAPE = mat("Rodape", (0.035, 0.03, 0.03), 0.4)
LATAO = mat("Latao", (0.8, 0.55, 0.25), 0.25, 1.0)
CROMO = mat("Cromo", (0.85, 0.85, 0.88), 0.08, 1.0)
ACO = mat("Aco", tex=TEX["aco"], rough=0.3, metal=1.0)
PRETO = mat("PretoFosco", (0.015, 0.015, 0.015), 0.5)
COURO = pbr("CouroACG", "Leather030", cor=_lin2srgb((0.06, 0.025, 0.018)), rough=0.7, escala=6.0,
            reserva=mat("Couro", (0.06, 0.025, 0.018), 0.4))
VELUDO = pbr("VeludoACG", "Fabric030", cor=_lin2srgb((0.16, 0.025, 0.045)), escala=8.0, sheen=1.0, relevo=0.8,
             reserva=mat("Veludo", (0.16, 0.025, 0.045), 0.85, sheen=1.0))
VELUDO_VERDE = pbr("VeludoVerdeACG", "Fabric030", cor=_lin2srgb((0.03, 0.08, 0.06)), escala=8.0, sheen=1.0, relevo=0.8,
                   reserva=mat("VeludoVerde", (0.03, 0.08, 0.06), 0.85, sheen=1.0))
LINHO = pbr("LinhoACG", "Fabric036", cor=_lin2srgb((0.78, 0.75, 0.72)), escala=6.0, sheen=0.4, relevo=0.6,
            reserva=mat("Linho", (0.78, 0.75, 0.72), 0.85, sheen=0.4))
MARMORE = pbr("MarmoreTampoACG", "Marble012", rough=0.5, relevo=0.4,
              reserva=mat("MarmoreTampo", tex=TEX["piso_hall"], rough=0.12))
MARMORE_NEGRO = pbr("MarmoreNegroACG", "Marble006", rough=0.5, relevo=0.4,
                    reserva=mat("MarmoreNegro", (0.02, 0.02, 0.025), 0.08))
LOUCA = mat("Louca", (0.9, 0.9, 0.88), 0.12)
VIDRO = mat("Vidro", (0.7, 0.78, 0.85), 0.03, alpha=0.18)
VIDRO_GARRAFA = mat("VidroGarrafa", (0.12, 0.25, 0.1), 0.05, alpha=0.75)
VIDRO_AMBAR = mat("VidroAmbar", (0.45, 0.2, 0.04), 0.05, alpha=0.75)
ESPELHO = mat("Espelho", (0.32, 0.35, 0.4), 0.12, 0.5)
SANGUE = mat("Sangue", (0.16, 0.0, 0.01), 0.2)
BATOM = mat("Batom", (0.55, 0.02, 0.06), 0.35)
CUPULA = mat("Cupula", (1.0, 0.78, 0.55), 0.9, emit=0.5)
LAMPADA = mat("Lampada", (1.0, 0.8, 0.55), 0.5, emit=3.0)
NEON = mat("Neon", (1.0, 0.15, 0.55), 0.5, emit=8.0)
VERDE_SAIDA = mat("Saida", (0.15, 1.0, 0.35), 0.5, emit=5.0)
AMBAR_LUZ = mat("LuzAmbar", (1.0, 0.55, 0.15), 0.5, emit=5.0)
BANKER = mat("CupulaBanker", (0.05, 0.4, 0.15), 0.3, emit=0.6)
PAPEL = mat("Papel", (0.9, 0.87, 0.78), 0.9)
FOLHA = mat("Folha", (0.03, 0.09, 0.04), 0.6)
TERRA = mat("Vaso", (0.06, 0.06, 0.065), 0.5)
TELA_CFTV = mat("TelaCFTV", tex=TEX["cftv"], rough=0.3, emit=1.2)
TAPETE = mat("Tapete", tex=TEX["tapete"], rough=0.95)
QUADRO_EL = mat("QuadroElodie", tex=TEX["elodie"], rough=0.8, emit=0.15)
PORTA = mat("PortaServico", (0.18, 0.05, 0.035), 0.5)


# ---------------------------------------------------------------- utilidades
def _new(o, m, name):
    o.name = name
    if m is not None:
        o.data.materials.append(m)
    return o


def uv_box(o, scale=0.5):
    """Projeção em caixa no espaço do mundo: densidade de textura constante."""
    me = o.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uv = bm.loops.layers.uv.verify()
    mw = o.matrix_world
    rot = mw.to_3x3()
    for f in bm.faces:
        n = rot @ f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        for lp in f.loops:
            co = mw @ lp.vert.co
            if ax == 0:
                u, v = co.y, co.z
            elif ax == 1:
                u, v = co.x, co.z
            else:
                u, v = co.x, co.y
            lp[uv].uv = (u * scale, v * scale)
    bm.to_mesh(me)
    bm.free()


def box(name, c, s, m, bevel=0.0, seg=2, uv=0.5, sub=0):
    """Caixa em coordenadas do Godot: centro c, tamanho s (x, y, z)."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=g2b(*c))
    o = _new(bpy.context.object, m, name)
    o.scale = (s[0], s[2], s[1])
    bpy.ops.object.transform_apply(scale=True)
    uv_box(o, uv)
    if bevel:
        b = o.modifiers.new("bev", "BEVEL")
        b.width = bevel
        b.segments = seg
        b.limit_method = "ANGLE"
    if sub:
        sd = o.modifiers.new("sub", "SUBSURF")
        sd.levels = sd.render_levels = sub
    if sub:
        bpy.ops.object.shade_smooth()
    elif bevel:
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))
    return o


def cyl(name, c, r, h, m, verts=24, r2=None, axis="y", cap=True):
    """Cilindro (ou tronco de cone) em pé no eixo y do Godot."""
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=h, vertices=verts, location=g2b(*c), end_fill_type="NGON" if cap else "NOTHING")
    else:
        bpy.ops.mesh.primitive_cone_add(radius1=r2, radius2=r, depth=h, vertices=verts, location=g2b(*c), end_fill_type="NGON" if cap else "NOTHING")
    o = _new(bpy.context.object, m, name)
    if axis == "x":
        o.rotation_euler = (0, math.radians(90), 0)
    elif axis == "z":
        o.rotation_euler = (math.radians(90), 0, 0)
    bpy.ops.object.transform_apply(rotation=True)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))
    uv_box(o, 1.0)
    return o


def esfera(name, c, raio, m, escala=(1, 1, 1), seg=16):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=raio, segments=seg, ring_count=seg // 2, location=g2b(*c))
    o = _new(bpy.context.object, m, name)
    o.scale = (escala[0], escala[2], escala[1])
    bpy.ops.object.transform_apply(scale=True)
    bpy.ops.object.shade_smooth()
    return o


def torno(name, c, perfil, m, passos=28, espessura=0.0):
    """Objeto de revolução (taças, garrafas, vasos). perfil = [(raio, altura), ...]."""
    me = bpy.data.meshes.new(name)
    vs = [(r, 0, h) for r, h in perfil]
    es = [(i, i + 1) for i in range(len(vs) - 1)]
    me.from_pydata(vs, es, [])
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    o.location = g2b(*c)
    sc = o.modifiers.new("torno", "SCREW")
    sc.steps = sc.render_steps = passos
    sc.use_merge_vertices = True
    if espessura:
        so = o.modifiers.new("esp", "SOLIDIFY")
        so.thickness = espessura
    o.data.materials.append(m)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def plano(name, c, w, h, m, normal="z+"):
    """Retângulo vertical/horizontal com UV 0..1 (quadros, telas, tapetes)."""
    bpy.ops.mesh.primitive_plane_add(size=1, location=(0, 0, 0))
    o = _new(bpy.context.object, m, name)
    o.scale = (w, h, 1)
    bpy.ops.object.transform_apply(scale=True)
    rot = {"y+": (0, 0, 0), "z+": (math.radians(90), 0, 0), "z-": (math.radians(90), 0, math.radians(180)),
           "x+": (math.radians(90), 0, math.radians(90)), "x-": (math.radians(90), 0, math.radians(-90))}[normal]
    o.rotation_euler = rot
    bpy.ops.object.transform_apply(rotation=True)
    o.location = g2b(*c)
    bpy.ops.object.transform_apply(location=True)
    return o


def juntar(nome, objs):
    """Junta várias peças num objeto (menos chamadas de desenho no jogo)."""
    objs = [o for o in objs if o is not None]
    for o in objs:
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers):
            bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = nome
    return o


def girar(o, graus_y, pivo_g):
    """Gira um objeto em torno do eixo vertical (graus, sentido do Godot) num pivô."""
    p = g2b(*pivo_g)
    R = Matrix.Translation(p) @ Matrix.Rotation(math.radians(graus_y), 4, "Z") @ Matrix.Translation(-p)
    o.matrix_world = R @ o.matrix_world


# ---------------------------------------------------------------- arquitetura
def arquitetura():
    for f in L["floors"]:
        x0, z0, x1, z1 = f["rect"]
        box("Piso_" + f["mat"], ((x0 + x1) / 2, -0.05, (z0 + z1) / 2), (x1 - x0, 0.1, z1 - z0), M[f["mat"]], uv=0.5)
    box("Teto", (6.5, H + 0.05, 9), (13.3, 0.1, 18.3), M["teto"], uv=0.4)
    box("Teto", (8, H + 0.05, 19.5), (10.3, 0.1, 3.3), M["teto"], uv=0.4)  # corredor do prédio
    for w in L["walls"]:
        parede(w)
    for g in L["glass"]:
        vidro(g)


def parede(w):
    ax, at, a0, a1 = w["axis"], w["at"], w["from"], w["to"]
    cortes = [a0]
    for g in w["gaps"]:
        cortes += [g[0], g[1]]
    cortes.append(a1)
    pecas = []
    for i in range(0, len(cortes), 2):
        a, b = cortes[i], cortes[i + 1]
        if b - a > 0.01:
            pecas.append((a, b, 0.0, H))
    for g0, g1, tipo in w["gaps"]:
        pecas.append((g0, g1, 2.3 if tipo == "porta" else 2.6, H))
        if tipo == "janela":
            pecas.append((g0, g1, 0.0, 0.7))
    for a, b, y0, y1 in pecas:
        c = ((a + b) / 2, (y0 + y1) / 2, at) if ax == "x" else (at, (y0 + y1) / 2, (a + b) / 2)
        s = (b - a, y1 - y0, T) if ax == "x" else (T, y1 - y0, b - a)
        o = box("Parede", c, s, M[w["mat"][0]], uv=0.6)
        o.data.materials.append(M[w["mat"][1]])
        for p in o.data.polygons:
            n = p.normal
            pos = (n.y < -0.5) if ax == "x" else (n.x > 0.5)  # z+ do Godot = -y do Blender
            p.material_index = 1 if pos else 0
        if y0 == 0.0 and y1 == H:
            for lado, chave in ((-1, w["mat"][0]), (1, w["mat"][1])):
                if chave == "ext":
                    continue
                off = lado * (T / 2 + 0.012)
                if ax == "x":
                    box("Rodape", ((a + b) / 2, 0.07, at + off), (b - a, 0.14, 0.025), RODAPE)
                    box("Sanca", ((a + b) / 2, H - 0.06, at + off * 1.6), (b - a, 0.12, 0.06), RODAPE)
                else:
                    box("Rodape", (at + off, 0.07, (a + b) / 2), (0.025, 0.14, b - a), RODAPE)
                    box("Sanca", (at + off * 1.6, H - 0.06, (a + b) / 2), (0.06, 0.12, b - a), RODAPE)
    for g0, g1, tipo in w["gaps"]:
        topo = 2.3 if tipo == "porta" else 2.6
        base = 0.0 if tipo == "porta" else 0.7
        for lado in (-1, 1):
            off = lado * (T / 2 + 0.02)
            for e in (g0 - 0.04, g1 + 0.04):
                c = (e, (base + topo + 0.04) / 2, at + off) if ax == "x" else (at + off, (base + topo + 0.04) / 2, e)
                s = (0.08, topo - base + 0.04, 0.04) if ax == "x" else (0.04, topo - base + 0.04, 0.08)
                box("Batente", c, s, RODAPE, bevel=0.008)
            c = ((g0 + g1) / 2, topo + 0.04, at + off) if ax == "x" else (at + off, topo + 0.04, (g0 + g1) / 2)
            s = (g1 - g0 + 0.16, 0.08, 0.04) if ax == "x" else (0.04, 0.08, g1 - g0 + 0.16)
            box("Batente", c, s, RODAPE, bevel=0.008)
        if tipo == "janela":
            c = ((g0 + g1) / 2, 0.72, at) if ax == "x" else (at + 0.06, 0.72, (g0 + g1) / 2)
            box("Peitoril", c, (0.3, 0.04, g1 - g0 + 0.2) if ax == "z" else (g1 - g0 + 0.2, 0.04, 0.3), MARMORE_NEGRO, bevel=0.01)


def vidro(g):
    ax, at, a0, a1, h = g["axis"], g["at"], g["from"], g["to"], g["h"]
    c = ((a0 + a1) / 2, h / 2, at) if ax == "x" else (at, h / 2, (a0 + a1) / 2)
    s = (a1 - a0, h, 0.02) if ax == "x" else (0.02, h, a1 - a0)
    box("Vidro", c, s, VIDRO)
    n = max(1, round((a1 - a0) / 1.5))
    for i in range(n + 1):
        p = a0 + (a1 - a0) * i / n
        cc = (p, h / 2, at) if ax == "x" else (at, h / 2, p)
        box("Montante", cc, (0.05, h, 0.06) if ax == "x" else (0.06, h, 0.05), PRETO)
    for y in ([0.03, h - 0.03] if h > 2 else [h + 0.02]):
        cc = ((a0 + a1) / 2, y, at) if ax == "x" else (at, y, (a0 + a1) / 2)
        box("Travessa", cc, (a1 - a0, 0.05, 0.07) if ax == "x" else (0.07, 0.05, a1 - a0), PRETO if h > 2 else ACO, bevel=0.01)


def portas():
    """Folhas de porta fechadas, uma por item de "doors" da planta. O Godot as abre e fecha."""
    for d in L["doors"]:
        (hx, hz), (tx, tz) = d["hinge"], d["to"]
        ao_longo_x = abs(tx - hx) > abs(tz - hz)
        comp = abs(tx - hx) + abs(tz - hz) - 0.02
        cx, cz = (hx + tx) / 2, (hz + tz) / 2
        nome = "Porta_" + d["id"]

        def peca(c_ao_longo, y, c_normal, s_ao_longo, s_y, s_normal, m, bev):
            # coordenadas no sistema da porta: "ao longo" da folha e "normal" (espessura)
            if ao_longo_x:
                return box(nome, (cx + c_ao_longo, y, cz + c_normal), (s_ao_longo, s_y, s_normal), m, bevel=bev)
            return box(nome, (cx + c_normal, y, cz + c_ao_longo), (s_normal, s_y, s_ao_longo), m, bevel=bev)

        p = [peca(0, 1.12, 0, comp, 2.24, 0.045, MADEIRA, 0.008)]
        sinal = 1 if (tx - hx) + (tz - hz) > 0 else -1  # a maçaneta fica longe da dobradiça
        for lado in (-1, 1):
            for y, h in ((0.62, 0.8), (1.62, 0.9)):
                p.append(peca(0, y, lado * 0.026, comp * 0.72, h, 0.012, MADEIRA, 0.004))
            p.append(peca(sinal * (comp / 2 - 0.09), 1.0, lado * 0.035, 0.05, 0.06, 0.03, LATAO, 0.006))
            p.append(peca(sinal * (comp / 2 - 0.15), 1.0, lado * 0.06, 0.14, 0.022, 0.022, LATAO, 0.005))
        juntar(nome, p)


# ---------------------------------------------------------------- mobília
def poltrona(nome, pos, giro, tecido, tombada=False):
    x, z = pos
    p = [
        box(nome, (x, 0.32, z), (0.82, 0.22, 0.78), tecido, bevel=0.04, seg=3),
        box(nome, (x, 0.47, z - 0.02), (0.62, 0.12, 0.66), tecido, bevel=0.05, seg=3),
        box(nome, (x, 0.85, z + 0.33), (0.82, 0.85, 0.16), tecido, bevel=0.06, seg=3, sub=1),
    ]
    for s in (-1, 1):
        p.append(box(nome, (x + s * 0.36, 0.55, z + 0.02), (0.12, 0.3, 0.72), tecido, bevel=0.05, seg=3))
        p.append(box(nome, (x + s * 0.38, 0.95, z + 0.2), (0.08, 0.55, 0.3), tecido, bevel=0.03, seg=3, sub=1))
        for sz in (-1, 1):
            p.append(cyl(nome, (x + s * 0.34, 0.1, z + sz * 0.32), 0.025, 0.2, MADEIRA, r2=0.018))
    o = juntar(nome, p)
    girar(o, giro, (x, 0, z))
    if tombada:
        pv = o.matrix_world.translation.copy()
        o.matrix_world = Matrix.Translation(Vector((0, 0, 0.42))) @ Matrix.Translation(pv) @ Matrix.Rotation(math.radians(80), 4, "Y") @ Matrix.Translation(-pv) @ o.matrix_world
    return o


def suite():
    # A suíte ocupa x 8-13; os móveis foram desenhados para x 0-8 e são deslocados em grupo.
    desloc(6.5, 0)
    # cama com cabeceira capitonê
    p =[box("Cama", (4.0, 0.22, 1.25), (2.2, 0.34, 2.3), MADEIRA, bevel=0.02)]
    p.append(box("Cama", (4.0, 0.55, 1.25), (2.1, 0.26, 2.2), LINHO, bevel=0.07, seg=4))
    cab = box("Cabeceira", (4.0, 0.75, 0.08), (2.5, 1.45, 0.16), VELUDO, bevel=0.05, seg=3)
    bm = bmesh.new()
    bm.from_mesh(cab.data)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=12, use_grid_fill=True)
    bm.to_mesh(cab.data)
    bm.free()
    for v in cab.data.vertices:
        if v.co.y < 0.0 and -0.3 < v.co.z < 0.6:  # face voltada para a cama (Blender -y)
            gx, gz = (v.co.x + 1.25) / 0.25, (v.co.z + 0.725) / 0.25
            if abs(gx - round(gx)) < 0.15 and abs(gz - round(gz)) < 0.15:
                v.co.y += 0.025
    p.append(cab)
    for x in (2.95, 5.05):
        for z in (0.2, 2.35):
            p.append(cyl("Cama", (x, 0.04, z), 0.035, 0.08, LATAO))
    juntar("Cama", p)
    for x, ang in ((3.5, 8), (4.5, -5)):
        t = box("Travesseiro", (x, 0.76, 0.42), (0.72, 0.16, 0.42), LINHO, bevel=0.07, seg=4, sub=1)
        girar(t, ang, (x, 0, 0.42))
    # edredom amarrotado, puxado para o lado leste
    # O colchão vai de x 2.95 a 5.05 e de z 0.15 a 2.35, com o topo em 0.68. A coberta fica
    # sempre ACIMA dele (dobras só para cima, espessura para fora) e o que sobra cai na vertical,
    # rente à lateral leste e ao pé da cama (dentro da área sólida da cama: a Clara não atravessa).
    bpy.ops.mesh.primitive_grid_add(x_subdivisions=36, y_subdivisions=36, size=1)
    du = _new(bpy.context.object, VELUDO, "Edredom")
    du.scale = (1.7, 1.9, 1)
    bpy.ops.object.transform_apply(scale=True)
    X0, LADO, PE, TOPO = 4.7, 5.07, 2.37, 0.705
    for v in du.data.vertices:
        X = X0 + v.co.x            # posição na cama (coordenadas do Godot, antes do deslocamento)
        Z = 1.55 - v.co.y
        # dobras: duas ondas inclinadas, só para cima, mais um pouco de acaso
        dobra = (0.022 * (0.5 + 0.5 * math.sin(v.co.y * 8.5 + v.co.x * 5.0))
                 + 0.012 * (0.5 + 0.5 * math.sin(v.co.y * 21.0 - v.co.x * 13.0))
                 + random.uniform(0.0, 0.004))
        cai_lado = max(0.0, X - LADO)
        cai_pe = max(0.0, Z - PE)
        cai = max(cai_lado, cai_pe)
        h = TOPO + dobra * (1.0 - min(1.0, cai * 6.0))
        # perto da borda, a coberta já começa a arredondar para baixo
        h -= 0.03 * max(0.0, 1.0 - (LADO - X) / 0.08) if X < LADO else 0.0
        if cai > 0.0:
            h = TOPO - 0.03 - cai * 1.1
            X = min(X, LADO + 0.02 + 0.015 * math.sin(v.co.y * 10.0))
            Z = min(Z, PE + 0.02 + 0.015 * math.sin(v.co.x * 10.0))
        v.co.x = X - X0
        v.co.y = 1.55 - Z
        v.co.z = max(h, 0.12)
    du.location = g2b(X0, 0, 1.55)
    bpy.ops.object.transform_apply(location=True)
    esp = du.modifiers.new("esp", "SOLIDIFY")
    esp.thickness = 0.03
    esp.offset = 1.0           # cresce para fora (para cima), nunca para dentro do colchão
    sd = du.modifiers.new("sub", "SUBSURF")
    sd.levels = 1
    bpy.ops.object.shade_smooth()
    # mancha de sangue (o jogo esconde quando Clara leva o lençol)
    bpy.ops.mesh.primitive_circle_add(vertices=40, radius=0.45, fill_type="NGON", location=g2b(3.7, 0.686, 1.2))
    mc = _new(bpy.context.object, SANGUE, "Mancha")
    for v in mc.data.vertices:
        v.co.x *= 0.75 + 0.35 * random.random()
        v.co.y *= 0.75 + 0.35 * random.random()
    # criados-mudos e abajures
    for x in (2.6, 5.4):
        q = [box("CriadoMudo", (x, 0.3, 0.35), (0.55, 0.58, 0.45), MADEIRA, bevel=0.015)]
        q.append(box("CriadoMudo", (x, 0.36, 0.585), (0.48, 0.16, 0.02), MADEIRA, bevel=0.005))
        q.append(esfera("CriadoMudo", (x, 0.36, 0.6), 0.015, LATAO))
        q.append(cyl("Abajur", (x, 0.61, 0.35), 0.07, 0.03, LATAO))
        q.append(cyl("Abajur", (x, 0.78, 0.35), 0.012, 0.32, LATAO))
        juntar("CriadoMudo", q)
        cyl("Cupula", (x, 0.98, 0.35), 0.11, 0.22, CUPULA, r2=0.18, cap=False).modifiers.new("e", "SOLIDIFY").thickness = 0.004
    # cômoda com porta-retrato virado e perfumes (parede sul da suíte)
    desloc(10.4, -0.5)
    q =[box("Comoda", (1.2, 0.45, 6.65), (1.6, 0.86, 0.48), MADEIRA, bevel=0.015)]
    for r in range(3):
        for c in (-0.4, 0.4):
            q.append(box("Comoda", (1.2 + c, 0.2 + r * 0.25, 6.4), (0.74, 0.21, 0.02), MADEIRA, bevel=0.006))
            q.append(cyl("Comoda", (1.2 + c, 0.2 + r * 0.25, 6.385), 0.012, 0.03, LATAO, axis="z"))
    juntar("Comoda", q)
    box("PortaRetrato", (0.85, 0.895, 6.6), (0.22, 0.015, 0.28), LATAO, bevel=0.004)
    for i, (x, m) in enumerate(((1.4, VIDRO_AMBAR), (1.55, VIDRO))):
        torno("Perfume", (x, 0.88, 6.7), [(0, 0), (0.035, 0), (0.04, 0.02), (0.04, 0.09), (0.012, 0.11), (0.012, 0.14), (0, 0.14)], m)
    desloc()
    poltrona("PoltronaSuite", (12.3, 5.1), 45, VELUDO)
    box("TapeteSuite", (10.5, 0.006, 3.4), (2.8, 0.012, 1.8), mat("TapeteCinza", (0.11, 0.1, 0.11), 0.95), bevel=0.004)
    # janela com cortinas (parede leste)
    for z0, z1 in ((2.1, 2.75), (4.25, 4.9)):
        bpy.ops.mesh.primitive_grid_add(x_subdivisions=30, y_subdivisions=2, size=1)
        cu = _new(bpy.context.object, VELUDO, "Cortina")
        cu.scale = (z1 - z0, 2.95, 1)
        bpy.ops.object.transform_apply(scale=True)
        for v in cu.data.vertices:
            v.co.z = 0.04 * math.sin(v.co.x * 48)
        cu.rotation_euler = (math.radians(90), 0, math.radians(90))
        bpy.ops.object.transform_apply(rotation=True)
        cu.location = g2b(12.84, 1.55, (z0 + z1) / 2)
        cu.modifiers.new("e", "SOLIDIFY").thickness = 0.01
    cyl("Varao", (12.82, 3.05, 3.5), 0.015, 3.2, LATAO, axis="z")
    # bolsa de Clara, caída perto da cama
    desloc(6.5, 0)
    b =[box("Bolsa", (5.35, 0.045, 2.25), (0.3, 0.08, 0.16), COURO, bevel=0.025, seg=3)]
    b.append(box("Bolsa", (5.35, 0.09, 2.17), (0.06, 0.02, 0.02), LATAO, bevel=0.004))
    o = juntar("Bolsa", b)
    girar(o, 25, (5.35, 0, 2.25))
    # banheiro (x 5.5-8): banheira na parede norte, pia e espelho na parede leste
    desloc(-2.8, -2.95)
    tub =box("Banheira", (9.55, 0.36, 3.45), (1.72, 0.5, 0.8), LOUCA, bevel=0.12, seg=4)
    cut = box("Corte", (9.55, 0.55, 3.45), (1.55, 0.6, 0.64), LOUCA, bevel=0.1, seg=3)
    bo = tub.modifiers.new("oco", "BOOLEAN")
    bo.object = cut
    bo.operation = "DIFFERENCE"
    bpy.context.view_layer.objects.active = tub
    for md in list(tub.modifiers):
        bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.data.objects.remove(cut)
    for x in (8.85, 10.25):
        for z in (3.15, 3.75):
            esfera("PeBanheira", (x, 0.07, z), 0.06, LATAO, (1, 1.3, 1))
    cyl("Torneira", (10.32, 0.72, 3.45), 0.02, 0.18, LATAO)
    cyl("Torneira", (10.25, 0.8, 3.45), 0.015, 0.16, LATAO, axis="x")
    desloc(-3.0, 0.7)
    q =[box("Pia", (10.72, 0.42, 1.8), (0.48, 0.8, 0.66), MADEIRA, bevel=0.01)]
    q.append(box("Pia", (10.7, 0.84, 1.8), (0.54, 0.04, 0.72), MARMORE, bevel=0.008))
    q.append(esfera("Pia", (10.68, 0.85, 1.8), 0.16, LOUCA, (0.9, 0.35, 1.2)))
    juntar("Pia", q)
    cyl("Torneira", (10.9, 0.95, 1.8), 0.015, 0.18, LATAO)
    cyl("Torneira", (10.84, 1.03, 1.8), 0.012, 0.13, LATAO, axis="x")
    box("MolduraEspelho", (10.915, 1.65, 1.8), (0.03, 1.0, 0.8), LATAO, bevel=0.01)
    plano("Espelho", (10.895, 1.65, 1.8), 0.72, 0.92, ESPELHO, "x-")
    for z in (1.3, 2.3):
        cyl("Arandela", (10.9, 1.75, z), 0.04, 0.2, LAMPADA)
    desloc()
    cyl("Toalheiro", (6.75, 1.1, 0.12), 0.012, 1.2, LATAO, axis="x")
    box("Toalha", (6.6, 0.95, 0.14), (0.5, 0.35, 0.04), LINHO, bevel=0.015)


def sala():
    # A sala ocupa x 6-13, z 6.5-14 (a cozinha fica ao sul). Grupos desenhados para a sala antiga
    # são deslocados com desloc(); o resto já está nas coordenadas novas.
    desloc(4.5, -1.3)
    plano("TapeteSala", (5.0, 0.012, 11.9), 4.2, 3.0, TAPETE, "y+").modifiers.new("e", "SOLIDIFY").thickness = 0.01
    # sofá chesterfield (encosto ao sul, assento voltado para a mesa)
    p = [box("Sofa", (5.0, 0.24, 12.62), (2.5, 0.3, 0.9), VELUDO, bevel=0.04, seg=3)]
    for i in range(3):
        p.append(box("Sofa", (4.2 + i * 0.8, 0.45, 12.52), (0.78, 0.14, 0.7), VELUDO, bevel=0.05, seg=3, sub=1))
    enc = box("Sofa", (5.0, 0.68, 13.0), (2.5, 0.62, 0.22), VELUDO, bevel=0.06, seg=3)
    bm = bmesh.new()
    bm.from_mesh(enc.data)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=10, use_grid_fill=True)
    bm.to_mesh(enc.data)
    bm.free()
    for v in enc.data.vertices:
        if v.co.y > 0.05 and v.co.z > -0.15:
            gx, gz = (v.co.x + 1.25) / 0.22, (v.co.z + 0.31) / 0.18
            if abs(gx - round(gx)) < 0.18 and abs(gz - round(gz)) < 0.2:
                v.co.y -= 0.02
    p.append(enc)
    for s in (-1, 1):
        p.append(cyl("Sofa", (5.0 + s * 1.3, 0.62, 12.62), 0.16, 0.92, VELUDO, axis="z"))
        p.append(box("Sofa", (5.0 + s * 1.3, 0.35, 12.62), (0.3, 0.5, 0.9), VELUDO, bevel=0.04))
        for z in (12.25, 12.98):
            p.append(cyl("Sofa", (5.0 + s * 1.2, 0.04, z), 0.03, 0.08, LATAO))
    juntar("Sofa", p)
    sapato = [box("Sapato", (6.55, 0.03, 12.0), (0.08, 0.05, 0.22), BATOM, bevel=0.02), cyl("Sapato", (6.55, 0.05, 12.09), 0.008, 0.1, BATOM)]
    girar(juntar("SapatoClara", sapato), 70, (6.55, 0, 12.0))
    # mesa de centro, taças e garrafa
    p = [box("MesaCentro", (5.0, 0.39, 11.3), (1.4, 0.035, 0.75), MARMORE_NEGRO, bevel=0.01)]
    for sx in (-1, 1):
        for sz in (-1, 1):
            p.append(box("MesaCentro", (5.0 + sx * 0.66, 0.19, 11.3 + sz * 0.34), (0.025, 0.38, 0.025), LATAO))
    p.append(box("MesaCentro", (5.0, 0.06, 11.3), (1.35, 0.02, 0.7), LATAO))
    juntar("MesaCentro", p)
    taca = [(0, 0), (0.035, 0), (0.036, 0.006), (0.005, 0.01), (0.004, 0.09), (0.03, 0.12), (0.04, 0.15), (0.036, 0.19)]
    for c in ((4.6, 0.41, 11.2), (5.3, 0.41, 11.45), (5.6, 0.41, 11.1)):
        torno("Taca", c, taca, VIDRO, espessura=0.002)
    t = torno("TacaBatom", (4.9, 0.41, 11.05), taca, VIDRO, espessura=0.002)
    m = cyl("TacaBatom_marca", (4.9, 0.6, 11.05 - 0.034), 0.012, 0.012, BATOM, verts=8)
    bpy.context.view_layer.objects.active = t
    for md in list(t.modifiers):
        bpy.ops.object.modifier_apply(modifier=md.name)
    juntar("TacaBatom", [t, m])
    g = torno("Garrafa", (5.35, 0.45, 11.2), [(0, 0), (0.045, 0), (0.048, 0.02), (0.048, 0.2), (0.02, 0.27), (0.016, 0.33), (0, 0.33)], VIDRO_GARRAFA)
    g.rotation_euler = (0, math.radians(90), math.radians(20))
    # cacos de vidro e poltrona tombada
    for i in range(14):
        cy = box("Caco", (7.0 + random.random() * 0.9, 0.004, 12.5 + random.random() * 0.9), (0.03 + random.random() * 0.04, 0.004, 0.02 + random.random() * 0.03), VIDRO)
        girar(cy, random.random() * 180, (cy.location.x - OFF[0], 0, -cy.location.y - OFF[1]))
    poltrona("PoltronaCaida", (7.6, 13.8), 35, VELUDO_VERDE, tombada=True)
    # mesa lateral com o convite, na passagem entre a circulação e a sala
    desloc(-1.0, -0.6)
    p =[cyl("MesaLateral", (8.6, 0.58, 7.6), 0.3, 0.03, MADEIRA), cyl("MesaLateral", (8.6, 0.3, 7.6), 0.04, 0.56, LATAO), cyl("MesaLateral", (8.6, 0.015, 7.6), 0.2, 0.03, LATAO)]
    juntar("MesaLateral", p)
    box("Convite", (8.6, 0.6, 7.6), (0.2, 0.004, 0.14), PAPEL, bevel=0.001)
    box("ConviteFaixa", (8.6, 0.603, 7.6), (0.2, 0.002, 0.01), LATAO)
    # bar (parede oeste da sala, x 6)
    desloc(6.0, 0)
    p = [box("Bar", (0.55, 0.52, 10.5), (0.7, 1.0, 3.2), MADEIRA, bevel=0.015)]
    p.append(box("Bar", (0.55, 1.04, 10.5), (0.76, 0.04, 3.26), MARMORE_NEGRO, bevel=0.01))
    for i in range(6):
        p.append(box("Bar", (0.92, 0.5, 9.2 + i * 0.52), (0.02, 0.8, 0.48), MADEIRA, bevel=0.005))
        p.append(cyl("Bar", (0.94, 0.55, 9.2 + i * 0.52 + 0.18), 0.008, 0.12, LATAO))
    juntar("Bar", p)
    garrafa = [(0, 0), (0.04, 0), (0.042, 0.01), (0.042, 0.2), (0.018, 0.25), (0.014, 0.31), (0, 0.31)]
    for i in range(7):
        torno("Garrafa", (0.4 + random.random() * 0.25, 1.06, 9.1 + i * 0.4), garrafa, [VIDRO_AMBAR, VIDRO_GARRAFA, VIDRO][i % 3])
    box("NeonBar", (0.1, 2.4, 10.5), (0.04, 0.04, 2.6), NEON)
    # quadro da Élodie, na mesma parede, depois do bar
    desloc(6.0, -0.4)
    p = [box("MolduraElodie", (0.1, 1.75, 13.6), (0.06, 1.5, 1.22), LATAO, bevel=0.025, seg=3)]
    juntar("MolduraElodie", p)
    plano("QuadroElodie", (0.135, 1.75, 13.6), 1.0, 1.3, QUADRO_EL, "x+")
    cyl("LuzQuadro", (0.25, 2.6, 13.6), 0.02, 0.7, LATAO, axis="z")
    desloc()
    # aparador com toca-discos sob a coleção (parede norte da sala, ao lado da porta da suíte)
    p = [box("Aparador", (11.5, 0.33, 6.7), (2.8, 0.6, 0.45), MADEIRA, bevel=0.012)]
    for i in range(3):
        p.append(box("Aparador", (10.55 + i * 0.95, 0.33, 6.935), (0.9, 0.5, 0.02), MADEIRA, bevel=0.004))
    for x in (10.2, 12.8):
        p.append(box("Aparador", (x, 0.015, 6.7), (0.05, 0.03, 0.4), LATAO))
    juntar("Aparador", p)
    box("TocaDiscos", (10.8, 0.68, 6.7), (0.45, 0.1, 0.36), MADEIRA, bevel=0.01)
    cyl("Disco", (10.75, 0.735, 6.7), 0.15, 0.006, PRETO, verts=40)
    for i, x in enumerate((10.4, 11.45, 12.45)):
        box("Moldura", (x, 1.8, 6.45), (0.9, 0.75, 0.05), LATAO, bevel=0.015)
        plano("Quadro", (x, 1.8, 6.48), 0.78, 0.62, mat("Abstrato%d" % i, tex=TEX["abstrato"][i], rough=0.8), "z+")
    # caixa de som, no canto junto ao vidro da sacada
    desloc(-0.8, -0.2)
    p =[box("CaixaSom", (13.5, 0.55, 7.6), (0.42, 1.1, 0.38), PRETO, bevel=0.01)]
    for y, r in ((0.35, 0.12), (0.72, 0.08), (0.95, 0.035)):
        p.append(cyl("CaixaSom", (13.28, y, 7.6), r, 0.03, mat("Cone", (0.05, 0.05, 0.05), 0.7), axis="x"))
    juntar("CaixaSom", p)
    box("LedSom", (13.285, 1.05, 7.75), (0.005, 0.02, 0.02), mat("Led", (0.2, 1.0, 0.4), emit=6))
    desloc()
    # luminárias de chão e lustre
    for x, z in ((7.7, 11.9), (12.4, 13.6)):
        juntar("Luminaria", [cyl("Luminaria", (x, 0.02, z), 0.16, 0.03, LATAO), cyl("Luminaria", (x, 0.8, z), 0.014, 1.55, LATAO)])
        cyl("CupulaLuminaria", (x, 1.65, z), 0.16, 0.3, CUPULA, r2=0.22, cap=False).modifiers.new("e", "SOLIDIFY").thickness = 0.004
    desloc(3.0, -2.0)
    lustre = [cyl("Lustre", (6.5, 3.0, 12.0), 0.01, 0.4, LATAO)]
    bpy.ops.mesh.primitive_torus_add(major_radius=0.45, minor_radius=0.015, location=g2b(6.5, 2.75, 12.0))
    lustre.append(_new(bpy.context.object, LATAO, "Lustre"))
    juntar("Lustre", lustre)
    for i in range(8):
        a = i / 8 * math.tau
        cyl("Vela", (6.5 + math.cos(a) * 0.45, 2.82, 12.0 + math.sin(a) * 0.45), 0.012, 0.1, LAMPADA, verts=8)
    desloc()
    # planta junto ao vidro da sacada
    for x, z in ((12.5, 8.4),):
        torno("VasoPlanta", (x, 0, z), [(0, 0), (0.2, 0), (0.26, 0.5), (0.27, 0.52), (0, 0.52)], TERRA)
        folhas = []
        for k in range(14):
            a = random.random() * math.tau
            rr = random.random() * 0.25
            folhas.append(esfera("Folha", (x + math.cos(a) * rr, 0.75 + random.random() * 0.9, z + math.sin(a) * rr), 0.12, FOLHA, (1.0, 0.25, 0.6), seg=8))
        juntar("Planta", folhas)
    # sacada (x 13-16): duas espreguiçadeiras deitadas no sentido leste-oeste, longe da porta
    x = 14.6
    for zc in (7.9, 11.6):
        p = [box("Espreguicadeira", (x, 0.2, zc), (0.68, 0.06, 1.75), ACO, bevel=0.01)]
        for k in range(9):
            p.append(box("Espreguicadeira", (x, 0.25, zc - 0.75 + k * 0.17), (0.64, 0.025, 0.13), MADEIRA_CLARA, bevel=0.005))
        for sx in (-1, 1):
            for sz in (-1, 1):
                p.append(box("Espreguicadeira", (x + sx * 0.3, 0.1, zc + sz * 0.8), (0.03, 0.2, 0.03), ACO))
        girar(juntar("Espreguicadeira", p), 90, (x, 0, zc))


def escritorio():
    # Escritório em x 0-5.5, z 0-6.5: mesa junto à parede norte, estante na parede leste.
    desloc(-14.25, -7.0)
    p = [box("Mesa", (17.0, 0.76, 8.0), (1.8, 0.04, 0.85), MADEIRA, bevel=0.012)]
    p.append(box("Mesa", (17.0, 0.783, 8.0), (1.5, 0.006, 0.6), COURO))
    for x in (16.35, 17.65):
        p.append(box("Mesa", (x, 0.37, 8.0), (0.48, 0.74, 0.78), MADEIRA, bevel=0.01))
        for r in range(3):
            p.append(box("Mesa", (x, 0.15 + r * 0.22, 8.395), (0.42, 0.18, 0.02), MADEIRA, bevel=0.004))
            p.append(cyl("Mesa", (x, 0.15 + r * 0.22, 8.41), 0.01, 0.025, LATAO, axis="z"))
    p.append(box("Mesa", (17.0, 0.45, 7.68), (0.85, 0.55, 0.03), MADEIRA))
    juntar("Mesa", p)
    p = [box("Monitor", (17.0, 1.04, 7.74), (0.72, 0.44, 0.03), PRETO, bevel=0.006), cyl("Monitor", (17.0, 0.88, 7.78), 0.02, 0.18, PRETO), box("Monitor", (17.0, 0.79, 7.8), (0.22, 0.012, 0.16), PRETO, bevel=0.004)]
    juntar("Monitor", p)
    plano("TelaCFTV", (17.0, 1.04, 7.757), 0.68, 0.4, TELA_CFTV, "z+")
    box("Teclado", (17.0, 0.795, 8.12), (0.44, 0.015, 0.14), PRETO, bevel=0.004)
    box("Caderno", (17.6, 0.8, 8.15), (0.22, 0.025, 0.3), mat("CapaCaderno", (0.3, 0.07, 0.05), 0.5), bevel=0.006)
    box("CanetaTinteiro", (17.72, 0.818, 8.12), (0.012, 0.012, 0.14), LATAO)
    juntar("AbajurBanker", [cyl("Banker", (16.3, 0.8, 7.7), 0.07, 0.02, LATAO), cyl("Banker", (16.3, 0.95, 7.7), 0.01, 0.3, LATAO)])
    cyl("CupulaBanker", (16.3, 1.1, 7.7), 0.06, 0.32, BANKER, axis="x").scale = (1, 1, 0.6)
    poltrona("CadeiraEscritorio", (17.0, 8.95), 0, COURO)
    box("TapeteEscritorio", (17.0, 0.006, 8.9), (2.6, 0.012, 2.4), mat("TapeteVerde", (0.04, 0.07, 0.06), 0.95), bevel=0.004)
    desloc(-14.5, -6.1)
    p = [box("Estante", (19.9, 1.2, 9.5), (0.04, 2.4, 3.8), MADEIRA), box("Estante", (19.72, 2.39, 9.5), (0.4, 0.03, 3.8), MADEIRA, bevel=0.005)]
    for z in (7.62, 11.38):
        p.append(box("Estante", (19.72, 1.2, z), (0.4, 2.4, 0.04), MADEIRA, bevel=0.005))
    juntar("Estante", p)
    cores = [mat("Livro%d" % i, c, 0.7) for i, c in enumerate([(0.25, 0.04, 0.04), (0.05, 0.08, 0.15), (0.12, 0.1, 0.06), (0.04, 0.12, 0.07), (0.3, 0.25, 0.18), (0.08, 0.04, 0.08)])]
    livros = []
    for r in range(5):
        y0 = 0.12 + r * 0.46
        livros.append(box("Prateleira", (19.72, y0 - 0.02, 9.5), (0.38, 0.03, 3.72), MADEIRA))
        z = 7.7
        while z < 11.3:
            w = 0.03 + random.random() * 0.05
            h = 0.24 + random.random() * 0.14
            if random.random() < 0.08:
                z += 0.12
                continue
            livros.append(box("Livro", (19.74, y0 + h / 2, z + w / 2), (0.26, h, w), cores[random.randrange(6)], bevel=0.003, seg=1))
            z += w + 0.004
    juntar("Livros", livros)
    desloc()


def cozinha():
    """Cozinha americana no canto sudeste da sala: bancada na parede leste e ilha com banquetas."""
    desloc(-1.0, 3.9)
    LACA = mat("LacaGrafite", (0.035, 0.035, 0.04), 0.3)
    # geladeira de inox
    p = [box("Geladeira", (13.6, 1.0, 10.575), (0.64, 2.0, 0.74), ACO, bevel=0.015)]
    p.append(box("Geladeira", (13.27, 1.42, 10.575), (0.01, 0.01, 0.72), PRETO))
    for y0, y1 in ((0.15, 1.35), (1.5, 1.95)):
        p.append(cyl("Geladeira", (13.24, (y0 + y1) / 2, 10.88), 0.012, y1 - y0, CROMO))
    juntar("Geladeira", p)
    # bancada: armários grafite, tampo de mármore, cuba e cooktop
    p = [box("Bancada", (13.62, 0.43, 12.325), (0.6, 0.86, 2.75), LACA, bevel=0.01)]
    p.append(box("Bancada", (13.6, 0.885, 12.325), (0.66, 0.04, 2.79), MARMORE, bevel=0.006))
    for i in range(5):
        z = 11.0 + i * 0.55 + 0.275
        p.append(box("Bancada", (13.31, 0.45, z), (0.02, 0.76, 0.53), LACA, bevel=0.004))
        p.append(box("Bancada", (13.29, 0.8, z), (0.015, 0.015, 0.3), LATAO))
    juntar("Bancada", p)
    box("Cuba", (13.62, 0.9, 12.95), (0.42, 0.012, 0.55), CROMO, bevel=0.01)
    cyl("Torneira", (13.85, 1.05, 12.95), 0.014, 0.32, CROMO)
    cyl("Torneira", (13.75, 1.2, 12.95), 0.011, 0.22, CROMO, axis="x")
    box("Cooktop", (13.62, 0.91, 11.62), (0.52, 0.012, 0.62), MARMORE_NEGRO, bevel=0.004)
    for dz in (-0.15, 0.15):
        for dx in (-0.12, 0.12):
            bpy.ops.mesh.primitive_torus_add(major_radius=0.08, minor_radius=0.006, location=g2b(13.62 + dx, 0.918, 11.62 + dz))
            _new(bpy.context.object, PRETO, "Boca")
    box("Revestimento", (13.91, 1.2, 12.325), (0.02, 0.6, 2.75), MARMORE_NEGRO)
    box("Coifa", (13.7, 2.15, 11.62), (0.45, 0.35, 0.62), ACO, bevel=0.01)
    box("Coifa", (13.8, 2.75, 11.62), (0.22, 0.85, 0.3), ACO, bevel=0.005)
    # prateleira aberta com louça
    box("Prateleira", (13.75, 1.75, 12.85), (0.3, 0.03, 1.4), MADEIRA, bevel=0.004)
    for k in range(5):
        torno("Pote", (13.75, 1.77, 12.3 + k * 0.26), [(0, 0), (0.05, 0), (0.06, 0.12), (0, 0.12)], [LOUCA, VIDRO_AMBAR][k % 2])
    # ilha com tampo de mármore e banquetas
    p = [box("Ilha", (11.95, 0.44, 12.0), (0.8, 0.88, 2.4), LACA, bevel=0.012)]
    p.append(box("Ilha", (11.9, 0.9, 12.0), (1.05, 0.045, 2.55), MARMORE, bevel=0.008))
    juntar("Ilha", p)
    for z in (11.3, 12.0, 12.7):
        juntar("Banqueta", [cyl("Banqueta", (11.1, 0.7, z), 0.18, 0.06, COURO), cyl("Banqueta", (11.1, 0.36, z), 0.022, 0.66, LATAO),
                            cyl("Banqueta", (11.1, 0.012, z), 0.19, 0.025, LATAO)])
    # pendentes sobre a ilha
    for z in (11.3, 12.0, 12.7):
        cyl("FioPendente", (11.9, 2.75, z), 0.004, 0.9, PRETO, verts=6)
        cyl("Pendente", (11.9, 2.2, z), 0.05, 0.22, LAMPADA, r2=0.12)
    # o que sobrou da festa: tábua, faca fora do lugar, fruteira
    box("Tabua", (11.85, 0.935, 11.45), (0.28, 0.025, 0.42), MADEIRA_CLARA, bevel=0.006)
    box("Faca", (11.75, 0.952, 11.5), (0.025, 0.006, 0.26), CROMO)
    torno("Fruteira", (11.9, 0.925, 12.5), [(0, 0), (0.08, 0), (0.17, 0.08), (0.18, 0.09), (0, 0.09)], LATAO)
    for k in range(4):
        esfera("Fruta", (11.9 + random.uniform(-0.08, 0.08), 1.0, 12.5 + random.uniform(-0.08, 0.08)), 0.045, mat("Fruta", (0.35, 0.05, 0.03), 0.4), seg=10)
    desloc()


def corredor():
    """Corredor do prédio (x 3-13, z 18-21), fora do apartamento: elevador na parede sul,
    escada de serviço no fim (leste) e a porta do vizinho."""
    p = [box("Elevador", (10.0, 1.25, 20.89), (1.6, 2.5, 0.08), LATAO, bevel=0.01)]
    for s in (-1, 1):
        p.append(box("PortaElevador", (10.0 + s * 0.31, 1.12, 20.84), (0.6, 2.22, 0.04), ACO, bevel=0.004))
    juntar("Elevador", p)
    box("IndicadorElevador", (10.0, 2.4, 20.83), (0.36, 0.1, 0.02), AMBAR_LUZ)
    box("BotaoElevador", (11.05, 1.15, 20.92), (0.1, 0.2, 0.03), LATAO, bevel=0.005)
    esfera("BotaoLuz", (11.05, 1.18, 20.86), 0.015, AMBAR_LUZ)
    p = [box("PortaServico", (12.9, 1.08, 19.5), (0.05, 2.16, 1.0), PORTA, bevel=0.01), box("PortaServico", (12.86, 1.0, 19.5), (0.04, 0.05, 0.8), ACO, bevel=0.01)]
    juntar("PortaServico", p)
    box("PlacaSaida", (12.91, 2.45, 19.5), (0.03, 0.14, 0.42), VERDE_SAIDA)
    # porta do vizinho que chamou a polícia
    p = [box("PortaVizinho", (5.0, 1.12, 20.9), (1.0, 2.24, 0.05), MADEIRA, bevel=0.01), box("PortaVizinho", (5.38, 1.0, 20.86), (0.14, 0.05, 0.04), LATAO, bevel=0.005)]
    juntar("PortaVizinho", p)
    box("NumeroVizinho", (5.0, 1.62, 20.86), (0.18, 0.1, 0.01), LATAO)
    box("NumeroCobertura", (8.35, 1.62, 18.1), (0.24, 0.1, 0.01), LATAO)
    box("Passadeira", (8.0, 0.006, 19.5), (9.4, 0.012, 1.4), mat("PassadeiraCorredor", (0.06, 0.05, 0.04), 0.95), bevel=0.004)
    for x in (5.5, 10.5):
        box("Luminaria", (x, H - 0.01, 19.5), (1.2, 0.02, 0.3), mat("PainelCorredor", (0.8, 0.95, 0.85), emit=2.0))


def hall():
    """Hall de entrada (x 6-8.5, z 14-18): console com espelho na parede leste."""
    p = [box("Console", (8.2, 0.8, 15.8), (0.38, 0.03, 1.4), MARMORE, bevel=0.006)]
    for sz in (-1, 1):
        p.append(box("Console", (8.2, 0.4, 15.8 + sz * 0.65), (0.3, 0.78, 0.03), LATAO))
    juntar("Console", p)
    torno("VasoHall", (8.2, 0.81, 15.5), [(0, 0), (0.06, 0), (0.09, 0.12), (0.05, 0.28), (0.06, 0.32), (0, 0.32)], MARMORE_NEGRO)
    for k in range(5):
        esfera("RosaMurcha", (8.2 + random.uniform(-0.05, 0.05), 1.2 + random.random() * 0.15, 15.5 + random.uniform(-0.08, 0.08)), 0.03, mat("Rosa", (0.2, 0.02, 0.04), 0.7), seg=8)
    bpy.ops.mesh.primitive_torus_add(major_radius=0.4, minor_radius=0.02, location=g2b(8.41, 1.6, 15.9), rotation=(0, math.radians(90), 0))
    _new(bpy.context.object, LATAO, "MolduraEspelhoHall")
    bpy.ops.mesh.primitive_circle_add(vertices=32, radius=0.39, fill_type="NGON", location=g2b(8.405, 1.6, 15.9), rotation=(0, math.radians(90), 0))
    _new(bpy.context.object, ESPELHO, "EspelhoHall")
    box("Passadeira", (7.25, 0.006, 16.0), (1.2, 0.012, 3.6), mat("Passadeira", (0.18, 0.03, 0.04), 0.95), bevel=0.004)
    box("Luminaria", (7.25, H - 0.01, 16.0), (0.3, 0.02, 1.6), mat("PainelLuz", (0.85, 0.92, 1.0), emit=3.0))


def finalizar():
    """Aplica modificadores e junta tudo que é estático num só objeto por cômodo-material."""
    estaticos = [o for o in bpy.data.objects if o.type == "MESH" and o.name.split(".")[0] not in DINAMICOS]
    for o in bpy.data.objects:
        if o.type != "MESH":
            continue
        bpy.context.view_layer.objects.active = o
        for md in list(o.modifiers):
            try:
                bpy.ops.object.modifier_apply(modifier=md.name)
            except RuntimeError:
                o.modifiers.remove(md)
    bpy.ops.object.select_all(action="DESELECT")
    for o in estaticos:
        o.select_set(True)
    bpy.context.view_layer.objects.active = estaticos[0]
    bpy.ops.object.join()
    bpy.context.object.name = "Apartamento"
    for o in bpy.data.objects:
        if o.type == "MESH" and o.name.split(".")[0] in DINAMICOS:
            o.name = o.name.split(".")[0]
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")


arquitetura()
suite()
sala()
escritorio()
cozinha()
hall()
corredor()
portas()
finalizar()
out = os.path.join(RAIZ, "assets", "models", "apartamento.glb")
os.makedirs(os.path.dirname(out), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_apply=True, export_image_format="JPEG", export_jpeg_quality=85, export_lights=False, export_cameras=False)
tri = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for p in o.data.polygons)
print("OK", out, "triângulos:", tri, "tamanho MB:", round(os.path.getsize(out) / 1e6, 2))
