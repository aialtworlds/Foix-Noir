class_name Arrasto
extends Node
## A Clara arrasta o corpo do Julian pelos tornozelos, andando de costas por um caminho
## (Cena 1, "esconder o corpo"). O corpo vira um boneco de pano (ragdoll): 14 pedaços com
## física, ligados por juntas com limite, e os tornozelos puxados pelas mãos dela. O resto vem
## arrastando pelo chão sozinho. Ele só encosta no chão e na cama (camada própria), para
## não enganchar em parede, porta ou móvel.
##
## Fases: 1) ela anda de frente até o pé da cama; 2) agarra os tornozelos e arrasta de costas
## pelos pontos de `volta`; 3) chega, solta o sinal `chegou`; quem chamou escurece a tela e
## chama terminar(), que desliga a física e põe o corpo no esconderijo (`final`).

signal chegou

const MAOS_FRENTE := 0.55                # mãos na animação "arrastar": à frente do corpo dela
const MAOS_LADO := -0.08                 # e um pouco para a esquerda
const ALTURA_MAOS := 0.93
const VEL_ANDAR := 1.4                   # m/s, indo até o corpo
const VEL_ARRASTO := 0.7                 # m/s, arrastando
const CAMADA := 64                       # camada de colisão só do boneco (chão e cama)

# osso: [massa kg, raio m, ângulo de giro da junta em graus]. O comprimento sai do esqueleto.
const PEDACOS := {
	"Hips": [12.0, 0.14, 20.0], "Spine": [10.0, 0.13, 25.0], "Spine2": [12.0, 0.15, 25.0],
	"Head": [5.0, 0.11, 40.0],
	"LeftUpLeg": [8.0, 0.08, 60.0], "LeftLeg": [4.0, 0.06, 70.0], "LeftFoot": [1.0, 0.05, 30.0],
	"RightUpLeg": [8.0, 0.08, 60.0], "RightLeg": [4.0, 0.06, 70.0], "RightFoot": [1.0, 0.05, 30.0],
	"LeftArm": [2.5, 0.05, 80.0], "LeftForeArm": [1.5, 0.045, 80.0],
	"RightArm": [2.5, 0.05, 80.0], "RightForeArm": [1.5, 0.045, 80.0],
}
# até onde vai cada pedaço (osso seguinte); os que não estão aqui viram uma bola
const PONTA := {
	"Spine": "Spine2", "Spine2": "Neck", "LeftUpLeg": "LeftLeg", "LeftLeg": "LeftFoot",
	"LeftFoot": "LeftToe_End", "RightUpLeg": "RightLeg", "RightLeg": "RightFoot",
	"RightFoot": "RightToe_End", "LeftArm": "LeftForeArm", "LeftForeArm": "LeftHandIndex4",
	"RightArm": "RightForeArm", "RightForeArm": "RightHandIndex4", "Head": "HeadTop_End",
}

var player: CharacterBody3D
var corpo: Node3D                        # o nó do Julian (o modelo vai dentro)
var ida: Array = []                      # pontos até o pé da cama (o último é onde ela agarra)
var volta: Array = []                    # pontos do arrasto
var cama := AABB()                       # a cama, que o boneco sente (o chão ele sente sempre)
var final := Transform3D()               # o corpo no esconderijo
var marcos: Array = []                   # [x, Callable]: quando ela passa do x (indo para oeste),
                                         # a função é chamada uma vez (ex.: troca de câmera)

var _fase := 0
var _i := 0
var _parada := 0.0                       # tempo sem chegar mais perto (algo no caminho)
var _ult_falta := INF
var _sk: Skeleton3D
var _sim: PhysicalBoneSimulator3D
var _ossos := {}                         # nome -> PhysicalBone3D
var _pes := {}                           # pé -> lugar dele em relação ao meio das mãos
var _apoios: Array = []                  # chão e cama do boneco
var _pronto := false                     # boneco montado e com a física ligada


func comecar() -> void:
	_sk = corpo.find_children("*", "Skeleton3D", true, false)[0]
	_fase = 1
	_i = 0
	player.acao("walk")


func _physics_process(dt: float) -> void:
	if _fase == 1:
		# andando de frente até onde vai agarrar
		if _seguir(ida, VEL_ANDAR * dt, true):
			_fase = 2
			_i = 0
			player.acao("arrastar")
			_montar_boneco()
	elif _fase == 2:
		if not _pronto:
			return
		var acabou := _seguir(volta, VEL_ARRASTO * dt, false)
		_puxar(dt)
		while not marcos.is_empty() and player.global_position.x < marcos[0][0]:
			var m: Array = marcos.pop_front()
			m[1].call()
		if acabou:
			_fase = 3
			player.acao("pegar")
			get_tree().create_timer(0.8).timeout.connect(func() -> void: chegou.emit())


## Desliga a física e deixa o corpo deitado no esconderijo (chamar com a tela escura).
func terminar() -> void:
	if _sim != null:
		_sim.physical_bones_stop_simulation()
		_sim.queue_free()
	for n in _apoios:
		if n != null:
			n.queue_free()
	corpo.global_transform = final
	player.parar_acao()
	queue_free()


## Anda pelos pontos; true quando chega ao último. de_frente: olha para onde anda
## (senão olha para o corpo, andando de costas).
func _seguir(pontos: Array, passo: float, de_frente: bool) -> bool:
	while _i < pontos.size():
		var alvo: Vector3 = pontos[_i]
		var p := player.global_position
		var falta := Vector2(alvo.x - p.x, alvo.z - p.z)
		if falta.length() <= passo:
			player.global_position = Vector3(alvo.x, p.y, alvo.z)
			passo -= falta.length()
			_i += 1
			continue
		# se algo a segura no lugar (móvel, porta) e ela não chega mais perto, pula o ponto
		_parada = (_parada + get_physics_process_delta_time()) if falta.length() > _ult_falta - passo * 0.2 else 0.0
		_ult_falta = falta.length()
		if _parada > 0.8:
			_parada = 0.0
			_ult_falta = INF
			_i += 1
			return false
		var d := falta.normalized() * passo
		player.global_position = p + Vector3(d.x, 0.0, d.y)
		if de_frente:
			player.model.rotation.y = lerp_angle(player.model.rotation.y, atan2(-falta.x, -falta.y), 0.25)
		return false
	return true


func _maos_dela() -> Transform3D:
	var c := player.global_position
	var giro := Basis(Vector3.UP, player.model.rotation.y)
	var p := Vector3(c.x, ALTURA_MAOS, c.z) + giro * Vector3(MAOS_LADO, 0.0, -MAOS_FRENTE)
	return Transform3D(giro, p)


## Ela olha para o corpo (o quadril dele) e as mãos levam os tornozelos.
func _puxar(dt: float) -> void:
	var c := player.global_position
	var q: Vector3 = _ossos["Hips"].global_position
	var para_corpo := Vector3(q.x - c.x, 0.0, q.z - c.z)
	if para_corpo.length() > 0.2:
		para_corpo = para_corpo.normalized()
		player.model.rotation.y = lerp_angle(player.model.rotation.y, atan2(-para_corpo.x, -para_corpo.z), 4.0 * dt)
		# câmera do lado do corpo, um pouco de lado, olhando para ela puxando
		player.cam_yaw = lerp_angle(player.cam_yaw, atan2(para_corpo.x, para_corpo.z) + 0.9, 2.0 * dt)
		player.cam_pitch = lerpf(player.cam_pitch, -0.45, 2.0 * dt)
	# cada pé vai para a mão com uma velocidade que fecha a distância aos poucos (mola);
	# o resto do corpo vem pelas juntas, arrastando
	var maos := _maos_dela()
	for pe: String in _pes:
		var pb: PhysicalBone3D = _ossos[pe]
		var falta: Vector3 = maos * _pes[pe] - pb.global_position
		pb.linear_velocity = (falta / dt * 0.25).limit_length(4.0)


func _osso(nome: String) -> int:
	return _sk.find_bone("mixamorig_" + nome)


## Cria os pedaços com física sobre o esqueleto e o chão/cama só deles. Os tornozelos vão às
## mãos dela por "mola" (_puxar), não por junta: junta presa à mão explodia o boneco.
func _montar_boneco() -> void:
	_sim = PhysicalBoneSimulator3D.new()
	_sk.add_child(_sim)
	for nome: String in PEDACOS:
		var i := _osso(nome)
		if i < 0:
			continue
		var dados: Array = PEDACOS[nome]
		var pb := PhysicalBone3D.new()
		pb.name = nome
		pb.bone_name = _sk.get_bone_name(i)
		pb.mass = dados[0]
		pb.friction = 0.4
		pb.linear_damp = 0.8
		pb.angular_damp = 3.0
		pb.collision_layer = CAMADA
		pb.collision_mask = CAMADA
		# junta de cone: o eixo de giro (X da junta) vira o eixo do osso (Y)
		pb.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
		pb.joint_rotation = Vector3(0.0, 0.0, deg_to_rad(90.0))
		pb.set("joint_constraints/swing_span", dados[2])
		pb.set("joint_constraints/twist_span", 20.0)
		var forma := CollisionShape3D.new()
		var r: float = dados[1]
		var comp := 0.0
		if PONTA.has(nome) and _osso(PONTA[nome]) >= 0:
			comp = (_sk.get_bone_global_rest(_osso(PONTA[nome])).origin - _sk.get_bone_global_rest(i).origin).length()
		if comp > r * 2.2:
			var cap := CapsuleShape3D.new()
			cap.radius = r
			cap.height = comp
			forma.shape = cap
			forma.position = Vector3(0.0, comp / 2.0, 0.0)
		else:
			var bola := SphereShape3D.new()
			bola.radius = r
			forma.shape = bola
			forma.position = Vector3(0.0, maxf(comp, r) * 0.5, 0.0)
		pb.add_child(forma)
		_sim.add_child(pb)
		# nasce já em cima do osso (senão as juntas se formam no lugar errado e o boneco explode)
		pb.global_transform = _sk.global_transform * _sk.get_bone_global_pose(i)
		_ossos[nome] = pb
	# pedaços não batem uns nos outros (se encostam no começo, explodem)
	var lista := _ossos.values()
	for a in lista.size():
		for b in range(a + 1, lista.size()):
			lista[a].add_collision_exception_with(lista[b])
	# chão e cama só do boneco
	var mundo := corpo.get_parent()
	for caixa in [AABB(Vector3(-5.0, -0.2, -5.0), Vector3(40.0, 0.2, 40.0)), cama]:
		if caixa.size == Vector3.ZERO:
			continue
		var sb := StaticBody3D.new()
		sb.collision_layer = CAMADA
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = caixa.size
		cs.shape = bx
		sb.add_child(cs)
		mundo.add_child(sb)
		sb.global_position = caixa.get_center()
		_apoios.append(sb)
	await get_tree().physics_frame
	_sim.physical_bones_start_simulation()
	# tornozelos nas mãos dela: em vez de junta (pé de 1 kg preso a uma "mão" de massa
	# infinita faz o boneco explodir), cada pé é puxado para a mão a cada quadro (_puxar).
	# Os pés ficam lado a lado, 10 cm para cada lado do meio das mãos.
	_pes = {"LeftFoot": Vector3(0.1, 0.0, 0.0), "RightFoot": Vector3(-0.1, 0.0, 0.0)}
	_pronto = true
