class_name PlayerArt
extends RefCounted
## The kid in the yellow raincoat, hand-pixelled: a big hood, a fringe of hair, red rain boots.
## Down, up and side views (side faces left; flip it for right), three frames each.

const PAL := {
	"o": Color("2a2230"), "y": Color("f4c63c"), "Y": Color("cf9a2c"), "h": Color("fff0a8"),
	"s": Color("f9dcc2"), "c": Color("f2a0a0"), "e": Color("2a2230"), "r": Color("6b4a3a"),
	"b": Color("d0504a"), "B": Color("9a3434"),
}

const TOP_DOWN := [
	"....oooooooo....",
	"..ooyyyyyyyyoo..",
	".oyyhhyyyyyyyyo.",
	".oyhyyyyyyyyyyo.",
	"oyyyorrrrrroyyyo",
	"oyyorrsrrsrroyyo",
	"oyyossssssssoyyo",
	"oyyosessssesoyyo",
	"oyyosessssesoyyo",
	"oyyocsssssscoyyo",
	".oyyossssssoyyo.",
	"..oyyooooooyyo..",
	".oYyyyyyyyyyyYo.",
	".oyyyyyyyyyyyyo.",
	".osYyyyyyyyyYso.",
	"..oYYYYYYYYYYo..",
]

const TOP_UP := [
	"....oooooooo....",
	"..ooyyyyyyyyoo..",
	".oyyhhyyyyyyyyo.",
	".oyhyyyyyyyyyyo.",
	"oyyyyyyyyyyyyyyo",
	"oyyyyyyyyyyyyyyo",
	"oyyyyyyyyyyyyyyo",
	"oyyyyyyyyyyyyyyo",
	"oyYyyyyyyyyyyYyo",
	"oyYYyyyyyyyyYYyo",
	".oyyyyyyyyyyyyo.",
	"..ooyyyyyyyyoo..",
	".oYyyyyyyyyyyYo.",
	".oyyyyyyyyyyyyo.",
	".osYyyyyyyyyYso.",
	"..oYYYYYYYYYYo..",
]

const TOP_SIDE := [
	"....oooooooo....",
	"..ooyyyyyyyyoo..",
	".oyyyyyyyyhhyyo.",
	".oyyyyyyyyyhyyo.",
	"oorrrroyyyyyyyyo",
	"osrrsoyyyyyyyyyo",
	"osssssoyyyyyyyyo",
	"osesssoyyyyyyyyo",
	"osesssoyyyyyyyyo",
	"ocssssoyyyyyyyyo",
	".ossssoyyyyyyyo.",
	"..oooooyyyyyyo..",
	"..oyyyyyyyyyyo..",
	"..oysoyyyyyyyo..",
	"..oYyyyyyyyyYo..",
	"..oYYYYYYYYYYo..",
]

const LEGS_FRONT := [
	["...obbo..obbo...", "...oBBo..oBBo...", "...oooo..oooo..."],
	["...obbo...ooo...", "...oBBo.........", "...oooo........."],
	["....ooo..obbo...", ".........oBBo...", ".........oooo..."],
]
const LEGS_SIDE := [
	[".....obbbbo.....", ".....oBBBBo.....", ".....oooooo....."],
	["....obbo.obbo...", "....oBBo.oBBo...", "....oooo.oooo..."],
	["......obbbo.....", "......oBBBo.....", "......ooooo....."],
]


## SpriteFrames with animations idle_/walk_ + down, up, side.
static func frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation(&"default")
	for dir in ["down", "up", "side"]:
		var top: Array = TOP_DOWN if dir == "down" else (TOP_UP if dir == "up" else TOP_SIDE)
		var legs: Array = LEGS_SIDE if dir == "side" else LEGS_FRONT
		var idle := StringName("idle_" + dir)
		var walk := StringName("walk_" + dir)
		sf.add_animation(idle)
		sf.add_animation(walk)
		sf.set_animation_speed(idle, 2.0)
		sf.set_animation_speed(walk, 8.0)
		sf.add_frame(idle, _frame(top, legs[0], 0))
		sf.add_frame(idle, _frame(top, legs[0], 1))       # a slow breath
		for f in [1, 0, 2, 0]:
			sf.add_frame(walk, _frame(top, legs[f], 0 if f == 0 else 1))
	return sf


## One frame; `bob` pushes the top half down a pixel so the body moves with each step.
static func frame_image(top: Array, legs: Array, bob := 0) -> Image:
	var rows: Array = []
	for r: String in top:
		rows.append(r.replace(" ", ""))
	if bob > 0:
		rows.push_front("")
		rows.pop_back()
		rows.append(top[top.size() - 1])
	return PixelArt.from_rows(rows + legs, PAL, 16, 22)


static func _frame(top: Array, legs: Array, bob: int) -> ImageTexture:
	return PixelArt.tex(frame_image(top, legs, bob))
