"""Emagrece um modelo da Meshy que o emagrecer.py não consegue reduzir (só no Vagon, usa a placa).

Quando usar: o emagrecer.py devolve muito mais triângulos que o pedido. Acontece quando a
textura da Meshy vem em milhares de pedacinhos (ilhas de UV): o Decimate não corta através
deles. Aqui o modelo é reduzido sem a textura, ganha um mapa novo e a pintura do original é
"assada" nele (cor, relevo e rugosidade), como tirar um decalque.

Uso:
    blender -b -P art/blender/emagrecer_assando.py -- <entrada .fbx/.glb> <saída .glb> <tamanho_m> <triangulos> <textura_px> [foto.png]
"""
import bpy, bmesh, os, sys, math
from mathutils import Vector

a = sys.argv[sys.argv.index("--") + 1:]
ENTRADA, SAIDA, TAMANHO, TRIS, TEX = a[0], a[1], float(a[2]), int(a[3]), int(a[4])
FOTO = a[5] if len(a) > 5 else None
PASTA = os.path.dirname(ENTRADA)
NOME = os.path.splitext(os.path.basename(SAIDA))[0]

bpy.ops.wm.read_factory_settings(use_empty=True)
if ENTRADA.lower().endswith(".fbx"):
    bpy.ops.import_scene.fbx(filepath=ENTRADA)
else:
    bpy.ops.import_scene.gltf(filepath=ENTRADA)
for o in [o for o in bpy.data.objects if o.type != "MESH"]:
    bpy.data.objects.remove(o)
ms = [o for o in bpy.data.objects if o.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for o in ms:
    o.select_set(True)
bpy.context.view_layer.objects.active = ms[0]
if len(ms) > 1:
    bpy.ops.object.join()
alto = bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

# tamanho real, base no chão
me = alto.data
pts = [Vector(v.co) for v in me.vertices]
mn = Vector([min(p[i] for p in pts) for i in range(3)])
mx = Vector([max(p[i] for p in pts) for i in range(3)])
esc = TAMANHO / max(mx - mn)
centro = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
for v in me.vertices:
    v.co = (v.co - centro) * esc
me.update()
me.calc_loop_triangles()
antes = len(me.loop_triangles)

# religa as texturas soltas no original (é dele que a pintura vai sair)
def achar(sufixo):
    for f in os.listdir(PASTA):
        if f.lower().endswith(sufixo + ".png"):
            return os.path.join(PASTA, f)
    return None

def textura(nt, arq, cor):
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = bpy.data.images.load(arq)
    if not cor:
        t.image.colorspace_settings.name = "Non-Color"
    return t

for m in me.materials:
    if m is None:
        continue
    nt = m.node_tree
    bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is None:
        continue
    if not bsdf.inputs["Base Color"].is_linked and achar("_texture"):
        nt.links.new(textura(nt, achar("_texture"), True).outputs["Color"], bsdf.inputs["Base Color"])
    if not bsdf.inputs["Roughness"].is_linked and achar("_roughness"):
        nt.links.new(textura(nt, achar("_roughness"), False).outputs["Color"], bsdf.inputs["Roughness"])
    if not bsdf.inputs["Normal"].is_linked and achar("_normal"):
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(textura(nt, achar("_normal"), False).outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    # metal atrapalha o decalque de cor (sai escuro); a cor pura é o que interessa
    if bsdf.inputs["Metallic"].is_linked:
        for l in list(bsdf.inputs["Metallic"].links):
            nt.links.remove(l)
    bsdf.inputs["Metallic"].default_value = 0.0

# cópia leve: sem textura, costurada e reduzida
baixo = alto.copy()
baixo.data = alto.data.copy()
baixo.name = NOME
bpy.context.scene.collection.objects.link(baixo)
mb = baixo.data
while mb.uv_layers:
    mb.uv_layers.remove(mb.uv_layers[0])
mb.materials.clear()
bm = bmesh.new()
bm.from_mesh(mb)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
bm.to_mesh(mb)
bm.free()
bpy.ops.object.select_all(action="DESELECT")
bpy.context.view_layer.objects.active = baixo
baixo.select_set(True)
def reduzir():
    for _ in range(5):
        mb.calc_loop_triangles()
        atual = len(mb.loop_triangles)
        if atual <= TRIS * 1.1:
            return
        d = baixo.modifiers.new("menos", "DECIMATE")
        d.ratio = max(TRIS / atual, 0.0005)
        d.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=d.name)
        mb.calc_loop_triangles()
        if len(mb.loop_triangles) >= atual * 0.95:
            return

reduzir()
mb.calc_loop_triangles()
if len(mb.loop_triangles) > TRIS * 1.5:
    # Modelo feito de milhares de cascas soltas: "derrete" tudo numa casca só (voxels)
    # e reduz de novo. O decalque depois devolve a pintura.
    r = baixo.modifiers.new("derreter", "REMESH")
    r.mode = "VOXEL"
    r.voxel_size = TAMANHO / 300
    bpy.ops.object.modifier_apply(modifier=r.name)
    reduzir()
    print("DERRETIDO (voxel %.1f mm)" % (TAMANHO / 300 * 1000))
mb.calc_loop_triangles()
depois = len(mb.loop_triangles)
for p in mb.polygons:
    p.use_smooth = True

# mapa novo
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004)
bpy.ops.object.mode_set(mode="OBJECT")

# material novo com 3 imagens vazias para receber o decalque
mat = bpy.data.materials.new(NOME)
mb.materials.append(mat)
nt = mat.node_tree
bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
imgs = {}
for chave, cor in (("cor", True), ("relevo", False), ("rugosidade", False)):
    img = bpy.data.images.new("%s_%s" % (NOME, chave), TEX, TEX)
    if not cor:
        img.colorspace_settings.name = "Non-Color"
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image = img
    imgs[chave] = t
nt.links.new(imgs["cor"].outputs["Color"], bsdf.inputs["Base Color"])
nt.links.new(imgs["rugosidade"].outputs["Color"], bsdf.inputs["Roughness"])
nm = nt.nodes.new("ShaderNodeNormalMap")
nt.links.new(imgs["relevo"].outputs["Color"], nm.inputs["Color"])
nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])

# assar pela placa (OptiX; se não der, CUDA; se não der, CPU)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
prefs = bpy.context.preferences.addons["cycles"].preferences
for tipo in ("OPTIX", "CUDA"):
    try:
        prefs.compute_device_type = tipo
        prefs.get_devices()
        if any(d.type == tipo for d in prefs.devices):
            for d in prefs.devices:
                d.use = d.type == tipo
            sc.cycles.device = "GPU"
            break
    except Exception:
        pass
sc.cycles.samples = 16
bk = sc.render.bake
bk.use_selected_to_active = True
bk.cage_extrusion = TAMANHO * 0.02
bk.max_ray_distance = TAMANHO * 0.05
bk.margin = 4
bpy.ops.object.select_all(action="DESELECT")
alto.select_set(True)
baixo.select_set(True)
bpy.context.view_layer.objects.active = baixo

def assar(chave, tipo, **kw):
    for n in nt.nodes:
        n.select = False
    nt.nodes.active = imgs[chave]
    imgs[chave].select = True
    bpy.ops.object.bake(type=tipo, **kw)
    imgs[chave].image.pack()

assar("cor", "DIFFUSE", pass_filter={"COLOR"})
assar("relevo", "NORMAL")
assar("rugosidade", "ROUGHNESS")
print("ASSADO no", sc.cycles.device)

bpy.data.objects.remove(alto)
os.makedirs(os.path.dirname(SAIDA), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=SAIDA, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=85,
                          export_lights=False, export_cameras=False, use_selection=False)
o = baixo
dim = [round(x, 2) for x in o.dimensions]
print("RESULTADO\t%s\t%d\t%d\t%s\t%s\t%.2f MB" % (o.name, antes, depois, "x".join(map(str, dim)),
                                                    "%dx%d x3 (assadas)" % (TEX, TEX), os.path.getsize(SAIDA) / 1e6))

# foto de conferência (mesma do emagrecer.py)
if FOTO:
    sc.cycles.samples = 24
    sc.render.resolution_x = sc.render.resolution_y = 320
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.color = (0.25, 0.25, 0.28)
    sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
    sol.data.energy = 3.5
    sol.rotation_euler = (math.radians(50), 0, math.radians(35))
    sc.collection.objects.link(sol)
    bpy.ops.mesh.primitive_cylinder_add(radius=0.18, depth=1.7, location=(-(o.dimensions.x / 2 + 0.5), 0, 0.85))
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    alvo = Vector((-0.25, 0, max(o.dimensions.z, 1.7) / 2))
    r = max(o.dimensions.x + 1.0, o.dimensions.y, o.dimensions.z, 1.7) * 1.6
    cam.location = alvo + Vector((r * 0.6, -r * 0.8, r * 0.45))
    cam.rotation_euler = (alvo - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = FOTO
    bpy.ops.render.render(write_still=True)
