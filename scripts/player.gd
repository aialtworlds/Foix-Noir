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
	if dir.length() > 0.1:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), 10.0 * dt)
		_tocar("run" if correndo else "walk")
	else:
		_tocar("wait")
	move_and_slide()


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


