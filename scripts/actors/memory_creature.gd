class_name MemoryCreature
extends Node2D
## A memory, wandering the fog near where it happened. Its glow shows through the fog before it does.
## Touch it to face it.

const WANDER_RADIUS := 28.0
const SPEED := 16.0
const TOUCH_RANGE := 13.0
const SIZE := 24

var wander := true            ## off during a fight
var cooldown := 0.0           ## after you run away, it won't start another fight for a moment
var id: StringName
var data: Dictionary
var home: Vector2
var sprite: Sprite2D
var glow: Sprite2D            ## lives in the layer above the fog; follows this memory
var _target: Vector2
var _wait := 0.0
var _t := 0.0


func setup(memory_id: StringName, at: Vector2) -> void:
	id = memory_id
	data = MemoryBook.get_data(id)
	home = at
	position = at
	_target = at
	name = String(data.name)
	var shadow := Sprite2D.new()
	shadow.texture = TileArt.shadow(16, 5)
	add_child(shadow)
	sprite = Sprite2D.new()
	sprite.texture = CreatureArt.texture(id, SIZE)
	sprite.offset = Vector2(0, -sprite.texture.get_height() / 2.0 + 1)
	add_child(sprite)
	glow = Sprite2D.new()
	var col: Color = MemoryBook.TYPES[data.type]
	glow.texture = PixelArt.glow(64, Color(col.r, col.g, col.b, 0.5), 2.0)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = m
	_t = randf() * 10.0


func _process(delta: float) -> void:
	_t += delta
	cooldown = maxf(0.0, cooldown - delta)
	sprite.position.y = -2.0 - absf(sin(_t * 2.6)) * 3.0
	if glow.is_inside_tree():
		glow.global_position = global_position + Vector2(0, -12)
		glow.visible = visible
		glow.modulate.a = (0.75 + sin(_t * 1.7) * 0.25) * modulate.a
	if not wander:
		return
	if _wait > 0.0:
		_wait -= delta
	else:
		var to := _target - position
		if to.length() < 1.5:
			_wait = randf_range(0.8, 2.4)
			var a := randf() * TAU
			_target = home + Vector2(cos(a), sin(a) * 0.6) * randf_range(6.0, WANDER_RADIUS)
		else:
			position += to.normalized() * SPEED * delta
			sprite.flip_h = to.x > 0


func touching(p: Vector2) -> bool:
	return cooldown <= 0.0 and visible and p.distance_to(position) < TOUCH_RANGE


func _exit_tree() -> void:
	if is_instance_valid(glow):
		glow.queue_free()
