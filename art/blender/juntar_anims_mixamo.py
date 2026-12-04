"""Junta animações do Mixamo num GLB só (um esqueleto, uma animação por arquivo), para o Godot.

Baixe no Mixamo com o boneco padrão (Y Bot), "FBX Binary", "With Skin", 30 fps. "Without Skin"
NÃO serve: o esqueleto vem com a pose de descanso estragada e o Godot erra as rotações. Também
não use um personagem nosso enviado ao Mixamo com esqueleto próprio: a Clara saiu agachada.
No Godot, o .import do GLB usa assets/personagens/mixamo_bonemap.tres para passar tudo para a Clara.

Uso:
    blender -b -P art/blender/juntar_anims_mixamo.py -- <pasta com os .fbx> <saída .glb>
Os nomes (arquivo do Mixamo -> nome no jogo) ficam em NOMES, abaixo.
"""
import bpy, sys, os
a = sys.argv[sys.argv.index("--") + 1:]
PASTA, SAIDA = a[0], a[1]
NOMES = {"Getting Up": "levantar", "Kneeling Inspecting": "examinar", "Picking Up Object": "pegar",
         "Opening Door Inwards": "abrir_porta", "Pull Heavy Object": "arrastar"}
bpy.ops.wm.read_factory_settings(use_empty=True)
base = None
for arq, nome in NOMES.items():
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=os.path.join(PASTA, arq + ".fbx"))
    novos = [o for o in bpy.data.objects if o not in antes]
    arm = next(o for o in novos if o.type == "ARMATURE")
    act = arm.animation_data.action
    act.name = nome
    act.use_fake_user = True
    print("ACAO", nome, int(act.frame_range[1] - act.frame_range[0]), "quadros")
    # o FBX do Mixamo vem em cm (objeto com escala 0,01 e deitado): aplica escala/rotação no
    # esqueleto e passa o deslocamento dos ossos (só o quadril anda) para a mesma unidade
    esc = arm.scale.x
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    curvas = []
    for ly in act.layers:
        for st in ly.strips:
            for cb in st.channelbags:
                curvas += list(cb.fcurves)
    for fc in curvas:
        if fc.data_path.endswith(".location"):
            for k in fc.keyframe_points:
                k.co[1] *= esc
                k.handle_left[1] *= esc
                k.handle_right[1] *= esc
    if base is None:
        base = arm
        base.name = "Armature"
    else:
        for o in novos:
            bpy.data.objects.remove(o)
# cada ação vira uma faixa NLA do esqueleto base (o exportador gera uma animação por faixa)
base.animation_data.action = None
for act in bpy.data.actions:
    tr = base.animation_data.nla_tracks.new()
    tr.name = act.name
    st = tr.strips.new(act.name, int(act.frame_range[0]), act)
    st.name = act.name
# o boneco do Mixamo não vai para o jogo, só o esqueleto animado
for o in list(bpy.data.objects):
    if o.type == "MESH":
        bpy.data.objects.remove(o)
bpy.ops.export_scene.gltf(filepath=SAIDA, export_format="GLB", export_animation_mode="NLA_TRACKS", export_skins=True)
print("GLB OK", os.path.getsize(SAIDA) // 1024, "KB")
