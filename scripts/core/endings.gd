class_name Endings
extends RefCounted
## How it ends. Wren is asleep in a hospital bed by the sea, and this town is the inside of that sleep.
## Once every memory is settled, the Shadow included, you go to the hospital and find out what you chose.

const ENDINGS := {
	&"home": {
		"title": "Waking",
		"color": Color("f2d9a6"),
		"lines": [
			"The fog lifts off the harbour, all at once, like a held breath let go.",
			"The kite. The rain. The slammed door. The rocks. All of it, back. Even the cold.",
			"Somewhere far away, a machine starts to beep a little faster.",
			"A hand is holding yours. It's warm. You know this hand.",
			"\"Wren? Wren, can you hear me?\"",
			"You open your eyes. Lilies on the windowsill. One red boot by the bed.",
			"\"I'm sorry,\" you both say, at exactly the same time.",
		],
	},
	&"fog": {
		"title": "The Fog Person",
		"color": Color("aab4c8"),
		"lines": [
			"The fog closes over the town, soft and complete.",
			"Your memories walk beside you now, strong and bright and obedient.",
			"Somewhere, a voice keeps saying a name. Wren. Wren.",
			"It sounds like someone else's name.",
			"In a white room by the sea, a machine beeps, slow and steady.",
			"It will for a long time.",
		],
	},
	&"between": {
		"title": "Low Tide",
		"color": Color("b8c9c0"),
		"lines": [
			"You wake up in a white room that smells of lilies.",
			"Mum is crying. For half of the things she says, you don't know why.",
			"Some memories never come back, the doctors tell her. That's normal.",
			"You keep the paper boat by your bed.",
			"Some days, the fog comes back. You let it.",
		],
	},
	&"lighthouse": {
		"title": "The Lighthouse",
		"color": Color("ffe6a0"),
		"lines": [
			"Everything is clear now. Everything but one promise.",
			"\"We'll leave this town together.\" You kept that one.",
			"Jun never came that night. So you'll wait. That's what a promise is.",
			"In a white room by the sea, someone sits by your bed every day after school.",
			"\"It's me. It's Jun. I'm here now. I'm sorry I was late.\"",
			"You don't hear it. You're at the top of the lighthouse, watching the pier. Waiting.",
		],
	},
	&"together": {
		"title": "The Two of Us",
		"color": Color("9fb6d6"),
		"lines": [
			"You remember everything. Everything but that night.",
			"You wake up. Mum is there. Jun is there, crying, holding a red boot.",
			"Nobody tells you how you got here. You never ask.",
			"Sometimes, at night, something cold and quiet curls up at the foot of your bed.",
			"It keeps you company. It keeps the secret.",
			"You never learn its name. You never let it go.",
		],
	},
}


## Every memory you can meet has been kept or remembered, the Shadow too.
static func all_settled(book: MemoryBook) -> bool:
	for id in MemoryBook.wild_ids():
		if book.fate[id] == MemoryBook.Fate.WILD:
			return false
	return true


static func kept_ids(book: MemoryBook) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in MemoryBook.wild_ids():
		if book.fate[id] == MemoryBook.Fate.KEPT:
			out.append(id)
	return out


## Which ending, from what you kept. Your team holds four, the paper boat included, so three kept memories
## is as deep into the fog as you can go.
static func pick(book: MemoryBook) -> StringName:
	var kept := kept_ids(book)
	if kept == [&"lanternheart"]:
		return &"lighthouse"
	if kept == [MemoryBook.SHADOW]:
		return &"together"
	if kept.size() >= MemoryBook.TEAM_MAX - 1:
		return &"fog"
	if kept.size() == 2:
		return &"between"
	return &"home"
