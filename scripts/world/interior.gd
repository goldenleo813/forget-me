class_name Interior
extends RefCounted
## One room behind a door, built off to the side of the town map. No fog in here: warm light, and things
## to look at.

const T := 16

var id: StringName
var data: Dictionary
var origin: Vector2
var size: Vector2                    ## in pixels
var spots: Array[Dictionary] = []    ## things you can look at: { pos, radius, text }


func _init(room_id: StringName) -> void:
	id = room_id
	data = Rooms.ROOMS[room_id]
	size = Vector2(data.size) * T


func build(world: Node2D, props: Node2D, at: Vector2) -> void:
	origin = at
	var floor := Sprite2D.new()
	floor.texture = PixelArt.tex(InteriorArt.room(data.size, data.wall, data.floor))
	floor.centered = false
	floor.position = origin
	floor.z_index = -10
	world.add_child(floor)

	var w := size.x
	var h := size.y
	_wall(world, Rect2(0, 0, w, 2 * T - 2))                       # the back wall
	_wall(world, Rect2(-12, 0, 16, h + 20))
	_wall(world, Rect2(w - 4, 0, 16, h + 20))
	_wall(world, Rect2(0, h - 2, w / 2 - T, 12))
	_wall(world, Rect2(w / 2 + T, h - 2, w / 2 - T, 12))
	_wall(world, Rect2(w / 2 - T, h + 14, 2 * T, 8))               # past the doorway, back to town

	var warm := PointLight2D.new()
	warm.texture = PixelArt.glow(256, Color.WHITE, 1.2)
	warm.texture_scale = maxf(w, h) / 180.0
	warm.color = Color(1.0, 0.86, 0.66)
	warm.energy = 0.55
	warm.position = origin + Vector2(w / 2, h / 2)
	world.add_child(warm)

	var n := 0
	for t: Array in data.things:
		var kind: StringName = t[0]
		var spot: Vector2 = origin + (t[1] as Vector2) * T
		var img := InteriorArt.thing(kind, n)
		n += 1
		var s := Sprite2D.new()
		s.texture = PixelArt.tex(img)
		s.centered = false
		s.offset = Vector2(-img.get_width() / 2, -img.get_height())
		s.position = spot.round()
		if Rooms.is_wall(kind):
			s.z_index = -5
			world.add_child(s)
		elif Rooms.is_flat(kind):
			s.offset.y = -img.get_height() / 2
			s.z_index = -8
			world.add_child(s)
		else:
			props.add_child(s)
			var foot := InteriorArt.footprint(kind, img)
			if foot != Vector2.ZERO:
				var body := StaticBody2D.new()
				var cs := CollisionShape2D.new()
				var rect := RectangleShape2D.new()
				rect.size = foot
				cs.shape = rect
				cs.position = Vector2(0, -foot.y / 2)
				body.add_child(cs)
				s.add_child(body)
		if kind == &"lamp" or kind == &"lens":
			var big := kind == &"lens"
			var glow := Sprite2D.new()
			glow.texture = PixelArt.glow(128 if big else 64, Color(1.0, 0.85, 0.55, 0.6 if big else 0.5), 2.0)
			var m := CanvasItemMaterial.new()
			m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			glow.material = m
			glow.position = spot + Vector2(0, -30 if big else -27)
			glow.z_index = 20
			world.add_child(glow)
		var text: String = t[2]
		if text != "":
			# Wall things are looked at from just below the wall; floor things from beside them.
			var pos := Vector2(spot.x, origin.y + 2 * T + 8) if Rooms.is_wall(kind) else spot - Vector2(0, minf(img.get_height(), 24) / 2.0)
			var radius := 14.0 if Rooms.is_wall(kind) else img.get_width() / 2.0 + 12.0
			spots.append({ "pos": pos, "radius": radius, "text": text })


## Where you stand after coming in: just inside the door.
func entry() -> Vector2:
	return origin + Vector2(size.x / 2, size.y - 12)


## Below this line you've walked back out of the door.
func exit_y() -> float:
	return origin.y + size.y + 4


func center() -> Vector2:
	return origin + size / 2 + Vector2(0, 4)


## The thing you're close enough to look at, if any.
func spot_near(p: Vector2) -> Dictionary:
	var best := {}
	var best_d := INF
	for s in spots:
		var d: float = p.distance_to(s.pos)
		if d < s.radius and d < best_d:
			best = s
			best_d = d
	return best


func _wall(world: Node2D, r: Rect2) -> void:
	var body := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	cs.shape = rect
	cs.position = r.size / 2
	body.position = origin + r.position
	body.add_child(cs)
	world.add_child(body)
