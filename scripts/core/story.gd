class_name Story
extends RefCounted
## Words that change with what you've remembered: the three people still in town, things in rooms,
## and Mum's voice, which reaches you through the fog from a hospital room by the sea.

const R := MemoryBook.Fate.REMEMBERED
const K := MemoryBook.Fate.KEPT

## Each resident is an afterimage of someone Wren knew, tied to one memory. Their lines are keyed by what
## became of that memory: "wild" (not met yet), "kept" (forgotten), "remembered".
const RESIDENTS := {
	&"jun": {
		"name": "Jun", "memory": &"lanternheart", "coat": Color("4f7fb8"), "hair": Color("2a2230"),
		"wild": [
			"A kid stands at the edge of the beach, looking at the lighthouse. Their face is hard to see, like a photo left out in the rain.",
			"\"I was supposed to meet someone. I can't remember who. I can't remember when.\"",
		],
		"kept": [
			"\"Sorry. Do I know you?\"",
			"\"I'm waiting for... no. Never mind. It's cold out here.\"",
		],
		"remembered": [
			"\"Wren. You're here.\"",
			"\"I didn't come that night. Mum locked the door, and I just... let her.\"",
			"\"I go to the hospital every day after school. Did you know? I sit with you. I tell you about the ferry.\"",
		],
		"after": [
			"\"Wake up, Wren. Please.\"",
			"\"I'll be on time this time. I promise.\"",
		],
	},
	&"okada": {
		"name": "Mr. Okada", "memory": &"kitecat", "coat": Color("8a6a4c"), "hair": Color("d8d4cc"),
		"wild": [
			"An old man behind the counter, winding kite string onto a spool. He doesn't look up.",
			"\"Kites? Sold out. Sold out for years. Come back when the wind changes.\"",
		],
		"kept": [
			"\"Can I help you, young... sorry. For a second I thought you were someone.\"",
		],
		"remembered": [
			"\"Well! If it isn't the kite flyer. Your dad picked the red one, remember? You wanted the blue.\"",
			"\"He rang the shop last week, you know. Asking after you. Said he'd be on the next ferry.\"",
		],
		"after": [
			"\"I've put a blue one aside for you. For when you're up and about.\"",
		],
	},
	&"reyes": {
		"name": "Ms. Reyes", "memory": &"shellshy", "coat": Color("9a5a6a"), "hair": Color("5a3a2a"),
		"wild": [
			"A teacher stands at the board with a piece of chalk, writing nothing.",
			"\"Seats, everyone. Seats. Has anyone seen... I had a name on the tip of my tongue.\"",
		],
		"kept": [
			"\"New student? Take any desk. Not those two. Those are taken.\"",
		],
		"remembered": [
			"\"Wren. You forgot one line in that play, and you've been hiding ever since.\"",
			"\"Do you know what the audience remembers? Not the line. The kid who came back on stage afterwards.\"",
			"\"Come back on stage, Wren.\"",
		],
		"after": [
			"\"The whole class made you a card. Jun drew the picture. It's a boat, of course.\"",
		],
	},
}

## What Mum says at the bedside. More of it gets through the more you remember.
const MUM := [
	"\"...can you hear me...\"",
	"\"Wren? It's Mum. The doctor says you might be able to hear me.\"",
	"\"I brought lilies. Grandma's favourite.\"",
	"\"Jun came again today. He keeps saying sorry. I told him it wasn't his fault.\"",
	"\"I'm not angry about the door. I was never angry about the door.\"",
	"\"Your dad's on his way. The ferries are running again.\"",
	"\"Please come back. Whatever you're dreaming, please come back.\"",
]


static func resident_lines(id: StringName, book: MemoryBook) -> Array:
	var r: Dictionary = RESIDENTS[id]
	if book.fate[MemoryBook.SHADOW] == R and book.fate[r.memory] == R:
		return r.after
	match book.fate[r.memory]:
		R: return r.remembered
		K: return r.kept
	return r.wild


## How much of Mum's voice gets through: one line to start, one more for each memory remembered.
static func mum_reach(book: MemoryBook) -> int:
	return mini(MUM.size(), 1 + book.count(R))


## Room texts that start with "@".
static func look(key: String, book: MemoryBook) -> String:
	match key:
		"@ward_bed":
			match book.fate[MemoryBook.SHADOW]:
				R: return "It's you. It has been you all along."
				K: return "Someone is asleep. You don't want to look any closer. You never will."
			return "Someone small is asleep here. You can't see their face. Their hair is the same colour as yours."
		"@ward_lilies":
			if book.fate[&"lilybell"] == R:
				return "Lilies. Grandma's favourite. Somebody remembered."
			return "Lilies. Somebody brings fresh ones every day."
		"@light_window":
			if book.fate[&"lanternheart"] == R:
				return "This is where you and Jun sat with your legs through the rail, and promised."
			return "Far out, a ferry's lights. Or a star. It's hard to tell in the fog."
		"@light_boot":
			if book.fate[MemoryBook.SHADOW] == R:
				return "Your other red boot. The keeper found it on the rocks, and kept it, in case someone came looking."
			return "A small red rain boot. Someone has set it down very carefully, as if it matters."
		"@class_board":
			match book.fate[&"chalkwing"]:
				R: return "Jun's map is still on the board: the ferry, the city, a big X. Nobody ever wiped it off."
				K: return "Chalk lines on the board. They don't mean anything."
			return "Chalk lines, half wiped away. A boat? A map?"
	return key


## The line along the bottom of the screen, once there's somewhere you need to go.
static func goal(book: MemoryBook) -> String:
	if Endings.all_settled(book):
		return "Go to the hospital."
	if book.shadow_ready():
		return "Something is waiting at the end of the pier."
	return ""
