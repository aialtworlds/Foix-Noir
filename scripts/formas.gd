class_name Formas
extends RefCounted
## Caixa de ferramentas para montar coisas simples por código: materiais, caixas, cilindros,
## luzes e colisões. Usada pela cena e pelo Ambiente. Tudo aqui é "static": não precisa criar
## nada, é só chamar Formas.caixa(...), Formas.mat(...) etc.

## Camada de colisão 2 (valor de bit) = paredes, vidros e portas: bloqueiam a "visão" das
## interações (a Clara não usa um objeto que está atrás de uma parede).
const CAMADA_PAREDE := 2

static var _mats := {}


## Material liso, guardado para ser reaproveitado (a mesma cor = o mesmo material).
static func mat(c: Color, rough := 0.85, metal := 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [c, rough, metal]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	_mats[key] = m
	return m


## Material que brilha sozinho (neon, letreiros).
static func brilho(c: Color, energy := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energy
	return m


static func vidro() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.65, 0.8, 0.12)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.metallic = 0.3
	return m


static func caixa(pai: Node, size: Vector3, pos: Vector3, material: Material, colide := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = material
	mi.position = pos
	pai.add_child(mi)
	if colide:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


static func malha(pai: Node, mh: Mesh, pos: Vector3, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mh
	mi.material_override = material
	mi.position = pos
	mi.rotation_degrees = rot
	pai.add_child(mi)
	return mi


static func cilindro(pai: Node, r: float, h: float, pos: Vector3, material: Material, r2 := -1.0) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r if r2 < 0.0 else r2
	cm.height = h
	return malha(pai, cm, pos, material)


static func luz(pai: Node, pos: Vector3, c: Color, energy: float, rng: float, sombra := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = c
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = sombra
	pai.add_child(l)
	return l


## Colisão invisível em forma de caixa. parede = true também bloqueia a "visão" das interações.
static func colisao(pai: Node, size: Vector3, pos: Vector3, parede := false) -> void:
	var sb := StaticBody3D.new()
	if parede:
		sb.collision_layer = 1 | CAMADA_PAREDE
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	sb.position = pos
	pai.add_child(sb)
