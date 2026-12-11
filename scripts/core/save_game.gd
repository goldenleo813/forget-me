class_name SaveGame
extends RefCounted
## One save: what became of every memory, how thick the fog is, and where you were standing.

const PATH := "user://forgetme.save"


static func to_dict(book: MemoryBook, fog: FogField, pos: Vector2) -> Dictionary:
	var fates := {}
	for id: StringName in book.fate:
		fates[String(id)] = int(book.fate[id])
	var levels := {}
	for id: StringName in book.levels:
		levels[String(id)] = int(book.levels[id])
	var fogs := {}
	for d: StringName in fog.districts:
		fogs[String(d)] = fog.level(d)
	return { "version": 1, "fates": fates, "levels": levels, "fog": fogs, "pos": [pos.x, pos.y] }


## Puts a save back into the book and the fog. Returns where to stand.
static func apply(data: Dictionary, book: MemoryBook, fog: FogField) -> Vector2:
	var fates: Dictionary = data.get("fates", {})
	for k: String in fates:
		if book.fate.has(StringName(k)):
			book.fate[StringName(k)] = int(fates[k])
	book.levels.clear()
	var levels: Dictionary = data.get("levels", {})
	for k: String in levels:
		book.levels[StringName(k)] = int(levels[k])
	var fogs: Dictionary = data.get("fog", {})
	for k: String in fogs:
		var d := StringName(k)
		if fog.districts.has(d):
			fog.change(d, float(fogs[k]) - fog.level(d))
	var p: Array = data.get("pos", [TownMap.START.x, TownMap.START.y])
	return Vector2(float(p[0]), float(p[1]))


static func write(book: MemoryBook, fog: FogField, pos: Vector2) -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict(book, fog, pos)))


static func read() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return parsed if parsed is Dictionary else {}


static func exists() -> bool:
	return not read().is_empty()


static func erase() -> void:
	if FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
