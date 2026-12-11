class_name FollowCamera
extends Node3D
## A camera on a spring arm behind the player. Turn it with Q/E, the right stick, or by dragging the mouse.

const TURN_SPEED := 2.4
const MOUSE_TURN := 0.006
const FOLLOW := 8.0

var target: Node3D
var yaw := 0.0                   ## start looking down the pier toward town
var camera: Camera3D
var arm: SpringArm3D


func _ready() -> void:
	arm = SpringArm3D.new()
	arm.rotation_degrees.x = -20.0
	arm.spring_length = 7.0
	arm.margin = 0.3
	add_child(arm)
	camera = Camera3D.new()
	camera.fov = 62
	camera.far = 200
	arm.add_child(camera)
	if target:
		global_position = target.global_position + Vector3.UP * 1.2


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT)):
		yaw -= event.relative.x * MOUSE_TURN


func _process(delta: float) -> void:
	if target == null:
		return
	yaw += (Input.get_action_strength(&"cam_left") - Input.get_action_strength(&"cam_right")) * TURN_SPEED * delta
	rotation.y = yaw
	var goal := target.global_position + Vector3.UP * 1.2
	global_position = global_position.lerp(goal, 1.0 - exp(-FOLLOW * delta))
	if target is Player:
		(target as Player).camera_yaw = yaw
