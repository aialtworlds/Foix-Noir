class_name Ambiente
extends Node3D
## Ambiente da Cena 1: céu, neblina, luar, abajures, persianas, neon, chuva, cidade ao fundo,
## luzes da polícia e o filtro de cinema. Tudo o que é "atmosfera" mora aqui, fora da lógica
## do jogo (cena01.gd).
## Duas iluminações para comparar: "noir" (padrão) e a antiga. F9 alterna na versão de teste.

var noir := true
var policia := false          # luzes vermelha e azul piscando lá embaixo (sirenes)
var env: Environment
var moon: DirectionalLight3D
var lamps: Array = []         # [luz, energia antiga, sombra antiga, energia noir, sombra noir]
var noir_props: Node3D        # persianas, feixe de luar e letreiro (só na luz noir)
var neon: OmniLight3D
var film: CanvasLayer         # filtro de cinema (shaders/filme.gdshader). F10 liga e desliga.
var luz_clara: OmniLight3D    # luz de preenchimento que acompanha a câmera da Clara (player.fill)
var _police: Array = []
var _t := 0.0


func montar() -> void:
	_ceu_e_luar()
	_abajures()
	_cidade()
	_chuva()
	_persianas_e_neon()
	_filtro()


func _process(dt: float) -> void:
	_t += dt
	for i in _police.size():
		var l: OmniLight3D = _police[i]
		l.light_energy = (4.0 * maxf(0.0, sin(_t * 7.0 + i * PI))) if policia else 0.0
	if noir:
		# neon com defeito: zumbido leve e falhas curtas de vez em quando
		var falha := fmod(_t, 7.3) < 0.12 or fmod(_t + 2.1, 11.0) < 0.07
		neon.light_energy = 0.0 if falha else 2.2 + 0.25 * sin(_t * 31.0)


func set_look(on: bool) -> void:
	# A noir: pouca luz ambiente, luar frio cortado pela persiana, abajures quentes com sombra,
	# cor dessaturada. A antiga: tudo mais aceso.
	noir = on
	env.background_color = Color(0.008, 0.01, 0.022) if on else Color(0.02, 0.025, 0.05)
	env.ambient_light_color = Color(0.25, 0.3, 0.45) if on else Color(0.32, 0.35, 0.5)
	env.ambient_light_energy = 0.28 if on else 0.7
	env.tonemap_exposure = 1.0 if on else 1.1
	env.fog_light_color = Color(0.035, 0.045, 0.08) if on else Color(0.07, 0.08, 0.13)
	env.fog_density = 0.02 if on else 0.012
	env.glow_intensity = 0.9 if on else 0.7
	env.adjustment_enabled = on
	env.adjustment_saturation = 0.7
	env.adjustment_contrast = 1.1
	moon.light_color = Color(0.62, 0.72, 1.0) if on else Color(0.55, 0.65, 0.95)
	moon.light_energy = 1.5 if on else 0.4
	for lp in lamps:
		var l: OmniLight3D = lp[0]
		l.light_energy = lp[3] if on else lp[1]
		l.shadow_enabled = lp[4] if on else lp[2]
		l.visible = l.light_energy > 0.0
	noir_props.visible = on
	neon.visible = on
	if luz_clara != null:
		luz_clara.light_energy = 0.07 if on else 0.25


func _ceu_e_luar() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	moon = DirectionalLight3D.new()
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-32, 80, 0)  # vem do leste, pelo vidro da sacada
	moon.directional_shadow_max_distance = 30.0
	add_child(moon)


func lamp(pos: Vector3, c: Color, energy: float, rng: float, shadow: bool, noir_energy: float, noir_shadow: bool) -> void:
	lamps.append([Formas.luz(self, pos, c, energy, rng, shadow), energy, shadow, noir_energy, noir_shadow])


func _abajures() -> void:
	# lamp(posição, cor, energia, alcance, sombra, energia noir, sombra noir)
	lamp(Vector3(9.1, 0.98, 0.45), Color(1.0, 0.68, 0.42), 1.3, 5.5, true, 1.5, true)  # abajur da suíte
	lamp(Vector3(11.9, 0.98, 0.45), Color(1.0, 0.68, 0.42), 0.6, 4.0, false, 0.0, false)
	lamp(Vector3(6.75, 2.7, 3.0), Color(0.75, 0.85, 1.0), 0.8, 4.5, false, 0.3, false)  # banheiro
	lamp(Vector3(7.7, 1.65, 11.9), Color(1.0, 0.7, 0.45), 1.4, 7.5, true, 1.6, true)  # luminária da sala
	lamp(Vector3(12.4, 1.65, 13.6), Color(1.0, 0.65, 0.4), 1.0, 6.0, false, 0.45, false)
	lamp(Vector3(6.4, 2.4, 10.5), Color(0.9, 0.2, 0.5), 0.8, 4.0, false, 0.6, false)  # bar
	lamp(Vector3(9.5, 2.65, 10.0), Color(1.0, 0.72, 0.45), 0.9, 7.0, false, 0.25, false)  # teto da sala
	lamp(Vector3(6.5, 2.45, 13.2), Color(1.0, 0.8, 0.6), 0.9, 2.6, false, 1.2, false)  # quadro da Élodie
	lamp(Vector3(2.05, 1.05, 0.75), Color(0.95, 0.85, 0.5), 1.0, 4.0, false, 1.5, true)  # luminária da mesa
	lamp(Vector3(2.75, 1.1, 1.1), Color(0.45, 0.6, 1.0), 0.6, 2.5, false, 0.8, false)  # monitor
	lamp(Vector3(3.0, 2.9, 7.5), Color(0.8, 0.85, 1.0), 0.6, 4.5, false, 0.12, false)  # circulação
	lamp(Vector3(7.25, 2.9, 16.0), Color(0.8, 0.9, 1.0), 1.1, 6.0, false, 0.25, false)  # teto do hall
	lamp(Vector3(10.9, 2.0, 15.9), Color(1.0, 0.75, 0.5), 0.6, 3.5, false, 0.8, true)  # pendentes da cozinha
	lamp(Vector3(5.5, 2.9, 19.5), Color(0.8, 0.95, 0.85), 0.9, 5.5, false, 0.28, true)  # corredor do prédio
	lamp(Vector3(10.5, 2.9, 19.5), Color(0.8, 0.95, 0.85), 0.9, 5.5, false, 0.2, false)
	# sirenes: uma vermelha e uma azul, na rua lá embaixo
	for p in [Vector3(20, -2, 6), Vector3(21, -2, 13)]:
		var pl := Formas.luz(self, p, Color(1, 0.1, 0.15) if _police.size() == 0 else Color(0.15, 0.3, 1.0), 0.0, 16.0)
		_police.append(pl)


func _persianas_e_neon() -> void:
	noir_props = Node3D.new()
	add_child(noir_props)
	# persiana no vidro da sacada (parede leste da sala): o luar entra em faixas pelo chão
	var slat := Formas.mat(Color(0.32, 0.29, 0.25), 0.6)
	for span in [[7.0, 9.2], [10.4, 12.5]]:
		var w: float = span[1] - span[0]
		var y := 0.45
		while y < 3.12:
			Formas.caixa(noir_props, Vector3(0.07, 0.03, w), Vector3(12.86, y, (span[0] + span[1]) / 2.0), slat, false)
			y += 0.11
	# persiana da janela da suíte, com um feixe de luar frio cortado em faixas sobre a cama
	var y2 := 0.75
	while y2 < 3.12:
		Formas.caixa(noir_props, Vector3(0.07, 0.03, 1.8), Vector3(12.88, y2, 3.5), slat, false)
		y2 += 0.11
	var feixe := SpotLight3D.new()
	feixe.position = Vector3(15.2, 3.6, 3.5)
	feixe.light_color = Color(0.6, 0.7, 1.0)
	feixe.light_energy = 10.0
	feixe.spot_range = 12.0
	feixe.spot_angle = 22.0
	feixe.shadow_enabled = true
	noir_props.add_child(feixe)
	feixe.look_at_from_position(feixe.position, Vector3(10.3, 0.6, 2.2), Vector3.UP)
	# letreiro de neon no telhado do prédio vizinho, a leste da sacada
	# (modelo da Meshy "Midnight Motel Neon", CC0; a própria pintura dele vira o brilho)
	var placa: Node3D = load("res://assets/props/rua/Midnight_Motel_Neon.glb").instantiate()
	placa.position = Vector3(19.4, -3.0, 9.75)
	placa.rotation_degrees.y = -90.0       # de frente para a sacada (oeste)
	noir_props.add_child(placa)
	_acender(placa, 2.5)
	neon = Formas.luz(self, Vector3(18.4, -1.6, 9.75), Color(1.0, 0.15, 0.35), 2.2, 14.0)


## Faz um modelo brilhar com a própria textura (letreiros): o que é claro na pintura acende.
func _acender(no: Node, forca: float) -> void:
	for m in no.find_children("*", "MeshInstance3D", true, false):
		for s in m.mesh.get_surface_count():
			var mat := m.get_active_material(s) as StandardMaterial3D
			if mat == null:
				continue
			mat = mat.duplicate()
			mat.emission_enabled = true
			mat.emission_texture = mat.albedo_texture
			mat.emission = Color.WHITE
			mat.emission_energy_multiplier = forca
			m.set_surface_override_material(s, mat)


func _filtro() -> void:
	# fica abaixo da interface (camada 10): o texto continua nítido, só a imagem do jogo ganha o filtro
	film = CanvasLayer.new()
	film.layer = 5
	add_child(film)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/filme.gdshader")
	r.material = mat
	film.add_child(r)


func _cidade() -> void:
	var img := Image.create(32, 64, false, Image.FORMAT_RGB8)
	img.fill(Color(0.02, 0.02, 0.03))
	for y in range(1, 64, 3):
		for x in range(1, 32, 3):
			var r := randf()
			if r < 0.22:
				img.set_pixel(x, y, Color(1.0, 0.75, 0.4))
			elif r < 0.3:
				img.set_pixel(x, y, Color(0.6, 0.75, 1.0))
	var tex := ImageTexture.create_from_image(img)
	for i in 70:
		# metade ao sul, metade a leste (o lado da sacada)
		var x := randf_range(-70.0, 90.0)
		var z := randf_range(28.0, 140.0)
		if i % 2 == 0:
			x = randf_range(36.0, 150.0)
			z = randf_range(-70.0, 90.0)
		var w := randf_range(6.0, 16.0)
		var hgt := randf_range(25.0, 75.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = tex
		mat.emission_enabled = true
		mat.emission_texture = tex
		mat.emission_energy_multiplier = 1.4
		mat.uv1_scale = Vector3(w / 8.0, hgt / 16.0, 1)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		Formas.caixa(self, Vector3(w, hgt, w), Vector3(x, -60.0 + hgt / 2.0, z), mat, false)
	# prédio vizinho com escada de incêndio
	# os 5 andares de cima são o modelo da Meshy "Abandoned Brick Tenement" (CC0), com a escada
	# virada para a sacada; embaixo dele, o resto do prédio continua como uma caixa escura
	var predio: Node3D = load("res://assets/props/rua/Abandoned_Brick_Tenement.glb").instantiate()
	predio.position = Vector3(28.2, -23.0, 9.75)
	predio.rotation_degrees.y = -90.0
	add_child(predio)
	Formas.caixa(self, Vector3(18, 50, 15), Vector3(28.2, -48, 9.75), Formas.mat(Color(0.1, 0.08, 0.08)), false)
	Formas.caixa(self, Vector3(60, 0.1, 60), Vector3(30, -62, 30), Formas.mat(Color(0.03, 0.03, 0.04)), false)


func _chuva() -> void:
	var p := CPUParticles3D.new()
	p.amount = 2200
	p.lifetime = 1.4
	p.preprocess = 1.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(9, 0.5, 18)
	p.position = Vector3(25, 7, 10)
	p.direction = Vector3(0.05, -1, 0)
	p.spread = 2.0
	p.initial_velocity_min = 13.0
	p.initial_velocity_max = 16.0
	p.gravity = Vector3(0, -6, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.015, 0.45)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.65, 0.72, 0.9, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	q.material = mat
	p.mesh = q
	add_child(p)
	var p2 := p.duplicate() as CPUParticles3D
	p2.position = Vector3(14.5, 7, 9.75)
	p2.emission_box_extents = Vector3(1.5, 0.5, 2.75)
	p2.amount = 500
	add_child(p2)
