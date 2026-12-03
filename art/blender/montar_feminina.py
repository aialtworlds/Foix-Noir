"""Monta e rigga a personagem base feminina a partir das peças da Tripo.

Uso:  blender -b -P art/blender/montar_feminina.py -- [pasta_de_fotos]

Entrada: 02_personagens/Tripo_Feminina/{corpo,cabeca,maos,modulos_articulados}.glb
         (cada peça veio da Tripo num tamanho próprio, normalizada para ~1 unidade)
Saída:   assets/personagens/base_feminina.glb  (+ 02_personagens/Tripo_Feminina/base_feminina.blend, para editar)

Passos:
  1. acha os pontos de encaixe medindo o formato (pescoço, ponta dos antebraços, tornozelos);
  2. escala e posiciona cabeça, mãos e pés para casarem com o corpo (as peças se sobrepõem um
     pouco no encaixe, como em personagem modular: dá para trocar a cabeça sem mexer no corpo);
  3. põe tudo em 1,68 m, com os pés no chão;
  4. reduz triângulos e texturas para a Intel HD 4000;
  5. cria um esqueleto com os nomes do Mixamo (mixamorig:Hips, LeftArm...);
  6. pesa a pele nos ossos (pesos automáticos do Blender) e exporta.
Coordenadas do Blender: Z para cima, a personagem olha para -Y. O lado esquerdo dela é +X.
"""
import bpy, bmesh, os, sys, math
import numpy as np
from mathutils import Vector, Matrix

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", ".."))
ENT = os.path.join(RAIZ, "02_personagens", "Tripo_Feminina")
SAIDA = os.path.join(RAIZ, "assets", "personagens", "base_feminina.glb")
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
FOTOS = args[0] if args else None
ALTURA = 1.68

bpy.ops.wm.read_factory_settings(use_empty=True)


def importar(nome):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ENT, nome + ".glb"))
    novos = [o for o in bpy.data.objects if o not in antes]
    ms = [o for o in novos if o.type == "MESH"]
    for o in novos:
        if o.type != "MESH":
            bpy.data.objects.remove(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in ms:
        o.select_set(True)
        o.parent = None
    bpy.context.view_layer.objects.active = ms[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o = ms[0]
    o.name = nome
    return o


def pts(o):
    n = len(o.data.vertices)
    a = np.empty(n * 3)
    o.data.vertices.foreach_get("co", a)
    return a.reshape(n, 3)


def separar_soltos(o):
    """Separa as partes soltas de um objeto; devolve a lista de objetos."""
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    # o glTF duplica vértices nas costuras da textura; sem soldar, cada dedo vira "peça solta"
    bpy.ops.mesh.remove_doubles(threshold=1e-5)
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.separate(type="LOOSE")
    bpy.ops.object.mode_set(mode="OBJECT")
    return list(bpy.context.selected_objects)


def anel(P, mask):
    """Centro e raio médio (no plano XY) de um conjunto de vértices."""
    Q = P[mask]
    c = Q.mean(axis=0)
    r = np.sqrt(((Q[:, :2] - c[:2]) ** 2).sum(axis=1)).mean()
    return Vector(c), float(r), len(Q)


def transformar(o, M):
    o.data.transform(M)
    o.data.update()


def encaixar(o, c_peca, r_peca, eixo_peca, c_alvo, r_alvo, eixo_alvo, afundar, folga=0.97):
    """Escala a peça para o raio do alvo, gira o eixo dela para o eixo do alvo e põe o
    encaixe dentro do alvo, afundado 'afundar' ao longo do eixo do alvo."""
    s = r_alvo / r_peca * folga
    rot = eixo_peca.normalized().rotation_difference(eixo_alvo.normalized()).to_matrix().to_4x4()
    destino = c_alvo + eixo_alvo.normalized() * afundar
    M = Matrix.Translation(destino) @ rot @ Matrix.Scale(s, 4) @ Matrix.Translation(-c_peca)
    transformar(o, M)
    return s


# ------------------------------------------------------------------ 1. peças
corpo = importar("corpo")
cabeca = importar("cabeca")         # cabeça + olhos e cílios soltos (mantidos juntos)
maos = importar("maos")
modulos = importar("modulos_articulados")

B = pts(corpo)
zmin, zmax = B[:, 2].min(), B[:, 2].max()
Hc = zmax - zmin
print("corpo: altura", round(Hc, 3))

# As peças são fechadas: a ponta de cada encaixe é uma "tampa" que afina. Por isso o raio é
# medido numa fatia um pouco antes da ponta, e o centro, na própria ponta.
def fatia(P, z, faixa, extra=None):
    m = np.abs(P[:, 2] - z) < faixa
    if extra is not None:
        m &= extra
    return m


# pescoço (topo do corpo)
c_pesc, _, _ = anel(B, B[:, 2] > zmax - 0.01 * Hc)
_, r_pesc, n = anel(B, fatia(B, zmax - 0.035 * Hc, 0.006 * Hc))
print("pescoco", tuple(round(x, 3) for x in c_pesc), "raio", round(r_pesc, 4), n)

# tornozelos (base do corpo), um de cada lado; o raio é a média dos dois
torn = {}
for lado in (-1, 1):
    ld = np.sign(B[:, 0]) == lado
    c_t, _, _ = anel(B, (B[:, 2] < zmin + 0.01 * Hc) & ld)
    _, r_t, _ = anel(B, fatia(B, zmin + 0.035 * Hc, 0.006 * Hc, ld))
    torn[lado] = [c_t, r_t, 0]
r_med = (torn[-1][1] + torn[1][1]) / 2
for lado in (-1, 1):
    torn[lado][1] = r_med
    print("tornozelo", lado, tuple(round(x, 3) for x in torn[lado][0]), "raio", round(r_med, 4))


def lado_braco(P, lado, z0, z1):
    """Vértices do braço de um lado: separados do tronco por um vão no eixo X."""
    m = (P[:, 2] > z0) & (P[:, 2] < z1) & (np.sign(P[:, 0]) == lado)
    return m


# braços: acha, em fatias de altura, onde o braço está separado do tronco (vão em |x|)
XMAX = np.abs(B[:, 0]).max()


def fatias_braco(P, lado):
    """De cima para baixo, a partir da altura do ombro: enquanto houver um vão entre o
    tronco e a parte mais de fora (o braço), aquela fatia é braço. Para no primeiro
    pedaço sem vão abaixo da axila (fim do antebraço)."""
    res = []
    achou = False
    for z in np.arange(zmin + 0.93 * Hc, zmin + 0.5 * Hc, -0.005 * Hc):
        m = (np.abs(P[:, 2] - z) < 0.004 * Hc) & (np.sign(P[:, 0]) == lado)
        x = np.sort(np.abs(P[m, 0]))
        ok = False
        if len(x) >= 6:
            gaps = np.diff(x)
            i = int(np.argmax(gaps))
            if gaps[i] > 0.006 * Hc and x[i + 1] > 0.5 * XMAX:
                ok = True
                res.append((z, x[i + 1]))   # z e onde o braço começa (|x|)
        if ok:
            achou = True
        elif achou:
            # sem vão: ou o braço acabou (só sobra tronco/quadril) ou ainda é ombro
            fora = (np.abs(P[:, 2] - z) < 0.004 * Hc) & (np.sign(P[:, 0]) == lado) & (np.abs(P[:, 0]) > res[-1][1] - 0.002)
            if fora.sum() == 0:
                break
    return res


bracos = {}
for lado in (-1, 1):
    fs = fatias_braco(B, lado)
    z_axila = max(f[0] for f in fs)          # mais alto onde ainda há vão = axila
    x_braco = {round(f[0], 4): f[1] for f in fs}
    arm = (np.sign(B[:, 0]) == lado) & (B[:, 2] < z_axila)
    # só os vértices além do vão em cada altura
    sel = np.zeros(len(B), bool)
    for z, xb in fs:
        sel |= (np.abs(B[:, 2] - z) < 0.0026 * Hc) & (np.sign(B[:, 0]) == lado) & (np.abs(B[:, 0]) >= xb - 1e-6)
    A = B[sel]
    z_ponta = A[:, 2].min()
    c_ponta, _, _ = anel(B, sel & (B[:, 2] < z_ponta + 0.008 * Hc))
    m_acima = sel & (np.abs(B[:, 2] - (z_ponta + 0.07 * Hc)) < 0.01 * Hc)
    c_acima, _, _ = anel(B, m_acima)
    eixo = (c_ponta - c_acima).normalized()
    # raio: distância média ao eixo do antebraço, numa fatia um pouco acima da ponta
    m_r = sel & (np.abs(B[:, 2] - (z_ponta + 0.03 * Hc)) < 0.006 * Hc)
    Q = B[m_r] - np.array(c_acima)
    e = np.array(eixo)
    r_ponta = float(np.linalg.norm(Q - np.outer(Q @ e, e), axis=1).mean())
    # ombro e cotovelo medidos agora, antes de simplificar a malha
    m_omb = sel & (B[:, 2] > z_axila - 0.03 * Hc)
    c_omb = Vector(B[m_omb].mean(axis=0))
    z_meio = (z_axila + z_ponta) / 2 + 0.03 * Hc
    m_cot = sel & (np.abs(B[:, 2] - z_meio) < 0.012 * Hc)
    c_cot = Vector(B[m_cot].mean(axis=0))
    bracos[lado] = dict(z_axila=z_axila, c_ponta=c_ponta, r_ponta=r_ponta, eixo=eixo, c_omb=c_omb, c_cot=c_cot, sel=sel)
    print("braco", lado, "axila z", round(z_axila, 3), "ponta", tuple(round(x, 3) for x in c_ponta), "raio", round(r_ponta, 4))

# Cotovelo sem degrau: a ponta do braço do corpo afina aos poucos até a grossura do antebraço
# (que entra com 90% do raio do braço). Feito antes de simplificar a malha, nos mesmos vértices.
AFINA = 0.9
co = B.copy()
for lado in (-1, 1):
    b = bracos[lado]
    e = np.array(b["eixo"])
    c = np.array(b["c_ponta"])
    L = 0.09 * Hc
    for i in np.nonzero(b["sel"])[0]:   # só vértices do braço (separados do tronco)
        v = B[i] - c
        t = v @ e                       # > 0 além da ponta, < 0 acima dela
        radial = v - t * e
        if np.linalg.norm(radial) > 2.0 * b["r_ponta"]:
            continue
        d = -t
        if d > L:
            continue
        s = max(0.0, min(1.0, d / L))
        f = AFINA + (1 - AFINA) * (s * s * (3 - 2 * s))
        co[i] = c + t * e + radial * f
corpo.data.vertices.foreach_set("co", co.ravel())
corpo.data.update()

# ------------------------------------------------------------------ 2. encaixes
# cabeça: o anel de baixo do pescoço dela entra no pescoço do corpo
C = pts(cabeca)
cz0 = C[:, 2].min()
hcab = C[:, 2].max() - cz0
c_cab, _, _ = anel(C, C[:, 2] < cz0 + 0.01 * hcab)
_, r_cab, _ = anel(C, fatia(C, cz0 + 0.035 * hcab, 0.006 * hcab))
# Proporções-alvo (de uma mulher adulta), em unidades do corpo: o corpo vai do meio do
# pescoço ao tornozelo, cerca de 80% da altura total.
H_EST = Hc / 0.80

# cabeça: o tamanho vem da proporção (a cabeça da Tripo tem o pescoço fino demais para medir
# por ele): o topo da cabeça fica a 96% da altura, acima do tornozelo.
# eixos: "para fora da peça pelo encaixe" casa com "para dentro do alvo" (aqui, os dois para baixo)
s_alvo_cab = (0.96 * H_EST - (zmax - zmin) + 0.03 * Hc) / hcab
s_cab = encaixar(cabeca, c_cab, r_cab, Vector((0, 0, -1)), c_pesc, r_pesc, Vector((0, 0, -1)), 0.03 * Hc,
                 folga=s_alvo_cab * r_cab / r_pesc)
print("cabeca escala", round(s_cab, 3))

# O braço do corpo termina no cotovelo. O antebraço vem dos módulos articulados (as duas peças
# na altura de 60-75% dos módulos) e os pés, das duas peças mais baixas.
partes_mod = separar_soltos(modulos)
hmod = max(pts(o)[:, 2].max() for o in partes_mod)
antebracos, pes = [], []
for o in partes_mod:
    zc = pts(o)[:, 2].mean() / hmod
    if 0.6 < zc < 0.75:
        antebracos.append(o)
    elif zc < 0.1:
        pes.append(o)
    else:
        bpy.data.objects.remove(o)
print("antebracos", len(antebracos), "pes", len(pes))

ante_obj, punho_pre = {}, {}
for o in antebracos:
    P = pts(o)
    lado = int(np.sign(P[:, 0].mean()))
    zt, zb = P[:, 2].max(), P[:, 2].min()
    ha = zt - zb
    c_top, _, _ = anel(P, P[:, 2] > zt - 0.03 * ha)
    _, r_top, _ = anel(P, fatia(P, zt - 0.12 * ha, 0.04 * ha))
    b = bracos[lado]
    # mais fino e mais fundo que o braço: a borda do encaixe fica escondida dentro dele
    encaixar(o, c_top, r_top, Vector((0, 0, 1)), b["c_ponta"], b["r_ponta"], -b["eixo"], 0.045 * Hc, folga=AFINA)
    Q = pts(o)
    # ponta de baixo (punho) depois de encaixado: a mais longe do cotovelo, ao longo do braço
    d = (Q - np.array(b["c_ponta"])) @ np.array(b["eixo"])
    fim = d.max()
    c_pu, _, _ = anel(Q, d > fim - 0.01 * Hc)
    m_r = (d > fim - 0.06 * Hc) & (d < fim - 0.03 * Hc)
    Qr = Q[m_r] - np.array(c_pu)
    e = np.array(b["eixo"])
    r_pu = float(np.linalg.norm(Qr - np.outer(Qr @ e, e), axis=1).mean())
    punho_pre[lado] = (c_pu, r_pu)
    o.name = "Antebraco_" + ("E" if lado > 0 else "D")
    ante_obj[lado] = o
    print("antebraco", lado, "comprimento", round(fim, 3), "punho", tuple(round(x, 3) for x in c_pu), "raio", round(r_pu, 4))

# mãos: tamanho real (cerca de 10,8% da altura, do punho à ponta dos dedos), punho dentro do
# fim do antebraço, palma virada para a coxa
def achar_dedos(P, lado):
    """Juntas dos dedos na mão original da Tripo (dedos para baixo, palma para a frente,
    polegar para fora). Devolve {nome Mixamo: [base, junta, junta, ponta]}."""
    zb, zt = P[:, 2].min(), P[:, 2].max()
    hm = zt - zb
    F = P[P[:, 2] < zb + 0.36 * hm]                 # região dos 4 dedos (o polegar fica mais acima)
    # 4 grupos pela posição em X (k-médias simples em 1 dimensão)
    cs = np.quantile(F[:, 0], [0.125, 0.375, 0.625, 0.875])
    for _ in range(25):
        rot_ = np.argmin(np.abs(F[:, 0][:, None] - cs[None, :]), axis=1)
        cs = np.array([F[rot_ == i, 0].mean() for i in range(4)])
    fora = lado                                     # o polegar aponta para fora (mesmo sinal de X)
    ordem = np.argsort(-fora * cs)                  # indicador = o mais perto do polegar
    nomes = ["Index", "Middle", "Ring", "Pinky"]
    res = {}
    for nome, i in zip(nomes, ordem):
        G = F[rot_ == i]
        ponta = G[G[:, 2] < G[:, 2].min() + 0.01 * hm].mean(axis=0)
        topo = G[G[:, 2] > zb + 0.32 * hm].mean(axis=0)
        base = topo + np.array([0, 0, 0.09 * hm])   # a junta da base fica dentro da palma
        res[nome] = [Vector(base), Vector(base + (ponta - base) * 0.45), Vector(base + (ponta - base) * 0.75), Vector(ponta)]
    # polegar: o que fica além do indicador, para fora, entre 36% e 75% da altura da mão
    borda = fora * cs.max() if fora > 0 else -cs.min()
    esp = abs(cs[ordem[0]] - cs[ordem[1]])
    T = P[(P[:, 2] > zb + 0.30 * hm) & (P[:, 2] < zb + 0.75 * hm) & (fora * P[:, 0] > borda + 0.4 * esp)]
    if len(T) > 10:
        nota = fora * T[:, 0] * 0.6 - T[:, 2]
        ponta = T[nota > np.quantile(nota, 0.97)].mean(axis=0)
        raiz = np.array([fora * (borda - 0.3 * esp), P[:, 1].mean(), zb + 0.72 * hm])
        res["Thumb"] = [Vector(raiz), Vector(raiz + (ponta - raiz) * 0.4), Vector(raiz + (ponta - raiz) * 0.7), Vector(ponta)]
    print("dedos", lado, sorted(res))
    return res


dedos_pre = {}
partes_mao = separar_soltos(maos)
mao_obj = {}
for o in partes_mao:
    P = pts(o)
    lado = int(np.sign(P[:, 0].mean()))
    zt = P[:, 2].max()
    hm = zt - P[:, 2].min()
    c_p, _, _ = anel(P, P[:, 2] > zt - 0.015 * hm)
    dedos = Vector(P[P[:, 2] < P[:, 2].min() + 0.05 * hm].mean(axis=0))
    eixo_m = (c_p - dedos).normalized()      # da ponta dos dedos para o punho
    s_m = 0.108 * H_EST / hm
    c_pu, r_pu = punho_pre[lado]
    eixo_b = bracos[lado]["eixo"]
    rot = eixo_m.rotation_difference(-eixo_b).to_matrix().to_4x4()
    # gira em torno do eixo do braço: palma (que olhava para a frente) passa a olhar para dentro
    # (o eixo do braço aponta para baixo, por isso o sinal: polegar para a frente, palma para a coxa)
    giro = Matrix.Rotation(math.radians(lado * 90), 4, eixo_b)
    destino = c_pu - eixo_b * 0.015 * Hc
    Mh = Matrix.Translation(destino) @ giro @ rot @ Matrix.Scale(s_m, 4) @ Matrix.Translation(-c_p)
    dedos_pre[lado] = {k: [Mh @ v for v in vs] for k, vs in achar_dedos(P, lado).items()}
    transformar(o, Mh)
    print("mao", lado, "escala", round(s_m, 3))
    o.name = "Mao_" + ("E" if lado > 0 else "D")
    mao_obj[lado] = o

# pés: o topo de cada um entra no tornozelo
pe_obj = {}
for o in pes:
    P = pts(o)
    lado = int(np.sign(P[:, 0].mean()))
    zt = P[:, 2].max()
    hp = zt - P[:, 2].min()
    c_p, _, _ = anel(P, P[:, 2] > zt - 0.04 * hp)
    _, r_p, n_p = anel(P, P[:, 2] > zt - 0.3 * hp)
    print("pe", lado, "altura", round(hp, 3), "raio topo", round(r_p, 4), n_p)
    c_t, r_t, _ = torn[lado]
    encaixar(o, c_p, r_p, Vector((0, 0, 1)), c_t, r_t, Vector((0, 0, 1)), 0.01 * Hc, folga=1.0)
    o.name = "Pe_" + ("E" if lado > 0 else "D")
    pe_obj[lado] = o

# ------------------------------------------------------------------ 3. tamanho real
objs = [corpo, cabeca, ante_obj[-1], ante_obj[1], mao_obj[-1], mao_obj[1], pe_obj[-1], pe_obj[1]]
todos = np.vstack([pts(o) for o in objs])
z0, z1 = todos[:, 2].min(), todos[:, 2].max()
k = ALTURA / (z1 - z0)
cx, cy = (todos[:, 0].min() + todos[:, 0].max()) / 2, (todos[:, 1].min() + todos[:, 1].max()) / 2
M = Matrix.Scale(k, 4) @ Matrix.Translation(Vector((-cx, -cy, -z0)))
for o in objs:
    transformar(o, M)
print("altura final", ALTURA, "fator", round(k, 3))


def g(v):
    """Ponto medido antes da escala final -> coordenadas finais."""
    return M @ Vector(v)


# ------------------------------------------------------------------ 4. mais leve
alvo_tris = {"corpo": 12000, "cabeca": 9000, "Mao_D": 2500, "Mao_E": 2500, "Pe_D": 1200, "Pe_E": 1200,
             "Antebraco_D": 1500, "Antebraco_E": 1500}
for o in objs:
    o.data.calc_loop_triangles()
    t = len(o.data.loop_triangles)
    alvo = alvo_tris.get(o.name, 5000)
    if t > alvo * 1.1:
        d = o.modifiers.new("menos", "DECIMATE")
        d.ratio = alvo / t
        d.use_collapse_triangulate = True
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier=d.name)
    for p in o.data.polygons:
        p.use_smooth = True
for img in bpy.data.images:
    if img.size[0] > 1024:
        lim = 2048 if "75" in img.name else 1024   # o rosto (#75) fica com mais detalhe
        if img.size[0] > lim:
            img.scale(lim, lim)
            img.pack()

# ------------------------------------------------------------------ 5. esqueleto
P = pts(corpo)
H = ALTURA
pesc_f = g(c_pesc)
torn_f = {l: g(torn[l][0]) for l in (-1, 1)}
ponta_f = {l: g(bracos[l]["c_ponta"]) for l in (-1, 1)}
axila_f = {l: bracos[l]["z_axila"] * k + M.translation.z for l in (-1, 1)}

# virilha: altura mais baixa onde as duas pernas se juntam (há vértices perto de x = 0)
virilha = None
for z in np.arange(0.3 * H, 0.6 * H, 0.004):
    m = (np.abs(P[:, 2] - z) < 0.004) & (np.abs(P[:, 0]) < 0.01)
    if m.sum() > 3:
        virilha = z
        break
virilha = virilha or 0.47 * H
print("virilha z", round(virilha, 3))


def centro_fatia(z, lado, faixa=0.012, xmin=0.0, xmax=9.0):
    m = (np.abs(P[:, 2] - z) < faixa) & (np.sign(P[:, 0]) == lado) & (np.abs(P[:, 0]) > xmin) & (np.abs(P[:, 0]) < xmax)
    return Vector(P[m].mean(axis=0))


cab = pts(cabeca)
topo_cab = Vector((0, cab[:, 1].mean(), cab[:, 2].max()))
quadril = Vector((0, centro_fatia(virilha + 0.05 * H, 1).y, virilha + 0.05 * H))

arm = bpy.data.armatures.new("Esqueleto")
rig = bpy.data.objects.new("Esqueleto", arm)
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
EB = arm.edit_bones


def osso(nome, cabeca_o, cauda, pai=None):
    b = EB.new("mixamorig:" + nome)
    b.head, b.tail = Vector(cabeca_o), Vector(cauda)
    if pai:
        b.parent = EB["mixamorig:" + pai]
        b.use_connect = (b.parent.tail - b.head).length < 1e-4
    return b


z_ombro = pesc_f.z - 0.075 * H
peito = Vector((0, quadril.y, z_ombro - 0.06 * H))
osso("Hips", quadril, quadril + Vector((0, 0, 0.06 * H)))
sp = quadril.lerp(peito, 1 / 3)
sp1 = quadril.lerp(peito, 2 / 3)
osso("Spine", EB["mixamorig:Hips"].tail, sp1, "Hips")
osso("Spine1", sp1, peito, "Spine")
base_pesc = Vector((0, pesc_f.y, z_ombro + 0.03 * H))
osso("Spine2", peito, base_pesc, "Spine1")
osso("Neck", base_pesc, Vector((0, pesc_f.y, pesc_f.z - 0.01 * H)), "Spine2")
osso("Head", EB["mixamorig:Neck"].tail, Vector((0, pesc_f.y, pesc_f.z + 0.08 * H)), "Neck")
osso("HeadTop_End", EB["mixamorig:Head"].tail, topo_cab, "Head")

for lado, L in ((1, "Left"), (-1, "Right")):
    # ombro: um pouco abaixo da altura do ombro, sobre o braço logo acima da axila
    # ombro: sobre o braço, logo acima da axila
    c_omb = g(bracos[lado]["c_omb"])
    ombro = Vector((c_omb.x, base_pesc.y, axila_f[lado] + 0.035 * H))
    clav = Vector((lado * 0.02 * H, base_pesc.y - 0.01 * H, z_ombro + 0.01 * H))
    osso(L + "Shoulder", clav, ombro, "Spine2")
    # cotovelo: onde o braço do corpo termina (o antebraço dos módulos começa ali)
    cot = ponta_f[lado] + Vector((0, 0.008 * H, 0.01 * H))
    punho = g(punho_pre[lado][0])
    osso(L + "Arm", ombro, cot, L + "Shoulder")
    osso(L + "ForeArm", cot, punho, L + "Arm")
    dd = {k: [g(p) for p in v] for k, v in dedos_pre[lado].items()}
    osso(L + "Hand", punho, dd["Middle"][0], L + "ForeArm")
    for nome, js in dd.items():
        osso(L + "Hand" + nome + "1", js[0], js[1], L + "Hand")
        osso(L + "Hand" + nome + "2", js[1], js[2], L + "Hand" + nome + "1")
        osso(L + "Hand" + nome + "3", js[2], js[3], L + "Hand" + nome + "2")
    # perna
    up = Vector((lado * 0.09 * H, quadril.y, quadril.z - 0.02 * H))
    up.x = centro_fatia(virilha - 0.03 * H, lado, 0.01).x
    tor = torn_f[lado]
    joelho = centro_fatia((up.z + tor.z) / 2, lado, 0.012)
    joelho.y -= 0.01 * H   # joelho levemente para a frente (-Y)
    osso(L + "UpLeg", up, joelho, "Hips")
    osso(L + "Leg", joelho, tor, L + "UpLeg")
    pe = pts(pe_obj[lado])
    frente = Vector(pe[pe[:, 1] < pe[:, 1].min() + 0.01].mean(axis=0))
    base_dedo = Vector((tor.x, tor.y + (frente.y - tor.y) * 0.65, 0.025))
    osso(L + "Foot", tor, base_dedo, L + "Leg")
    osso(L + "ToeBase", base_dedo, Vector((frente.x, frente.y, 0.02)), L + "Foot")

bpy.ops.object.mode_set(mode="OBJECT")
for b in arm.bones:
    print("OSSO", b.name, tuple(round(x, 3) for x in b.head_local), "->", tuple(round(x, 3) for x in b.tail_local))

# ------------------------------------------------------------------ 6. pele nos ossos
for o in objs:
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    if o is cabeca:
        # a cabeça tem olhos e cílios soltos, e o cálculo automático falha nela: a cabeça
        # acompanha o osso Head, e só a base do pescoço se mistura com o osso Neck
        bpy.ops.object.parent_set(type="ARMATURE_NAME")
        gh = o.vertex_groups["mixamorig:Head"]
        gn = o.vertex_groups["mixamorig:Neck"]
        zj = rig.data.bones["mixamorig:Head"].head_local.z
        for v in o.data.vertices:
            t = min(1.0, max(0.0, (v.co.z - (zj - 0.03)) / 0.05))
            if t > 0:
                gh.add([v.index], t, "REPLACE")
            if t < 1:
                gn.add([v.index], 1 - t, "REPLACE")
        print("pesos cabeca: feitos a mao (Head/Neck)")
        continue
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    if o is corpo:
        # suaviza a passagem entre quadril e coxa (e o resto): a pele dobra mais por igual
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.mode_set(mode="WEIGHT_PAINT")
        bpy.ops.object.vertex_group_smooth(group_select_mode="ALL", factor=0.5, repeat=6, expand=0.2)
        bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
        bpy.ops.object.vertex_group_normalize_all(lock_active=False)
        bpy.ops.object.mode_set(mode="OBJECT")
        print("pesos do corpo suavizados")
    vazios = sum(1 for v in o.data.vertices if not v.groups)
    print("pesos", o.name, "vertices sem osso:", vazios, "de", len(o.data.vertices))
    if vazios > len(o.data.vertices) * 0.2:
        # o cálculo automático falhou: usa os envelopes dos ossos
        o.modifiers.clear()
        o.vertex_groups.clear()
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        rig.select_set(True)
        bpy.context.view_layer.objects.active = rig
        bpy.ops.object.parent_set(type="ARMATURE_ENVELOPE")
        print("  -> usei envelopes em", o.name)

# ------------------------------------------------------------------ 7. salvar
os.makedirs(os.path.dirname(SAIDA), exist_ok=True)
# o .blend (para editar à mão) fica fora de assets/: o Godot tentaria importá-lo e precisa do Blender configurado
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ENT, "base_feminina.blend"))
bpy.ops.export_scene.gltf(filepath=SAIDA, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=88,
                          export_skins=True, export_animations=False, export_lights=False, export_cameras=False)
tri = 0
for o in objs:
    o.data.calc_loop_triangles()
    tri += len(o.data.loop_triangles)
print("OK", SAIDA, "triangulos", tri, "MB", round(os.path.getsize(SAIDA) / 1e6, 2))

# ------------------------------------------------------------------ 8. fotos (pose de repouso e pose de teste)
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
        s = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
        s.data.energy = e
        s.rotation_euler = tuple(math.radians(x) for x in rot)
        sc.collection.objects.link(s)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    alvo = Vector((0, 0, 0.86))

    def foto(nome, ang, dist=3.4, z=0.95, foco=None, lente=50):
        a = math.radians(ang)
        f = foco or alvo
        cam.location = f + Vector((math.sin(a) * dist, -math.cos(a) * dist, z - f.z))
        cam.rotation_euler = (f - cam.location).to_track_quat("-Z", "Y").to_euler()
        cam.data.lens = lente
        sc.render.filepath = os.path.join(FOTOS, nome + ".png")
        bpy.ops.render.render(write_still=True)

    foto("repouso_frente", 0)
    foto("repouso_lado", 90)
    foto("rosto", 15, dist=0.9, z=1.55, foco=Vector((0, 0, 1.55)))
    # pose de teste: dobra cotovelo, joelho, gira cabeça e tronco
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    pb = rig.pose.bones
    pb["mixamorig:LeftForeArm"].rotation_mode = "XYZ"
    pb["mixamorig:LeftForeArm"].rotation_euler = (math.radians(-70), 0, 0)
    pb["mixamorig:RightArm"].rotation_mode = "XYZ"
    pb["mixamorig:RightArm"].rotation_euler = (math.radians(-60), 0, 0)
    pb["mixamorig:LeftUpLeg"].rotation_mode = "XYZ"
    pb["mixamorig:LeftUpLeg"].rotation_euler = (math.radians(-50), 0, 0)
    pb["mixamorig:LeftLeg"].rotation_mode = "XYZ"
    pb["mixamorig:LeftLeg"].rotation_euler = (math.radians(70), 0, 0)
    pb["mixamorig:Head"].rotation_mode = "XYZ"
    pb["mixamorig:Head"].rotation_euler = (0, math.radians(30), 0)
    pb["mixamorig:Spine1"].rotation_mode = "XYZ"
    pb["mixamorig:Spine1"].rotation_euler = (math.radians(15), 0, 0)
    # mão esquerda fechada (dedos dobrados) para testar os ossos dos dedos
    for nome in ("Index", "Middle", "Ring", "Pinky", "Thumb"):
        for j in (1, 2, 3):
            n = "mixamorig:LeftHand%s%d" % (nome, j)
            if n in pb:
                pb[n].rotation_mode = "XYZ"
                pb[n].rotation_euler = (math.radians(55 if nome != "Thumb" else 25), 0, 0)
    bpy.ops.object.mode_set(mode="OBJECT")
    foto("pose_frente", 20)
    foto("pose_lado", 90)
    mao = rig.pose.bones["mixamorig:LeftHand"]
    pm = rig.matrix_world @ mao.head
    foto("mao_fechada", 60, dist=0.6, z=pm.z + 0.1, foco=pm)
    cot = rig.matrix_world @ rig.pose.bones["mixamorig:LeftForeArm"].head
    foto("cotovelo", 70, dist=0.8, z=cot.z + 0.05, foco=cot)
    # sentada: as duas coxas para a frente e os joelhos dobrados (o pior caso do quadril)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    for L in ("Left", "Right"):
        pb["mixamorig:%sUpLeg" % L].rotation_mode = "XYZ"
        pb["mixamorig:%sUpLeg" % L].rotation_euler = (math.radians(-85), 0, 0)
        pb["mixamorig:%sLeg" % L].rotation_mode = "XYZ"
        pb["mixamorig:%sLeg" % L].rotation_euler = (math.radians(90), 0, 0)
    pb["mixamorig:Spine1"].rotation_euler = (0, 0, 0)
    bpy.ops.object.mode_set(mode="OBJECT")
    foto("sentada", 60, dist=2.6, z=0.8, foco=Vector((0, 0, 0.6)))
    # a mesma pose antes de suavizar os pesos não existe mais; compara com o desenho de cima
    foto("braco_frente", 0, dist=0.9, z=1.05, foco=Vector((0.22, 0, 1.0)))
