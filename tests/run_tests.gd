extends SceneTree
## Headless tests: godot --headless --script res://tests/run_tests.gd

var failures := 0
var passes := 0


func _init() -> void:
	for t in [
		"test_density_is_the_district_level_at_its_centre",
		"test_density_blends_between_districts",
		"test_keeping_thickens_fog_remembering_clears_it",
		"test_links_spread_a_little_fog",
		"test_a_memory_resolves_only_once",
		"test_kept_memories_form_the_team",
		"test_remembering_a_pier_memory_opens_the_shops_gate",
		"test_emotions_go_round_in_a_circle",
		"test_a_good_press_hits_harder_and_braces_better",
		"test_same_type_moves_hit_harder",
		"test_the_faster_memory_moves_first",
		"test_wild_memories_pick_the_move_that_hurts_most",
		"test_rhythm_grades",
		"test_a_fight_takes_a_few_hits",
		"test_every_memory_has_stats_and_real_moves",
		"test_every_move_has_echo_phrases_that_fit_a_bar",
		"test_a_press_matches_the_nearest_open_note",
		"test_an_echo_is_graded_on_every_note",
		"test_every_door_leads_somewhere_or_says_why_not",
		"test_rooms_fit_their_things",
		"test_the_game_ends_only_when_every_memory_is_settled",
		"test_what_you_kept_decides_the_ending",
		"test_letting_go_of_a_kept_memory_remembers_it",
		"test_remembering_makes_your_team_stronger",
		"test_a_save_brings_everything_back",
	]:
		call(t)
	print("%d passed, %d failed" % [passes, failures])
	quit(1 if failures > 0 else 0)


func check(cond: bool, what: String) -> void:
	if cond:
		passes += 1
	else:
		failures += 1
		push_error("FAIL: " + what)
		print("FAIL: " + what)


func town() -> FogField:
	var f := FogField.new()
	f.add(&"pier", Vector3(0, 0, 18), 16.0, 0.5)
	f.add(&"shops", Vector3(0, 0, -12), 22.0, 0.9)
	return f


func test_density_is_the_district_level_at_its_centre() -> void:
	var f := town()
	check(is_equal_approx(f.density_at(Vector3(0, 0, 18)), 0.5), "pier centre density")
	check(is_equal_approx(f.density_at(Vector3(0, 0, -12)), 0.9), "shops centre density")


func test_density_blends_between_districts() -> void:
	var f := town()
	var mid := f.density_at(Vector3(0, 0, 4))
	check(mid > 0.5 and mid < 0.9, "between districts the fog is in between (%f)" % mid)


func test_keeping_thickens_fog_remembering_clears_it() -> void:
	var f := town()
	var book := MemoryBook.new()
	book.keep(&"lanternheart", f)
	check(is_equal_approx(f.level(&"pier"), 0.85), "keep adds fog")
	book.remember(&"drizzlet", f)
	check(is_equal_approx(f.level(&"pier"), 0.5), "remember clears fog")


func test_links_spread_a_little_fog() -> void:
	var f := town()
	MemoryBook.new().remember(&"kitecat", f)
	check(is_equal_approx(f.level(&"shops"), 0.75), "a linked district clears a little")


func test_a_memory_resolves_only_once() -> void:
	var f := town()
	var book := MemoryBook.new()
	book.keep(&"kitecat", f)
	book.remember(&"kitecat", f)
	check(book.fate[&"kitecat"] == MemoryBook.Fate.KEPT, "second choice ignored")
	check(is_equal_approx(f.level(&"pier"), 0.85), "fog changed once")


func test_kept_memories_form_the_team() -> void:
	var f := town()
	var book := MemoryBook.new()
	book.keep(&"slamjaw", f)
	book.remember(&"hushmoth", f)
	book.keep(&"shellshy", f)
	check(book.team() == [&"paperboat", &"slamjaw", &"shellshy"], "team is the starter plus the kept ones")
	check(book.count(MemoryBook.Fate.WILD) == MemoryBook.wild_ids().size() - 3, "the rest still wild")


func test_remembering_a_pier_memory_opens_the_shops_gate() -> void:
	var f := town()
	check(not f.gate_open(&"shops"), "shops start walled off by fog")
	MemoryBook.new().remember(&"kitecat", f)
	check(f.gate_open(&"shops"), "remembering Kitecat thins the shops fog enough to walk in")


func test_emotions_go_round_in_a_circle() -> void:
	check(Battle.type_mult(&"joy", &"sorrow") == Battle.STRONG, "joy beats sorrow")
	check(Battle.type_mult(&"sorrow", &"joy") == Battle.WEAK, "and not the other way")
	check(Battle.type_mult(&"love", &"joy") == Battle.STRONG, "love beats joy (the circle closes)")
	check(Battle.type_mult(&"joy", &"fear") == 1.0, "far apart: neutral")
	check(Battle.type_mult(&"self", &"anger") == 1.0, "your own memory is neutral")


func test_a_good_press_hits_harder_and_braces_better() -> void:
	var a := Battle.Fighter.new(&"paperboat", 5)
	var d := Battle.Fighter.new(&"hushmoth", 5)
	var plain := Battle.damage(a, d, &"fold")
	var perfect := Battle.damage(a, d, &"fold", Rhythm.attack_mult(Rhythm.Grade.PERFECT))
	var braced := Battle.damage(a, d, &"fold", 1.0, Rhythm.defend_mult(Rhythm.Grade.PERFECT))
	check(perfect > plain and braced < plain, "perfect %d > plain %d > braced %d" % [perfect, plain, braced])


func test_same_type_moves_hit_harder() -> void:
	var cat := Battle.Fighter.new(&"kitecat", 5)
	var boat := Battle.Fighter.new(&"paperboat", 5)
	check(Battle.damage(cat, boat, &"kite_dive") > Battle.damage(boat, boat, &"kite_dive") * 1.05, "Kitecat's own move")


func test_the_faster_memory_moves_first() -> void:
	var moth := Battle.Fighter.new(&"hushmoth", 5)
	var shell := Battle.Fighter.new(&"shellshy", 5)
	check(Battle.first(shell, moth) == moth, "the moth is quicker")


func test_wild_memories_pick_the_move_that_hurts_most() -> void:
	var cat := Battle.Fighter.new(&"kitecat", 5)
	var rain := Battle.Fighter.new(&"drizzlet", 5)
	check(Battle.ai_move(cat, rain) == &"kite_dive", "joy move on sorrow")
	var heart := Battle.Fighter.new(&"lanternheart", 5)
	check(Battle.ai_move(rain, heart) == &"downpour", "own move when nothing is weak")


func test_rhythm_grades() -> void:
	check(Rhythm.grade(0.0) == Rhythm.Grade.PERFECT, "on the beat")
	check(Rhythm.grade(-0.1) == Rhythm.Grade.GOOD, "a little early")
	check(Rhythm.grade(0.2) == Rhythm.Grade.MISS, "too late")


func test_a_fight_takes_a_few_hits() -> void:
	# Paperboat against a wild memory of a similar level: about three plain hits, two perfect ones.
	var boat := Battle.Fighter.new(&"paperboat", 5)
	for id: StringName in [&"kitecat", &"drizzlet", &"slamjaw", &"hushmoth", &"shellshy", &"lanternheart"]:
		var wild := Battle.Fighter.new(id, 6)
		var plain := ceili(float(wild.max_hp) / Battle.damage(boat, wild, &"fold"))
		var perfect := ceili(float(wild.max_hp) / Battle.damage(boat, wild, &"fold", 1.5))
		check(plain >= 2 and plain <= 5, "%s takes %d plain hits" % [id, plain])
		check(perfect < plain, "%s: perfect presses shorten the fight (%d)" % [id, perfect])
		var back := ceili(float(boat.max_hp) / Battle.damage(wild, boat, Battle.ai_move(wild, boat)))
		check(back >= 2, "%s needs %d hits to beat Paperboat" % [id, back])


func test_every_memory_has_stats_and_real_moves() -> void:
	for m: Dictionary in MemoryBook.DATA:
		check(m.stats.size() == 4, "%s has 4 stats" % m.id)
		for mv: StringName in m.moves:
			check(Battle.MOVES.has(mv), "%s knows a real move %s" % [m.id, mv])


func test_every_move_has_echo_phrases_that_fit_a_bar() -> void:
	for move: StringName in Battle.MOVES:
		check(Rhythm.PHRASES.has(move), "%s has echo phrases" % move)
		for ph: Array in Rhythm.PHRASES.get(move, []):
			check(ph.size() >= 3, "%s phrase has at least 3 notes" % move)
			var ok := true
			for i in ph.size():
				ok = ok and ph[i] >= 0.0 and ph[i] < Rhythm.BAR_BEATS
				if i > 0:
					ok = ok and ph[i] - ph[i - 1] >= 0.5
			check(ok, "%s phrase %s fits a bar with room between notes" % [move, ph])
	check(Rhythm.phrase(&"fold", 4) == Rhythm.phrase(&"fold", 1), "picks wrap around")


func test_a_press_matches_the_nearest_open_note() -> void:
	var notes := [1.0, 1.25, 2.0]
	check(Rhythm.match_press(notes, [-1, -1, -1], 1.02) == 0, "press near the first note")
	check(Rhythm.match_press(notes, [0, -1, -1], 1.1) == 1, "a judged note is skipped")
	check(Rhythm.match_press(notes, [-1, -1, -1], 1.6) == -1, "a press between notes is a stray")


func test_an_echo_is_graded_on_every_note() -> void:
	var P := Rhythm.Grade.PERFECT
	var G := Rhythm.Grade.GOOD
	var M := Rhythm.Grade.MISS
	check(Rhythm.combine([P, P, P, P], 0) == P, "all perfect")
	check(Rhythm.combine([P, P, P, G], 0) == P, "one good still perfect")
	check(Rhythm.combine([P, G, G, M], 0) == G, "mixed is good")
	check(Rhythm.combine([P, M, M, M], 0) == M, "mostly missed is a miss")
	check(Rhythm.combine([P, P, P, P], 3) == G, "mashing costs you")
	check(Rhythm.combine([], 0) == M, "nothing to echo")


func test_every_door_leads_somewhere_or_says_why_not() -> void:
	for door: StringName in Rooms.DOORS:
		var d: Variant = Rooms.DOORS[door]
		if d is StringName:
			check(Rooms.ROOMS.has(d), "%s opens into a room that exists" % door)
		else:
			check(d is String and (d as String).length() > 10, "%s says why it won't open" % door)
	var open := 0
	for d in Rooms.DOORS.values():
		open += 1 if d is StringName else 0
	check(open >= 3, "at least three rooms to go into")


func test_rooms_fit_their_things() -> void:
	for id: StringName in Rooms.ROOMS:
		var room: Dictionary = Rooms.ROOMS[id]
		var size: Vector2i = room.size
		var lookable := 0
		for t: Array in room.things:
			var kind: StringName = t[0]
			var at: Vector2 = t[1]
			check(kind in Rooms.KINDS, "%s: %s is a kind of thing we can draw" % [id, kind])
			check(at.x > 0.0 and at.x < size.x, "%s: %s is inside the walls left to right" % [id, kind])
			if Rooms.is_wall(kind):
				check(at.y <= 2.0, "%s: %s hangs on the back wall" % [id, kind])
			else:
				check(at.y > 2.0 and at.y <= size.y - 0.8, "%s: %s stands on the floor" % [id, kind])
			if (t[2] as String) != "":
				lookable += 1
		check(lookable >= 3, "%s has at least three things to look at" % id)
		check(room.name != "", "%s has a name" % id)


func _settle(kept: Array) -> MemoryBook:
	var book := MemoryBook.new()
	var fog := FogField.new()
	fog.add(&"pier", Vector3.ZERO, 100.0, 0.5)
	fog.add(&"shops", Vector3(500, 0, 0), 100.0, 0.5)
	for id in MemoryBook.wild_ids():
		if kept.has(id):
			book.keep(id, fog)
		else:
			book.remember(id, fog)
	return book


func test_the_game_ends_only_when_every_memory_is_settled() -> void:
	var book := MemoryBook.new()
	var fog := FogField.new()
	var ids := MemoryBook.wild_ids()
	check(ids.size() == 9 and ids[-1] == MemoryBook.SHADOW, "nine memories to meet, the Shadow last")
	check(not Endings.all_settled(book) and not book.shadow_ready(), "a new game isn't over, and the Shadow hides")
	for id in ids.slice(0, ids.size() - 1):
		book.remember(id, fog)
	check(book.shadow_ready(), "the Shadow comes out once everything else is settled")
	check(not Endings.all_settled(book), "but it isn't over until the Shadow is settled too")
	book.keep(MemoryBook.SHADOW, fog)
	check(Endings.all_settled(book), "all nine settled means over")


func test_what_you_kept_decides_the_ending() -> void:
	check(Endings.pick(_settle([])) == &"home", "remember everything: waking")
	check(Endings.pick(_settle([&"kitecat"])) == &"home", "keep one: waking")
	check(Endings.pick(_settle([&"kitecat", &"shellshy"])) == &"between", "keep two: low tide")
	check(Endings.pick(_settle([&"kitecat", &"shellshy", &"hushmoth"])) == &"fog", "keep three (a full team): fog person")
	check(Endings.pick(_settle([&"lanternheart"])) == &"lighthouse", "keep only the promise: the lighthouse")
	check(Endings.pick(_settle([&"undertow"])) == &"together", "keep only the Shadow: the two of us")
	check(Endings.pick(_settle([&"undertow", &"kitecat"])) == &"between", "the Shadow plus another: low tide")
	check(MemoryBook.TEAM_MAX - 1 == 3, "a full team is three kept memories plus the paper boat")
	for e: StringName in Endings.ENDINGS:
		check(Endings.ENDINGS[e].lines.size() >= 5, "%s has its scene" % e)


func test_letting_go_of_a_kept_memory_remembers_it() -> void:
	var book := MemoryBook.new()
	var fog := FogField.new()
	fog.add(&"pier", Vector3.ZERO, 100.0, 0.5)
	fog.add(&"shops", Vector3(500, 0, 0), 100.0, 0.5)
	book.keep(&"kitecat", fog, 7)
	var thick := fog.level(&"pier")
	book.release(&"kitecat", fog)
	check(book.fate[&"kitecat"] == MemoryBook.Fate.REMEMBERED, "let go means remembered")
	check(fog.level(&"pier") < thick, "and the fog it brought lifts")
	check(not book.team().has(&"kitecat"), "and it leaves your team")
	book.release(MemoryBook.STARTER, fog)
	check(book.team().has(MemoryBook.STARTER), "you can't let go of the paper boat")


func test_remembering_makes_your_team_stronger() -> void:
	var book := MemoryBook.new()
	var fog := FogField.new()
	check(book.level_of(MemoryBook.STARTER) == MemoryBook.STARTER_LEVEL, "the paper boat starts at its level")
	book.remember(&"kitecat", fog)
	book.remember(&"drizzlet", fog)
	check(book.level_of(MemoryBook.STARTER) == MemoryBook.STARTER_LEVEL + 2, "two remembered: two levels up")
	book.keep(&"slamjaw", fog, 6)
	check(book.level_of(&"slamjaw") == 8, "kept memories grow too")
	check(book.top_level() == 8, "the strongest on the team")


func test_a_save_brings_everything_back() -> void:
	var book := MemoryBook.new()
	var fog := town()
	book.keep(&"kitecat", fog, 7)
	book.remember(&"drizzlet", fog)
	var data := SaveGame.to_dict(book, fog, Vector2(120, 340))
	data = JSON.parse_string(JSON.stringify(data))      # as it would come back from the file
	var book2 := MemoryBook.new()
	var fog2 := town()
	var pos := SaveGame.apply(data, book2, fog2)
	check(book2.fate[&"kitecat"] == MemoryBook.Fate.KEPT, "kept stays kept")
	check(book2.fate[&"drizzlet"] == MemoryBook.Fate.REMEMBERED, "remembered stays remembered")
	check(book2.fate[&"slamjaw"] == MemoryBook.Fate.WILD, "wild stays wild")
	check(book2.level_of(&"kitecat") == book.level_of(&"kitecat"), "levels come back")
	check(is_equal_approx(fog2.level(&"pier"), fog.level(&"pier")), "the fog comes back")
	check(pos.is_equal_approx(Vector2(120, 340)), "and so do you")
