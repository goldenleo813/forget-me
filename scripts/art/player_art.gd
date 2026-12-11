class_name PlayerArt
extends RefCounted
## The kid in the yellow raincoat, hand-pixelled: down, up and side views, three frames each.

const PAL := {
	"o": Color("2a2230"), "y": Color("f2c43a"), "Y": Color("c9962a"), "w": Color("fff1b0"),
	"s": Color("f6d7b8"), "S": Color("e0b190"), "e": Color("2a2230"), "b": Color("5a4a6a"),
}

const TOP_DOWN := [
	"....oooo....",
	"..ooyyyyoo..",
	".oyywyyyyyo.",
	".oyyyyyyyyo.",
	"oyyossssoyyo",
	"oyossssssoyo",
	"oyosessesoyo",
	"oyossSSssoyo",
	".oyossssoyo.",
	".ooyyyyyyoo.",
	"oyyyyyyyyyyo",
	"oyYyyyyyyYyo",
	"oyYyyyyyyYyo",
	"osoyyyyyyoso",
	".ooYyyyyYoo.",
	"..oyYooYyo..",
]

const TOP_UP := [
	"....oooo....",
	"..ooyyyyoo..",
	".oyyyyyyyyo.",
	".oyyyyyyyyo.",
	"oyyyyyyyyyyo",
	"oyyyyyyyyyyo",
	"oyYyyyyyyYyo",
	"oyYYyyyyYYyo",
	".oyyyyyyyyo.",
	".ooyyyyyyoo.",
	"oyyyyyyyyyyo",
	"oyYyyyyyyYyo",
	"oyYyyyyyyYyo",
	"osoyyyyyyoso",
	".ooYyyyyYoo.",
	"..oyYooYyo..",
]

const TOP_SIDE := [
	"....oooo....",
	"..ooyyyyoo..",
	".oyyyyywyyo.",
	".oyyyyyyyyo.",
	"oyossyyyyyyo",
	"osssssoyyyyo",
	"oessssoyyyyo",
	"osSsssoyyyyo",
	".osssoyyyyo.",
	".ooyyyyyyoo.",
	".oyyyyyyyyo.",
	".oyYyyyyyYo.",
	".osyyyyyyYo.",
	".ooyyyyyyYo.",
	"..oYyyyyYo..",
	"..oyYooYyo..",
]

const LEGS_FRONT := [["..obbo.obbo.", "..oooo.oooo."], ["..obbo..oo..", "..oooo......"], ["..oo..obbo..", "......oooo.."]]
const LEGS_SIDE := [["...obbbbo...", "...oooooo..."], ["..obbo.obo..", "..oooo.ooo.."], ["...obobbo...", "...ooooooo.."]]


## SpriteFrames with animations idle_/walk_ + down, up, side (side faces left; flip for right).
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
		sf.set_animation_speed(walk, 8.0)
		sf.add_frame(idle, _frame(top, legs[0]))
		for f in [1, 0, 2, 0]:
			sf.add_frame(walk, _frame(top, legs[f]))
	return sf


static func _frame(top: Array, legs: Array) -> ImageTexture:
	return PixelArt.tex(PixelArt.from_rows(top + legs, PAL, 16, 20))
