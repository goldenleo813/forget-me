class_name CreatureArt
extends RefCounted
## What each memory looks like: a round body in its emotion's colour, with a silhouette that hints at the memory.

const EYE := Color("2a2230")
const WHITE := Color("fffdf2")
const CHEEK := Color("f59a9a")

static var _cache := {}


static func texture(id: StringName, size: int) -> ImageTexture:
	var key := "%s_%d" % [id, size]
	if not _cache.has(key):
		_cache[key] = PixelArt.tex(PixelArt.draw_shapes(shapes(id), size))
	return _cache[key]


static func _eyes(y: float, gap: float, r: float, cx := 0.5) -> Array:
	return [
		PixelArt.ellipse(Vector2(cx - gap, y), Vector2(r * 0.8, r), EYE, false),
		PixelArt.ellipse(Vector2(cx + gap, y), Vector2(r * 0.8, r), EYE, false),
		PixelArt.ellipse(Vector2(cx - gap - r * 0.25, y - r * 0.35), Vector2(r * 0.3, r * 0.3), WHITE, false),
		PixelArt.ellipse(Vector2(cx + gap - r * 0.25, y - r * 0.35), Vector2(r * 0.3, r * 0.3), WHITE, false),
	]


static func shapes(id: StringName) -> Array:
	var E := PixelArt
	match id:
		&"paperboat":
			var paper := Color("f1efe4")
			return [
				E.ellipse(Vector2(0.5, 0.66), Vector2(0.3, 0.26), Color("e8e6dc")),
				E.tri(Vector2(0.18, 0.46), Vector2(0.82, 0.46), Vector2(0.5, 0.16), paper),
				E.tri(Vector2(0.5, 0.16), Vector2(0.82, 0.46), Vector2(0.62, 0.46), Color("d6d3c4")),
				E.line(Vector2(0.3, 0.38), Vector2(0.58, 0.3), 0.025, Color("5a7fd6")),   # your name, in crayon
				E.line(Vector2(0.34, 0.42), Vector2(0.52, 0.37), 0.02, Color("5a7fd6")),
				E.ellipse(Vector2(0.36, 0.76), Vector2(0.05, 0.03), CHEEK, false),
				E.ellipse(Vector2(0.64, 0.76), Vector2(0.05, 0.03), CHEEK, false),
			] + _eyes(0.66, 0.11, 0.045)
		&"kitecat":
			var fur := Color("ffc94d")
			return [
				E.line(Vector2(0.72, 0.62), Vector2(0.9, 0.22), 0.018, Color("fdfbf0")),   # the kite string
				E.tri(Vector2(0.9, 0.06), Vector2(0.98, 0.18), Vector2(0.9, 0.3), Color("ff7a6b")),
				E.tri(Vector2(0.9, 0.06), Vector2(0.82, 0.18), Vector2(0.9, 0.3), Color("6bc2ff")),
				E.tri(Vector2(0.2, 0.5), Vector2(0.4, 0.42), Vector2(0.24, 0.18), fur, true),
				E.tri(Vector2(0.8, 0.5), Vector2(0.6, 0.42), Vector2(0.76, 0.18), fur, true),
				E.tri(Vector2(0.25, 0.42), Vector2(0.35, 0.4), Vector2(0.26, 0.28), Color("ff9fa0")),
				E.tri(Vector2(0.75, 0.42), Vector2(0.65, 0.4), Vector2(0.74, 0.28), Color("ff9fa0")),
				E.ellipse(Vector2(0.5, 0.62), Vector2(0.32, 0.27), fur),
				E.ellipse(Vector2(0.33, 0.7), Vector2(0.05, 0.03), CHEEK, false),
				E.ellipse(Vector2(0.67, 0.7), Vector2(0.05, 0.03), CHEEK, false),
				E.line(Vector2(0.46, 0.7), Vector2(0.5, 0.73), 0.02, EYE),
				E.line(Vector2(0.5, 0.73), Vector2(0.54, 0.7), 0.02, EYE),
			] + _eyes(0.6, 0.12, 0.05)
		&"drizzlet":
			var body := Color("6f9cf0")
			var cloth := Color("3d4f7a")
			return [
				E.ellipse(Vector2(0.5, 0.66), Vector2(0.26, 0.24), body),
				E.tri(Vector2(0.5, 0.3), Vector2(0.3, 0.58), Vector2(0.7, 0.58), body, true),
				E.tri(Vector2(0.12, 0.42), Vector2(0.88, 0.42), Vector2(0.5, 0.17), cloth, true),   # an umbrella, frame showing
				E.line(Vector2(0.5, 0.2), Vector2(0.16, 0.38), 0.02, Color("a9b4c9")),
				E.line(Vector2(0.5, 0.2), Vector2(0.84, 0.38), 0.02, Color("a9b4c9")),
				E.line(Vector2(0.5, 0.2), Vector2(0.5, 0.4), 0.02, Color("a9b4c9")),
				E.ellipse(Vector2(0.86, 0.66), Vector2(0.035, 0.055), Color("9cc4ff"), false),
				E.ellipse(Vector2(0.14, 0.78), Vector2(0.03, 0.045), Color("9cc4ff"), false),
				E.line(Vector2(0.45, 0.78), Vector2(0.55, 0.78), 0.02, EYE),
			] + _eyes(0.66, 0.1, 0.045)
		&"slamjaw":
			var hide := Color("ef5f4f")
			var spikes := []
			for i in 5:
				var x := 0.24 + i * 0.13
				spikes.append(E.tri(Vector2(x - 0.07, 0.42), Vector2(x + 0.07, 0.42), Vector2(x, 0.2 + (0.04 if i % 2 else 0.0)), Color("b23a33"), true))
			return spikes + [
				E.ellipse(Vector2(0.5, 0.6), Vector2(0.34, 0.27), hide),
				E.rect(Vector2(0.26, 0.68), Vector2(0.48, 0.09), Color("3a1a22")),        # the door-hinge jaw
				E.tri(Vector2(0.3, 0.68), Vector2(0.36, 0.68), Vector2(0.33, 0.74), WHITE),
				E.tri(Vector2(0.44, 0.68), Vector2(0.5, 0.68), Vector2(0.47, 0.74), WHITE),
				E.tri(Vector2(0.58, 0.68), Vector2(0.64, 0.68), Vector2(0.61, 0.74), WHITE),
				E.rect(Vector2(0.2, 0.66), Vector2(0.06, 0.06), Color("c9c2a8")),
				E.line(Vector2(0.3, 0.5), Vector2(0.42, 0.55), 0.03, EYE),
				E.line(Vector2(0.7, 0.5), Vector2(0.58, 0.55), 0.03, EYE),
			] + _eyes(0.58, 0.1, 0.04)
		&"hushmoth":
			var wing := Color("8b72c4")
			return [
				E.ellipse(Vector2(0.22, 0.48), Vector2(0.2, 0.28), wing),                 # ears, grown into wings
				E.ellipse(Vector2(0.78, 0.48), Vector2(0.2, 0.28), wing),
				E.ellipse(Vector2(0.23, 0.5), Vector2(0.1, 0.17), Color("e7a8c9"), false),
				E.ellipse(Vector2(0.77, 0.5), Vector2(0.1, 0.17), Color("e7a8c9"), false),
				E.line(Vector2(0.44, 0.38), Vector2(0.36, 0.14), 0.02, Color("4a3c66")),
				E.line(Vector2(0.56, 0.38), Vector2(0.64, 0.14), 0.02, Color("4a3c66")),
				E.ellipse(Vector2(0.36, 0.13), Vector2(0.035, 0.035), Color("cdbcff"), false),
				E.ellipse(Vector2(0.64, 0.13), Vector2(0.035, 0.035), Color("cdbcff"), false),
				E.ellipse(Vector2(0.5, 0.6), Vector2(0.2, 0.24), Color("6d5aa0")),
				E.ellipse(Vector2(0.5, 0.74), Vector2(0.06, 0.03), Color("2a2230"), false),
			] + _eyes(0.56, 0.08, 0.055)
		&"shellshy":
			var shell := Color("e8c9a8")
			return [
				E.ellipse(Vector2(0.38, 0.7), Vector2(0.2, 0.17), Color("f08fb0")),
				E.ellipse(Vector2(0.6, 0.58), Vector2(0.3, 0.3), shell),                 # hiding in its shell
				E.ellipse(Vector2(0.62, 0.56), Vector2(0.18, 0.18), Color("d4aa86"), false),
				E.ellipse(Vector2(0.64, 0.55), Vector2(0.09, 0.09), shell, false),
				E.ellipse(Vector2(0.65, 0.54), Vector2(0.03, 0.03), Color("c09070"), false),
				E.ellipse(Vector2(0.27, 0.74), Vector2(0.04, 0.025), CHEEK, false),
			] + _eyes(0.66, 0.05, 0.035, 0.3)
		&"lanternheart":
			var coat := Color("f48aa0")
			var antler := Color("b98a66")
			return [
				E.line(Vector2(0.38, 0.4), Vector2(0.28, 0.14), 0.03, antler),
				E.line(Vector2(0.31, 0.24), Vector2(0.2, 0.2), 0.025, antler),
				E.line(Vector2(0.62, 0.4), Vector2(0.72, 0.14), 0.03, antler),
				E.line(Vector2(0.69, 0.24), Vector2(0.8, 0.2), 0.025, antler),
				E.ellipse(Vector2(0.5, 0.62), Vector2(0.28, 0.26), coat),
				E.ellipse(Vector2(0.25, 0.44), Vector2(0.08, 0.05), coat),
				E.ellipse(Vector2(0.75, 0.44), Vector2(0.08, 0.05), coat),
				E.ellipse(Vector2(0.5, 0.74), Vector2(0.1, 0.09), Color("ffe9a8"), false), # the lamp in its chest
				E.ellipse(Vector2(0.5, 0.74), Vector2(0.05, 0.045), Color("fffbe6"), false),
			] + _eyes(0.56, 0.1, 0.045)
		&"chalkwing":
			var chalk := Color("fff3c4")
			return [
				E.tri(Vector2(0.3, 0.56), Vector2(0.06, 0.34), Vector2(0.14, 0.62), Color("ffd96a"), true),   # wings like scribbles
				E.tri(Vector2(0.7, 0.56), Vector2(0.94, 0.34), Vector2(0.86, 0.62), Color("ffd96a"), true),
				E.ellipse(Vector2(0.5, 0.62), Vector2(0.25, 0.25), chalk),
				E.rect(Vector2(0.44, 0.22), Vector2(0.12, 0.2), Color("fdfbf0"), true),               # a stick of chalk for a crest
				E.line(Vector2(0.34, 0.74), Vector2(0.44, 0.7), 0.02, Color("5a7fd6")),               # a little map on its belly
				E.line(Vector2(0.44, 0.7), Vector2(0.56, 0.76), 0.02, Color("5a7fd6")),
				E.line(Vector2(0.6, 0.71), Vector2(0.66, 0.77), 0.02, Color("ef5f4f")),
				E.line(Vector2(0.66, 0.71), Vector2(0.6, 0.77), 0.02, Color("ef5f4f")),
				E.tri(Vector2(0.46, 0.64), Vector2(0.54, 0.64), Vector2(0.5, 0.69), Color("f0a050")),
			] + _eyes(0.57, 0.09, 0.045)
		&"lilybell":
			var petal := Color("eef2ff")
			return [
				E.line(Vector2(0.5, 0.95), Vector2(0.5, 0.62), 0.04, Color("6f9a62")),
				E.ellipse(Vector2(0.34, 0.86), Vector2(0.12, 0.05), Color("7faa6e")),
				E.tri(Vector2(0.18, 0.66), Vector2(0.5, 0.24), Vector2(0.4, 0.7), petal, true),     # a lily, hanging its head
				E.tri(Vector2(0.82, 0.66), Vector2(0.5, 0.24), Vector2(0.6, 0.7), petal, true),
				E.ellipse(Vector2(0.5, 0.5), Vector2(0.2, 0.22), Color("b9c9f2")),
				E.line(Vector2(0.44, 0.7), Vector2(0.42, 0.8), 0.015, Color("f0c060")),
				E.line(Vector2(0.56, 0.7), Vector2(0.58, 0.8), 0.015, Color("f0c060")),
				E.line(Vector2(0.45, 0.6), Vector2(0.55, 0.6), 0.02, EYE),
			] + _eyes(0.5, 0.08, 0.04)
		&"undertow":
			var deep := Color("1e2f4a")
			var foam := Color("cfe3ea")
			var eyes := []
			for p: Vector2 in [Vector2(0.38, 0.5), Vector2(0.6, 0.46), Vector2(0.5, 0.64), Vector2(0.72, 0.62), Vector2(0.28, 0.66)]:
				eyes.append(E.ellipse(p, Vector2(0.035, 0.03), Color("e9f6ff"), false))
				eyes.append(E.ellipse(p + Vector2(0.0, 0.004), Vector2(0.014, 0.022), EYE, false))
			return [
				E.ellipse(Vector2(0.5, 0.62), Vector2(0.44, 0.32), deep),                        # a wave that never breaks
				E.tri(Vector2(0.1, 0.6), Vector2(0.62, 0.12), Vector2(0.74, 0.5), Color("2c4566"), true),
				E.tri(Vector2(0.62, 0.12), Vector2(0.86, 0.3), Vector2(0.7, 0.36), foam),
				E.line(Vector2(0.2, 0.84), Vector2(0.8, 0.84), 0.03, foam),
				E.rect(Vector2(0.74, 0.76), Vector2(0.08, 0.1), Color("d94a3a"), true),          # one red boot, caught
			] + eyes
	return [E.ellipse(Vector2(0.5, 0.6), Vector2(0.3, 0.3), Color.GRAY)]
