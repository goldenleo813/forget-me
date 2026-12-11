extends Node2D
## Wires the game together: the town, the fog, the player, the memories, fights and the HUD.

var fog := FogField.new()
var book := MemoryBook.new()
var town := TownMap.new()
var world: Node2D
var player: Player
var cam: Camera2D
var hud: Hud
var battle: BattleScreen
var music: Music
var fog_rect: ColorRect
var creatures: Array[MemoryCreature] = []
var meeting: MemoryCreature
var _fog_now := 0.5
var _fighting := false
var _meeting_level := 5
var _title: TitleScreen

# Capture mode, for screenshots: -- --capture=<file.png> [--frames=N] [--at=x,y] [--remember=ids]
#   [--encounter=id] [--autobattle=action,grade] [--report] [--fog=level] [--title]
var _capture_path := ""
var _capture_frames := 90
var _report := false
var _choice_shot := ""


static func v3(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y)


func _ready() -> void:
	_setup_input()
	fog.add(&"pier", v3(TownMap.PIER_CENTER), 380.0, 0.45)
	fog.add(&"shops", v3(TownMap.SHOPS_CENTER), 420.0, 0.9)

	world = Node2D.new()
	add_child(world)
	var dim := CanvasModulate.new()
	dim.color = Color(0.78, 0.8, 0.88)
	world.add_child(dim)
	var over := CanvasLayer.new()
	over.layer = 3
	over.follow_viewport_enabled = true
	add_child(over)
	town.build(world, over)

	player = Player.new()
	player.position = TownMap.START
	town.props.add_child(player)
	cam = Camera2D.new()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = TownMap.W * TownMap.T
	cam.limit_bottom = TownMap.H * TownMap.T
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	player.add_child(cam)
	cam.position = Vector2(0, -10)

	for id: StringName in TownMap.SPAWNS:
		var c := MemoryCreature.new()
		c.setup(id, TownMap.SPAWNS[id])
		town.props.add_child(c)
		town.over.add_child(c.glow)
		creatures.append(c)

	var fog_layer := CanvasLayer.new()
	fog_layer.layer = 2
	add_child(fog_layer)
	var vignette := ColorRect.new()
	vignette.size = Vector2(640, 360)
	vignette.material = TownMap._shader("res://shaders/vignette.gdshader")
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog_layer.add_child(vignette)
	fog_rect = ColorRect.new()
	fog_rect.size = Vector2(640, 360)
	fog_rect.material = TownMap._shader("res://shaders/fog.gdshader")
	fog_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog_layer.add_child(fog_rect)

	music = Music.new()
	add_child(music)
	hud = Hud.new()
	add_child(hud)
	hud.chose.connect(_on_chose)
	battle = BattleScreen.new()
	battle.music = music
	battle.book = book
	add_child(battle)

	_refresh_gate(false)
	fog.changed.connect(func(_d, _l): _refresh_gate(true))
	_parse_capture_args()
	music.play_town()
	if OS.get_cmdline_user_args().is_empty() or OS.get_cmdline_user_args().has("--title"):
		_title = TitleScreen.new()
		add_child(_title)
		hud.show_status(false)
		player.frozen = true
		_title.started.connect(func():
			_title = null
			hud.show_status(true)
			player.frozen = false)


func _process(delta: float) -> void:
	# The fog you're standing in eases toward the local density, and closes in around you.
	var target := fog.density_at(v3(player.global_position))
	_fog_now = lerpf(_fog_now, target, 1.0 - exp(-2.0 * delta))
	var m := fog_rect.material as ShaderMaterial
	var screen_tl := cam.get_screen_center_position() - Vector2(320, 180)
	m.set_shader_parameter("density", _fog_now)
	m.set_shader_parameter("cam_pos", screen_tl)
	m.set_shader_parameter("focus", player.global_position + Vector2(0, -10) - screen_tl)
	town.beam.rotation = sin(Time.get_ticks_msec() / 1000.0 * 0.6) * 1.1
	var south := player.global_position.y > TownMap.GATE_Y
	hud.set_status(book.team(), fog.level(&"pier" if south else &"shops"), "The Pier" if south else "High Street")

	if meeting == null and not hud.is_open() and not _fighting and _title == null:
		for c in creatures:
			if c.touching(player.global_position):
				_fight(c)
				break
	elif meeting != null and not hud.is_open() and not _fighting:
		meeting = null
		player.frozen = false

	if _capture_path != "":
		_capture_frames -= 1
		if _capture_frames <= 0:
			get_viewport().get_texture().get_image().save_png(_capture_path)
			print("captured ", _capture_path)
			get_tree().quit()


## Touching a memory starts a fight. Wear it down, and then you choose: keep it, or remember it.
func _fight(c: MemoryCreature) -> void:
	meeting = c
	_fighting = true
	player.frozen = true
	player.velocity = Vector2.ZERO
	player.face_toward(c.global_position)
	c.wander = false
	hud.show_status(false)
	var level := 3 + roundi(fog.density_at(v3(c.global_position)) * 6.0)   # thicker fog, stronger memories
	_meeting_level = level
	var result := await battle.run(c.id, level)
	if _report:
		print("BATTLE %s vs %s Lv%d -> %s" % [book.team(), c.id, level, BattleScreen.Result.keys()[result]])
		get_tree().quit()
		return
	_fighting = false
	hud.show_status(true)
	match result:
		BattleScreen.Result.WON:
			hud.show_encounter(c.data, book.team_full())
			if _choice_shot != "":
				await get_tree().create_timer(0.5).timeout
				get_viewport().get_texture().get_image().save_png(_choice_shot)
				print("captured ", _choice_shot)
				get_tree().quit()
		BattleScreen.Result.RAN:
			c.cooldown = 3.0
			c.wander = true
			meeting = null
			player.frozen = false
		BattleScreen.Result.LOST:
			c.cooldown = 3.0
			c.wander = true
			meeting = null
			player.global_position = TownMap.START
			cam.reset_smoothing()
			player.frozen = false


func _on_chose(kept: bool) -> void:
	if meeting == null:
		return
	if kept:
		book.keep(meeting.id, fog, _meeting_level)
		music.play("keep")
	else:
		book.remember(meeting.id, fog)
		music.play("remember")
	hud.show_result(meeting.data, kept)
	var c := meeting
	var t := create_tween().set_parallel()
	if kept:
		t.tween_property(c, "position", player.position, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(c, "scale", Vector2(0.2, 0.2), 0.5)
	else:
		t.tween_property(c, "position:y", c.position.y - 24, 1.2)
		t.tween_property(c, "modulate:a", 0.0, 1.2)
	t.chain().tween_callback(func(): c.visible = false)


func _refresh_gate(animate: bool) -> void:
	var was_open: bool = town.gate_body.get_meta("open", false)
	var open := fog.gate_open(&"shops")
	town.set_gate(open, fog.level(&"shops"))
	town.gate_body.set_meta("open", open)
	if animate and open and not was_open:
		music.play("gate")


func _setup_input() -> void:
	_bind(&"move_left", [KEY_A, KEY_LEFT], [JOY_AXIS_LEFT_X, -1])
	_bind(&"move_right", [KEY_D, KEY_RIGHT], [JOY_AXIS_LEFT_X, 1])
	_bind(&"move_forward", [KEY_W, KEY_UP], [JOY_AXIS_LEFT_Y, -1])
	_bind(&"move_back", [KEY_S, KEY_DOWN], [JOY_AXIS_LEFT_Y, 1])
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
			player.position = Vector2(float(p[0]), float(p[1]))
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
		elif a.begins_with("--choiceshot="):
			_choice_shot = a.trim_prefix("--choiceshot=")
		elif a.begins_with("--echoshot="):
			battle.echo_shot = a.trim_prefix("--echoshot=")
		elif a.begins_with("--hitshot="):
			battle.hit_shot = a.trim_prefix("--hitshot=")
		elif a.begins_with("--autobattle="):
			var parts := a.trim_prefix("--autobattle=").split(",")   # action,grade
			battle.auto_pick = int(parts[0])
			battle.auto_grade = clampi(int(parts[1]), 0, 2)
		elif a.begins_with("--encounter="):
			var id := StringName(a.trim_prefix("--encounter="))
			for c in creatures:
				if c.id == id:
					player.position = c.position + Vector2(0, 10)
	cam.reset_smoothing()
	_fog_now = fog.density_at(v3(player.position))
