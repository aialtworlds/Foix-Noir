extends CharacterBody3D
## Clara: personagem em terceira pessoa (modelo provisório feito de formas simples).

const SPEED := 2.4

var enabled := false
var cam_yaw := 0.0
var cam_pitch := -0.3
var spring: SpringArm3D
var cam: Camera3D
var model: Node3D
var _bob := 0.0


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
	var dress := _mat(Color(0.33, 0.04, 0.08), 0.55)
	var skin := _mat(Color(0.86, 0.82, 0.80), 0.5)
	var hair := _mat(Color(0.03, 0.02, 0.02), 0.4)
	var dark := _mat(Color(0.02, 0.02, 0.02), 0.3)

	var skirt := CylinderMesh.new()
	skirt.top_radius = 0.15
	skirt.bottom_radius = 0.30
	skirt.height = 0.85
	_part(skirt, dress, Vector3(0, 0.55, 0))
	var torso := CylinderMesh.new()
	torso.top_radius = 0.17
	torso.bottom_radius = 0.14
	torso.height = 0.5
	_part(torso, dress, Vector3(0, 1.22, 0))
	var neck := CylinderMesh.new()
	neck.top_radius = 0.05
	neck.bottom_radius = 0.06
	neck.height = 0.12
	_part(neck, skin, Vector3(0, 1.51, 0))
	var head := SphereMesh.new()
	head.radius = 0.115
	head.height = 0.25
	_part(head, skin, Vector3(0, 1.65, 0))
	var hr := SphereMesh.new()
	hr.radius = 0.128
	hr.height = 0.27
	_part(hr, hair, Vector3(0, 1.68, 0.03))
	var long_hair := CylinderMesh.new()
	long_hair.top_radius = 0.11
	long_hair.bottom_radius = 0.14
	long_hair.height = 0.38
	_part(long_hair, hair, Vector3(0, 1.47, 0.07))
	for s in [-1.0, 1.0]:
		var arm := CapsuleMesh.new()
		arm.radius = 0.042
		arm.height = 0.62
		_part(arm, skin, Vector3(0.215 * s, 1.15, 0))
		var leg := CylinderMesh.new()
		leg.top_radius = 0.045
		leg.bottom_radius = 0.04
		leg.height = 0.22
		_part(leg, skin, Vector3(0.08 * s, 0.13, 0))
		var shoe := BoxMesh.new()
		shoe.size = Vector3(0.08, 0.05, 0.18)
		_part(shoe, dark, Vector3(0.08 * s, 0.025, -0.03))

	spring = SpringArm3D.new()
	spring.spring_length = 2.4
	spring.margin = 0.2
	spring.position = Vector3(0, 1.5, 0)
	add_child(spring)
	spring.add_excluded_object(get_rid())
	cam = Camera3D.new()
	cam.fov = 62
	spring.add_child(cam)
	var fill := OmniLight3D.new()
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
	velocity.x = dir.x * SPEED
	velocity.z = dir.z * SPEED
	if dir.length() > 0.1:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), 10.0 * dt)
		_bob += dt * 9.0
		model.position.y = absf(sin(_bob)) * 0.03
	else:
		model.position.y = lerpf(model.position.y, 0.0, 10.0 * dt)
	move_and_slide()


func look(delta_yaw: float, delta_pitch: float) -> void:
	cam_yaw -= delta_yaw
	cam_pitch = clampf(cam_pitch - delta_pitch, -1.1, 0.3)


func face(p: Vector3) -> void:
	model.rotation.y = atan2(-(p.x - global_position.x), -(p.z - global_position.z))


func _part(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	model.add_child(mi)
	return mi


func _mat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m
