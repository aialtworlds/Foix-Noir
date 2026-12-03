"""Prepara um personagem riggado pela Tripo (esqueleto Mixamo) para o jogo.

Uso: blender -b -P art/blender/preparar_rig_tripo.py -- <entrada.glb> <saida.glb> [altura_m] [pasta_fotos]
Põe na altura pedida (a Tripo exporta com 1 m), pés no chão, e tira fotos de uma pose de
caminhada para conferir o rig (os mesmos ângulos usados para testar riggar_personagem.py).
"""
import bpy, os, sys, math
from mathutils import Vector, Matrix

a = sys.argv[sys.argv.index("--") + 1:]
ENT, SAI = a[0], a[1]
ALTURA = float(a[2]) if len(a) > 2 else 1.70
FOTOS = a[3] if len(a) > 3 else None

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ENT)
rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
# o importador do glTF cria uma esfera só para desenhar os ossos: não faz parte do personagem
for o in [o for o in bpy.data.objects if o.type == "MESH" and not any(md.type == "ARMATURE" for md in o.modifiers)]:
    print("removendo auxiliar", o.name)
    bpy.data.objects.remove(o)
for b in rig.pose.bones:
    b.custom_shape = None
malhas = [o for o in bpy.data.objects if o.type == "MESH"]
print("ossos", len(rig.data.bones), "malhas", [m.name for m in malhas])
print("alguns ossos", [b.name for b in rig.data.bones][:8])

# altura atual, medida na pose de repouso (com animação, o quadro atual pode estar agachado)
rig.data.pose_position = "REST"
bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get()
zs = []
for m in malhas:
    ev = m.evaluated_get(dg)
    zs += [(m.matrix_world @ v.co).z for v in ev.data.vertices]
h = max(zs) - min(zs)
k = ALTURA / h
print("altura original", round(h, 3), "fator", round(k, 3))
# escala tudo a partir da raiz e aplica a escala (ossos e malha juntos)
raizes = [o for o in bpy.data.objects if o.parent is None]
ANIMADO = len(bpy.data.actions) > 0
print("animacoes", [ac.name for ac in bpy.data.actions])


def curvas(ac):
    """F-curves de uma ação (Blender 4.4+ guarda em camadas/slots; antes, direto na ação)."""
    if hasattr(ac, "fcurves") and len(ac.fcurves):
        return list(ac.fcurves)
    res = []
    for camada in getattr(ac, "layers", []):
        for faixa in camada.strips:
            for cb in getattr(faixa, "channelbags", []):
                res += list(cb.fcurves)
    return res


# No jogo quem anda é o código: a animação não pode empurrar o quadril para a frente/lado.
# O osso Hips aponta para cima, então no espaço dele Y é a altura; X e Z são o deslocamento.
for ac in bpy.data.actions:
    for fc in curvas(ac):
        if "Hips" in fc.data_path and fc.data_path.endswith("location") and fc.array_index in (0, 2):
            # zero = posição de repouso (a corrida da Tripo vinha "no lugar", mas 88 cm à frente)
            v0 = 0.0
            for kp in fc.keyframe_points:
                kp.co.y = v0
                kp.handle_left.y = v0
                kp.handle_right.y = v0
            print("travado no lugar:", ac.name, fc.data_path, fc.array_index)
for o in raizes:
    o.scale = o.scale * k
    o.location = o.location * k
bpy.context.view_layer.update()
if not ANIMADO:
    # sem animação, a escala pode ser "assada" nos ossos e na malha; com animação, não (os passos
    # gravados ficariam do tamanho antigo), então ela fica guardada no objeto raiz
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
dg = bpy.context.evaluated_depsgraph_get()
zs = []
for m in malhas:
    ev = m.evaluated_get(dg)
    zs += [(m.matrix_world @ v.co).z for v in ev.data.vertices]
for o in raizes:
    o.location.z -= min(zs)
print("altura final", round(max(zs) - min(zs), 3))
rig.data.pose_position = "POSE"

os.makedirs(os.path.dirname(SAI), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=SAI, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=90,
                          export_skins=True, export_animations=ANIMADO, export_animation_mode="ACTIONS",
                          export_lights=False, export_cameras=False)
print("OK", SAI, "MB", round(os.path.getsize(SAI) / 1e6, 2))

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
    # para onde a personagem olha: a Tripo pode exportar olhando para -Y ou +Y; mede pelo nariz
    frente = -1

    def foto(nome, ang, dist=3.6, z=1.0, foco=Vector((0, 0, 0.88))):
        r = math.radians(ang)
        cam.location = foco + Vector((math.sin(r) * dist, frente * math.cos(r) * dist, z - foco.z))
        cam.rotation_euler = (foco - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(FOTOS, nome + ".png")
        bpy.ops.render.render(write_still=True)

    if ANIMADO:
        # um quadro no meio de cada animação, de lado
        for ac in bpy.data.actions:
            if rig.animation_data is None:
                rig.animation_data_create()
            rig.animation_data.action = ac
            if hasattr(rig.animation_data, "action_slot") and ac.slots:
                rig.animation_data.action_slot = ac.slots[0]
            f0, f1 = ac.frame_range
            sc.frame_set(int((f0 + f1) / 2))
            foto("anim_" + ac.name.replace("|", "_")[:30], 90)
        sys.exit(0)
    foto("tripo_tpose", 25)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    pb = rig.pose.bones

    def achar(sufixo):
        for b in pb:
            if b.name.replace(":", "").replace("_", "").lower().endswith(sufixo.lower()):
                return b
        return None

    def girar(sufixo, eixo_mundo, graus):
        b = achar(sufixo)
        if b is None:
            print("sem osso", sufixo)
            return
        M = (rig.matrix_world @ b.bone.matrix_local).to_3x3().normalized()
        eixo = M.inverted() @ eixo_mundo
        b.rotation_mode = "QUATERNION"
        b.rotation_quaternion = Matrix.Rotation(math.radians(graus), 4, eixo).to_quaternion()

    girar("LeftArm", Vector((0, 1, 0)), 70)
    girar("RightArm", Vector((0, -1, 0)), 70)
    girar("LeftUpLeg", Vector((1, 0, 0)), -30)
    girar("LeftLeg", Vector((1, 0, 0)), 25)
    girar("RightUpLeg", Vector((1, 0, 0)), 18)
    girar("RightLeg", Vector((1, 0, 0)), 25)
    girar("Head", Vector((0, 0, 1)), 25)
    bpy.ops.object.mode_set(mode="OBJECT")
    foto("tripo_pose_frente", 15)
    foto("tripo_pose_lado", 90)
    foto("tripo_rosto", 10, dist=0.8, z=1.55, foco=Vector((0, 0, 1.53)))
