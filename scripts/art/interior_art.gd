class_name InteriorArt
extends RefCounted
## Rooms seen from above: floor, back wall, and the furniture, painted in code. Warm colours: indoors is safe.

const T := 16
const OUT := Color("2a2230")
const WOOD := Color("8a6448")
const DARK_WOOD := Color("5e4334")
const PAPER := Color("f1ead8")


# --- the room ------------------------------------------------------------------

## Floor, back wall (two tiles tall), side walls, and a doormat at the bottom.
static func room(size: Vector2i, wall: Color, floor: String) -> Image:
	var w := size.x * T
	var h := size.y * T
	var img := Image.create(w, h + 4, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = size.x * 31 + size.y
	# Floor.
	for y in range(2 * T, h):
		for x in w:
			var c: Color
			match floor:
				"check":
					c = Color("e6dcc4") if ((x / 8) + (y / 8)) % 2 == 0 else Color("b9b49a")
				_:
					var base := WOOD if floor == "wood" else Color("6e5446")
					var row := y / 5
					var seam := (row * 37) % 48
					c = base.darkened([0.0, 0.07, -0.04, 0.03][row % 4])
					if y % 5 == 4 or (x + seam) % 48 == 0:
						c = base.darkened(0.3)
					elif y % 5 == 0:
						c = c.lightened(0.06)
			img.set_pixel(x, y, c)
	# Back wall: wallpaper with a faint stripe, a dark crown, a wooden baseboard and its shadow.
	for y in 2 * T:
		for x in w:
			var c := wall
			if (x / 3) % 4 == 0:
				c = wall.lightened(0.07)
			if (x % 12 == 6) and (y % 8 == 4):
				c = wall.lightened(0.18)
			img.set_pixel(x, y, c)
	img.fill_rect(Rect2i(0, 0, w, 4), wall.darkened(0.45))
	img.fill_rect(Rect2i(0, 2 * T - 5, w, 5), DARK_WOOD)
	img.fill_rect(Rect2i(0, 2 * T - 5, w, 1), DARK_WOOD.lightened(0.2))
	img.fill_rect(Rect2i(0, 2 * T, w, 3), Color(0, 0, 0, 0.0))
	for x in w:
		for y in range(2 * T, 2 * T + 3):
			img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.3 - (y - 2 * T) * 0.08))
	# Side walls and the bottom wall, with a gap for the door.
	img.fill_rect(Rect2i(0, 0, 4, h + 4), OUT)
	img.fill_rect(Rect2i(w - 4, 0, 4, h + 4), OUT)
	img.fill_rect(Rect2i(0, h, w, 4), OUT)
	img.fill_rect(Rect2i(w / 2 - T, h - 1, 2 * T, 5), Color(0, 0, 0, 0))
	# Doormat.
	var mat := Rect2i(w / 2 - 13, h - 10, 26, 9)
	img.fill_rect(mat, Color("9a4a44"))
	img.fill_rect(mat.grow(-2), Color("b85a50"))
	for x in range(mat.position.x + 1, mat.end.x - 1, 2):
		img.set_pixel(x, mat.position.y - 1, Color("c9b38a"))
		img.set_pixel(x, mat.end.y, Color("c9b38a"))
	return img


# --- things --------------------------------------------------------------------

static func thing(kind: StringName, seed_n := 0) -> Image:
	match kind:
		&"window": return _window()
		&"photo": return _frame(14, 12, Color("c9b07a"), true)
		&"clock": return _clock()
		&"calendar": return _calendar()
		&"kites": return _kites()
		&"shelf": return _wall_shelf(seed_n)
		&"rug": return _rug(seed_n)
		&"bowl": return _bowl()
		&"bed": return _bed()
		&"desk": return _desk()
		&"chair": return _chair()
		&"bookshelf": return _bookshelf(seed_n)
		&"table": return _table()
		&"plant": return _plant()
		&"lamp": return _lamp()
		&"armchair": return _armchair()
		&"radio": return _radio()
		&"counter": return _counter()
		&"umbrellas": return _umbrellas(seed_n)
		&"stool": return _stool()
		&"board": return _board()
		&"boot": return _boot()
		&"sickbed": return _sickbed()
		&"monitor": return _monitor()
		&"lilies": return _lilies()
		&"coatchair": return _coatchair()
		&"schooldesk": return _schooldesk()
		&"lens": return _lens()
		&"teacherdesk": return _teacherdesk()
		&"logdesk": return _logdesk()
	return Image.create(8, 8, false, Image.FORMAT_RGBA8)


## How much of a thing's base you bump into, in pixels (zero: you walk over it or it's on the wall).
static func footprint(kind: StringName, img: Image) -> Vector2:
	if Rooms.is_wall(kind) or Rooms.is_flat(kind):
		return Vector2.ZERO
	var w := img.get_width() - 4
	match kind:
		&"bed": return Vector2(w, img.get_height() - 8)
		&"counter", &"desk", &"bookshelf", &"teacherdesk", &"logdesk": return Vector2(w, 10)
		&"chair", &"stool", &"lamp", &"monitor", &"lilies", &"coatchair": return Vector2(w, 4)
		&"sickbed": return Vector2(w, img.get_height() - 10)
		&"schooldesk": return Vector2(w, 8)
	return Vector2(w, 8)


static func _new(w: int, h: int) -> Image:
	return Image.create(w, h, false, Image.FORMAT_RGBA8)


## A box with a lit top edge and a shaded bottom.
static func _box(img: Image, r: Rect2i, c: Color) -> void:
	img.fill_rect(r, c)
	img.fill_rect(Rect2i(r.position, Vector2i(r.size.x, 1)), c.lightened(0.18))
	img.fill_rect(Rect2i(r.position.x, r.end.y - 2, r.size.x, 2), c.darkened(0.25))


static func _done(img: Image) -> Image:
	PixelArt._outline(img)
	return img


static func _window() -> Image:
	var img := _new(24, 20)
	_box(img, Rect2i(1, 1, 22, 16), Color("e9e2d2"))
	img.fill_rect(Rect2i(3, 3, 18, 12), Color("b9c3cc"))
	img.fill_rect(Rect2i(3, 3, 18, 4), Color("d3dbe0"))
	for i in 6:
		img.set_pixel(5 + i * 3, 8 + (i % 2) * 3, Color("e8eef0"))
	img.fill_rect(Rect2i(11, 3, 2, 12), Color("e9e2d2"))
	img.fill_rect(Rect2i(3, 8, 18, 1), Color("e9e2d2"))
	img.fill_rect(Rect2i(0, 17, 24, 2), DARK_WOOD)
	return _done(img)


static func _frame(w: int, h: int, col: Color, faces: bool) -> Image:
	var img := _new(w + 2, h + 2)
	img.fill_rect(Rect2i(1, 1, w, h), col)
	img.fill_rect(Rect2i(3, 3, w - 4, h - 4), Color("cfd6da"))
	if faces:
		for x: int in [5, 8, 11]:
			img.fill_rect(Rect2i(x, 6, 2, 2), Color("eef0f0"))     # blank where faces should be
			img.fill_rect(Rect2i(x - 1, 8, 4, 4), Color("8a8f9a"))
	return _done(img)


static func _clock() -> Image:
	var img := PixelArt.draw_shapes([
		PixelArt.ellipse(Vector2(0.5, 0.5), Vector2(0.45, 0.45), Color("a07a50")),
		PixelArt.ellipse(Vector2(0.5, 0.5), Vector2(0.33, 0.33), PAPER, false),
		PixelArt.line(Vector2(0.5, 0.5), Vector2(0.5, 0.25), 0.08, OUT),
		PixelArt.line(Vector2(0.5, 0.5), Vector2(0.62, 0.62), 0.08, OUT),
	], 14)
	return img


static func _calendar() -> Image:
	var img := _new(14, 16)
	img.fill_rect(Rect2i(1, 2, 12, 13), PAPER)
	img.fill_rect(Rect2i(1, 2, 12, 3), Color("c95a55"))
	for i in 12:
		var x := 2 + (i % 4) * 3
		var y := 6 + (i / 4) * 3
		var c := Color("c95a55") if i < 9 else Color("a8a090")
		img.set_pixel(x, y, c)
		img.set_pixel(x + 1, y + 1, c)
	return _done(img)


static func _kites() -> Image:
	var img := _new(44, 26)
	var cols := [Color("ff7a6b"), Color("6bc2ff"), Color("ffc94d")]
	for k in 3:
		var cx := 7 + k * 15
		img.fill_rect(Rect2i(cx, 0, 1, 6 + k * 2), Color("dcd6c8"))
		var top := 6 + k * 2
		for y in 10:
			var half := 5 - absi(y - 5)
			img.fill_rect(Rect2i(cx - half, top + y, half * 2 + 1, 1), cols[k] if k != 1 else cols[k].darkened(0.1 * (y % 2)))
		if k == 2:
			img.fill_rect(Rect2i(cx, top + 10, 1, 6), Color("dcd6c8"))
	return _done(img)


static func _wall_shelf(seed_n: int) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n + 5
	var img := _new(32, 22)
	for row in 2:
		var y := 9 + row * 10
		img.fill_rect(Rect2i(1, y, 30, 2), DARK_WOOD)
		var x := 3
		while x < 28:
			var w := rng.randi_range(3, 5)
			var h := rng.randi_range(4, 7)
			var c := Color.from_hsv(rng.randf(), 0.45, 0.85)
			img.fill_rect(Rect2i(x, y - h, w, h), c)
			img.fill_rect(Rect2i(x, y - h, w, 1), c.lightened(0.25))
			x += w + 1
	return _done(img)


static func _rug(seed_n: int) -> Image:
	var col: Color = [Color("7a8fb0"), Color("b07a7a"), Color("8a9a6a")][seed_n % 3]
	var img := _new(60, 30)
	var c := Vector2(30, 15)
	for y in 30:
		for x in 60:
			var d := (Vector2(x + 0.5, y + 0.5) - c) / Vector2(29, 14)
			var l := d.length()
			if l <= 1.0:
				var k: Color = col
				if l > 0.86:
					k = col.darkened(0.25)
				elif l > 0.7 and l < 0.78:
					k = PAPER.darkened(0.1)
				elif l < 0.3 and (x + y) % 4 == 0:
					k = col.lightened(0.2)
				img.set_pixel(x, y, k)
	return img


static func _bowl() -> Image:
	var img := _new(12, 7)
	img.fill_rect(Rect2i(1, 2, 10, 4), Color("d07a6a"))
	img.fill_rect(Rect2i(2, 1, 8, 2), Color("8a6a50"))
	img.set_pixel(5, 4, Color("6bc2ff"))
	img.set_pixel(6, 3, Color("ff7a6b"))
	return _done(img)


static func _bed() -> Image:
	var img := _new(28, 42)
	_box(img, Rect2i(1, 1, 26, 8), DARK_WOOD)                       # headboard
	img.fill_rect(Rect2i(2, 8, 24, 32), PAPER)
	_box(img, Rect2i(5, 9, 18, 7), Color("fbf7ee"))                  # pillow
	_box(img, Rect2i(2, 18, 24, 22), Color("5f7fb0"))                # blanket
	img.fill_rect(Rect2i(2, 18, 24, 3), Color("e9e2d2"))             # folded edge
	for y in range(23, 38, 5):
		img.fill_rect(Rect2i(3, y, 22, 1), Color("54729f"))
	img.fill_rect(Rect2i(1, 39, 26, 2), DARK_WOOD)
	return _done(img)


static func _desk() -> Image:
	var img := _new(32, 24)
	_box(img, Rect2i(1, 4, 30, 12), WOOD)
	img.fill_rect(Rect2i(2, 16, 3, 7), DARK_WOOD)
	img.fill_rect(Rect2i(27, 16, 3, 7), DARK_WOOD)
	img.fill_rect(Rect2i(8, 5, 12, 8), PAPER)                         # the drawing
	img.fill_rect(Rect2i(10, 10, 8, 2), Color("5a7fd6"))
	for i in 4:
		img.set_pixel(12 + i, 9 - i, Color("5a7fd6"))
	img.fill_rect(Rect2i(23, 6, 2, 6), Color("ff7a6b"))               # crayons
	img.fill_rect(Rect2i(26, 7, 2, 5), Color("ffc94d"))
	return _done(img)


static func _chair() -> Image:
	var img := _new(14, 18)
	_box(img, Rect2i(2, 1, 10, 6), WOOD)
	_box(img, Rect2i(2, 7, 10, 5), WOOD.lightened(0.05))
	img.fill_rect(Rect2i(2, 12, 2, 5), DARK_WOOD)
	img.fill_rect(Rect2i(10, 12, 2, 5), DARK_WOOD)
	return _done(img)


static func _bookshelf(seed_n: int) -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n + 17
	var img := _new(32, 38)
	_box(img, Rect2i(1, 1, 30, 36), DARK_WOOD)
	for row in 3:
		var y0 := 4 + row * 11
		img.fill_rect(Rect2i(3, y0, 26, 9), DARK_WOOD.darkened(0.35))
		var x := 4
		while x < 27:
			var w := rng.randi_range(2, 3)
			var h := rng.randi_range(6, 8)
			var c := Color.from_hsv(rng.randf(), 0.4, 0.7)
			img.fill_rect(Rect2i(x, y0 + 9 - h, w, h), c)
			img.set_pixel(x, y0 + 9 - h + 2, c.lightened(0.3))
			x += w + (1 if rng.randf() < 0.3 else 0)
	return _done(img)


static func _table() -> Image:
	var img := PixelArt.draw_shapes([
		PixelArt.ellipse(Vector2(0.5, 0.42), Vector2(0.46, 0.3), WOOD),
		PixelArt.ellipse(Vector2(0.35, 0.4), Vector2(0.12, 0.08), PAPER, false),
		PixelArt.ellipse(Vector2(0.66, 0.38), Vector2(0.06, 0.06), Color("8fb0c8"), false),
		PixelArt.rect(Vector2(0.46, 0.66), Vector2(0.08, 0.3), DARK_WOOD),
	], 28)
	return img


static func _plant() -> Image:
	var img := _new(14, 24)
	var E := PixelArt
	var leaves := E.draw_shapes([
		E.ellipse(Vector2(0.35, 0.55), Vector2(0.25, 0.32), Color("5f8a58")),
		E.ellipse(Vector2(0.65, 0.5), Vector2(0.25, 0.35), Color("5f8a58")),
		E.ellipse(Vector2(0.5, 0.3), Vector2(0.22, 0.28), Color("6f9a62")),
	], 14, false)
	img.blend_rect(leaves, Rect2i(0, 0, 14, 14), Vector2i(0, 0))
	_box(img, Rect2i(3, 13, 8, 9), Color("b8704e"))
	return _done(img)


static func _lamp() -> Image:
	var img := _new(12, 32)
	img.fill_rect(Rect2i(5, 9, 2, 20), OUT)
	img.fill_rect(Rect2i(3, 29, 6, 2), OUT)
	for y in 9:
		var half := 2 + y / 2
		img.fill_rect(Rect2i(6 - half, y, half * 2, 1), Color("f0d79a") if y > 1 else Color("d9b878"))
	return _done(img)


static func _armchair() -> Image:
	var img := _new(24, 24)
	var c := Color("9a5a5a")
	_box(img, Rect2i(3, 1, 18, 10), c)
	_box(img, Rect2i(1, 8, 5, 12), c.darkened(0.1))
	_box(img, Rect2i(18, 8, 5, 12), c.darkened(0.1))
	_box(img, Rect2i(5, 10, 14, 9), c.lightened(0.1))
	img.fill_rect(Rect2i(3, 20, 2, 3), DARK_WOOD)
	img.fill_rect(Rect2i(19, 20, 2, 3), DARK_WOOD)
	return _done(img)


static func _radio() -> Image:
	var img := _new(18, 22)
	_box(img, Rect2i(1, 9, 16, 4), WOOD)                              # side table
	img.fill_rect(Rect2i(2, 13, 2, 8), DARK_WOOD)
	img.fill_rect(Rect2i(14, 13, 2, 8), DARK_WOOD)
	_box(img, Rect2i(3, 1, 12, 9), Color("b88a5a"))
	for y in range(3, 8, 2):
		img.fill_rect(Rect2i(5, y, 5, 1), Color("6a4a3a"))
	img.fill_rect(Rect2i(11, 3, 2, 2), Color("f0d79a"))
	return _done(img)


static func _counter() -> Image:
	var img := _new(76, 24)
	_box(img, Rect2i(1, 1, 74, 8), Color("b08a62"))
	img.fill_rect(Rect2i(1, 9, 74, 13), Color("7a5a44"))
	for x in range(6, 72, 12):
		img.fill_rect(Rect2i(x, 11, 8, 9), Color("6a4c3a"))
	_box(img, Rect2i(50, 0, 8, 4), Color("e0c060"))                   # a bell, or a ledger
	img.fill_rect(Rect2i(14, 2, 12, 5), PAPER)
	return _done(img)


static func _umbrellas(seed_n: int) -> Image:
	var img := _new(18, 28)
	var cols := [Color("c95a55"), Color("5a7fd6"), Color("ffc94d"), Color("6aa06a")]
	for i in 3:
		var c: Color = cols[(i + seed_n) % 4]
		var x := 3 + i * 5
		img.fill_rect(Rect2i(x, 4 + i % 2 * 2, 3, 14), c)
		img.fill_rect(Rect2i(x + 1, 1 + i % 2 * 2, 1, 4), OUT)
	_box(img, Rect2i(2, 16, 14, 11), Color("6c6874"))
	return _done(img)


static func _stool() -> Image:
	var img := _new(12, 12)
	_box(img, Rect2i(1, 1, 10, 4), WOOD)
	img.fill_rect(Rect2i(2, 5, 2, 6), DARK_WOOD)
	img.fill_rect(Rect2i(8, 5, 2, 6), DARK_WOOD)
	return _done(img)


static func _board() -> Image:
	var img := _new(64, 26)
	_box(img, Rect2i(1, 1, 62, 22), Color("8a6a4c"))
	img.fill_rect(Rect2i(3, 3, 58, 18), Color("3e5a4a"))
	var chalk := Color("e8eee0")
	# Jun's map: the harbour, a ferry line, the city, a big X.
	for x in range(7, 22):
		img.set_pixel(x, 15 + int(sin(x * 0.6) * 1.5), chalk)
	for x in range(24, 46, 3):
		img.fill_rect(Rect2i(x, 10, 2, 1), chalk)
	img.fill_rect(Rect2i(48, 7, 3, 8), chalk)
	img.fill_rect(Rect2i(52, 5, 3, 10), chalk)
	img.fill_rect(Rect2i(56, 9, 2, 6), chalk)
	for i in 5:
		img.set_pixel(38 + i, 13 + i, Color("f0a0a0"))
		img.set_pixel(42 - i, 13 + i, Color("f0a0a0"))
	img.fill_rect(Rect2i(8, 21, 48, 2), Color("6a5040"))
	img.fill_rect(Rect2i(14, 21, 4, 1), chalk)
	return _done(img)


static func _boot() -> Image:
	var img := _new(10, 10)
	img.fill_rect(Rect2i(2, 1, 5, 6), Color("c9443a"))
	img.fill_rect(Rect2i(2, 6, 7, 3), Color("c9443a"))
	img.fill_rect(Rect2i(3, 1, 2, 5), Color("e06a5a"))
	img.fill_rect(Rect2i(2, 8, 7, 1), Color("7a2a26"))
	img.set_pixel(7, 7, Color("eef0ea"))
	img.set_pixel(4, 3, Color("eef0ea"))
	return _done(img)


static func _sickbed() -> Image:
	var img := _new(30, 46)
	var metal := Color("a9b2b8")
	_box(img, Rect2i(1, 1, 28, 6), metal)                              # the rail at the head
	img.fill_rect(Rect2i(2, 6, 26, 36), Color("f4f2ea"))
	_box(img, Rect2i(6, 7, 18, 7), Color("ffffff"))                    # pillow
	# Someone asleep: dark hair on the pillow, a small shape under the blanket.
	img.fill_rect(Rect2i(11, 8, 8, 5), Color("4a3a34"))
	img.fill_rect(Rect2i(12, 12, 6, 2), Color("f2c8a8"))
	_box(img, Rect2i(2, 15, 26, 27), Color("8fb3c0"))
	img.fill_rect(Rect2i(2, 15, 26, 3), Color("e9eeee"))
	img.fill_rect(Rect2i(9, 19, 12, 14), Color("a3c3ce"))
	img.fill_rect(Rect2i(10, 20, 10, 1), Color("b8d3dc"))
	img.fill_rect(Rect2i(1, 42, 28, 3), metal.darkened(0.2))
	return _done(img)


static func _monitor() -> Image:
	var img := _new(14, 30)
	img.fill_rect(Rect2i(6, 12, 2, 15), Color("8a9298"))
	img.fill_rect(Rect2i(3, 27, 8, 2), Color("8a9298"))
	_box(img, Rect2i(1, 1, 12, 11), Color("5a646c"))
	img.fill_rect(Rect2i(2, 3, 10, 6), Color("1a2a24"))
	var g := Color("7ef0a0")
	for x in 10:
		var y := 6
		if x == 4:
			y = 4
		elif x == 5:
			y = 8
		img.set_pixel(2 + x, y, g)
	return _done(img)


static func _lilies() -> Image:
	var img := _new(14, 26)
	var E := PixelArt
	var bloom := E.draw_shapes([
		E.ellipse(Vector2(0.3, 0.45), Vector2(0.2, 0.18), Color("f6f6ee")),
		E.ellipse(Vector2(0.7, 0.4), Vector2(0.2, 0.18), Color("f6f6ee")),
		E.ellipse(Vector2(0.5, 0.25), Vector2(0.18, 0.16), Color("fbfaf4")),
		E.ellipse(Vector2(0.5, 0.7), Vector2(0.22, 0.2), Color("7faa6e")),
	], 14, false)
	img.blend_rect(bloom, Rect2i(0, 0, 14, 14), Vector2i(0, 0))
	img.set_pixel(4, 6, Color("f0c060"))
	img.set_pixel(9, 5, Color("f0c060"))
	_box(img, Rect2i(4, 13, 6, 11), Color("b9c9d6"))
	return _done(img)


static func _coatchair() -> Image:
	var img := _new(16, 24)
	_box(img, Rect2i(3, 1, 10, 7), WOOD)
	_box(img, Rect2i(3, 12, 10, 5), WOOD.lightened(0.05))
	img.fill_rect(Rect2i(3, 17, 2, 6), DARK_WOOD)
	img.fill_rect(Rect2i(11, 17, 2, 6), DARK_WOOD)
	var coat := Color("f2c53d")
	img.fill_rect(Rect2i(2, 2, 12, 13), coat)                        # a yellow raincoat over the back
	img.fill_rect(Rect2i(2, 2, 12, 2), coat.lightened(0.2))
	img.fill_rect(Rect2i(7, 4, 2, 10), coat.darkened(0.2))
	for y in range(5, 14, 3):
		img.set_pixel(5, y, Color("cfe3ea"))                          # still wet
		img.set_pixel(11, y + 1, Color("cfe3ea"))
	return _done(img)


static func _schooldesk() -> Image:
	var img := _new(22, 18)
	_box(img, Rect2i(1, 1, 20, 9), Color("b08a62"))
	img.fill_rect(Rect2i(2, 10, 18, 3), Color("7a5a44"))
	img.fill_rect(Rect2i(2, 13, 2, 4), Color("6a6e74"))
	img.fill_rect(Rect2i(18, 13, 2, 4), Color("6a6e74"))
	return _done(img)


static func _lens() -> Image:
	var img := _new(36, 44)
	var brass := Color("b8904a")
	_box(img, Rect2i(4, 30, 28, 12), brass.darkened(0.2))               # the pedestal
	_box(img, Rect2i(8, 26, 20, 6), brass)
	var E := PixelArt
	var glass := E.draw_shapes([
		E.ellipse(Vector2(0.5, 0.5), Vector2(0.42, 0.44), Color("ffe9a8")),
		E.ellipse(Vector2(0.5, 0.5), Vector2(0.26, 0.28), Color("fff7d6"), false),
	], 28)
	for y in range(5, 24, 4):
		for x in 28:
			var c := glass.get_pixel(x, y)
			if c.a > 0.5:
				glass.set_pixel(x, y, c.darkened(0.12))                 # the ridges of the lens
	img.blend_rect(glass, Rect2i(0, 0, 28, 28), Vector2i(4, 0))
	return _done(img)


## The teacher's desk: a stack of reports, an apple, a cup of chalk.
static func _teacherdesk() -> Image:
	var img := _new(36, 24)
	_box(img, Rect2i(1, 4, 34, 12), DARK_WOOD.lightened(0.1))
	img.fill_rect(Rect2i(2, 16, 3, 7), DARK_WOOD)
	img.fill_rect(Rect2i(31, 16, 3, 7), DARK_WOOD)
	for i in 4:
		img.fill_rect(Rect2i(6, 9 - i * 2, 11, 2), PAPER.darkened(0.04 * (i % 2)))   # the reports
	img.fill_rect(Rect2i(6, 3, 11, 1), Color("c95a55"))
	img.fill_rect(Rect2i(21, 6, 4, 4), Color("d9483e"))                              # an apple
	img.set_pixel(22, 6, Color("f08a7a"))
	img.set_pixel(23, 5, Color("6f9a62"))
	_box(img, Rect2i(28, 5, 4, 6), Color("8a9aa8"))                                  # chalk in a cup
	img.set_pixel(29, 4, Color("fdfbf0"))
	img.set_pixel(30, 3, Color("fdfbf0"))
	return _done(img)


## The keeper's desk: the log, open, and an oil lamp burned down low.
static func _logdesk() -> Image:
	var img := _new(32, 26)
	_box(img, Rect2i(1, 6, 30, 12), WOOD.darkened(0.15))
	img.fill_rect(Rect2i(2, 18, 3, 7), DARK_WOOD)
	img.fill_rect(Rect2i(27, 18, 3, 7), DARK_WOOD)
	img.fill_rect(Rect2i(5, 8, 16, 8), PAPER)                                        # the log, open
	img.fill_rect(Rect2i(12, 8, 2, 8), PAPER.darkened(0.15))
	for y in range(10, 15, 2):
		img.fill_rect(Rect2i(6, y, 5, 1), Color("8a8270"))
		img.fill_rect(Rect2i(15, y, 5, 1), Color("8a8270"))
	img.fill_rect(Rect2i(15, 14, 5, 1), Color("c9443a"))                             # the last line, in red
	_box(img, Rect2i(24, 6, 5, 6), Color("b8904a"))                                  # an oil lamp
	img.fill_rect(Rect2i(25, 2, 3, 4), Color("ffe9a8"))
	img.set_pixel(26, 1, Color("fff7d6"))
	return _done(img)
