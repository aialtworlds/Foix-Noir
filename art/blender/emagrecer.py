"""Emagrece um modelo da Meshy para o jogo (notebook fraco, Intel HD 4000).

Uso (um modelo por vez, para não acumular memória):
    blender -b -P art/blender/emagrecer.py -- <entrada .fbx/.glb> <saída .glb> <tamanho_m> <triangulos> <textura_px> [miniatura.png]

O que faz:
  1. importa o modelo (FBX ou glTF);
  2. reduz os triângulos (Decimate) até cerca de <triangulos>;
  3. põe no tamanho real: a maior medida passa a ser <tamanho_m> metros, com a base no chão
     e o centro no meio (o "pé" do objeto fica no ponto 0);
  4. religa as texturas que a Meshy manda soltas (cor, normal, rugosidade, metal) e as
     reduz para <textura_px> pixels;
  5. exporta .glb (texturas em JPEG) e, se pedido, tira uma foto pequena para conferência.
"""
import bpy, os, sys, math
from mathutils import Vector

a = sys.argv[sys.argv.index("--") + 1:]
ENTRADA, SAIDA, TAMANHO, TRIS, TEX = a[0], a[1], float(a[2]), int(a[3]), int(a[4])
FOTO = a[5] if len(a) > 5 else None
PASTA = os.path.dirname(ENTRADA)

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
o = bpy.context.view_layer.objects.active
o.name = os.path.splitext(os.path.basename(SAIDA))[0]
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

# 1) triângulos
me = o.data
me.calc_loop_triangles()
antes = len(me.loop_triangles)
# Repete: em modelos de milhões de triângulos uma passada só às vezes para longe do alvo
# (as costuras de UV travam o corte). Cada passada tenta de novo com o que sobrou.
atual = antes
if antes > TRIS * 1.1:
    # A Meshy às vezes manda os triângulos soltos (pontas repetidas); costurar antes
    # deixa o Decimate trabalhar.
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0001)
    bpy.ops.object.mode_set(mode="OBJECT")
for _ in range(4):
    if atual <= TRIS * 1.1:
        break
    d = o.modifiers.new("menos", "DECIMATE")
    d.ratio = max(TRIS / atual, 0.0005)
    d.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=d.name)
    me.calc_loop_triangles()
    if len(me.loop_triangles) >= atual * 0.95:
        break
    atual = len(me.loop_triangles)
me.calc_loop_triangles()
depois = len(me.loop_triangles)
for p in me.polygons:
    p.use_smooth = True

# 2) tamanho real, base no chão
pts = [Vector(v.co) for v in me.vertices]
mn = Vector([min(p[i] for p in pts) for i in range(3)])
mx = Vector([max(p[i] for p in pts) for i in range(3)])
esc = TAMANHO / max(mx - mn)
centro = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
for v in me.vertices:
    v.co = (v.co - centro) * esc
me.update()

# 3) texturas: religa as soltas e reduz
def achar(sufixo):
    for f in os.listdir(PASTA):
        if f.lower().endswith(sufixo + ".png"):
            return os.path.join(PASTA, f)
    return None

for m in me.materials:
    if m is None or not m.use_nodes:
        continue
    nt = m.node_tree
    bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is None:
        continue
    for entrada, suf, cor in (("Roughness", "_roughness", False), ("Metallic", "_metallic", False)):
        if not bsdf.inputs[entrada].is_linked:
            f = achar(suf)
            if f:
                t = nt.nodes.new("ShaderNodeTexImage")
                t.image = bpy.data.images.load(f)
                t.image.colorspace_settings.name = "Non-Color"
                nt.links.new(t.outputs["Color"], bsdf.inputs[entrada])
    if not bsdf.inputs["Normal"].is_linked:
        f = achar("_normal")
        if f:
            t = nt.nodes.new("ShaderNodeTexImage")
            t.image = bpy.data.images.load(f)
            t.image.colorspace_settings.name = "Non-Color"
            nm = nt.nodes.new("ShaderNodeNormalMap")
            nt.links.new(t.outputs["Color"], nm.inputs["Color"])
            nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    if not bsdf.inputs["Base Color"].is_linked:
        f = achar("_texture") or achar("_texture_remesh_quad")
        if f:
            t = nt.nodes.new("ShaderNodeTexImage")
            t.image = bpy.data.images.load(f)
            nt.links.new(t.outputs["Color"], bsdf.inputs["Base Color"])

texs = []
for img in bpy.data.images:
    if img.size[0] == 0:
        continue
    w, h = img.size
    if max(w, h) > TEX:
        k = TEX / max(w, h)
        img.scale(max(1, int(w * k)), max(1, int(h * k)))
        img.pack()
    texs.append("%dx%d" % tuple(img.size))

os.makedirs(os.path.dirname(SAIDA), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=SAIDA, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=85,
                          export_lights=False, export_cameras=False, use_selection=False)
dim = [round(x, 2) for x in o.dimensions]
print("RESULTADO\t%s\t%d\t%d\t%s\t%s\t%.2f MB" % (o.name, antes, depois, "x".join(map(str, dim)), ",".join(texs) or "-",
                                                    os.path.getsize(SAIDA) / 1e6))

# 4) foto de conferência (Cycles na CPU; a GPU trava em modo -b neste notebook)
if FOTO:
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 12
    sc.render.resolution_x = sc.render.resolution_y = 320
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.color = (0.25, 0.25, 0.28)
    sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
    sol.data.energy = 3.5
    sol.rotation_euler = (math.radians(50), 0, math.radians(35))
    sc.collection.objects.link(sol)
    # pessoa de 1,70 m como régua de tamanho
    bpy.ops.mesh.primitive_cylinder_add(radius=0.18, depth=1.7, location=(-(o.dimensions.x / 2 + 0.5), 0, 0.85))
    regua = bpy.context.object
    rm = bpy.data.materials.new("regua")
    rm.diffuse_color = (0.8, 0.1, 0.1, 1)
    regua.data.materials.append(rm)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    alvo = Vector((-0.25, 0, max(o.dimensions.z, 1.7) / 2))
    r = max(o.dimensions.x + 1.0, o.dimensions.y, o.dimensions.z, 1.7) * 1.6
    cam.location = alvo + Vector((r * 0.6, -r * 0.8, r * 0.45))
    cam.rotation_euler = (alvo - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = FOTO
    bpy.ops.render.render(write_still=True)
