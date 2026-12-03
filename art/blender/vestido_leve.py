"""Emagrece o vestido da Meshy (3 milhões de triângulos) em etapas, sem estourar 4 GB de RAM.
Uso: blender -b -P art/blender/vestido_leve.py -- <entrada.fbx> <saida.glb> [triangulos]
"""
import bpy, sys, gc
a = sys.argv[sys.argv.index("--") + 1:]
ENT, SAI = a[0], a[1]
ALVO = int(a[2]) if len(a) > 2 else 12000
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=ENT)
o = [x for x in bpy.data.objects if x.type == "MESH"][0]
bpy.context.view_layer.objects.active = o
o.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
o.data.calc_loop_triangles()
t = len(o.data.loop_triangles)
print("inicio", t)
# etapas de no máximo 10x cada: menos memória de uma vez
while t > ALVO * 1.1:
    r = max(ALVO / t, 0.1)
    d = o.modifiers.new("menos", "DECIMATE")
    d.ratio = r
    d.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=d.name)
    gc.collect()
    o.data.calc_loop_triangles()
    t = len(o.data.loop_triangles)
    print("etapa", t, flush=True)
for p in o.data.polygons:
    p.use_smooth = True
o.name = "Vestido"
bpy.ops.export_scene.gltf(filepath=SAI, export_format="GLB", use_selection=True)
print("OK", t)
