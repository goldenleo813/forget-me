class_name Rhythm
extends RefCounted
## Timing for every move: a few beats count in, and you press on the last one.
## Attacking, a good press hits harder. Defending, a good press braces against the blow.

enum Grade { PERFECT, GOOD, MISS }

const BPM := 120.0
const BEAT := 60.0 / BPM          ## seconds per beat
const PERFECT_WINDOW := 0.07      ## seconds either side of the beat
const GOOD_WINDOW := 0.15
const LISTEN_FROM := 0.3          ## presses this long before the last beat count; earlier ones are ignored

const NAMES := ["PERFECT!", "GOOD", "MISS"]


static func grade(offset: float) -> Grade:
	var o := absf(offset)
	if o <= PERFECT_WINDOW:
		return Grade.PERFECT
	if o <= GOOD_WINDOW:
		return Grade.GOOD
	return Grade.MISS


static func attack_mult(g: Grade) -> float:
	return [1.5, 1.2, 1.0][g]


static func defend_mult(g: Grade) -> float:
	return [0.5, 0.75, 1.0][g]
