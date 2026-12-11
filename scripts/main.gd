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
var interiors := {}                  ## room id -> Interior
var _inside: Interior                ## the room you're in, or null outdoors
var _from_door: Dictionary
var _busy := false                   ## going through a door
var _fade: ColorRect
var _ended := false
var residents: Array[Resident] = []
var _album: AlbumScreen
var _saving := false                 ## only in a real game, never in capture runs
var _save_t := 20.0
var _mum_t := 35.0
var _mum_i := 0

# Capture mode, for screenshots: -- --capture=<file.png> [--frames=N] [--at=x,y] [--remember=ids]
#   [--encounter=id] [--autobattle=action,grade] [--report] [--fog=level] [--title]
var _capture_path := ""
var _capture_frames := 90
var _report := false
var _choice_shot := ""


static func v3(p: Vector2) -> Vector3:
	return Vector3(p.x, 0.0, p.y)


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("17121f"))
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
	var slot := 0
	for key: StringName in Rooms.DOORS:
		var room: Variant = Rooms.DOORS[key]
		if room is StringName and not interiors.has(room):
			var inside := Interior.new(room)
			inside.build(world, town.props, Vector2(TownMap.W * TownMap.T + 200 + slot * 360, 120))
			interiors[room] = inside
			slot += 1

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
		if id == MemoryBook.SHADOW:
			c.visible = false
			c.scale = Vector2(1.6, 1.6)
	_add_resident(&"jun", TownMap.JUN_AT)
	_add_resident(&"okada", interiors[&"toyshop"].origin + Vector2(3.2, 5.6) * TownMap.T)
	_add_resident(&"reyes", interiors[&"classroom"].origin + Vector2(10.2, 3.4) * TownMap.T)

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
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 12
	add_child(fade_layer)
	_fade = ColorRect.new()
	_fade.size = Vector2(640, 360)
	_fade.color = Color(0.05, 0.04, 0.08, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fade)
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
		_saving = OS.get_cmdline_user_args().is_empty() or OS.get_cmdline_user_args().has("--savetest")
		_title = TitleScreen.new(_saving and SaveGame.exists())
		add_child(_title)
		hud.show_status(false)
		player.frozen = true
		_title.started.connect(func(resume: bool):
			if resume:
				_load()
			elif _saving:
				SaveGame.erase()
			_title = null
			hud.show_status(true)
			player.frozen = false)


func _process(delta: float) -> void:
	# The fog you're standing in eases toward the local density, and closes in around you.
	var target := 0.0 if _inside else fog.density_at(v3(player.global_position))
	_fog_now = lerpf(_fog_now, target, 1.0 - exp(-2.0 * delta))
	var m := fog_rect.material as ShaderMaterial
	var screen_tl := cam.get_screen_center_position() - Vector2(320, 180)
	m.set_shader_parameter("density", _fog_now)
	m.set_shader_parameter("cam_pos", screen_tl)
	m.set_shader_parameter("focus", player.global_position + Vector2(0, -10) - screen_tl)
	town.beam.rotation = sin(Time.get_ticks_msec() / 1000.0 * 0.6) * 1.1
	var south := player.global_position.y > TownMap.GATE_Y
	hud.set_hint(_inside != null, Story.goal(book))
	_shadow_check()
	_mum(delta)
	if _saving and not _inside and _can_act():
		_save_t -= delta
		if _save_t <= 0.0:
			_save()
	if _inside:
		hud.set_status(book.team(), 0.0, _inside.data.name)
	else:
		hud.set_status(book.team(), fog.level(&"pier" if south else &"shops"), "The Pier" if south else "High Street")
	_doors_and_things()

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
	if c.data.get("shadow", false):
		level = maxi(level, book.top_level() + int(c.data.get("level_bonus", 0)) - 2)   # it grows with you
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


# --- doors, rooms, and looking at things -------------------------------------------------

func _can_act() -> bool:
	return _album == null and not _ended and not _busy and not _fighting and _title == null and not hud.is_open() and meeting == null


func _doors_and_things() -> void:
	if _busy or _fighting or _ended:
		return
	player.frozen = hud.is_open() or _title != null or meeting != null or _album != null
	if not _can_act():
		hud.set_prompt("")
		return
	if _inside:
		if player.global_position.y > _inside.exit_y():
			_leave()
			return
		if _resident_near():
			hud.set_prompt("SPACE  Talk")
		else:
			hud.set_prompt("SPACE  Look" if not _inside.spot_near(player.global_position).is_empty() else "")
		return
	if _resident_near():
		hud.set_prompt("SPACE  Talk")
		return
	var d := town.door_at(player.global_position)
	if d.is_empty():
		hud.set_prompt("")
		return
	var room: Variant = Rooms.DOORS[d.key]
	if room is StringName:
		hud.set_prompt("↑  Go in")
		if Input.is_action_pressed(&"move_forward"):
			_enter(interiors[room], d)
	else:
		hud.set_prompt("SPACE  Try the door")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"album") and _can_act():
		_open_album()
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed(&"jump") or not _can_act():
		return
	var who := _resident_near()
	if who:
		music.play("blip", 1.2)
		hud.show_notes(Story.resident_lines(who.id, book))
		get_viewport().set_input_as_handled()
		return
	if _inside:
		var spot := _inside.spot_near(player.global_position)
		if not spot.is_empty():
			music.play("blip", 0.8)
			var text: String = spot.text
			hud.show_note(Story.look(text, book) if text.begins_with("@") else text)
			get_viewport().set_input_as_handled()
		return
	var d := town.door_at(player.global_position)
	if d.is_empty():
		return
	var room: Variant = Rooms.DOORS[d.key]
	if room is StringName:
		_enter(interiors[room], d)
	else:
		music.play("door", 1.4)
		hud.show_note(room)
	get_viewport().set_input_as_handled()


func _enter(room: Interior, door: Dictionary, instant := false) -> void:
	_busy = true
	player.frozen = true
	hud.set_prompt("")
	music.play("door")
	if not instant:
		await _fade_to(1.0)
	_inside = room
	hud.set_indoors(room.data.name)
	_from_door = door
	player.global_position = room.entry()
	player.velocity = Vector2.ZERO
	player.face_toward(player.global_position + Vector2.UP)
	cam.zoom = Vector2(2, 2)
	var c := room.center()
	cam.limit_left = int(c.x - 160)
	cam.limit_right = int(c.x + 160)
	cam.limit_top = int(c.y - 90)
	cam.limit_bottom = int(c.y + 90)
	cam.reset_smoothing()
	_fog_now = 0.0
	music.town.volume_db = -20.0
	if room.id == &"ward" and Endings.all_settled(book):
		_end()
		return
	if not instant:
		await _fade_to(0.0)
	_busy = false


## Every memory is settled and you've come home: how it ends depends on what you kept.
func _end() -> void:
	_ended = true
	player.frozen = true
	hud.set_prompt("")
	hud.show_status(false)
	var kept := Endings.kept_ids(book).size()
	var summary := "Remembered %d   ·   Kept %d" % [MemoryBook.wild_ids().size() - kept, kept]
	var which := Endings.pick(book)
	if _saving:
		SaveGame.erase()
	print("ENDING ", which)
	var t := create_tween()
	t.tween_property(music.town, "volume_db", -40.0, 2.0)
	add_child(EndingScreen.new(which, summary))


func _leave() -> void:
	_busy = true
	player.frozen = true
	hud.set_prompt("")
	music.play("door", 0.85)
	await _fade_to(1.0)
	_inside = null
	hud.set_indoors("")
	player.global_position = _from_door.pos + Vector2(0, 8)
	player.velocity = Vector2.ZERO
	player.face_toward(player.global_position + Vector2.DOWN)
	cam.zoom = Vector2.ONE
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = TownMap.W * TownMap.T
	cam.limit_bottom = TownMap.H * TownMap.T
	cam.reset_smoothing()
	_fog_now = fog.density_at(v3(player.global_position))
	music.town.volume_db = -10.0
	_save()
	await _fade_to(0.0)
	_busy = false


func _fade_to(a: float) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", a, 0.25)
	await t.finished


func _save() -> void:
	_save_t = 20.0
	if not _saving or _ended:
		return
	var at: Vector2 = player.global_position if not _inside else _from_door.pos + Vector2(0, 8)
	SaveGame.write(book, fog, at)


func _load() -> void:
	var data := SaveGame.read()
	if data.is_empty():
		return
	player.global_position = SaveGame.apply(data, book, fog)
	for c in creatures:
		if book.fate[c.id] != MemoryBook.Fate.WILD:
			c.visible = false
	_refresh_gate(false)
	_refresh_residents()
	cam.reset_smoothing()
	_fog_now = fog.density_at(v3(player.global_position))


func _open_album() -> void:
	music.play("blip", 1.0)
	hud.set_prompt("")
	_album = AlbumScreen.new(book, fog)
	add_child(_album)
	_album.released.connect(func(id: StringName):
		music.play("remember")
		_save()
		_refresh_gate(true)
		_refresh_residents()
		for c in creatures:
			if c.id == id:
				c.visible = false)
	_album.closed.connect(func(): _album = null)


# --- people, the Shadow, and Mum's voice -------------------------------------------------

func _add_resident(id: StringName, at: Vector2) -> void:
	var r := Resident.new()
	r.setup(id, at)
	town.props.add_child(r)
	residents.append(r)
	_refresh_residents()


func _refresh_residents() -> void:
	for r in residents:
		var clear: bool = book.fate[Story.RESIDENTS[r.id].memory] == MemoryBook.Fate.REMEMBERED
		if clear != r.get_meta("clear", false):
			r.set_meta("clear", clear)
			r.set_clear(clear)


func _resident_near() -> Resident:
	for r in residents:
		if r.global_position.distance_to(player.global_position) < 30.0:
			return r
	return null


## Once everything else is settled, the Shadow rises at the end of the pier.
func _shadow_check() -> void:
	if meeting != null or _fighting:
		return
	for c in creatures:
		if c.id == MemoryBook.SHADOW and not c.visible and book.fate[c.id] == MemoryBook.Fate.WILD and book.shadow_ready():
			c.visible = true
			c.modulate.a = 0.0
			c.create_tween().tween_property(c, "modulate:a", 1.0, 3.0)
			music.play("gate", 0.6)
			hud.whisper("The sea goes very quiet.")


## Every so often, outdoors, Mum's voice gets through the fog.
func _mum(delta: float) -> void:
	if _inside or _fighting or _title != null or _ended or hud.is_open():
		return
	_mum_t -= delta
	if _mum_t > 0.0:
		return
	_mum_t = randf_range(55.0, 85.0)
	var reach := Story.mum_reach(book)
	hud.whisper(Story.MUM[mini(_mum_i, reach - 1)])
	_mum_i = mini(_mum_i + 1, reach - 1) if _mum_i < reach - 1 else (_mum_i + 1) % reach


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
	_refresh_residents()
	_save()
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
	_bind(&"album", [KEY_TAB, KEY_Q], [], JOY_BUTTON_Y)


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
		elif a.begins_with("--keep="):
			for id in a.trim_prefix("--keep=").split(","):
				book.keep(StringName(id), fog)
				for c in creatures:
					if c.id == StringName(id):
						c.visible = false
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
		elif a.begins_with("--hold="):
			Input.action_press(StringName(a.trim_prefix("--hold=")))
		elif a.begins_with("--tap="):
			var tap := a.trim_prefix("--tap=").split("@")      # action@seconds
			get_tree().create_timer(float(tap[1])).timeout.connect(func():
				var ev := InputEventAction.new()
				ev.action = StringName(tap[0])
				ev.pressed = true
				Input.parse_input_event(ev)
				var up := InputEventAction.new()
				up.action = ev.action
				up.pressed = false
				get_tree().create_timer(0.05).timeout.connect(func(): Input.parse_input_event(up)))
		elif a == "--album":
			_open_album.call_deferred()
		elif a.begins_with("--inside="):
			var room := StringName(a.trim_prefix("--inside="))
			_enter.call_deferred(interiors[room], { "pos": TownMap.START, "key": room }, true)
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
	_refresh_residents()
	cam.reset_smoothing()
	_fog_now = fog.density_at(v3(player.position))
