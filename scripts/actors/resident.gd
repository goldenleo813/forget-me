class_name Resident
extends Node2D
## An afterimage of someone Wren knew: faint, faceless until remembered, standing where they always stood.

var id: StringName
var sprite: Sprite2D
var _t := 0.0


func setup(resident_id: StringName, at: Vector2) -> void:
	id = resident_id
	position = at
	var r: Dictionary = Story.RESIDENTS[id]
	var shadow := Sprite2D.new()
	shadow.texture = TileArt.shadow(14, 4)
	add_child(shadow)
	sprite = Sprite2D.new()
	sprite.texture = PixelArt.tex(art(r.coat, r.hair, false))
	sprite.offset = Vector2(0, -14)
	add_child(sprite)
	_t = randf() * 5.0
	var body := StaticBody2D.new()                     # faint, but you still can't walk through them
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10, 5)
	cs.shape = rect
	cs.position = Vector2(0, -2)
	body.add_child(cs)
	add_child(body)


## Faces come back when you remember the memory they belong to.
func set_clear(clear: bool) -> void:
	var r: Dictionary = Story.RESIDENTS[id]
	sprite.texture = PixelArt.tex(art(r.coat, r.hair, clear))


func _process(delta: float) -> void:
	_t += delta
	sprite.modulate.a = 0.62 + sin(_t * 1.3) * 0.12 if not get_meta("clear", false) else 0.95


static func art(coat: Color, hair: Color, face: bool) -> Image:
	var E := PixelArt
	var shapes := [
		E.rect(Vector2(0.28, 0.42), Vector2(0.44, 0.48), coat, true),
		E.rect(Vector2(0.3, 0.88), Vector2(0.14, 0.1), Color("3a3440")),
		E.rect(Vector2(0.56, 0.88), Vector2(0.14, 0.1), Color("3a3440")),
		E.ellipse(Vector2(0.5, 0.26), Vector2(0.2, 0.18), Color("f2c8a8")),
		E.ellipse(Vector2(0.5, 0.17), Vector2(0.22, 0.12), hair),
	]
	if face:
		shapes += [
			E.ellipse(Vector2(0.42, 0.28), Vector2(0.03, 0.035), Color("2a2230"), false),
			E.ellipse(Vector2(0.58, 0.28), Vector2(0.03, 0.035), Color("2a2230"), false),
		]
	else:
		shapes.append(E.ellipse(Vector2(0.5, 0.3), Vector2(0.15, 0.1), Color(0.92, 0.92, 0.95), false))   # fog where the face is
	return E.draw_shapes(shapes, 28)
