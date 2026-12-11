class_name Rooms
extends RefCounted
## What's behind each door in town. Inside, there's no fog. There are things to look at, and they
## remember more than you do.
##
## A room is so many tiles wide and tall. The top two rows are the back wall; the door is at the bottom
## in the middle. Each thing is [kind, position in tiles (where it stands), what you see when you look at it].
## Wall things (window, photo, clock...) hang on the back wall; "rug" and "bowl" lie flat on the floor.

## A look-text starting with "@" changes as you remember (or keep) things: see Story.look.
const WALL_KINDS := [&"window", &"photo", &"clock", &"calendar", &"kites", &"shelf", &"board"]
const FLAT_KINDS := [&"rug", &"bowl", &"boot"]
const KINDS := [
	&"window", &"photo", &"clock", &"calendar", &"kites", &"shelf", &"board",
	&"rug", &"bowl", &"boot",
	&"bed", &"desk", &"chair", &"bookshelf", &"table", &"plant", &"lamp", &"armchair", &"radio",
	&"counter", &"umbrellas", &"stool", &"sickbed", &"monitor", &"lilies", &"coatchair", &"schooldesk", &"lens", &"teacherdesk", &"logdesk",
]

const ROOMS := {
	&"home": {
		"name": "Your House", "size": Vector2i(14, 9), "wall": Color("8fa3bb"), "floor": "wood",
		"things": [
			[&"window", Vector2(2.5, 1.6), "Grey. Only grey, as if the world forgot to finish drawing itself."],
			[&"calendar", Vector2(5.0, 1.5), "The days are crossed out, one by one. Then the crosses stop."],
			[&"photo", Vector2(8.0, 1.5), "A family photo. Where the faces should be, there's only fog."],
			[&"window", Vector2(10.4, 1.6), "Somewhere out there, a lighthouse turns."],
			[&"bed", Vector2(2.0, 4.6), "Your bed. The sheets are cold, as if nobody has slept here in a long time."],
			[&"desk", Vector2(6.0, 3.3), "A crayon drawing of a paper boat. A name is written on the sail. You can't read it."],
			[&"chair", Vector2(6.0, 4.2), ""],
			[&"bookshelf", Vector2(12.2, 3.3), "Picture books. Every one of them is about the sea."],
			[&"rug", Vector2(7.5, 6.6), ""],
			[&"table", Vector2(10.0, 6.4), "A plate and a cup. Only one of each."],
			[&"plant", Vector2(12.9, 8.1), "A plant. Somebody still waters it. Not you."],
			[&"lamp", Vector2(1.0, 8.1), ""],
		],
	},
	&"neighbour": {
		"name": "Next Door", "size": Vector2i(12, 8), "wall": Color("b39a98"), "floor": "dark",
		"things": [
			[&"window", Vector2(2.5, 1.6), "The curtains are open. Someone used to watch the street from here."],
			[&"clock", Vector2(6.0, 1.4), "The clock stopped at 4:12. In the morning, or at night?"],
			[&"photo", Vector2(8.2, 1.5), "An old woman and a yellow cat, both squinting into the sun."],
			[&"armchair", Vector2(3.0, 4.4), "An armchair, worn into the shape of someone who sat here every day."],
			[&"radio", Vector2(5.0, 3.3), "The radio hisses. Under the static, a song you almost know."],
			[&"bookshelf", Vector2(10.2, 3.3), "Letters tied with string, all to the same person. None were sent."],
			[&"rug", Vector2(6.0, 5.8), ""],
			[&"bowl", Vector2(8.5, 6.2), "A cat bowl, still half full. There's a kite painted on the side."],
			[&"plant", Vector2(10.9, 7.1), ""],
			[&"lamp", Vector2(1.0, 7.1), ""],
		],
	},
	&"toyshop": {
		"name": "Toy Shop", "size": Vector2i(14, 9), "wall": Color("c4b98e"), "floor": "check",
		"things": [
			[&"shelf", Vector2(3.0, 1.7), "Spinning tops, tin cars, a doll with no face."],
			[&"kites", Vector2(7.0, 1.5), "Kites hang from the ceiling. One string has been cut."],
			[&"shelf", Vector2(11.0, 1.7), "A jar of marbles. You know, somehow, that the blue one is lucky."],
			[&"counter", Vector2(7.0, 5.0), "A bell on the counter, and a sign: RING FOR SERVICE. Somebody has written underneath: NO NEED."],
			[&"stool", Vector2(9.5, 3.6), ""],
			[&"plant", Vector2(1.0, 8.1), ""],
			[&"plant", Vector2(12.9, 8.1), ""],
		],
	},
	&"umbrellas": {
		"name": "Umbrella Shop", "size": Vector2i(12, 8), "wall": Color("8e9fa8"), "floor": "dark",
		"things": [
			[&"window", Vector2(2.5, 1.6), "Rain runs down the glass, though you can't hear it."],
			[&"shelf", Vector2(9.0, 1.7), "Rain boots in a row, smallest to biggest. A red pair is missing."],
			[&"umbrellas", Vector2(2.0, 4.4), "Umbrellas of every colour. All of them are wet."],
			[&"umbrellas", Vector2(10.0, 4.4), "One umbrella is turned inside out, as if it gave up."],
			[&"counter", Vector2(6.0, 4.8), "A ledger lies open. The last sale: one small blue umbrella, for a child."],
			[&"rug", Vector2(6.0, 6.6), ""],
		],
	},
	&"ward": {
		"name": "Lull Hospital", "size": Vector2i(12, 8), "wall": Color("b8c8c4"), "floor": "check",
		"things": [
			[&"window", Vector2(2.5, 1.6), "The sea, and the rocks under the lighthouse. Someone has drawn the curtain halfway."],
			[&"calendar", Vector2(5.0, 1.5), "Every day this month has the same word written in it: MUM."],
			[&"clock", Vector2(9.5, 1.4), "4:12. The clock works. It just says 4:12 every time you look."],
			[&"coatchair", Vector2(3.2, 4.6), "A yellow raincoat hangs on the chair, still wet. It's exactly like yours."],
			[&"sickbed", Vector2(6.0, 5.0), "@ward_bed"],
			[&"monitor", Vector2(8.4, 3.6), "A machine beeps, slow and steady. Each beep, the fog outside shivers."],
			[&"lilies", Vector2(10.6, 3.6), "@ward_lilies"],
			[&"boot", Vector2(8.8, 6.6), "One red rain boot, crusted with salt. Where's the other one?"],
		],
	},
	&"classroom": {
		"name": "Lull School", "size": Vector2i(14, 9), "wall": Color("9fb29a"), "floor": "wood",
		"things": [
			[&"window", Vector2(1.9, 1.6), "From here you can see the whole harbour, and the ferry that never comes."],
			[&"board", Vector2(7.0, 1.6), "@class_board"],
			[&"clock", Vector2(11.0, 1.4), "Three minutes to the bell. It's been three minutes to the bell for a long time."],
			[&"photo", Vector2(12.6, 1.5), "The class photo. Two faces are missing: yours, and the one next to yours."],
			[&"teacherdesk", Vector2(7.0, 3.4), "A pile of reports. On top: WREN. DAYDREAMS. ALWAYS LOOKING AT THE SEA."],
			[&"schooldesk", Vector2(3.5, 5.0), "Your desk. Someone carved W + J into the lid."],
			[&"schooldesk", Vector2(5.8, 5.0), "Jun's desk. Inside, a paper boat, folded only halfway."],
			[&"schooldesk", Vector2(8.2, 5.0), ""],
			[&"schooldesk", Vector2(10.5, 5.0), ""],
			[&"schooldesk", Vector2(3.5, 7.2), ""],
			[&"schooldesk", Vector2(10.5, 7.2), ""],
			[&"bookshelf", Vector2(12.4, 4.2), "A play script: The Lighthouse Keeper. One line is underlined: I'll wait for you."],
			[&"plant", Vector2(1.0, 8.1), ""],
		],
	},
	&"lamproom": {
		"name": "The Lighthouse", "size": Vector2i(10, 8), "wall": Color("8f8aa6"), "floor": "dark",
		"things": [
			[&"window", Vector2(2.2, 1.6), "The rocks below. The waves never stop here, not even in a dream."],
			[&"window", Vector2(7.8, 1.6), "@light_window"],
			[&"lens", Vector2(5.0, 4.9), "The great lamp turns and turns. It has never once stopped looking for someone."],
			[&"logdesk", Vector2(2.4, 3.4), "The keeper's log. Last entry: 4:12. CHILD ON THE ROCKS. BOAT SENT. The pen went through the paper."],
			[&"chair", Vector2(2.4, 4.3), ""],
			[&"boot", Vector2(7.6, 6.4), "@light_boot"],
		],
	},
	&"books": {
		"name": "Bookshop", "size": Vector2i(14, 9), "wall": Color("9b8a74"), "floor": "wood",
		"things": [
			[&"bookshelf", Vector2(2.0, 3.3), "A whole shelf of diaries. The handwriting changes partway through each one."],
			[&"bookshelf", Vector2(5.0, 3.3), "Maps of this town. Each one is missing a different street."],
			[&"bookshelf", Vector2(9.0, 3.3), "Books about lighthouses, and the people who kept them."],
			[&"bookshelf", Vector2(12.0, 3.3), ""],
			[&"counter", Vector2(10.0, 6.6), "A bookmark on the counter: a pressed flower that still glows a little."],
			[&"armchair", Vector2(3.0, 6.6), "A book left open: How to Find Your Way in Fog. Every page after the first is blank."],
			[&"lamp", Vector2(4.6, 6.4), ""],
			[&"rug", Vector2(6.0, 7.4), ""],
		],
	},
}

## Every door in town: a room's id, or what you find when it won't open.
const DOORS := {
	&"home": &"home",
	&"neighbour": &"neighbour",
	&"shop_a": &"toyshop",
	&"shop_b": &"umbrellas",
	&"shop_c": &"books",
	&"house_a": "Locked. From inside, a sound like crying... no. It's only the rain.",
	&"house_b": "Locked. A note on the door says BACK SOON. The paper is yellow with age.",
	&"hospital": &"ward",
	&"school": &"classroom",
	&"lighthouse": &"lamproom",
}


static func is_wall(kind: StringName) -> bool:
	return kind in WALL_KINDS


static func is_flat(kind: StringName) -> bool:
	return kind in FLAT_KINDS
