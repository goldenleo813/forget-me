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
}

const DATA := [
	{ "id": &"kitecat", "name": "Kitecat", "type": &"joy", "district": &"pier", "links": [&"shops"],
	  "memory": "Flying a kite with Dad, one windy spring. He bought it at the toy shop on the corner." },
	{ "id": &"drizzlet", "name": "Drizzlet", "type": &"sorrow", "district": &"pier", "links": [&"shops"],
	  "memory": "Waiting in the rain after school. Nobody came. You walked home alone past the shops." },
	{ "id": &"lanternheart", "name": "Lanternheart", "type": &"love", "district": &"pier", "links": [],
	  "memory": "Climbing the lighthouse at night with your best friend, promising to leave this town together." },
	{ "id": &"slamjaw", "name": "Slamjaw", "type": &"anger", "district": &"shops", "links": [&"pier"],
	  "memory": "Shouting at Mum and slamming the door so hard the glass cracked. You never said sorry." },
	{ "id": &"hushmoth", "name": "Hushmoth", "type": &"fear", "district": &"shops", "links": [],
	  "memory": "Voices downstairs in the middle of the night. You pressed your ear to the floor and wished you hadn't." },
	{ "id": &"shellshy", "name": "Shellshy", "type": &"shame", "district": &"shops", "links": [],
	  "memory": "Forgetting your lines at the school play. Everyone laughed. You hid in the bakery's back room." },
]

var fate := {}   ## id -> Fate


func _init() -> void:
	for m: Dictionary in DATA:
		fate[m.id] = Fate.WILD


static func get_data(id: StringName) -> Dictionary:
	for m: Dictionary in DATA:
		if m.id == id:
			return m
	return {}


func keep(id: StringName, fog: FogField) -> void:
	_resolve(id, fog, true)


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


func count(f: Fate) -> int:
	var n := 0
	for v: int in fate.values():
		if v == f:
			n += 1
	return n
