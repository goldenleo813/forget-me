class_name Player
extends CharacterBody2D
## The kid in the yellow raincoat. Walks in eight directions, runs with SHIFT.

const WALK := 70.0
const RUN := 125.0
const ACCEL := 900.0

var frozen := false
var sprite: AnimatedSprite2D
var facing := "down"
var _step_t := 0.0
var _steps: Array[AudioStreamWAV] = []
var _sfx: AudioStreamPlayer


func _ready() -> void:
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10, 6)
	cs.shape = rect
	cs.position = Vector2(0, -3)
	add_child(cs)
	var shadow := Sprite2D.new()
	shadow.texture = TileArt.shadow(14, 5)
	shadow.position = Vector2(0, -1)
	add_child(shadow)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = PlayerArt.frames()
	sprite.offset = Vector2(0, -10)
	sprite.play(&"idle_down")
	add_child(sprite)
	_sfx = AudioStreamPlayer.new()
	_sfx.volume_db = -14.0
	add_child(_sfx)
	for f in [420.0, 380.0]:
		_steps.append(Synth.tone(f, 0.05, 60.0, 0.5, 0.85))


func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	if not frozen:
		input = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	var running := Input.is_action_pressed(&"run")
	velocity = velocity.move_toward(input * (RUN if running else WALK), ACCEL * delta)
	move_and_slide()

	if input.length() > 0.1:
		if absf(input.x) > absf(input.y) + 0.1:
			facing = "side"
			sprite.flip_h = input.x > 0
		else:
			facing = "down" if input.y > 0 else "up"
		sprite.play(StringName("walk_" + facing))
		sprite.speed_scale = 1.6 if running else 1.0
		_step_t -= delta
		if _step_t <= 0.0:
			_step_t = 0.18 if running else 0.28
			_sfx.stream = _steps[randi() % 2]
			_sfx.pitch_scale = randf_range(0.9, 1.1)
			_sfx.play()
	else:
		sprite.play(StringName("idle_" + facing))
		_step_t = 0.0


func face_toward(p: Vector2) -> void:
	var d := p - global_position
	if absf(d.x) > absf(d.y):
		facing = "side"
		sprite.flip_h = d.x > 0
	else:
		facing = "down" if d.y > 0 else "up"
	sprite.play(StringName("idle_" + facing))
