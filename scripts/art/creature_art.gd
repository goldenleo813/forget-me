class_name CreatureArt
extends RefCounted
## What each memory looks like, painted pixel by pixel on a 32x32 canvas: cute at first glance, and a
## little wrong when you look again, because each one is something that happened to Wren.
## Shapes get rim shading (dark on the lower right, lit on the upper left) and an outline; faces are
## placed by hand.

const N := 32
const INK := Color("2a2230")
const WHITE := Color("fffdf2")
const CHEEK := Color("f59a9a")

static var _cache := {}


## The memory at roughly `size` pixels: 64 for fights and the album, 32 in town, 16 for icons.
static func texture(id: StringName, size: int) -> ImageTexture:
	var key := "%s_%d" % [id, size]
	if not _cache.has(key):
		var img := paint(id)
		if size >= 40:
			img.resize(N * 2, N * 2, Image.INTERPOLATE_NEAREST)
		elif size < 24:
			img.resize(16, 16, Image.INTERPOLATE_BILINEAR)
		_cache[key] = PixelArt.tex(img)
	return _cache[key]


static func paint(id: StringName) -> Image:
	var c := Canvas.new()
	match id:
		&"paperboat": _paperboat(c)
		&"kitecat": _kitecat(c)
		&"drizzlet": _drizzlet(c)
		&"lanternheart": _lanternheart(c)
		&"slamjaw": _slamjaw(c)
		&"hushmoth": _hushmoth(c)
		&"shellshy": _shellshy(c)
		&"chalkwing": _chalkwing(c)
		&"lilybell": _lilybell(c)
		&"undertow": _undertow(c)
		_: c.ell(16, 20, 8, 8, Color.GRAY)
	return c.finish()


# --- the memories ---------------------------------------------------------------

static func _paperboat(c: Canvas) -> void:
	var paper := Color("f1efe4")
	c.poly([Vector2(16, 4), Vector2(24, 18), Vector2(8, 18)], Color("fbfaf3"))       # the sail
	c.line(16, 5, 16, 17, Color("d6d3c4"))
	c.poly([Vector2(2, 18), Vector2(30, 18), Vector2(25, 27), Vector2(7, 27)], paper) # the hull
	c.line(8, 26, 24, 26, Color("b8d0e0"))                                            # soaked through at the waterline
	# W, in crayon, on the sail.
	for p: Vector2i in [Vector2i(11, 13), Vector2i(12, 14), Vector2i(13, 13), Vector2i(14, 14), Vector2i(15, 13)]:
		c.px(p.x, p.y, Color("5a7fd6"))
	c.eye(11, 21)
	c.eye(19, 21)
	c.px(11, 24, Color("5a7fd6"))                                                     # the crayon runs, like a tear
	c.px(11, 25, Color("5a7fd6"))
	c.px(12, 26, Color("7a9ae0"))
	c.px(15, 24, INK)
	c.px(16, 25, INK)
	c.px(17, 24, INK)
	c.px(9, 23, CHEEK)
	c.px(22, 23, CHEEK)
	c.px(6, 29, Color("9cc4ff"))
	c.px(26, 30, Color("9cc4ff"))


static func _kitecat(c: Canvas) -> void:
	var fur := Color("ffc94d")
	c.poly([Vector2(9, 9), Vector2(11, 2), Vector2(15, 7)], fur)                     # ears
	c.poly([Vector2(17, 7), Vector2(21, 2), Vector2(23, 9)], fur)
	c.px(11, 5, Color("ff9fa0"))
	c.px(21, 5, Color("ff9fa0"))
	c.poly([Vector2(16, 5), Vector2(27, 15), Vector2(16, 26), Vector2(5, 15)], fur)  # a kite for a body
	c.line(16, 7, 16, 24, Color("e8ac38"))
	c.line(7, 15, 25, 15, Color("e8ac38"))
	for p: Vector2i in [Vector2i(9, 14), Vector2i(10, 13), Vector2i(11, 12), Vector2i(12, 13), Vector2i(13, 14), Vector2i(18, 14), Vector2i(19, 13), Vector2i(20, 12), Vector2i(21, 13), Vector2i(22, 14)]:
		c.px(p.x, p.y, INK)                                                           # happy eyes, shut tight
	c.px(9, 16, CHEEK)
	c.px(22, 16, CHEEK)
	c.px(15, 17, INK)
	c.px(16, 18, INK)
	c.px(17, 17, INK)
	# The tail, with its bows, and the string that's been cut.
	c.line(16, 26, 18, 29, Color("fdfbf0"))
	c.line(18, 29, 22, 31, Color("fdfbf0"))
	c.rect(17, 28, 2, 2, Color("ff7a6b"), false)
	c.rect(21, 30, 2, 2, Color("6bc2ff"), false)
	c.line(27, 15, 29, 19, Color("e8e2d2"))
	c.px(30, 20, Color("e8e2d2"))
	c.px(29, 21, Color("c8c2b2"))


static func _drizzlet(c: Canvas) -> void:
	var body := Color("6f9cf0")
	c.poly([Vector2(16, 11), Vector2(10, 21), Vector2(22, 21)], body)
	c.ell(16, 22, 7, 6, body)
	c.rect(12, 28, 3, 3, Color("c9443a"), false)                                    # little red boots
	c.rect(18, 28, 3, 3, Color("c9443a"), false)
	var cloth := Color("3d4f7a")
	c.poly([Vector2(2, 13), Vector2(16, 3), Vector2(30, 13)], cloth)                 # an umbrella far too big for it
	for x in range(3, 30, 4):
		c.px(x, 13, cloth.darkened(0.3))
	c.px(12, 8, Color("8aa0c8"))                                                      # with holes in it
	c.px(21, 10, Color("8aa0c8"))
	c.eye(13, 19, 3)
	c.eye(18, 19, 3)
	for p: Vector2i in [Vector2i(13, 23), Vector2i(13, 24), Vector2i(19, 23)]:
		c.px(p.x, p.y, Color("cfe6ff"))                                               # tears
	c.px(15, 25, INK)
	c.px(16, 24, INK)
	c.px(17, 25, INK)
	# It's raining under the umbrella too.
	for p: Vector2i in [Vector2i(6, 16), Vector2i(6, 17), Vector2i(26, 18), Vector2i(26, 19), Vector2i(9, 0), Vector2i(9, 1), Vector2i(24, 0)]:
		c.px(p.x, p.y, Color("9cc4ff"))


static func _lanternheart(c: Canvas) -> void:
	var coat := Color("f48aa0")
	var antler := Color("b98a66")
	c.line(12, 8, 10, 2, antler)
	c.line(10, 4, 7, 3, antler)
	c.line(20, 8, 22, 2, antler)
	c.line(22, 4, 25, 3, antler)
	c.rect(10, 25, 3, 6, coat.darkened(0.15), false)                               # legs
	c.rect(19, 25, 3, 6, coat.darkened(0.15), false)
	c.rect(10, 30, 3, 1, INK, false)
	c.rect(19, 30, 3, 1, INK, false)
	c.ell(16, 21, 8, 6, coat)
	for p: Vector2i in [Vector2i(10, 19), Vector2i(12, 23), Vector2i(21, 19), Vector2i(22, 22), Vector2i(19, 24)]:
		c.px(p.x, p.y, Color("ffe0e6"))                                               # fawn spots
	c.ell(8, 10, 3, 2, coat)                                                          # ears
	c.ell(24, 10, 3, 2, coat)
	c.ell(16, 12, 6, 5, coat)
	c.ell(16, 15, 2, 1.4, Color("ffc8d0"), false)
	c.px(16, 14, INK)
	c.rect(14, 18, 5, 6, Color("8a6a3a"), false)                                    # the lantern in its chest
	c.rect(15, 19, 3, 4, Color("ffe066"), false)
	c.rect(16, 20, 1, 2, WHITE, false)
	for p: Vector2i in [Vector2i(13, 20), Vector2i(19, 20), Vector2i(16, 17), Vector2i(12, 21), Vector2i(20, 21)]:
		c.px(p.x, p.y, Color("fff4c0"))                                               # and its light
	c.eye(12, 10)
	c.rect(19, 10, 2, 3, Color("ffe066"), false)                                    # one eye is a lighthouse lamp
	c.px(19, 10, WHITE)
	c.px(10, 14, CHEEK)
	c.px(22, 14, CHEEK)


static func _slamjaw(c: Canvas) -> void:
	var red := Color("ef5f4f")
	c.rect(10, 27, 4, 4, Color("8a3a30"), false)                                    # stubby feet
	c.rect(18, 27, 4, 4, Color("8a3a30"), false)
	c.rect(5, 11, 4, 3, Color("9aa0a8"), false)                                     # hinges for arms
	c.rect(5, 21, 4, 3, Color("9aa0a8"), false)
	c.rect(8, 4, 16, 24, red)                                                       # a door, slammed
	c.line(8, 4, 23, 4, red.lightened(0.2))
	c.rect(10, 6, 12, 8, Color("c9dce6"), false)                                    # its window, cracked
	c.line(10, 6, 21, 6, Color("e8f2f6"))
	for p: Vector2i in [Vector2i(16, 6), Vector2i(15, 7), Vector2i(16, 8), Vector2i(17, 9), Vector2i(16, 10), Vector2i(15, 11), Vector2i(16, 12), Vector2i(16, 13)]:
		c.px(p.x, p.y, Color("7a8a96"))
	# Angry eyes behind the glass.
	for p: Vector2i in [Vector2i(11, 8), Vector2i(12, 9), Vector2i(13, 9), Vector2i(20, 8), Vector2i(19, 9), Vector2i(18, 9)]:
		c.px(p.x, p.y, INK)
	c.rect(12, 10, 2, 2, INK, false)
	c.rect(18, 10, 2, 2, INK, false)
	c.rect(10, 17, 12, 5, Color("3a1a22"), false)                                   # the mouth where the door meets the frame
	for x in range(10, 22, 3):
		c.px(x, 17, WHITE)
		c.px(x + 1, 17, WHITE)
		c.px(x + 1, 18, WHITE)
		c.px(x + 1, 21, WHITE)
		c.px(x + 2, 21, WHITE)
	c.rect(19, 23, 2, 2, Color("e0c060"), false)                                    # the doorknob


static func _hushmoth(c: Canvas) -> void:
	var wing := Color("8b72c4")
	c.line(14, 9, 11, 2, Color("4a3c66"))
	c.line(18, 9, 21, 2, Color("4a3c66"))
	c.px(11, 1, Color("cdbcff"))
	c.px(21, 1, Color("cdbcff"))
	c.ell(8, 15, 7, 10, wing)                                                         # ears, grown into wings
	c.ell(24, 15, 7, 10, wing)
	c.ell(8, 16, 4, 6, Color("e7a8c9"), false)
	c.ell(24, 16, 4, 6, Color("e7a8c9"), false)
	for x: int in [7, 24]:                                                            # and on the wings, eyes, watching
		c.rect(x - 1, 18, 3, 3, WHITE, false)
		c.px(x, 19, INK)
	c.ell(16, 19, 6, 9, Color("9c88d4"))
	c.ell(16, 11, 5, 2, Color("d8ccf4"), false)                                     # a fuzzy collar
	for x: int in [12, 18]:                                                           # wide, frightened eyes
		c.rect(x, 14, 3, 4, WHITE, false)
		c.rect(x + 1, 15, 2, 2, INK, false)
	c.px(11, 19, CHEEK)
	c.px(21, 19, CHEEK)
	c.rect(14, 21, 4, 1, INK, false)
	c.line(16, 19, 16, 23, Color("f4e0fa"))                                         # a finger to its lips: shh


static func _shellshy(c: Canvas) -> void:
	var skin := Color("f08fb0")
	c.ell(13, 27, 11, 3, skin)                                                        # its foot
	c.line(6, 21, 4, 15, skin.darkened(0.1))                                         # one eye on a stalk, looking away
	c.rect(2, 13, 3, 3, skin, false)
	c.px(2, 14, INK)
	c.px(3, 14, INK)
	c.ell(7, 23, 4, 4, skin)                                                          # a head, barely out
	c.px(5, 23, CHEEK)
	c.px(6, 23, CHEEK)
	c.px(5, 25, INK)
	# The shell, striped like a stage curtain.
	c.ell(19, 17, 10, 10, Color("e8c9a8"))
	c.stripes(4, 2, Color("c95a6a"))
	c.px(19, 17, Color("e0b060"))                                                     # a gold tassel at the heart of it
	c.px(18, 17, Color("e0b060"))
	c.px(9, 21, INK)                                                                  # the other eye, peeking out
	c.px(9, 20, WHITE)


static func _chalkwing(c: Canvas) -> void:
	var chalk := Color("fff3c4")
	c.line(13, 25, 13, 30, Color("e8e2cc"))                                          # chalk-stick legs
	c.line(19, 25, 19, 30, Color("e8e2cc"))
	c.poly([Vector2(10, 18), Vector2(1, 10), Vector2(6, 22)], Color("ffd96a"))       # scribbled wings
	c.poly([Vector2(22, 18), Vector2(31, 10), Vector2(26, 22)], Color("ffd96a"))
	c.ell(16, 19, 8, 7, chalk)
	c.rect(15, 5, 3, 7, WHITE)                                                       # a stick of chalk for a crest
	c.eye(12, 16)
	c.eye(19, 16)
	c.poly([Vector2(15, 20), Vector2(18, 20), Vector2(16, 22)], Color("f0a050"), false)
	c.line(11, 24, 14, 23, Color("5a7fd6"))                                         # Jun's map on its belly
	c.line(15, 23, 18, 24, Color("5a7fd6"))
	c.px(20, 23, Color("ef5f4f"))
	c.px(21, 24, Color("ef5f4f"))
	c.px(21, 23, Color("ef5f4f"))
	c.px(20, 24, Color("ef5f4f"))
	c.smudge(22, 0, 10, 32)                                                          # and half of it wiped away


static func _lilybell(c: Canvas) -> void:
	var stem := Color("6f9a62")
	c.line(16, 20, 16, 31, stem)
	c.ell(11, 27, 4, 2, Color("7faa6e"))                                              # leaves like little hands
	c.ell(21, 25, 4, 2, Color("7faa6e"))
	c.rect(14, 23, 5, 2, WHITE, false)                                              # a hospital bracelet
	c.px(17, 23, Color("5a7fd6"))
	c.line(16, 1, 16, 4, stem)                                                       # hanging its head
	c.ell(16, 12, 10, 9, Color("eef2ff"))
	c.rect(5, 16, 22, 6, Color(0, 0, 0, 0), false)                                  # cut the bottom off: a bell
	for x in range(6, 27, 4):
		c.rect(x, 16, 3, 2, Color("eef2ff"), false)                                  # scalloped rim
		c.px(x + 1, 18, Color("eef2ff"))
	c.rect(8, 15, 17, 1, Color("b9c9f2"), false)
	for p: Vector2i in [Vector2i(12, 13), Vector2i(13, 14), Vector2i(14, 13), Vector2i(18, 13), Vector2i(19, 14), Vector2i(20, 13)]:
		c.px(p.x, p.y, INK)                                                           # asleep
	c.px(16, 16, INK)
	c.px(11, 15, CHEEK)
	c.px(21, 15, CHEEK)
	for x: int in [13, 19]:
		c.px(x, 21, Color("f0c060"))
		c.px(x, 22, Color("f0c060"))
	c.rect(25, 27, 2, 1, Color("eef2ff"), false)                                    # a petal, falling


static func _undertow(c: Canvas) -> void:
	var deep := Color("1e2f4a")
	c.poly([Vector2(1, 31), Vector2(3, 18), Vector2(9, 8), Vector2(18, 3), Vector2(27, 5), Vector2(31, 12),
		Vector2(26, 10), Vector2(21, 12), Vector2(19, 19), Vector2(23, 26), Vector2(31, 31)], deep)
	c.line(9, 8, 18, 3, Color("cfe3ea"))                                            # the crest, foaming
	c.line(18, 3, 27, 5, Color("cfe3ea"))
	c.line(27, 5, 30, 11, Color("cfe3ea"))
	for p: Vector2i in [Vector2i(26, 11), Vector2i(24, 12), Vector2i(22, 13)]:
		c.px(p.x, p.y, Color("cfe3ea"))
	c.rect(23, 13, 3, 4, Color("c9443a"), false)                                    # a red boot, caught in the curl
	c.rect(23, 16, 4, 1, Color("c9443a"), false)
	for p: Vector2i in [Vector2i(5, 20), Vector2i(11, 13), Vector2i(9, 25), Vector2i(15, 20)]:
		c.rect(p.x, p.y, 4, 2, Color("e9f6ff"), false)                              # so many eyes, all on you
		c.px(p.x + 1, p.y - 1, Color("c9dce6"))
		c.px(p.x + 2, p.y - 1, Color("c9dce6"))
		c.rect(p.x + 1, p.y, 2, 2, Color("c9443a").darkened(0.5), false)
		c.px(p.x + 2, p.y, INK)
	c.line(2, 30, 30, 30, Color("8fb3c0"))


# --- the canvas -------------------------------------------------------------------

class Canvas:
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var _last := PackedByteArray()

	func _mask() -> PackedByteArray:
		var m := PackedByteArray()
		m.resize(N * N)
		return m

	func _fill(m: PackedByteArray, col: Color, shade: bool) -> void:
		_last = m
		for y in N:
			for x in N:
				if m[y * N + x] == 0:
					continue
				var k := col
				if shade:
					if not _in(m, x + 1, y + 2) or not _in(m, x + 2, y + 1):
						k = col.darkened(0.22)
					elif not _in(m, x - 1, y - 2) or not _in(m, x - 2, y - 1):
						k = col.lightened(0.22)
				img.set_pixel(x, y, k)

	func _in(m: PackedByteArray, x: int, y: int) -> bool:
		return x >= 0 and y >= 0 and x < N and y < N and m[y * N + x] != 0

	func ell(cx: float, cy: float, rx: float, ry: float, col: Color, shade := true) -> void:
		var m := _mask()
		for y in N:
			for x in N:
				var d := Vector2((x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry)
				if d.length_squared() <= 1.0:
					m[y * N + x] = 1
		_fill(m, col, shade)
		if shade and rx >= 4 and ry >= 4:                                         # a glint, up and to the left
			px(int(cx - rx * 0.45), int(cy - ry * 0.55), col.lightened(0.5))

	func poly(pts: Array, col: Color, shade := true) -> void:
		var m := _mask()
		var packed := PackedVector2Array(pts)
		for y in N:
			for x in N:
				if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), packed):
					m[y * N + x] = 1
		_fill(m, col, shade)

	func rect(x0: int, y0: int, w: int, h: int, col: Color, shade := true) -> void:
		var m := _mask()
		for y in range(maxi(y0, 0), mini(y0 + h, N)):
			for x in range(maxi(x0, 0), mini(x0 + w, N)):
				m[y * N + x] = 1
		_fill(m, col, shade)

	func line(x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
		var steps := maxi(absi(x1 - x0), absi(y1 - y0))
		for i in steps + 1:
			var t := float(i) / maxf(steps, 1)
			px(roundi(lerpf(x0, x1, t)), roundi(lerpf(y0, y1, t)), col)

	func px(x: int, y: int, col: Color) -> void:
		if x >= 0 and y >= 0 and x < N and y < N:
			img.set_pixel(x, y, col)

	## A cute eye: dark, `h` pixels tall, with a glint.
	func eye(x: int, y: int, h := 3) -> void:
		for i in h:
			px(x, y + i, INK)
			px(x + 1, y + i, INK)
		px(x, y, WHITE)

	## Vertical stripes across the last shape, keeping its shading.
	func stripes(every: int, wide: int, col: Color) -> void:
		for y in N:
			for x in N:
				if _last[y * N + x] != 0 and x % every < wide:
					var k := col
					if not _in(_last, x + 1, y + 2) or not _in(_last, x + 2, y + 1):
						k = col.darkened(0.22)
					elif not _in(_last, x - 1, y - 2):
						k = col.lightened(0.2)
					img.set_pixel(x, y, k)

	## Rub part of it out, like a blackboard half wiped.
	func smudge(x0: int, y0: int, w: int, h: int) -> void:
		for y in range(y0, mini(y0 + h, N)):
			for x in range(x0, mini(x0 + w, N)):
				var c := img.get_pixel(x, y)
				if c.a == 0.0:
					continue
				var fade := float(x - x0) / w
				if (x + y * 3) % 4 < int(fade * 5.0):
					img.set_pixel(x, y, Color(0, 0, 0, 0))
				else:
					img.set_pixel(x, y, Color(c.r, c.g, c.b, 1.0 - fade * 0.45))

	func finish() -> Image:
		PixelArt._outline(img)
		return img
