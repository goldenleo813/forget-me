extends Node3D
## Wires the prototype together: the town, the fog, the player, the memories and the HUD.

const FOG_CLEAR := 0.012
const FOG_THICK := 0.11

var fog := FogField.new()
var book := MemoryBook.new()
var town := TownBuilder.new()
var player: Player
var cam: FollowCamera
var hud: Hud
var battle: BattleScene
var battle_ui: BattleUI
var env: Environment
var creatures: Array[MemoryCreature] = []
var meeting: MemoryCreature
var _fog_now := 0.5

# Capture mode, for screenshots: -- --capture=<file.png> [--frames=N] [--at=x,y,z] [--yaw=rad] [--encounter=id]
var _capture_path := ""
var _capture_frames := 90
var _report := false


func _ready() -> void:
	_setup_input()
	fog.add(&"pier", TownBuilder.PIER_CENTER, 18.0, 0.45)
	fog.add(&"shops", TownBuilder.SHOPS_CENTER, 24.0, 0.9)

	_setup_environment()
	town.build(self)

	player = Player.new()
	player.position = TownBuilder.START
	add_child(player)
	cam = FollowCamera.new()
	cam.target = player
	add_child(cam)

	for id: StringName in TownBuilder.SPAWNS:
		var c := MemoryCreature.new()
		c.setup(id, TownBuilder.SPAWNS[id])
		add_child(c)
		creatures.append(c)

	hud = Hud.new()
	add_child(hud)
	hud.chose.connect(_on_chose)
	battle_ui = BattleUI.new()
	add_child(battle_ui)
	battle = BattleScene.new()
	add_child(battle)
	battle.setup(battle_ui, cam, player, book)
	_refresh_gate()
	fog.changed.connect(func(_d, _l): _refresh_gate())
	_parse_capture_args()


func _process(delta: float) -> void:
	# The fog you're standing in eases toward the local density.
	var target := fog.density_at(player.global_position)
	_fog_now = lerpf(_fog_now, target, 1.0 - exp(-2.0 * delta))
	env.fog_density = lerpf(FOG_CLEAR, FOG_THICK, _fog_now * _fog_now)
	var district := "pier" if player.global_position.z > TownBuilder.GATE_Z else "shops"
	hud.set_status(book.team(), fog.level(StringName(district)), district)

	if meeting == null and not hud.is_open() and not _fighting:
		player.frozen = false
		for c in creatures:
			if c.visible and c.touching(player.global_position):
				_fight(c)
				break
	elif meeting != null and not hud.is_open() and not _fighting:
		meeting = null

	if _capture_path != "":
		_capture_frames -= 1
		if _capture_frames <= 0:
			get_viewport().get_texture().get_image().save_png(_capture_path)
			print("captured ", _capture_path)
			get_tree().quit()


var _fighting := false


## Touching a memory starts a fight. Wear it down, and then you choose: keep it, or remember it.
func _fight(c: MemoryCreature) -> void:
	meeting = c
	_fighting = true
	player.frozen = true
	player.velocity = Vector3.ZERO
	hud.show_status(false)
	var level := 3 + roundi(fog.density_at(c.global_position) * 6.0)   # thicker fog, stronger memories
	_meeting_level = level
	var result := await battle.run(c, level)
	if _report:
		print("BATTLE %s vs %s Lv%d -> %s" % [book.team(), c.id, level, BattleScene.Result.keys()[result]])
		get_tree().quit()
		return
	_fighting = false
	hud.show_status(true)
	match result:
		BattleScene.Result.WON:
			c.wander = false
			var to := c.global_position - player.global_position
			cam.yaw = atan2(-to.x, -to.z) + 0.55
			hud.show_encounter(c.data, book.team_full())
		BattleScene.Result.RAN:
			c.cooldown = 3.0
			meeting = null
		BattleScene.Result.LOST:
			c.cooldown = 3.0
			meeting = null
			player.global_position = TownBuilder.START
			cam.global_position = player.global_position + Vector3.UP * 1.2
			cam.yaw = 0.0


var _meeting_level := 5


func _on_chose(kept: bool) -> void:
	if meeting == null:
		return
	if kept:
		book.keep(meeting.id, fog, _meeting_level)
	else:
		book.remember(meeting.id, fog)
	hud.show_result(meeting.data, kept)
	var c := meeting
	var t := create_tween()
	t.tween_property(c, "scale", Vector3.ONE * (0.01 if not kept else 0.4), 0.6)
	t.tween_callback(func(): c.visible = false)


func _refresh_gate() -> void:
	town.set_gate(fog.gate_open(&"shops"), fog.level(&"shops"))


func _setup_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.58, 0.6)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.58, 0.62)
	env.ambient_light_energy = 0.55
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.62, 0.65, 0.68)
	env.fog_density = 0.05
	env.fog_sky_affect = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 0.45
	sun.light_color = Color(0.85, 0.88, 0.95)
	sun.shadow_enabled = true
	add_child(sun)


func _setup_input() -> void:
	_bind(&"move_left", [KEY_A, KEY_LEFT], [JOY_AXIS_LEFT_X, -1])
	_bind(&"move_right", [KEY_D, KEY_RIGHT], [JOY_AXIS_LEFT_X, 1])
	_bind(&"move_forward", [KEY_W, KEY_UP], [JOY_AXIS_LEFT_Y, -1])
	_bind(&"move_back", [KEY_S, KEY_DOWN], [JOY_AXIS_LEFT_Y, 1])
	_bind(&"cam_left", [KEY_Q], [JOY_AXIS_RIGHT_X, -1])
	_bind(&"cam_right", [KEY_E], [JOY_AXIS_RIGHT_X, 1])
	_bind(&"jump", [KEY_SPACE], [], JOY_BUTTON_A)
	_bind(&"run", [KEY_SHIFT], [], JOY_BUTTON_X)
	_bind(&"keep", [KEY_K], [], JOY_BUTTON_LEFT_SHOULDER)
	_bind(&"remember", [KEY_R], [], JOY_BUTTON_RIGHT_SHOULDER)


func _bind(action: StringName, keys: Array, axis: Array, button := -1) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.2)
	for k: int in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	if axis.size() == 2:
		var j := InputEventJoypadMotion.new()
		j.axis = axis[0]
		j.axis_value = axis[1]
		InputMap.action_add_event(action, j)
	if button >= 0:
		var b := InputEventJoypadButton.new()
		b.button_index = button
		InputMap.action_add_event(action, b)


func _parse_capture_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capture="):
			_capture_path = a.trim_prefix("--capture=")
		elif a.begins_with("--frames="):
			_capture_frames = int(a.trim_prefix("--frames="))
		elif a.begins_with("--at="):
			var p := a.trim_prefix("--at=").split(",")
			player.position = Vector3(float(p[0]), float(p[1]), float(p[2]))
			cam.global_position = player.position + Vector3.UP * 1.2
		elif a.begins_with("--yaw="):
			cam.yaw = float(a.trim_prefix("--yaw="))
		elif a.begins_with("--remember="):
			for id in a.trim_prefix("--remember=").split(","):
				book.remember(StringName(id), fog)
				for c in creatures:
					if c.id == StringName(id):
						c.visible = false
		elif a == "--report":
			_report = true
		elif a.begins_with("--fog="):
			var lv := float(a.trim_prefix("--fog="))
			fog.change(&"pier", lv - fog.level(&"pier"))
		elif a.begins_with("--autobattle="):
			var parts := a.trim_prefix("--autobattle=").split(",")   # action,grade
			battle_ui.auto_pick = int(parts[0])
			battle_ui.auto_grade = int(parts[1])
		elif a.begins_with("--encounter="):
			var id := StringName(a.trim_prefix("--encounter="))
			for c in creatures:
				if c.id == id:
					player.position = c.position + Vector3(0, 0.6, 0.9)
					cam.global_position = player.position + Vector3.UP * 1.2
					c.position.z -= 0.5
	if _capture_path != "":
		_fog_now = fog.density_at(player.position)
