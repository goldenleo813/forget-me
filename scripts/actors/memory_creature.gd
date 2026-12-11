class_name MemoryCreature
extends Node3D
## A memory, wandering the fog near where it happened. Touch it to face it.

const WANDER_RADIUS := 3.0
const SPEED := 1.3
const TOUCH_RANGE := 1.3

var wander := true            ## off during a fight
var cooldown := 0.0           ## after you run away, it won't start another fight for a moment
var id: StringName
var data: Dictionary
var home: Vector3
var body: Node3D
var _target: Vector3
var _wait := 0.0
var _t := 0.0


func setup(memory_id: StringName, at: Vector3) -> void:
	id = memory_id
	data = MemoryBook.get_data(memory_id)
	home = at
	position = at
	_target = at
	name = String(data.name)
	body = _build(data.type)
	add_child(body)
	_t = randf() * 10.0


func _process(delta: float) -> void:
	_t += delta
	cooldown = maxf(0.0, cooldown - delta)
	body.position.y = 0.55 + sin(_t * 2.4) * 0.12
	if not wander:
		return
	if _wait > 0.0:
		_wait -= delta
	else:
		var to := _target - position
		to.y = 0
		if to.length() < 0.2:
			_wait = randf_range(0.6, 2.0)
			var a := randf() * TAU
			_target = home + Vector3(cos(a), 0, sin(a)) * randf_range(0.5, WANDER_RADIUS)
		else:
			position += to.normalized() * SPEED * delta
			body.rotation.y = lerp_angle(body.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-6.0 * delta))


func touching(p: Vector3) -> bool:
	return cooldown <= 0.0 and Vector2(p.x - position.x, p.z - position.z).length() < TOUCH_RANGE and absf(p.y - position.y) < 2.0


## Each emotion gets its own silhouette on a round body.
func _build(type: StringName) -> Node3D:
	var root := Node3D.new()
	var col: Color = MemoryBook.TYPES[type]
	var core := _sphere(0.42, col, Vector3.ZERO, 0.6)
	root.add_child(core)
	for x in [-0.14, 0.14]:
		root.add_child(_sphere(0.07, Color(0.06, 0.06, 0.08), Vector3(x, 0.08, -0.37)))
	match type:
		&"joy":       # cat ears and a kite-string tail
			for x in [-0.22, 0.22]:
				root.add_child(_cone(0.12, 0.3, col, Vector3(x, 0.42, 0), Vector3.ZERO))
			root.add_child(_cone(0.04, 1.2, Color(0.95, 0.95, 0.9), Vector3(0, 0.4, 0.8), Vector3(-70, 0, 0)))
		&"sorrow":    # a bare umbrella frame for a crest
			root.add_child(_cone(0.45, 0.25, Color(0.3, 0.38, 0.5), Vector3(0, 0.55, 0), Vector3.ZERO))
		&"anger":     # spikes
			for i in 6:
				var a := i * TAU / 6.0
				root.add_child(_cone(0.09, 0.35, Color(0.7, 0.2, 0.15), Vector3(cos(a) * 0.32, 0.25, sin(a) * 0.32), Vector3(0, 0, 0)))
		&"fear":      # big ear-wings
			for x in [-1, 1]:
				var wing := _sphere(0.3, col.darkened(0.3), Vector3(x * 0.5, 0.15, 0.05))
				wing.scale = Vector3(1.2, 1.4, 0.25)
				root.add_child(wing)
		&"shame":     # hides behind a shell
			var shell := _sphere(0.5, Color(0.8, 0.72, 0.62), Vector3(0, 0.05, 0.12))
			shell.scale = Vector3(1.05, 1.05, 0.8)
			root.add_child(shell)
		&"self":      # a folded paper-boat hat with your name on it
			var hat := MeshInstance3D.new()
			var pm := PrismMesh.new()
			pm.size = Vector3(0.75, 0.38, 0.32)
			hat.mesh = pm
			hat.position = Vector3(0, 0.5, 0)
			hat.rotation_degrees.y = 90
			var hm := StandardMaterial3D.new()
			hm.albedo_color = Color(0.97, 0.96, 0.9)
			hat.material_override = hm
			root.add_child(hat)
		&"love":      # a glowing heart-lamp in its chest
			var glow := _sphere(0.14, Color(1.0, 0.9, 0.6), Vector3(0, -0.05, -0.36), 3.0)
			root.add_child(glow)
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.8, 0.6)
			light.omni_range = 4.0
			light.light_energy = 1.4
			light.position = Vector3(0, 0, -0.6)
			root.add_child(light)
	return root


func _sphere(r: float, c: Color, at: Vector3, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2
	mi.mesh = m
	mi.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 0.6
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = c
		mat.emission_energy_multiplier = glow
	mi.material_override = mat
	return mi


func _cone(r: float, h: float, c: Color, at: Vector3, rot_deg: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = r
	m.height = h
	mi.mesh = m
	mi.position = at
	mi.rotation_degrees = rot_deg
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mi.material_override = mat
	return mi
