class_name Battle
extends RefCounted
## The rules of a fight between two memories: stats, moves, the emotion chart and damage.
## No visuals here, so it can be tested headless.

## Each emotion overwhelms the next one in the circle: joy > sorrow > anger > fear > shame > love > joy.
const CYCLE: Array[StringName] = [&"joy", &"sorrow", &"anger", &"fear", &"shame", &"love"]
const STRONG := 1.5
const WEAK := 0.67
const SAME_TYPE_BONUS := 1.2
const DAMAGE_SCALE := 0.3

const MOVES := {
	&"nudge": { "name": "Nudge", "type": &"self", "power": 35, "beats": 3 },
	&"fold": { "name": "Fold", "type": &"self", "power": 50, "beats": 4 },
	&"kite_dive": { "name": "Kite Dive", "type": &"joy", "power": 60, "beats": 4 },
	&"downpour": { "name": "Downpour", "type": &"sorrow", "power": 60, "beats": 4 },
	&"slam": { "name": "Slam", "type": &"anger", "power": 65, "beats": 4 },
	&"hush": { "name": "Hush", "type": &"fear", "power": 55, "beats": 3 },
	&"blush": { "name": "Blush", "type": &"shame", "power": 55, "beats": 4 },
	&"beacon": { "name": "Beacon", "type": &"love", "power": 60, "beats": 4 },
	&"doodle": { "name": "Doodle", "type": &"joy", "power": 55, "beats": 4 },
	&"wilt": { "name": "Wilt", "type": &"sorrow", "power": 55, "beats": 4 },
	&"riptide": { "name": "Riptide", "type": &"fear", "power": 70, "beats": 4 },
}


class Fighter:
	var id: StringName
	var name: String
	var type: StringName
	var level: int
	var max_hp: int
	var hp: int
	var atk: float
	var def: float
	var spd: float
	var moves: Array

	func _init(memory_id: StringName, lvl: int) -> void:
		var d := MemoryBook.get_data(memory_id)
		id = memory_id
		name = d.name
		type = d.type
		level = lvl
		var s: Array = d.stats   # base hp, atk, def, spd
		max_hp = int(s[0]) + lvl * 3
		hp = max_hp
		atk = s[1] * (1.0 + lvl * 0.08)
		def = s[2] * (1.0 + lvl * 0.08)
		spd = s[3] * (1.0 + lvl * 0.08)
		moves = d.moves

	func fainted() -> bool:
		return hp <= 0

	func hurt(amount: int) -> void:
		hp = maxi(0, hp - amount)


static func type_mult(attack: StringName, defend: StringName) -> float:
	var a := CYCLE.find(attack)
	var d := CYCLE.find(defend)
	if a < 0 or d < 0:
		return 1.0
	if (a + 1) % CYCLE.size() == d:
		return STRONG
	if (d + 1) % CYCLE.size() == a:
		return WEAK
	return 1.0


static func damage(attacker: Fighter, defender: Fighter, move_id: StringName, timing := 1.0, brace := 1.0, roll := 1.0) -> int:
	var m: Dictionary = MOVES[move_id]
	var same := SAME_TYPE_BONUS if m.type == attacker.type else 1.0
	var raw: float = m.power * attacker.atk / defender.def * DAMAGE_SCALE * same * type_mult(m.type, defender.type) * timing * brace * roll
	return maxi(1, roundi(raw))


## Who acts first this turn: the faster one (ties go to you).
static func first(ally: Fighter, foe: Fighter) -> Fighter:
	return ally if ally.spd >= foe.spd else foe


## A wild memory picks the move that would hurt most.
static func ai_move(foe: Fighter, target: Fighter) -> StringName:
	var best: StringName = foe.moves[0]
	var best_score := -1.0
	for id: StringName in foe.moves:
		var m: Dictionary = MOVES[id]
		var score: float = m.power * type_mult(m.type, target.type) * (SAME_TYPE_BONUS if m.type == foe.type else 1.0)
		if score > best_score:
			best_score = score
			best = id
	return best


static func effect_text(move_id: StringName, defender: Fighter) -> String:
	var m := type_mult(MOVES[move_id].type, defender.type)
	if m > 1.0:
		return "It hits a nerve!"
	if m < 1.0:
		return "It barely gets through."
	return ""
