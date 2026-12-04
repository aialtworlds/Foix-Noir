extends CharacterBody3D
## Clara: personagem em terceira pessoa. Modelo gerado na Tripo, riggado e animado lá
## (assets/personagens/clara.glb, com as animações wait, walk e run; veja docs/CONTEXTO.md).

const SPEED := 1.6        # andando (m/s)
const RUN_SPEED := 3.6    # correndo, com Shift

var enabled := false
var cam_yaw := 0.0
var cam_pitch := -0.3
var spring: SpringArm3D
var cam: PhantomCamera3D   # posição de câmera atrás dela (o Phantom Camera leva a câmera do jogo até aqui)
var model: Node3D        # gira para onde ela anda; o modelo da Clara fica dentro dele
var fill: OmniLight3D
var anim: AnimationPlayer
var _anim_atual := ""
var _especial := ""      # animação de ação (Mixamo) tocando agora: andar/parar não a substitui
var _limite := 0.0       # se > 0, a ação para sozinha nesse ponto da animação (segundos)


func _ready() -> void:
	var col := CollisionShape3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = 0.28
	cs.height = 1.7
	col.shape = cs
	col.position.y = 0.85
	add_child(col)

	model = Node3D.new()
	add_child(model)
	var clara: Node3D = load("res://assets/personagens/clara.glb").instantiate()
	# o modelo olha para +Z; o resto do jogo considera a frente da personagem como -Z
	clara.rotation.y = PI
	model.add_child(clara)
	anim = clara.find_children("*", "AnimationPlayer", true, false)[0]
	for nome in ["wait", "walk", "run"]:
		if anim.has_animation(nome):
			anim.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
	_animacoes_mixamo()
	_tocar("wait")

	spring = SpringArm3D.new()
	spring.spring_length = 2.4
	spring.margin = 0.2
	spring.position = Vector3(0, 1.5, 0)
	add_child(spring)
	spring.add_excluded_object(get_rid())
	cam = PhantomCamera3D.new()
	cam.camera_3d_resource = Camera3DResource.new()
	cam.camera_3d_resource.fov = 62
	cam.priority = 10                      # a câmera padrão do jogo
	cam.tween_resource = PhantomCameraTween.new()
	cam.tween_resource.duration = 0.7      # volta do close para trás dela, deslizando
	cam.tween_resource.transition = PhantomCameraTween.TransitionType.SINE
	cam.tween_resource.ease = PhantomCameraTween.EaseType.EASE_IN_OUT
	spring.add_child(cam)
	fill = OmniLight3D.new()
	fill.light_color = Color(0.85, 0.8, 0.9)
	fill.light_energy = 0.25
	fill.omni_range = 4.0
	cam.add_child(fill)


## Animações grátis do Mixamo, baixadas no boneco padrão de lá (Y Bot) e passadas para o esqueleto
## da Clara na importação (assets/personagens/mixamo_bonemap.tres nos dois .import; veja
## docs/ultimas-decisoes.md). Ficam como "mixamo/<nome>":
## levantar (sair da cama de costas), examinar (ajoelhada), pegar (do chão, uma mão),
## abrir_porta, arrastar (puxar algo pesado, sem sair do lugar; repete).
func _animacoes_mixamo() -> void:
	var cena: PackedScene = load("res://assets/personagens/clara_animacoes_mixamo.glb")
	if cena == null:
		return
	var tmp := cena.instantiate()
	var ap: AnimationPlayer = tmp.find_children("*", "AnimationPlayer", true, false)[0]
	var lib := AnimationLibrary.new()
	for nome in ap.get_animation_list():
		var a: Animation = ap.get_animation(nome).duplicate()
		a.loop_mode = Animation.LOOP_LINEAR if nome == "arrastar" else Animation.LOOP_NONE
		lib.add_animation(nome, a)
	anim.add_animation_library("mixamo", lib)
	tmp.free()


func _physics_process(dt: float) -> void:
	if not is_on_floor():
		velocity.y -= 9.8 * dt
	var dir := Vector3.ZERO
	if enabled:
		cam_yaw -= Input.get_axis("cam_left", "cam_right") * 2.2 * dt
		cam_pitch = clampf(cam_pitch - Input.get_axis("cam_up", "cam_down") * 1.5 * dt, -1.1, 0.3)
		var iv := Input.get_vector("move_left", "move_right", "move_fwd", "move_back")
		dir = Vector3(iv.x, 0, iv.y).rotated(Vector3.UP, cam_yaw)
	spring.rotation = Vector3(cam_pitch, cam_yaw, 0)
	var correndo := enabled and Input.is_action_pressed("run")
	var vel := RUN_SPEED if correndo else SPEED
	velocity.x = dir.x * vel
	velocity.z = dir.z * vel
	if _especial != "":
		# a ação acaba sozinha (fim ou limite) ou quando a jogadora volta a andar
		# (as que repetem, como "arrastar", só param pelo limite, pela fala ou andando)
		var repete := anim.current_animation != "" and anim.get_animation(anim.current_animation).loop_mode != Animation.LOOP_NONE
		var fim: float = _limite if _limite > 0.0 else (INF if repete else anim.current_animation_length)
		if dir.length() > 0.1 or anim.current_animation != _especial or anim.current_animation_position >= fim - 0.01:
			parar_acao()
	if dir.length() > 0.1:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), 10.0 * dt)
		_tocar("run" if correndo else "walk")
	elif _especial == "":
		_tocar("wait")
	move_and_slide()


## Toca uma animação de ação do Mixamo ("levantar", "examinar", "pegar", "abrir_porta",
## "arrastar") ou uma das normais ("walk"), presa até parar_acao(). de/ate: trecho em
## segundos da animação (ate = 0: até o fim).
func acao(nome: String, velocidade := 1.0, de := 0.0, ate := 0.0) -> void:
	var n := nome if anim != null and anim.has_animation(nome) else "mixamo/" + nome
	if anim == null or not anim.has_animation(n):
		return
	_especial = n
	_anim_atual = n
	_limite = ate
	anim.play(n, 0.25, velocidade)
	if de > 0.0:
		anim.seek(de, true)


func parar_acao() -> void:
	if _especial == "":
		return
	_especial = ""
	_limite = 0.0
	_tocar("wait")


## Começo do jogo: deitada de costas na cama (na_cama = ponto do colchão sob o quadril),
## ela se senta e sai da cama para onde está o corpo dela (CharacterBody), olhando para olhar_y.
## Só o modelo vai para a cama; a câmera continua presa ao corpo.
func acordar(na_cama: Vector3, olhar_y: float, depois := Callable()) -> void:
	model.position = to_local(na_cama)
	model.rotation.y = PI                 # cabeça para o travesseiro
	acao("levantar", 1.0, 2.0)
	_limite = 4.3                         # para quando ela já está sentada
	await get_tree().create_timer(2.2).timeout
	_especial = ""
	_anim_atual = "wait"
	anim.play("wait", 0.9)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(model, "position", Vector3.ZERO, 1.0)
	tw.tween_property(model, "rotation:y", olhar_y, 1.0)
	await tw.finished
	if depois.is_valid():
		depois.call()


func _tocar(nome: String) -> void:
	# troca de animação com uma mistura curta (0,25 s), para não "pular" de uma pose para outra
	if nome == _anim_atual or anim == null or not anim.has_animation(nome):
		return
	_anim_atual = nome
	anim.play(nome, 0.25)


func look(delta_yaw: float, delta_pitch: float) -> void:
	cam_yaw -= delta_yaw
	cam_pitch = clampf(cam_pitch - delta_pitch, -1.1, 0.3)


func face(p: Vector3) -> void:
	model.rotation.y = atan2(-(p.x - global_position.x), -(p.z - global_position.z))


