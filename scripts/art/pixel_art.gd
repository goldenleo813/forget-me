class_name PixelArt
extends RefCounted
## Draws pixel art in code: hand-placed sprites from text rows, and shaded, outlined shapes.

const OUTLINE := Color("2a2230")


## A sprite from rows of characters; each character is a key into the palette ('.' is empty).
static func from_rows(rows: Array, palette: Dictionary, w := 0, h := 0) -> Image:
	var rw := 0
	for r: String in rows:
		rw = maxi(rw, r.length())
	w = maxi(w, rw)
	h = maxi(h, rows.size())
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var ox := (w - rw) / 2
	var oy := h - rows.size()
	for y in rows.size():
		var r: String = rows[y]
		for x in r.length():
			var ch := r[x]
			if palette.has(ch):
				img.set_pixel(ox + x, oy + y, palette[ch])
	return img


static func tex(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)


static func flip(img: Image) -> Image:
	var c := img.duplicate() as Image
	c.flip_x()
	return c


# --- shapes --------------------------------------------------------------------
# A shape is a Dictionary: { kind, color, shade (bool), ... } in normalised 0..1 canvas coordinates.
#   ellipse: c (Vector2), r (Vector2)        tri: a, b, c (Vector2)
#   line: a, b, w (thickness)                 rect: p (top-left), s (size)
# Shapes are painted in order; shaded shapes get a darker lower-right and a lit upper-left.

static func ellipse(c: Vector2, r: Vector2, color: Color, shade := true) -> Dictionary:
	return { "kind": "ellipse", "c": c, "r": r, "color": color, "shade": shade }


static func tri(a: Vector2, b: Vector2, c: Vector2, color: Color, shade := false) -> Dictionary:
	return { "kind": "tri", "a": a, "b": b, "c": c, "color": color, "shade": shade }


static func line(a: Vector2, b: Vector2, w: float, color: Color) -> Dictionary:
	return { "kind": "line", "a": a, "b": b, "w": w, "color": color, "shade": false }


static func rect(p: Vector2, s: Vector2, color: Color, shade := false) -> Dictionary:
	return { "kind": "rect", "p": p, "s": s, "color": color, "shade": shade }


static func draw_shapes(shapes: Array, size: int, outline := true) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var light := Vector2(-0.6, -0.8).normalized()
	for y in size:
		for x in size:
			var p := Vector2((x + 0.5) / size, (y + 0.5) / size)
			for s: Dictionary in shapes:
				var hit := false
				var shade_t := 0.0
				match s.kind:
					"ellipse":
						var d: Vector2 = (p - s.c) / s.r
						hit = d.length_squared() <= 1.0
						if hit:
							# Light it like a ball: a curved shadow, a soft highlight up and to the left.
							var n := Vector3(d.x, d.y, sqrt(maxf(0.0, 1.0 - d.length_squared())))
							var lit := n.dot(Vector3(-0.45, -0.6, 0.66).normalized())
							shade_t = 1.0 if lit < 0.28 else (-1.0 if lit > 0.9 else 0.0)
					"tri":
						hit = Geometry2D.point_is_inside_triangle(p, s.a, s.b, s.c)
						var cen: Vector2 = (s.a + s.b + s.c) / 3.0
						shade_t = (p - cen).dot(-light) * 6.0
					"line":
						var q := Geometry2D.get_closest_point_to_segment(p, s.a, s.b)
						hit = p.distance_to(q) <= s.w * 0.5
					"rect":
						hit = p.x >= s.p.x and p.y >= s.p.y and p.x <= s.p.x + s.s.x and p.y <= s.p.y + s.s.y
						shade_t = ((p.y - s.p.y) / s.s.y - 0.5) * 1.4
				if hit:
					var col: Color = s.color
					if s.shade:
						if shade_t > 0.35:
							col = col.darkened(0.22)
						elif shade_t < -0.62:
							col = col.lightened(0.35)
					img.set_pixel(x, y, col)
	if outline:
		_outline(img)
	return img


## Every empty pixel touching a filled one becomes outline.
static func _outline(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var src := img.duplicate() as Image
	for y in h:
		for x in w:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx := x + o.x
				var ny := y + o.y
				if nx >= 0 and ny >= 0 and nx < w and ny < h and src.get_pixel(nx, ny).a > 0.0 and src.get_pixel(nx, ny) != OUTLINE:
					img.set_pixel(x, y, OUTLINE)
					break


## A soft round glow, for lights and halos.
static func glow(size: int, color: Color, falloff := 2.0) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size, size) / 2.0
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c) / (size / 2.0)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), falloff)
			img.set_pixel(x, y, Color(color.r, color.g, color.b, a * color.a))
	return tex(img)
