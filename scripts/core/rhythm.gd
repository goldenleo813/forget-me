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


# --- echo phrases ---------------------------------------------------------------
# Every move is a short phrase, one bar long. The attacker plays it; then you echo it back, note for note.
# Each move has a few versions, picked at random, so you can't just learn one.

const BAR_BEATS := 4.0

## Beat offsets inside the bar. The gaps are at least half a beat, so two notes never fight over one press.
const PHRASES := {
	&"nudge": [[0.0, 1.0, 2.0], [0.0, 1.0, 3.0], [0.0, 2.0, 3.0]],
	&"fold": [[0.0, 1.0, 1.5, 2.0], [0.0, 0.5, 1.0, 3.0], [0.0, 1.0, 2.0, 2.5]],
	&"kite_dive": [[0.0, 0.5, 1.0, 2.0, 3.0], [0.0, 1.0, 1.5, 2.0, 3.0], [0.0, 0.5, 2.0, 2.5, 3.0]],
	&"downpour": [[0.0, 0.75, 1.5, 2.25, 3.0], [0.0, 0.5, 1.5, 2.0, 3.0], [0.0, 0.75, 1.5, 3.0]],
	&"slam": [[0.0, 2.0, 2.5, 3.0], [0.0, 0.5, 2.0, 3.0], [0.0, 1.5, 3.0]],
	&"hush": [[0.5, 1.5, 2.5, 3.0], [0.5, 1.0, 2.5, 3.5], [1.0, 1.5, 3.0, 3.5]],
	&"blush": [[0.0, 1.0, 1.5, 3.0], [0.0, 0.5, 1.5, 3.0], [0.0, 1.5, 2.0, 3.0]],
	&"beacon": [[0.0, 1.5, 3.0], [0.0, 2.0, 2.5], [0.0, 1.0, 2.5, 3.0]],
	&"doodle": [[0.0, 0.5, 1.0, 1.5, 3.0], [0.0, 1.0, 1.5, 2.5], [0.0, 0.5, 2.0, 3.0]],
	&"wilt": [[0.0, 2.0, 3.0], [0.0, 1.5, 2.0, 3.5], [0.5, 1.5, 3.0]],
	&"riptide": [[0.0, 0.5, 1.0, 2.5, 3.0, 3.5], [0.0, 0.75, 1.5, 2.0, 3.0], [0.0, 1.0, 1.75, 2.5, 3.5]],
}


static func phrase(move: StringName, pick: int) -> Array:
	var options: Array = PHRASES[move]
	return options[posmod(pick, options.size())]


## Which note a press at `t` (seconds) belongs to: the nearest one not yet judged, within the GOOD window.
## Returns -1 if it belongs to none (a stray press).
static func match_press(note_times: Array, judged: Array, t: float) -> int:
	var best := -1
	var best_d := GOOD_WINDOW
	for i in note_times.size():
		if judged[i] >= 0:
			continue
		var d := absf(t - float(note_times[i]))
		if d <= best_d:
			best_d = d
			best = i
	return best


## The whole echo's grade, from each note's grade. Stray presses cost a point each.
static func combine(grades: Array, strays: int) -> Grade:
	if grades.is_empty():
		return Grade.MISS
	var pts := 0.0
	for g: int in grades:
		pts += [2.0, 1.0, 0.0][g]
	var ratio := (pts - strays) / (2.0 * grades.size())
	if ratio >= 0.85:
		return Grade.PERFECT
	if ratio >= 0.5:
		return Grade.GOOD
	return Grade.MISS
