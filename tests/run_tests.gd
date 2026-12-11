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
	check(book.team() == [&"slamjaw", &"shellshy"], "team is the kept ones")
	check(book.count(MemoryBook.Fate.WILD) == 3, "three still wild")


func test_remembering_a_pier_memory_opens_the_shops_gate() -> void:
	var f := town()
	check(not f.gate_open(&"shops"), "shops start walled off by fog")
	MemoryBook.new().remember(&"kitecat", f)
	check(f.gate_open(&"shops"), "remembering Kitecat thins the shops fog enough to walk in")
