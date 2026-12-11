class_name MemoryBook
extends RefCounted
## Every memory in town, and what has become of it: still wild, kept (caught, and forgotten), or remembered.

signal resolved(id: StringName, kept: bool)

enum Fate { WILD, KEPT, REMEMBERED }

const KEEP_FOG := 0.35        ## fog added to the memory's own district when you keep it
const LINK_FOG := 0.15        ## and to each district the memory is tied to

const TYPES := {
	&"joy": Color(1.0, 0.78, 0.3),
	&"sorrow": Color(0.42, 0.62, 0.95),
	&"anger": Color(0.95, 0.38, 0.3),
	&"fear": Color(0.55, 0.45, 0.75),
	&"shame": Color(0.85, 0.6, 0.7),
	&"love": Color(0.98, 0.55, 0.62),
	&"self": Color(0.92, 0.92, 0.88),
}

const STARTER := &"paperboat"
const SHADOW := &"undertow"
const STARTER_LEVEL := 5
const TEAM_MAX := 4

## stats: base hp, attack, defence, speed.
const DATA := [
	{ "id": &"paperboat", "name": "Paperboat", "type": &"self", "district": &"", "links": [],
	  "stats": [32, 10, 10, 10], "moves": [&"fold", &"nudge"],
	  "memory": "Your name, WREN, written in crayon on a paper boat. The one thing you still have." },
	{ "id": &"kitecat", "name": "Kitecat", "type": &"joy", "district": &"pier", "links": [&"shops"],
	  "stats": [28, 11, 9, 13], "moves": [&"kite_dive", &"nudge"],
	  "memory": "Flying a kite with Dad, one windy spring. He bought it at the toy shop on the corner." },
	{ "id": &"drizzlet", "name": "Drizzlet", "type": &"sorrow", "district": &"pier", "links": [&"shops"],
	  "stats": [30, 10, 11, 9], "moves": [&"downpour", &"nudge"],
	  "memory": "Waiting in the rain after school. Nobody came. You walked home alone past the shops." },
	{ "id": &"lanternheart", "name": "Lanternheart", "type": &"love", "district": &"pier", "links": [],
	  "stats": [34, 10, 12, 8], "moves": [&"beacon", &"nudge"],
	  "memory": "Climbing the lighthouse at night with Jun, your best friend. You promised to leave this town together, on the night of the first big storm." },
	{ "id": &"slamjaw", "name": "Slamjaw", "type": &"anger", "district": &"shops", "links": [&"pier"],
	  "stats": [30, 13, 9, 10], "moves": [&"slam", &"nudge"],
	  "memory": "Shouting at Mum and slamming the door so hard the glass cracked. It was raining. You never said sorry." },
	{ "id": &"hushmoth", "name": "Hushmoth", "type": &"fear", "district": &"shops", "links": [],
	  "stats": [26, 11, 9, 14], "moves": [&"hush", &"nudge"],
	  "memory": "Voices downstairs in the middle of the night. You pressed your ear to the floor and wished you hadn't." },
	{ "id": &"shellshy", "name": "Shellshy", "type": &"shame", "district": &"shops", "links": [],
	  "stats": [34, 9, 13, 7], "moves": [&"blush", &"nudge"],
	  "memory": "Forgetting your lines at the school play. Everyone laughed. You hid behind the bookshop shelves until dark." },
	{ "id": &"chalkwing", "name": "Chalkwing", "type": &"joy", "district": &"shops", "links": [],
	  "stats": [30, 12, 10, 12], "moves": [&"doodle", &"nudge"],
	  "memory": "After class, Jun drew a map on the blackboard: the ferry, the city, a big X. \"That's us,\" Jun said." },
	{ "id": &"lilybell", "name": "Lilybell", "type": &"sorrow", "district": &"shops", "links": [&"pier"],
	  "stats": [32, 11, 12, 9], "moves": [&"wilt", &"nudge"],
	  "memory": "Grandma's hospital room, full of lilies. She squeezed your hand and said: be brave, little bird." },
	# The Shadow: the one you'd most like to forget. It only comes out once everything else is settled.
	{ "id": &"undertow", "name": "Undertow", "type": &"fear", "district": &"pier", "links": [&"shops"],
	  "stats": [40, 12, 11, 10], "moves": [&"riptide", &"hush"], "shadow": true, "level_bonus": 1,
	  "memory": "The night of the storm. You ran to the lighthouse in your red boots to meet Jun. Jun never came. You waited on the rocks anyway. Then the wave. Then the cold. Then nothing." },
]

var fate := {}    ## id -> Fate
var levels := {}  ## id -> level, for kept memories


func _init() -> void:
	for m: Dictionary in DATA:
		fate[m.id] = Fate.WILD
	fate[STARTER] = Fate.KEPT
	levels[STARTER] = STARTER_LEVEL


static func get_data(id: StringName) -> Dictionary:
	for m: Dictionary in DATA:
		if m.id == id:
			return m
	return {}


func keep(id: StringName, fog: FogField, level := 5) -> void:
	if fate.get(id, -1) == Fate.WILD:
		levels[id] = level
	_resolve(id, fog, true)


## A team member's level: where it started, plus one for every memory you've remembered. Knowing who you
## are makes every part of you stronger.
func level_of(id: StringName) -> int:
	return int(levels.get(id, STARTER_LEVEL)) + count(Fate.REMEMBERED)


func top_level() -> int:
	var best := 0
	for id in team():
		best = maxi(best, level_of(id))
	return best


func team_full() -> bool:
	return team().size() >= TEAM_MAX


func remember(id: StringName, fog: FogField) -> void:
	_resolve(id, fog, false)


func _resolve(id: StringName, fog: FogField, kept: bool) -> void:
	if fate.get(id, -1) != Fate.WILD:
		return
	var m := get_data(id)
	var dir := 1.0 if kept else -1.0
	fate[id] = Fate.KEPT if kept else Fate.REMEMBERED
	fog.change(m.district, dir * KEEP_FOG)
	for d: StringName in m.links:
		fog.change(d, dir * LINK_FOG)
	resolved.emit(id, kept)


func team() -> Array[StringName]:
	var out: Array[StringName] = []
	for m: Dictionary in DATA:
		if fate[m.id] == Fate.KEPT:
			out.append(m.id)
	return out


## Every memory you can meet (all but the paper boat you start with), the Shadow last.
static func wild_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for m: Dictionary in DATA:
		if m.id != STARTER:
			out.append(m.id)
	return out


## Everything but the Shadow is settled, so the Shadow comes out.
func shadow_ready() -> bool:
	for id in wild_ids():
		if id != SHADOW and fate[id] == Fate.WILD:
			return false
	return true


## Let a kept memory go: you remember it after all, and the fog it brought lifts.
func release(id: StringName, fog: FogField) -> void:
	if id == STARTER or fate.get(id, -1) != Fate.KEPT:
		return
	var m := get_data(id)
	fate[id] = Fate.REMEMBERED
	levels.erase(id)
	fog.change(m.district, -KEEP_FOG)
	for d: StringName in m.links:
		fog.change(d, -LINK_FOG)
	resolved.emit(id, false)


func count(f: Fate) -> int:
	var n := 0
	for v: int in fate.values():
		if v == f:
			n += 1
	return n
