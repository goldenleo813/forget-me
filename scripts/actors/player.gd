class_name Player
extends CharacterBody3D
## The kid in the yellow raincoat. Runs, jumps, and chains jumps higher if you keep the rhythm going.

const WALK_SPEED := 4.5
const RUN_SPEED := 8.5
const ACCEL := 32.0
const AIR_ACCEL := 12.0
const DECEL := 26.0
const GRAVITY := 24.0
const FALL_GRAVITY := 40.0          ## falling is snappier than rising
const JUMP_SPEED := 8.0
const CHAIN_HEIGHTS := [1.0, 1.22, 1.5]   ## single, double, triple jump
const CHAIN_WINDOW := 0.28          ## seconds after landing to jump again and climb the chain
const CHAIN_MIN_SPEED := 5.0
const COYOTE := 0.12
const JUMP_BUFFER := 0.12
const TURN_SPEED := 14.0

var camera_yaw := 0.0               ## set by the camera, so stick directions follow the view
var frozen := false                 ## during an encounter
var chain := 0

var _since_ground := 0.0
var _since_jump_pressed := 1.0
var _since_landed := 1.0
var _was_on_floor := true
var _rising_cut := false
var model: Node3D
var _squash := Vector3.ONE


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.2
	shape.shape = capsule
	shape.position.y = 0.6
	add_child(shape)
	model = _build_model()
	add_child(model)
	floor_snap_length = 0.3


func _physics_process(delta: float) -> void:
	var on_floor := is_on_floor()
	_since_ground = 0.0 if on_floor else _since_ground + delta
	_since_landed += delta
	_since_jump_pressed += delta
	if on_floor and not _was_on_floor:
		_since_landed = 0.0
		_squash = Vector3(1.25, 0.75, 1.25)
	_was_on_floor = on_floor

	var input := Vector2.ZERO if frozen else Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var wish := Basis(Vector3.UP, camera_yaw) * Vector3(input.x, 0, input.y)
	var speed := RUN_SPEED if Input.is_action_pressed(&"run") else WALK_SPEED
	var target := wish * speed
	var flat := Vector3(velocity.x, 0, velocity.z)
	var rate := (ACCEL if on_floor else AIR_ACCEL) if wish.length() > 0.01 else (DECEL if on_floor else AIR_ACCEL * 0.5)
	flat = flat.move_toward(target, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z

	if not frozen and Input.is_action_just_pressed(&"jump"):
		_since_jump_pressed = 0.0
	if _since_jump_pressed < JUMP_BUFFER and _since_ground < COYOTE:
		_jump(flat.length())

	if velocity.y > 0.0 and not Input.is_action_pressed(&"jump") and not _rising_cut:
		velocity.y *= 0.5              # let go early: a shorter hop
		_rising_cut = true
	velocity.y -= (GRAVITY if velocity.y > 0.0 else FALL_GRAVITY) * delta

	move_and_slide()

	if flat.length() > 0.3:
		var face := atan2(-flat.x, -flat.z)
		model.rotation.y = lerp_angle(model.rotation.y, face, 1.0 - exp(-TURN_SPEED * delta))
	_squash = _squash.lerp(Vector3.ONE, 1.0 - exp(-12.0 * delta))
	model.scale = _squash
	if on_floor and flat.length() > 0.5:
		model.position.y = absf(sin(Time.get_ticks_msec() * 0.018 * flat.length() / RUN_SPEED * 1.6)) * 0.08
	else:
		model.position.y = 0.0


func _jump(ground_speed: float) -> void:
	if _since_landed < CHAIN_WINDOW and ground_speed > CHAIN_MIN_SPEED:
		chain = mini(chain + 1, CHAIN_HEIGHTS.size() - 1)
	else:
		chain = 0
	velocity.y = JUMP_SPEED * CHAIN_HEIGHTS[chain]
	_since_jump_pressed = 1.0
	_since_ground = 1.0
	_rising_cut = false
	_squash = Vector3(0.8, 1.3, 0.8)
	if chain == 2:
		var t := create_tween()
		t.tween_property(model, "rotation:x", -TAU, 0.55).from(0.0)   # the triple jump flips
		t.tween_callback(func(): model.rotation.x = 0.0)


func _build_model() -> Node3D:
	var m := Node3D.new()
	var coat := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.36
	cm.height = 1.05
	coat.mesh = cm
	coat.position.y = 0.55
	coat.material_override = _mat(Color(0.95, 0.78, 0.2))
	m.add_child(coat)
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.3
	hm.height = 0.6
	head.mesh = hm
	head.position.y = 1.25
	head.material_override = _mat(Color(0.98, 0.86, 0.74))
	m.add_child(head)
	var hood := MeshInstance3D.new()
	var hd := SphereMesh.new()
	hd.radius = 0.34
	hd.height = 0.5
	hd.is_hemisphere = true
	hood.mesh = hd
	hood.position = Vector3(0, 1.3, 0.04)
	hood.material_override = _mat(Color(0.93, 0.74, 0.16))
	m.add_child(hood)
	for x in [-0.1, 0.1]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.045
		em.height = 0.09
		eye.mesh = em
		eye.position = Vector3(x, 1.27, -0.27)
		eye.material_override = _mat(Color(0.1, 0.1, 0.12))
		m.add_child(eye)
	return m


static func _mat(c: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 0.75
	return mat
