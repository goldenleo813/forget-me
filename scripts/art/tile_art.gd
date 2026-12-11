class_name TileArt
extends RefCounted
## Ground tiles and props for the town, painted in code. Muted colours: the fog does the rest.

const T := 16
const OUT := Color("2a2230")

enum G { WATER, GRASS, COBBLE, WALK, DIRT, SAND, PLANK }


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


static func _speckle(img: Image, base: Color, dots: Array, rng: RandomNumberGenerator, amount: float) -> void:
	img.fill(base)
	for y in img.get_height():
		for x in img.get_width():
			if rng.randf() < amount:
				img.set_pixel(x, y, dots[rng.randi() % dots.size()])


# --- ground --------------------------------------------------------------------

static func ground_tile(kind: int, variant: int) -> Image:
	var rng := _rng(kind * 1000 + variant * 17 + 3)
	var img := Image.create(T, T, false, Image.FORMAT_RGBA8)
	match kind:
		G.GRASS:
			_speckle(img, Color("566f4d"), [Color("4c6446"), Color("5f7a54"), Color("516a49")], rng, 0.4)
			for i in 2 + variant % 2:
				var x := rng.randi_range(1, 12)
				var y := rng.randi_range(3, 14)
				var c := Color("6f8a60")
				img.set_pixel(x, y, c)
				img.set_pixel(x + 1, y - 1, c)
				img.set_pixel(x + 2, y, c)
				img.set_pixel(x + 1, y, Color("4c6446"))
			if variant == 3:
				img.set_pixel(7, 7, Color("e9e4f2"))
				img.set_pixel(8, 6, Color("e9e4f2"))
				img.set_pixel(9, 7, Color("e9e4f2"))
				img.set_pixel(8, 8, Color("e9e4f2"))
				img.set_pixel(8, 7, Color("f2cf6a"))
		G.COBBLE:
			img.fill(Color("3f3c46"))
			var rows := [[0, 5, [6, 5, 5], 0], [5, 5, [4, 6, 6], 3], [10, 6, [5, 5, 6], 1]]
			for row: Array in rows:
				var x: int = row[3]
				for w: int in row[2]:
					var base := Color("6c6874").darkened(rng.randf_range(-0.06, 0.12))
					for yy in range(row[0] + 1, row[0] + row[1]):
						for xx in range(x + 1, x + w):
							var c := base
							if yy == row[0] + 1:
								c = base.lightened(0.15)
							elif yy == row[0] + row[1] - 1:
								c = base.darkened(0.18)
							img.set_pixel(xx % T, yy, c)
					x += w
		G.WALK:
			_speckle(img, Color("8b8791"), [Color("827e88"), Color("938f99")], rng, 0.3)
			for i in T:
				img.set_pixel(i, 0, Color("6e6a75"))
				img.set_pixel(0, i, Color("6e6a75"))
				img.set_pixel(i, 1, Color("9b97a1"))
		G.DIRT:
			_speckle(img, Color("7b6a55"), [Color("6f5f4c"), Color("86745d"), Color("655645")], rng, 0.35)
			if variant == 2:
				img.set_pixel(5, 9, Color("9a9590"))
				img.set_pixel(6, 9, Color("8a8580"))
		G.SAND:
			_speckle(img, Color("b5a585"), [Color("aa9a7b"), Color("c0b192"), Color("a39374")], rng, 0.3)
			if variant == 1:
				img.set_pixel(10, 5, Color("efe6da"))
				img.set_pixel(11, 5, Color("e2c6bf"))
		G.PLANK:
			for y in T:
				var board := y / 4
				var base := Color("7a5e45").darkened([0.0, 0.08, -0.04, 0.05][(board + variant) % 4])
				for x in T:
					var c := base
					if y % 4 == 3:
						c = Color("3a2a26")
					elif y % 4 == 0:
						c = base.lightened(0.1)
					elif rng.randf() < 0.08:
						c = base.darkened(0.1)
					img.set_pixel(x, y, c)
				if y % 4 == 1:
					img.set_pixel(2, y, Color("4a3a36"))
					img.set_pixel(13, y, Color("4a3a36"))
	return img


# --- props (origin is the bottom centre: the place it stands) -----------------

static func house(w: int, h: int, roof: Color, wall: Color, shop := false, seed_n := 0) -> Image:
	var rng := _rng(seed_n + 99)
	var img := Image.create(w + 2, h + 2, false, Image.FORMAT_RGBA8)
	var o := Vector2i(1, 1)
	var roof_h := int(h * 0.56)
	# Wall with siding.
	img.fill_rect(Rect2i(o + Vector2i(3, roof_h - 2), Vector2i(w - 6, h - roof_h + 2)), wall)
	for y in range(roof_h + 3, h - 2, 4):
		img.fill_rect(Rect2i(o + Vector2i(3, y), Vector2i(w - 6, 1)), wall.darkened(0.07))
	img.fill_rect(Rect2i(o + Vector2i(3, h - 3), Vector2i(w - 6, 3)), wall.darkened(0.3))
	# Roof: shingle rows, a lit ridge, a dark eave and its shadow on the wall.
	for y in roof_h:
		var c := roof
		if y < 3:
			c = roof.lightened(0.18)
		img.fill_rect(Rect2i(o + Vector2i(0, y), Vector2i(w, 1)), c)
		if y % 4 == 3:
			img.fill_rect(Rect2i(o + Vector2i(0, y), Vector2i(w, 1)), roof.darkened(0.22))
		elif y >= 3:
			var off := (y / 4) % 2 * 3
			for x in range(off, w, 6):
				img.set_pixel(o.x + x, o.y + y, roof.darkened(0.14))
	img.fill_rect(Rect2i(o + Vector2i(0, roof_h - 2), Vector2i(w, 2)), roof.darkened(0.35))
	img.fill_rect(Rect2i(o + Vector2i(3, roof_h), Vector2i(w - 6, 2)), wall.darkened(0.35))
	# Chimney.
	var cx := rng.randi_range(6, w - 14)
	img.fill_rect(Rect2i(o + Vector2i(cx, 2), Vector2i(7, 10)), Color("6a5450"))
	img.fill_rect(Rect2i(o + Vector2i(cx - 1, 1), Vector2i(9, 3)), Color("574340"))
	# Door.
	var door := Rect2i(o + Vector2i(w / 2 - 6, h - 17), Vector2i(12, 15))
	img.fill_rect(door.grow(1), OUT)
	img.fill_rect(door, Color("5a3d33"))
	img.fill_rect(Rect2i(door.position + Vector2i(2, 2), Vector2i(8, 5)), Color("6c4a3e"))
	img.fill_rect(Rect2i(door.position + Vector2i(2, 8), Vector2i(8, 5)), Color("6c4a3e"))
	img.set_pixel(door.position.x + 9, door.position.y + 8, Color("e8c060"))
	# Two lit windows.
	for wx: int in [8, w - 20]:
		var r := Rect2i(o + Vector2i(wx, roof_h + 5), Vector2i(12, 10))
		img.fill_rect(r.grow(1), OUT)
		img.fill_rect(r, Color("ffd98a"))
		img.fill_rect(Rect2i(r.position, Vector2i(12, 3)), Color("fff1c4"))
		img.fill_rect(Rect2i(r.position + Vector2i(5, 0), Vector2i(2, 10)), Color("5a3d33"))
		img.fill_rect(Rect2i(r.position + Vector2i(0, 4), Vector2i(12, 2)), Color("5a3d33"))
		img.fill_rect(Rect2i(r.position + Vector2i(-2, 10), Vector2i(16, 2)), wall.darkened(0.3))
	if shop:
		# A striped awning over the door and a blank sign: whatever it sold, you've forgotten.
		var aw := Rect2i(o + Vector2i(w / 2 - 14, h - 22), Vector2i(28, 5))
		for x in aw.size.x:
			var c := Color("c95a55") if (x / 4) % 2 == 0 else Color("efe6d6")
			img.fill_rect(Rect2i(aw.position + Vector2i(x, 0), Vector2i(1, 5)), c)
			if x % 4 == 2:
				img.set_pixel(aw.position.x + x, aw.position.y + 5, c.darkened(0.2))
		img.fill_rect(Rect2i(o + Vector2i(w / 2 - 12, roof_h - 9), Vector2i(24, 8)), Color("3d3038"))
		img.fill_rect(Rect2i(o + Vector2i(w / 2 - 10, roof_h - 7), Vector2i(20, 4)), Color("6a5a62"))
	PixelArt._outline(img)
	return img


static func lamp() -> Image:
	var img := Image.create(12, 44, false, Image.FORMAT_RGBA8)
	var iron := Color("3a3540")
	img.fill_rect(Rect2i(5, 10, 2, 32), iron)
	img.fill_rect(Rect2i(6, 10, 1, 32), Color("54505c"))
	img.fill_rect(Rect2i(3, 40, 6, 3), iron)
	img.fill_rect(Rect2i(2, 3, 8, 8), iron)
	img.fill_rect(Rect2i(3, 4, 6, 6), Color("ffe6a0"))
	img.fill_rect(Rect2i(3, 4, 2, 2), Color("fffbe6"))
	img.fill_rect(Rect2i(1, 2, 10, 2), iron)
	img.fill_rect(Rect2i(4, 0, 4, 2), iron)
	PixelArt._outline(img)
	return img


static func tree(seed_n: int) -> Image:
	var rng := _rng(seed_n)
	var leaf := Color("3e5a48").darkened(rng.randf_range(-0.05, 0.1))
	var E := PixelArt
	var canopy := E.draw_shapes([
		E.ellipse(Vector2(0.32, 0.55), Vector2(0.26, 0.24), leaf),
		E.ellipse(Vector2(0.68, 0.55), Vector2(0.26, 0.24), leaf),
		E.ellipse(Vector2(0.5, 0.36), Vector2(0.3, 0.28), leaf),
	], 36, false)
	var img := Image.create(38, 48, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(16, 26, 6, 20), Color("5a4438"))
	img.fill_rect(Rect2i(16, 26, 2, 20), Color("6c5446"))
	img.fill_rect(Rect2i(13, 44, 12, 2), Color("4a3830"))
	img.blend_rect(canopy, Rect2i(0, 0, 36, 36), Vector2i(1, 0))
	PixelArt._outline(img)
	return img


static func crate() -> Image:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var wood := Color("8a6a4c")
	img.fill_rect(Rect2i(1, 1, 14, 14), wood)
	img.fill_rect(Rect2i(1, 1, 14, 2), wood.lightened(0.15))
	img.fill_rect(Rect2i(1, 13, 14, 2), wood.darkened(0.25))
	for i in 12:
		img.set_pixel(2 + i, 2 + i, wood.darkened(0.3))
	img.fill_rect(Rect2i(1, 7, 14, 1), wood.darkened(0.2))
	PixelArt._outline(img)
	return img


static func barrel() -> Image:
	var img := Image.create(14, 16, false, Image.FORMAT_RGBA8)
	var wood := Color("6f5240")
	img.fill_rect(Rect2i(2, 1, 10, 14), wood)
	img.fill_rect(Rect2i(1, 3, 12, 10), wood)
	img.fill_rect(Rect2i(3, 1, 2, 14), wood.lightened(0.15))
	img.fill_rect(Rect2i(1, 4, 12, 1), Color("4a4650"))
	img.fill_rect(Rect2i(1, 11, 12, 1), Color("4a4650"))
	img.fill_rect(Rect2i(2, 1, 10, 2), wood.darkened(0.3))
	PixelArt._outline(img)
	return img


static func bollard() -> Image:
	var img := Image.create(8, 10, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(1, 2, 6, 8), Color("5a4438"))
	img.fill_rect(Rect2i(1, 2, 2, 8), Color("6c5446"))
	img.fill_rect(Rect2i(1, 1, 6, 2), Color("7a6050"))
	PixelArt._outline(img)
	return img


static func bench() -> Image:
	var img := Image.create(28, 16, false, Image.FORMAT_RGBA8)
	var wood := Color("7a5a44")
	img.fill_rect(Rect2i(1, 2, 26, 3), wood)
	img.fill_rect(Rect2i(1, 7, 26, 3), wood.lightened(0.08))
	img.fill_rect(Rect2i(3, 10, 2, 5), Color("3a3540"))
	img.fill_rect(Rect2i(23, 10, 2, 5), Color("3a3540"))
	PixelArt._outline(img)
	return img


static func mailbox() -> Image:
	var img := Image.create(10, 20, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(4, 8, 2, 11), Color("5a4438"))
	img.fill_rect(Rect2i(1, 1, 8, 8), Color("b85450"))
	img.fill_rect(Rect2i(1, 1, 8, 2), Color("d0706a"))
	img.fill_rect(Rect2i(8, 2, 1, 3), Color("f0d060"))
	PixelArt._outline(img)
	return img


static func fence(n: int) -> Image:
	var w := n * 8 + 2
	var img := Image.create(w + 2, 14, false, Image.FORMAT_RGBA8)
	var wood := Color("9a8a78")
	img.fill_rect(Rect2i(1, 4, w, 2), wood.darkened(0.1))
	img.fill_rect(Rect2i(1, 9, w, 2), wood.darkened(0.1))
	for i in n + 1:
		img.fill_rect(Rect2i(1 + i * 8, 1, 2, 12), wood)
		img.set_pixel(1 + i * 8, 1, wood.lightened(0.2))
	PixelArt._outline(img)
	return img


static func boat() -> Image:
	var img := Image.create(40, 18, false, Image.FORMAT_RGBA8)
	for y in 10:
		var inset := y / 2
		img.fill_rect(Rect2i(2 + inset, 6 + y, 36 - inset * 2, 1), Color("8a5a48") if y > 2 else Color("e8e0d0"))
	img.fill_rect(Rect2i(6, 7, 28, 4), Color("5a4438"))
	img.fill_rect(Rect2i(19, 0, 2, 8), Color("5a4438"))
	PixelArt._outline(img)
	return img


static func lighthouse() -> Image:
	var w := 40
	var h := 112
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(26, h - 4):
		var t := float(y - 26) / float(h - 30)
		var half := int(lerpf(8.0, 15.0, t))
		var band := ((y - 26) / 14) % 2 == 1
		var c := Color("c95a55") if band else Color("efe8dc")
		img.fill_rect(Rect2i(w / 2 - half, y, half * 2, 1), c)
		img.fill_rect(Rect2i(w / 2 + half - 4, y, 4, 1), c.darkened(0.2))
		img.fill_rect(Rect2i(w / 2 - half, y, 2, 1), c.lightened(0.2))
	img.fill_rect(Rect2i(4, h - 6, w - 8, 6), Color("6c6874"))
	img.fill_rect(Rect2i(w / 2 - 4, h - 20, 8, 14), Color("4a3a36"))
	# The lamp room at the top.
	img.fill_rect(Rect2i(w / 2 - 11, 22, 22, 5), Color("3a3540"))
	img.fill_rect(Rect2i(w / 2 - 7, 9, 14, 13), Color("3a3540"))
	img.fill_rect(Rect2i(w / 2 - 5, 11, 10, 10), Color("fff1b8"))
	img.fill_rect(Rect2i(w / 2 - 5, 11, 3, 3), Color("ffffff"))
	img.fill_rect(Rect2i(w / 2 - 9, 5, 18, 4), Color("c95a55"))
	img.fill_rect(Rect2i(w / 2 - 3, 1, 6, 4), Color("c95a55"))
	PixelArt._outline(img)
	return img


static func shadow(w: int, h: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var c := Vector2(w, h) / 2.0
	for y in h:
		for x in w:
			var d := (Vector2(x + 0.5, y + 0.5) - c) / c
			if d.length_squared() <= 1.0:
				img.set_pixel(x, y, Color(0.08, 0.06, 0.12, 0.35))
	return PixelArt.tex(img)
