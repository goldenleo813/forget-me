class_name TownBuilder
extends RefCounted
## Builds the harbour town of Lull out of simple shapes: a pier, a street of shops, a lighthouse.
## (Grey-box art for the prototype; the real look comes later.)

const PIER_CENTER := Vector3(0, 0, 18)
const SHOPS_CENTER := Vector3(0, 0, -12)
const START := Vector3(0, 0.6, 28)
const GATE_Z := 6.0   ## where the pier meets the street of shops

## Where each memory wanders.
const SPAWNS := {
	&"kitecat": Vector3(-2.5, 0, 22),
	&"drizzlet": Vector3(2.5, 0, 13),
	&"lanternheart": Vector3(0, 0, 33),
	&"slamjaw": Vector3(-3, 0, -4),
	&"hushmoth": Vector3(3, 0, -16),
	&"shellshy": Vector3(-2, 0, -26),
}

var root: Node3D
var gate: StaticBody3D
var gate_mesh: MeshInstance3D
var rng := RandomNumberGenerator.new()


func build(parent: Node3D) -> void:
	rng.seed = 7
	root = Node3D.new()
	root.name = "Town"
	parent.add_child(root)

	# Water all around.
	var water := _mesh(PlaneMesh.new(), Color(0.08, 0.12, 0.16), Vector3(0, -1.2, 0))
	(water.mesh as PlaneMesh).size = Vector2(300, 300)
	water.material_override.roughness = 0.15
	water.material_override.metallic = 0.3

	# The street of shops: cobbles, kerbs, houses either side.
	_box(Vector3(26, 1, 40), Color(0.32, 0.31, 0.3), Vector3(0, -0.5, -12))
	for side in [-1, 1]:
		_box(Vector3(1, 0.25, 40), Color(0.42, 0.41, 0.39), Vector3(side * 4.5, 0.12, -12))
		var z := 4.0
		while z > -32.0:
			_house(Vector3(side * 9.5, 0, z), side)
			z -= rng.randf_range(6.5, 8.0)
		for lz in [0.0, -10.0, -20.0, -30.0]:
			_lamp(Vector3(side * 4.2, 0, lz + side * 2.5))
	_box(Vector3(26, 10, 1), Color(0.24, 0.24, 0.26), Vector3(0, 5, -32.5))   # the far end of the street

	# The pier: planks over the water, posts, crates, a railing.
	_box(Vector3(9, 0.6, 30), Color(0.36, 0.27, 0.19), Vector3(0, -0.3, 21))
	for z in range(7, 36, 4):
		for side in [-1, 1]:
			_box(Vector3(0.4, 3.0, 0.4), Color(0.25, 0.19, 0.13), Vector3(side * 4.3, -1.0, z))
			_box(Vector3(0.12, 0.9, 4.0), Color(0.3, 0.23, 0.16), Vector3(side * 4.4, 0.45, z + 2))
	for c in [Vector3(-3, 0, 17), Vector3(-2.6, 0, 18.1), Vector3(3.2, 0, 25), Vector3(-3.3, 0, 30)]:
		_box(Vector3(1, 1, 1), Color(0.45, 0.34, 0.22), c + Vector3(0, 0.5, 0))
	_lamp(Vector3(-3.6, 0, 9))
	_lamp(Vector3(3.6, 0, 20))

	# The lighthouse at the end of the pier.
	var tower_mesh := CylinderMesh.new()
	tower_mesh.top_radius = 1.5
	tower_mesh.bottom_radius = 2.1
	tower_mesh.height = 12
	var tower_shape := CylinderShape3D.new()
	tower_shape.radius = 2.1
	tower_shape.height = 12
	_solid(_mesh(tower_mesh, Color(0.85, 0.83, 0.78), Vector3(0, 6, 38.5)), tower_shape)
	_box(Vector3(9, 0.6, 5), Color(0.36, 0.27, 0.19), Vector3(0, -0.3, 38.5))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 12.5, 38.5)
	lamp.light_color = Color(1.0, 0.9, 0.65)
	lamp.light_energy = 3.0
	lamp.omni_range = 18
	root.add_child(lamp)

	# The fog gate between the pier and the shops.
	gate = StaticBody3D.new()
	gate.position = Vector3(0, 2, GATE_Z)
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(9, 4, 1.5)
	gate.add_child(shape)
	gate_mesh = MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(9, 4, 1.5)
	gate_mesh.mesh = gm
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.82, 0.84, 0.86, 0.85)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	gate_mesh.material_override = mat
	gate.add_child(gate_mesh)
	root.add_child(gate)


func set_gate(open: bool, thickness: float) -> void:
	gate.get_child(0).set_deferred("disabled", open)
	var mat := gate_mesh.material_override as StandardMaterial3D
	mat.albedo_color.a = 0.0 if open else clampf(0.55 + thickness * 0.4, 0.0, 0.95)
	gate_mesh.visible = not open


func _house(at: Vector3, side: int) -> void:
	var w := rng.randf_range(5.0, 6.5)
	var h := rng.randf_range(4.5, 8.5)
	var tint := rng.randf_range(0.0, 1.0)
	var col := Color(0.5, 0.46, 0.42).lerp(Color(0.42, 0.45, 0.5), tint)
	_box(Vector3(6, h, w), col, at + Vector3(0, h / 2, 0))
	var roof := _mesh(PrismMesh.new(), Color(0.28, 0.2, 0.2), at + Vector3(0, h + 1.0, 0))
	(roof.mesh as PrismMesh).size = Vector3(6.6, 2.0, w + 0.4)
	# A door and a lit window facing the street.
	var face := at + Vector3(-side * 3.02, 0, 0)
	var door := _mesh(BoxMesh.new(), Color(0.2, 0.14, 0.1), face + Vector3(0, 1.1, 0))
	(door.mesh as BoxMesh).size = Vector3(0.1, 2.2, 1.2)
	if rng.randf() < 0.6:
		var win := _mesh(BoxMesh.new(), Color(1.0, 0.82, 0.5), face + Vector3(0, 3.3, rng.randf_range(-1.5, 1.5)))
		(win.mesh as BoxMesh).size = Vector3(0.1, 1.0, 1.2)
		var m := win.material_override as StandardMaterial3D
		m.emission_enabled = true
		m.emission = Color(1.0, 0.75, 0.4)
		m.emission_energy_multiplier = 1.6


func _lamp(at: Vector3) -> void:
	_box(Vector3(0.18, 3.4, 0.18), Color(0.15, 0.15, 0.17), at + Vector3(0, 1.7, 0))
	var bulb := _mesh(SphereMesh.new(), Color(1.0, 0.85, 0.55), at + Vector3(0, 3.5, 0))
	(bulb.mesh as SphereMesh).radius = 0.22
	(bulb.mesh as SphereMesh).height = 0.44
	var m := bulb.material_override as StandardMaterial3D
	m.emission_enabled = true
	m.emission = Color(1.0, 0.8, 0.5)
	m.emission_energy_multiplier = 3.0
	var light := OmniLight3D.new()
	light.position = at + Vector3(0, 3.3, 0)
	light.light_color = Color(1.0, 0.8, 0.55)
	light.light_energy = 1.6
	light.omni_range = 7.5
	root.add_child(light)


func _mesh(mesh: Mesh, color: Color, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mi.material_override = mat
	mi.position = at
	root.add_child(mi)
	return mi


func _box(size: Vector3, color: Color, at: Vector3) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := _mesh(bm, color, at)
	var shape := BoxShape3D.new()
	shape.size = size
	_solid(mi, shape)
	return mi


## Moves a mesh under a static body with the given collision shape, keeping it where it was.
func _solid(mi: MeshInstance3D, shape: Shape3D) -> void:
	var body := StaticBody3D.new()
	body.position = mi.position
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	root.remove_child(mi)
	mi.position = Vector3.ZERO
	body.add_child(mi)
	root.add_child(body)
