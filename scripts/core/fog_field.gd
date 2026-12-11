class_name FogField
extends RefCounted
## How thick the fog is in each district of the town (0 = clear, 1 = solid).
## Keeping a memory thickens the fog where it belongs; remembering it clears it.

signal changed(district: StringName, level: float)

const GATE_THRESHOLD := 0.85   ## at or above this, the fog is a wall you can't walk into

var districts := {}   ## name -> { center: Vector3, radius: float, level: float }


func add(district: StringName, center: Vector3, radius: float, level: float) -> void:
	districts[district] = { "center": center, "radius": radius, "level": clampf(level, 0.0, 1.0) }


func level(district: StringName) -> float:
	return districts[district].level


func change(district: StringName, delta: float) -> void:
	if not districts.has(district):
		return
	var d: Dictionary = districts[district]
	d.level = clampf(d.level + delta, 0.0, 1.0)
	changed.emit(district, d.level)


func gate_open(district: StringName) -> bool:
	return level(district) < GATE_THRESHOLD


## Fog thickness felt at a point: a blend of nearby districts, weighted by closeness.
func density_at(p: Vector3) -> float:
	var total := 0.0
	var weight := 0.0
	var nearest := INF
	var nearest_level := 0.5
	for d: Dictionary in districts.values():
		var dist := Vector2(p.x - d.center.x, p.z - d.center.z).length()
		if dist < nearest:
			nearest = dist
			nearest_level = d.level
		var w := clampf(1.0 - dist / d.radius, 0.0, 1.0)
		w *= w
		total += w * d.level
		weight += w
	return total / weight if weight > 0.0 else nearest_level
