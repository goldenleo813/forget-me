class_name TownMap
extends RefCounted
## The fog town, seen from above: the shops up north behind a wall of fog, your street, the beach and the pier.
## Everything is in pixels; one tile is 16.

const T := 16
const W := 40                    ## tiles across
const H := 66                    ## tiles down
const GATE_Y := 31 * T + 8       ## the fog wall across the high street
const START := Vector2(19.5 * T, 40 * T)
const PIER_CENTER := Vector2(20 * T, 52 * T)
const SHOPS_CENTER := Vector2(20 * T, 14 * T)

const SPAWNS := {
	&"kitecat": Vector2(13 * T, 43 * T),
	&"drizzlet": Vector2(29 * T, 48 * T),
	&"lanternheart": Vector2(17.5 * T, 61 * T),
	&"slamjaw": Vector2(19 * T, 25 * T),
	&"hushmoth": Vector2(26 * T, 15 * T),
	&"shellshy": Vector2(14.5 * T, 13 * T),
	&"chalkwing": Vector2(25 * T, 8.5 * T),
	&"lilybell": Vector2(25.5 * T, 28.5 * T),
	&"undertow": Vector2(20 * T, 60.2 * T),       # the Shadow: hidden until everything else is settled
}
const JUN_AT := Vector2(16.2 * T, 47.6 * T)       ## at the edge of the beach, watching the lighthouse

const STREET := Vector2i(16, 23)     ## cobbled high street, tile columns
const PATH := Vector2i(18, 21)       ## dirt path in the lower town
const PIER := Vector2i(18, 21)       ## the pier's boardwalk
const DECK := Rect2i(14, 58, 12, 7)  ## the platform at the end of the pier

var props: Node2D                    ## y-sorted: everything that stands up
var over: Node2D                     ## drawn above the fog: lamp glows and the lighthouse beam
var lights: Array[Node2D] = []
var doors: Array[Dictionary] = []    ## { pos (the doorstep), key (into Rooms.DOORS) }
var gate_wall: ColorRect
var gate_body: StaticBody2D
var beam: Sprite2D


## The waterline, in pixels down from the top, for a pixel column: a gentle curve.
func shore_px(x: float) -> float:
	return 50.5 * T + sin(x * 0.03) * 9.0 + sin(x * 0.11 + 1.0) * 3.0


func shore(tx: int) -> int:
	return int(floor(shore_px(tx * T + T / 2.0) / T))


func kind_at(tx: int, ty: int) -> int:
	var G := TileArt.G
	if ty >= DECK.position.y and DECK.has_point(Vector2i(tx, ty)):
		return G.PLANK
	if ty >= 48 and tx >= PIER.x and tx <= PIER.y:
		return G.PLANK
	if ty >= shore(tx):
		return G.WATER
	if ty >= 46:
		return G.SAND
	if ty <= 32:
		if tx >= STREET.x and tx <= STREET.y:
			return G.COBBLE
		if tx == STREET.x - 1 or tx == STREET.x - 2 or tx == STREET.y + 1 or tx == STREET.y + 2:
			return G.WALK
		return G.GRASS
	if tx >= PATH.x and tx <= PATH.y:
		return G.DIRT
	if ty == 38 and tx >= 9 and tx < PATH.x:          # path to your front door
		return G.DIRT
	return G.GRASS


func build(world: Node2D, over_layer: CanvasLayer) -> void:
	# Water underneath everything.
	var water := ColorRect.new()
	water.size = Vector2(W * T, H * T)
	water.material = _shader("res://shaders/water.gdshader")
	water.z_index = -20
	world.add_child(water)

	# The ground, painted once into one big image.
	var tiles := {}
	for k in 7:
		for v in 4:
			tiles[Vector2i(k, v)] = TileArt.ground_tile(k, v)
	var img := Image.create(W * T, H * T, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for ty in H:
		for tx in W:
			var k := kind_at(tx, ty)
			if k == TileArt.G.WATER:
				k = TileArt.G.SAND if ty * T < shore_px(tx * T) + T else -1
				if k < 0:
					continue
			var v := rng.randi() % 4
			if k == TileArt.G.GRASS and rng.randf() > 0.12 and v == 3:
				v = 0
			img.blit_rect(tiles[Vector2i(k, v)], Rect2i(0, 0, T, T), Vector2i(tx * T, ty * T))
	# Cut the sand along the curved waterline.
	for x in img.get_width():
		var tx := x / T
		for y in range(46 * T, 54 * T):
			if y >= int(shore_px(x)) and kind_at(tx, y / T) != TileArt.G.PLANK:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	_shore_foam(img)
	_edge_shadows(img)
	var ground := Sprite2D.new()
	ground.texture = PixelArt.tex(img)
	ground.centered = false
	ground.z_index = -10
	world.add_child(ground)

	props = Node2D.new()
	props.y_sort_enabled = true
	world.add_child(props)
	over = Node2D.new()
	over_layer.add_child(over)

	_water_walls(world)
	_border(world)
	_place_props()
	_build_gate(world)


# --- props ---------------------------------------------------------------------

func _place_props() -> void:
	var roofs := [Color("7a4a4a"), Color("4a5a78"), Color("5a6a4a"), Color("7a6448"), Color("5e4a6a")]
	var walls := [Color("d8cbb4"), Color("c9c2b0"), Color("b9ad98"), Color("cfc0a8")]
	# The high street: shops on both sides.
	var n := 0
	var row := 0
	for ty in [9, 17, 25]:
		_house(TileArt.house(80, 64, roofs[n % 5], walls[n % 4], true, n), Vector2(10.5 * T, ty * T), ["shop_a", "shop_b", "shop_c"][row])
		n += 1
		if row == 2:
			_house_img(hospital(), Vector2(29.5 * T, ty * T + 4), "hospital", Vector2(90, 44))
		else:
			_house(TileArt.house(80, 64, roofs[n % 5], walls[(n + 1) % 4], n % 2 == 0, n), Vector2(29.5 * T, ty * T + 4), ["house_a", "house_b"][row])
		n += 1
		row += 1
	# The old school at the top of the street.
	_house_img(TileArt.house(144, 80, Color("5a4a5a"), Color("cbbfa8"), false, 50), Vector2(20 * T, 5 * T), "school", Vector2(140, 50))
	# Your house, and the neighbours.
	_house(TileArt.house(80, 64, Color("4a6078"), Color("dccfb6"), false, 21), Vector2(8 * T, 38 * T + 4), "home")
	_house(TileArt.house(80, 64, Color("7a5a48"), Color("c9c2b0"), false, 22), Vector2(31 * T, 39 * T + 4), "neighbour")
	_prop(TileArt.mailbox(), Vector2(11.4 * T, 39 * T), Vector2(6, 4))
	_prop(TileArt.fence(5), Vector2(3.5 * T, 42 * T), Vector2(42, 4))
	_prop(TileArt.fence(5), Vector2(35 * T, 42.5 * T), Vector2(42, 4))
	_prop(TileArt.bench(), Vector2(24 * T, 44 * T), Vector2(26, 6))

	# Lamps down the street and along the path.
	for ty in [12, 20, 28]:
		_lamp(Vector2(STREET.x * T - 10, ty * T))
		_lamp(Vector2((STREET.y + 1) * T + 10, ty * T - 64))
	_lamp(Vector2(PATH.x * T - 10, 36 * T))
	_lamp(Vector2((PATH.y + 1) * T + 10, 44 * T))
	_lamp(Vector2(PIER.x * T - 4, 55 * T))
	_lamp(Vector2(DECK.end.x * T - 12, 64 * T))

	# Woods on both sides and along the top, and a hedge of trees beside the fog wall so it can't be walked round.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for ty in range(0, 46, 2):
		for tx in [0, 2, 4]:
			if ty > 32 and tx == 4:
				continue
			_tree(Vector2(tx * T + 10 + rng.randf_range(-4, 4), ty * T + 30), rng)
		for tx in [35, 37, 39]:
			if ty > 32 and tx == 35:
				continue
			_tree(Vector2(tx * T + 6 + rng.randf_range(-4, 4), ty * T + 30), rng)
	for tx in range(5, 14, 2):
		_tree(Vector2(tx * T + 8, 32 * T + rng.randf_range(-3, 3)), rng)
	for tx in range(26, 35, 2):
		_tree(Vector2(tx * T + 8, 32 * T + rng.randf_range(-3, 3)), rng)
	for tx in range(6, 34, 3):
		if tx < STREET.x - 3 or tx > STREET.y + 3:
			_tree(Vector2(tx * T + 8, 1 * T + 28), rng)

	# The beach and the pier.
	_prop(TileArt.crate(), Vector2(23.5 * T, 49 * T), Vector2(14, 6))
	_prop(TileArt.crate(), Vector2(24.5 * T, 49.2 * T), Vector2(14, 6))
	_prop(TileArt.barrel(), Vector2(24 * T, 48.3 * T), Vector2(12, 5))
	_prop(TileArt.barrel(), Vector2(15 * T, 49 * T), Vector2(12, 5))
	for ty in range(51, 58, 2):
		_prop(TileArt.bollard(), Vector2(PIER.x * T + 3, ty * T), Vector2(6, 4))
		_prop(TileArt.bollard(), Vector2((PIER.y + 1) * T - 3, ty * T), Vector2(6, 4))
	_prop(TileArt.crate(), Vector2(15.2 * T, 59.5 * T), Vector2(14, 6))
	var b := _prop(TileArt.boat(), Vector2(11 * T, 56 * T), Vector2.ZERO)
	var bob := b.create_tween().set_loops()
	bob.tween_property(b, "position:y", b.position.y + 2, 1.6).set_trans(Tween.TRANS_SINE)
	bob.tween_property(b, "position:y", b.position.y, 1.6).set_trans(Tween.TRANS_SINE)
	var lh := Vector2(23 * T, 61 * T)
	_prop(TileArt.lighthouse(), lh, Vector2(30, 16))
	doors.append({ "pos": lh, "key": &"lighthouse" })
	beam = Sprite2D.new()
	beam.texture = _beam_texture()
	beam.offset = Vector2(0, -90)
	beam.position = lh + Vector2(0, -94)
	beam.material = _additive()
	over.add_child(beam)
	_glow(lh + Vector2(0, -94), 90, Color(1.0, 0.92, 0.7, 0.55))


func _house(img: Image, at: Vector2, key: String) -> void:
	_house_img(img, at, key, Vector2(76, 40))


func _house_img(img: Image, at: Vector2, key: String, solid: Vector2) -> void:
	_prop(img, at, solid)
	doors.append({ "pos": at.round(), "key": StringName(key) })


## The little hospital on the high street: white walls, a grey roof, a red cross over the door.
static func hospital() -> Image:
	var img := TileArt.house(96, 72, Color("6f7f8c"), Color("ebe8df"), false, 61)
	var cx := img.get_width() / 2
	var y := int(72 * 0.56) + 4
	img.fill_rect(Rect2i(cx - 5, y - 1, 11, 11), Color("2a2230"))
	img.fill_rect(Rect2i(cx - 4, y, 9, 9), Color("fbfaf4"))
	img.fill_rect(Rect2i(cx - 1, y + 1, 3, 7), Color("d9483e"))
	img.fill_rect(Rect2i(cx - 3, y + 3, 7, 3), Color("d9483e"))
	return img


## The door you're standing at, if you're right in front of one.
func door_at(p: Vector2) -> Dictionary:
	for d in doors:
		if absf(p.x - d.pos.x) < 9.0 and p.y - d.pos.y >= -1.0 and p.y - d.pos.y < 9.0:
			return d
	return {}


func _prop(img: Image, at: Vector2, solid: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = PixelArt.tex(img)
	s.centered = false
	s.offset = Vector2(-img.get_width() / 2, -img.get_height())
	s.position = at.round()
	props.add_child(s)
	if solid != Vector2.ZERO:
		var body := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = solid
		cs.shape = rect
		cs.position = Vector2(0, -solid.y / 2)
		body.add_child(cs)
		s.add_child(body)
	return s


func _tree(at: Vector2, rng: RandomNumberGenerator) -> void:
	_prop(TileArt.tree(rng.randi() % 6), at, Vector2(10, 6))


func _lamp(at: Vector2) -> void:
	_prop(TileArt.lamp(), at, Vector2(6, 4))
	var top := at + Vector2(0, -37)
	_glow(top, 34, Color(1.0, 0.85, 0.5, 0.55))
	_glow(top, 9, Color(1.0, 0.95, 0.75, 0.9))
	var light := PointLight2D.new()
	light.texture = PixelArt.glow(128, Color.WHITE, 1.4)
	light.color = Color(1.0, 0.82, 0.55)
	light.energy = 0.9
	light.position = at + Vector2(0, -12)
	props.get_parent().add_child(light)
	lights.append(light)


func _glow(at: Vector2, radius: int, color: Color) -> Sprite2D:
	var g := Sprite2D.new()
	g.texture = PixelArt.glow(radius * 2, color, 2.2)
	g.position = at
	g.material = _additive()
	over.add_child(g)
	return g


# --- the fog wall ----------------------------------------------------------------

func _build_gate(world: Node2D) -> void:
	var x0 := (STREET.x - 3) * T
	var w := (STREET.y - STREET.x + 7) * T
	gate_wall = ColorRect.new()
	gate_wall.position = Vector2(x0 - 24, GATE_Y - 40)
	gate_wall.size = Vector2(w + 48, 80)
	var m := _shader("res://shaders/fog_wall.gdshader")
	m.set_shader_parameter("size", gate_wall.size)
	gate_wall.material = m
	gate_wall.z_index = 50
	world.add_child(gate_wall)
	gate_body = _wall(world, Rect2(x0, GATE_Y - 8, w, 16))
	_wall(world, Rect2(0, GATE_Y - 8, x0, 16))                       # no slipping round it through the trees
	_wall(world, Rect2(x0 + w, GATE_Y - 8, W * T - x0 - w, 16))


func set_gate(open: bool, thickness: float) -> void:
	var m := gate_wall.material as ShaderMaterial
	var target := 1.0 if open else clampf(1.0 - thickness, 0.0, 0.3)
	var t := gate_wall.create_tween()
	var now: Variant = m.get_shader_parameter("open")
	t.tween_method(func(v): m.set_shader_parameter("open", v), 0.0 if now == null else float(now), target, 1.5)
	gate_body.process_mode = Node.PROCESS_MODE_DISABLED if open else Node.PROCESS_MODE_INHERIT
	for c in gate_body.get_children():
		(c as CollisionShape2D).set_deferred("disabled", open)


# --- collision -------------------------------------------------------------------

func _water_walls(world: Node2D) -> void:
	for ty in H:
		var run_start := -1
		for tx in W + 1:
			var wet := tx < W and kind_at(tx, ty) == TileArt.G.WATER
			if wet and run_start < 0:
				run_start = tx
			elif not wet and run_start >= 0:
				_wall(world, Rect2(run_start * T, ty * T + 6, (tx - run_start) * T, T - 6 if ty == shore(run_start) else T))
				run_start = -1


func _border(world: Node2D) -> void:
	_wall(world, Rect2(-16, 0, 16, H * T))
	_wall(world, Rect2(W * T, 0, 16, H * T))
	_wall(world, Rect2(0, -16, W * T, 16 + 3 * T))


func _wall(world: Node2D, r: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	cs.shape = rect
	cs.position = r.size / 2
	body.position = r.position
	body.add_child(cs)
	world.add_child(body)
	return body


# --- painting helpers --------------------------------------------------------------

func _shore_foam(img: Image) -> void:
	var edges: Array[Vector2i] = []
	for x in img.get_width():
		for y in range(46 * T, img.get_height() - 1):
			if img.get_pixel(x, y).a > 0.0 and img.get_pixel(x, y + 1).a == 0.0:
				edges.append(Vector2i(x, y))
	for e in edges:
		var x := e.x
		var y := e.y
		if true:
				var plank := kind_at(x / T, y / T) == TileArt.G.PLANK
				if plank:
					img.set_pixel(x, y, Color("3a2a26"))
				else:
					img.set_pixel(x, y, Color("e8eef0"))
					img.set_pixel(x, y - 1, Color("8f846c"))
					if y + 1 < img.get_height() and (x / 3) % 3 != 0:
						img.set_pixel(x, y + 1, Color(0.85, 0.9, 0.92, 0.8))


## A soft dark line where the sidewalk meets grass, so the street reads as raised.
func _edge_shadows(img: Image) -> void:
	for ty in 33:
		for tx in [STREET.x - 3, STREET.y + 3]:
			var x: int = (tx + (1 if tx < STREET.x else 0)) * T - (1 if tx < STREET.x else 0)
			for y in range(ty * T, ty * T + T):
				img.set_pixel(x, y, Color("3e4f3a"))


func _beam_texture() -> ImageTexture:
	var w := 60
	var h := 180
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var t := float(y) / h
		var half := lerpf(26.0, 3.0, t)
		for x in w:
			var d := absf(x - w / 2.0) / half
			if d < 1.0:
				img.set_pixel(x, y, Color(1.0, 0.95, 0.75, (1.0 - d) * (1.0 - t * 0.3) * 0.22))
	return PixelArt.tex(img)


static func _shader(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m


static func _additive() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m
