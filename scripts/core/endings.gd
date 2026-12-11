class_name Endings
extends RefCounted
## How it ends, once every memory in town has been settled: kept (forgotten) or remembered.
## You find out by going home.

const ENDINGS := {
	&"home": {
		"title": "Homecoming",
		"color": Color("f2d9a6"),
		"lines": [
			"The fog lifts off the harbour, all at once, like a held breath let go.",
			"The kite. The rain. The slammed door. The lighthouse. All of it, back.",
			"It hurts. It's yours.",
			"On the desk, the paper boat. The name on the sail is clear now. It's your name.",
			"In the morning, you take the first ferry out. You don't look back. You don't need to.",
		],
	},
	&"fog": {
		"title": "The Fog Person",
		"color": Color("aab4c8"),
		"lines": [
			"The house is quiet. The fog has come inside with you.",
			"Your memories walk beside you now, strong and bright and obedient.",
			"You can't recall why you came here. You can't recall the face in the photo.",
			"The paper boat on the desk has a name on its sail.",
			"You read it twice. It means nothing to you.",
			"Outside, the town is perfectly calm. Nothing hurts any more.",
		],
	},
	&"between": {
		"title": "Low Tide",
		"color": Color("b8c9c0"),
		"lines": [
			"Half the town is clear. Half is still under the fog.",
			"You remember some of it. You chose not to remember the rest.",
			"Maybe that's what everyone does.",
			"You sit on the bed with the paper boat in your lap, and wait for the tide.",
			"Tomorrow, maybe, you'll go back out into the fog.",
		],
	},
	&"lighthouse": {
		"title": "The Lighthouse",
		"color": Color("ffe6a0"),
		"lines": [
			"Everything is clear now. Everything except one night.",
			"You kept that one. The lighthouse, the cold rail, the promise.",
			"\"We'll leave this town together.\"",
			"You never did. Only one of you left.",
			"The beam sweeps the harbour, around and around, the way it always has.",
			"You climb the stairs to wait for them. You'll wait as long as it takes.",
		],
	},
}

const WILD_IDS := [&"kitecat", &"drizzlet", &"lanternheart", &"slamjaw", &"hushmoth", &"shellshy"]


## Every memory you can meet has been kept or remembered.
static func all_settled(book: MemoryBook) -> bool:
	for id: StringName in WILD_IDS:
		if book.fate[id] == MemoryBook.Fate.WILD:
			return false
	return true


## Which ending, from what you kept.
static func pick(book: MemoryBook) -> StringName:
	var kept := 0
	for id: StringName in WILD_IDS:
		if book.fate[id] == MemoryBook.Fate.KEPT:
			kept += 1
	if kept == 1 and book.fate[&"lanternheart"] == MemoryBook.Fate.KEPT:
		return &"lighthouse"
	# Your team holds four, the paper boat included, so three kept is as deep into the fog as you can go.
	if kept >= MemoryBook.TEAM_MAX - 1:
		return &"fog"
	if kept == 2:
		return &"between"
	return &"home"
