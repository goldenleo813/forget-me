class_name BattleScreen
extends CanvasLayer
## A fight with a memory, on its own screen: the two face off in the fog, and every move is timed to the beat.

enum Result { WON, RAN, LOST }
enum Action { MOVE_A, MOVE_B, SWAP, RUN }

signal picked(action: int)
signal rhythm_done(grade: int)

const INK := Color("2a2230")
const CREAM := Color("f4eedf")
const FOE_AT := Vector2(470, 150)
const ALLY_AT := Vector2(176, 266)

var auto_pick := -1                  ## for capture runs: pick this action automatically
var auto_grade := -1                 ## and press with this grade
var hit_shot := ""                   ## for capture runs: save a screenshot just after the first hit

var music: Music
var book: MemoryBook

var root: Control
var bg: ColorRect
var foe_sprite: Sprite2D
var ally_sprite: Sprite2D
var foe_box: Dictionary
var ally_box: Dictionary
var message: Label
var menu: GridContainer
var buttons: Array[Button] = []
var rhythm: Node2D
var rhythm_title: Label
var grade_label: Label
var wipe: ColorRect

var _team: Array[Battle.Fighter] = []
var _ally: Battle.Fighter
var _foe: Battle.Fighter

var _rhythm_on := false
var _rhythm_start := 0.0
var _beats := 4
var _lit := -1
var _judged := false
var _grade := Rhythm.Grade.MISS
var _done_at := 0.0
var _color := Color.WHITE
var _tick: AudioStreamWAV
var _tock: AudioStreamWAV
var _perfect: AudioStreamWAV
var _miss: AudioStreamWAV
var _sfx: AudioStreamPlayer
var _shake := 0.0


func _ready() -> void:
	layer = 20
	root = Control.new()
	root.size = Vector2(640, 360)
	add_child(root)
	bg = ColorRect.new()
	bg.size = root.size
	bg.material = TownMap._shader("res://shaders/battle_bg.gdshader")
	root.add_child(bg)
	_pad(FOE_AT, 120)
	_pad(ALLY_AT, 150)
	foe_sprite = _fighter_sprite()
	ally_sprite = _fighter_sprite()

	foe_box = _status(Vector2(24, 26), false)
	ally_box = _status(Vector2(396, 190), true)

	var box := _panel(Vector2(8, 284), Vector2(624, 68))
	message = Label.new()
	message.position = Vector2(12, 8)
	message.size = Vector2(400, 52)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ink(message, 13)
	box.add_child(message)
	menu = GridContainer.new()
	menu.columns = 2
	menu.position = Vector2(404, 8)
	menu.size = Vector2(212, 52)
	menu.add_theme_constant_override("h_separation", 6)
	menu.add_theme_constant_override("v_separation", 2)
	box.add_child(menu)
	for i in 4:
		var b := Button.new()
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(102, 24)
		b.add_theme_font_size_override("font_size", 11)
		for st in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			b.add_theme_color_override(st, INK)
		b.add_theme_color_override("font_disabled_color", Color(INK, 0.3))
		var empty := StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, empty)
		b.pressed.connect(_on_button.bind(i))
		b.focus_entered.connect(_refresh_cursor)
		b.mouse_entered.connect(_on_hover.bind(b))
		menu.add_child(b)
		buttons.append(b)

	rhythm = Node2D.new()
	rhythm.position = Vector2(320, 326)
	rhythm.draw.connect(_draw_rhythm)
	root.add_child(rhythm)
	rhythm_title = _outlined(Vector2(120, 290), Vector2(400, 16), 11)
	grade_label = _outlined(Vector2(120, 236), Vector2(400, 30), 22)
	grade_label.pivot_offset = Vector2(200, 15)

	wipe = ColorRect.new()
	wipe.size = root.size
	wipe.material = TownMap._shader("res://shaders/transition.gdshader")
	wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wipe)

	_sfx = AudioStreamPlayer.new()
	_sfx.max_polyphony = 4
	add_child(_sfx)
	_tick = Synth.tone(880.0, 0.06, 45.0, 0.3)
	_tock = Synth.tone(1320.0, 0.12, 25.0, 0.4)
	_perfect = Synth.tone(1760.0, 0.35, 8.0, 0.32, 0.0, 400.0)
	_miss = Synth.tone(180.0, 0.25, 10.0, 0.32, 0.4)
	root.visible = false
	_set_wipe(0.0)


# --- the fight -----------------------------------------------------------------

func run(foe_id: StringName, level: int) -> Result:
	_foe = Battle.Fighter.new(foe_id, level)
	_team.clear()
	for id in book.team():
		_team.append(Battle.Fighter.new(id, book.levels.get(id, 5)))   # healed for every fight in the prototype
	_ally = _team[0]

	music.play("meet")
	await _wipe_to(1.0, 0.5)
	root.visible = true
	rhythm.visible = false
	rhythm_title.text = ""
	grade_label.text = ""
	menu.visible = false
	(bg.material as ShaderMaterial).set_shader_parameter("tint", MemoryBook.TYPES[_foe.type])
	_show_foe()
	_show_ally()
	music.play_fight(_foe.type)
	var slide := create_tween().set_parallel()
	foe_sprite.position.x += 320
	ally_sprite.position.x -= 320
	slide.tween_property(foe_sprite, "position:x", FOE_AT.x, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	slide.tween_property(ally_sprite, "position:x", ALLY_AT.x, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await _wipe_to(0.0, 0.5)
	await say("The memory of %s takes shape in the fog!" % _foe.name, 1.0)
	await say("Go, %s!" % _ally.name, 0.6)

	var result := Result.LOST
	while true:
		var action := await choose()
		if action == Action.RUN:
			await say("You back away into the fog.", 0.8)
			result = Result.RAN
			break
		if action == Action.SWAP:
			await _swap_to(_alive_others()[0])
			await _foe_turn()
		else:
			var move: StringName = _ally.moves[action]
			if Battle.first(_ally, _foe) == _ally:
				await _ally_turn(move)
				if not _foe.fainted():
					await _foe_turn()
			else:
				await _foe_turn()
				if not _ally.fainted():
					await _ally_turn(move)
		if _foe.fainted():
			await _faint(foe_sprite)
			await say("%s sinks down, worn out and still." % _foe.name, 1.0)
			result = Result.WON
			break
		if _ally.fainted():
			await _faint(ally_sprite)
			await say("%s fades back into you." % _ally.name, 0.9)
			var others := _alive_others()
			if others.is_empty():
				await say("Everything goes white...", 1.2)
				result = Result.LOST
				break
			await _swap_to(others[0])

	await _wipe_to(1.0, 0.5)
	root.visible = false
	music.play_town()
	_wipe_to(0.0, 0.5)
	return result


func _ally_turn(move: StringName) -> void:
	var m: Dictionary = Battle.MOVES[move]
	await say("%s uses %s!" % [_ally.name, m.name], 0.4)
	var g := await play_rhythm(m.beats, true, MemoryBook.TYPES[m.type])
	var dmg := Battle.damage(_ally, _foe, move, Rhythm.attack_mult(g), 1.0, randf_range(0.9, 1.0))
	await _hit(ally_sprite, foe_sprite, dmg, MemoryBook.TYPES[m.type], g == Rhythm.Grade.PERFECT)
	_foe.hurt(dmg)
	_update_hp()
	var fx := Battle.effect_text(move, _foe)
	if fx != "":
		await say(fx, 0.7)


func _foe_turn() -> void:
	var move := Battle.ai_move(_foe, _ally)
	var m: Dictionary = Battle.MOVES[move]
	await say("%s uses %s!" % [_foe.name, m.name], 0.4)
	var g := await play_rhythm(m.beats, false, MemoryBook.TYPES[m.type])
	var dmg := Battle.damage(_foe, _ally, move, 1.0, Rhythm.defend_mult(g), randf_range(0.9, 1.0))
	await _hit(foe_sprite, ally_sprite, dmg, MemoryBook.TYPES[m.type], false)
	_ally.hurt(dmg)
	_update_hp()
	if g == Rhythm.Grade.PERFECT:
		await say("You braced in time!", 0.5)
	var fx := Battle.effect_text(move, _ally)
	if fx != "":
		await say(fx, 0.7)


func _alive_others() -> Array[Battle.Fighter]:
	var out: Array[Battle.Fighter] = []
	for f in _team:
		if f != _ally and not f.fainted():
			out.append(f)
	return out


func _swap_to(f: Battle.Fighter) -> void:
	var t := create_tween()
	t.tween_property(ally_sprite, "position:x", ALLY_AT.x - 260, 0.25)
	await t.finished
	_ally = f
	_show_ally()
	ally_sprite.position.x = ALLY_AT.x - 260
	var t2 := create_tween()
	t2.tween_property(ally_sprite, "position:x", ALLY_AT.x, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await say("Go, %s!" % _ally.name, 0.6)


# --- presentation -----------------------------------------------------------------

func _show_foe() -> void:
	foe_sprite.texture = CreatureArt.texture(_foe.id, 48)
	foe_sprite.flip_h = false
	foe_sprite.position = FOE_AT
	_reset_fx(foe_sprite)
	_fill_status(foe_box, _foe)


func _show_ally() -> void:
	ally_sprite.texture = CreatureArt.texture(_ally.id, 56)
	ally_sprite.flip_h = true
	ally_sprite.position = ALLY_AT
	_reset_fx(ally_sprite)
	_fill_status(ally_box, _ally)


func _reset_fx(s: Sprite2D) -> void:
	var m := s.material as ShaderMaterial
	m.set_shader_parameter("flash", 0.0)
	m.set_shader_parameter("dissolve", 0.0)
	s.modulate = Color.WHITE
	s.scale = Vector2(2, 2)


## The attacker lunges, the target flashes white and shakes, sparks fly, and the damage floats up.
func _hit(attacker: Sprite2D, target: Sprite2D, dmg: int, color: Color, big: bool) -> void:
	var start := attacker.position
	var t := create_tween()
	t.tween_property(attacker, "position", start + (target.position - start) * 0.28, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(attacker, "position", start, 0.2)
	await get_tree().create_timer(0.1).timeout
	music.play("big_hit" if big else "hit")
	_shake = 6.0 if big else 3.0
	var m := target.material as ShaderMaterial
	var f := create_tween()
	f.tween_method(func(v): m.set_shader_parameter("flash", v), 1.0, 0.0, 0.3)
	var base := target.position.x
	var s := create_tween()
	for i in 4:
		s.tween_property(target, "position:x", base + (4.0 if i % 2 == 0 else -4.0), 0.04)
	s.tween_property(target, "position:x", base, 0.04)
	_sparks(target.position + Vector2(0, -target.texture.get_height() * 0.9), color, 26 if big else 14)
	var label := _outlined(target.position + Vector2(-50, -target.texture.get_height() * 2 - 4), Vector2(100, 20), 18 if big else 15)
	label.text = str(dmg)
	label.add_theme_color_override("font_color", Color(1.0, 0.95, 0.6) if big else Color.WHITE)
	var rise := create_tween().set_parallel()
	rise.tween_property(label, "position:y", label.position.y - 20, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rise.tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.45)
	rise.chain().tween_callback(label.queue_free)
	if hit_shot != "":
		await get_tree().create_timer(0.12).timeout
		get_viewport().get_texture().get_image().save_png(hit_shot)
		print("captured ", hit_shot)
		get_tree().quit()
	await get_tree().create_timer(0.4).timeout


func _faint(s: Sprite2D) -> void:
	music.play("faint")
	var m := s.material as ShaderMaterial
	var t := create_tween()
	t.tween_method(func(v): m.set_shader_parameter("dissolve", v), 0.0, 1.0, 0.8)
	await t.finished


func _sparks(at: Vector2, color: Color, n: int) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.amount = n
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.6
	p.spread = 180.0
	p.direction = Vector2.UP
	p.initial_velocity_min = 50.0
	p.initial_velocity_max = 130.0
	p.gravity = Vector2(0, 260)
	p.scale_amount_min = 3.0
	p.scale_amount_max = 5.0
	p.color = color.lightened(0.2)
	root.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 30.0)
		offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)).round()
	else:
		offset = Vector2.ZERO
	if root.visible:
		var t := Time.get_ticks_msec() / 1000.0
		foe_sprite.offset.y = -24 - roundf(absf(sin(t * 2.2)) * 2.0)
		ally_sprite.offset.y = -28 - roundf(absf(sin(t * 2.2 + 1.3)) * 2.0)
	_rhythm_tick()


# --- messages and the menu ---------------------------------------------------------

func say(text: String, wait := 1.0) -> void:
	menu.visible = false
	message.text = text
	message.visible_ratio = 0.0
	var t := create_tween()
	t.tween_property(message, "visible_ratio", 1.0, text.length() * 0.016)
	await t.finished
	await get_tree().create_timer(wait).timeout


func choose() -> int:
	message.text = "What will %s do?" % _ally.name
	message.visible_ratio = 1.0
	for i in 2:
		var m: Dictionary = Battle.MOVES[_ally.moves[i]]
		buttons[i].set_meta("label", m.name)
		buttons[i].add_theme_color_override("font_color", _type_ink(m.type))
	buttons[2].set_meta("label", "Swap")
	buttons[2].disabled = _alive_others().is_empty()
	buttons[3].set_meta("label", "Run")
	menu.visible = true
	buttons[0].grab_focus()
	_refresh_cursor()
	if auto_pick >= 0:
		get_tree().create_timer(0.4).timeout.connect(func(): picked.emit(auto_pick))
	var a: int = await picked
	music.play("blip")
	menu.visible = false
	return a


func _on_button(i: int) -> void:
	if menu.visible:
		picked.emit(i)


func _on_hover(b: Button) -> void:
	if not b.disabled:
		b.grab_focus()


func _refresh_cursor() -> void:
	for b in buttons:
		var label: String = b.get_meta("label", "")
		b.text = ("▶ " if b.has_focus() else "   ") + label


func _unhandled_key_input(event: InputEvent) -> void:
	if not menu.visible or not event.is_pressed():
		return
	var k := (event as InputEventKey).physical_keycode
	if k >= KEY_1 and k <= KEY_4 and not buttons[k - KEY_1].disabled:
		picked.emit(k - KEY_1)
		get_viewport().set_input_as_handled()


# --- rhythm ------------------------------------------------------------------------

## Counts in `beats` beats on the music's beat; the player presses on the last one. Returns a Rhythm.Grade.
func play_rhythm(beats: int, attack: bool, color: Color) -> int:
	_beats = beats
	_lit = -1
	_judged = false
	_done_at = 0.0
	_color = color
	grade_label.text = ""
	rhythm_title.text = ("STRIKE!  Press SPACE on the big beat" if attack else "BRACE!  Press SPACE on the big beat")
	rhythm_title.add_theme_color_override("font_color", Color("c9832f") if attack else Color("3f7fb8"))
	rhythm_title.add_theme_constant_override("outline_size", 0)
	var now := Time.get_ticks_usec() / 1e6
	var mt := music.fight_time()
	var wait := 0.0 if mt < 0.0 else Rhythm.BEAT - fmod(mt, Rhythm.BEAT)
	if wait < 0.12:
		wait += Rhythm.BEAT
	_rhythm_start = now + wait - Rhythm.BEAT      # beat k lands at (k + 1) beats after the start
	rhythm.visible = true
	message.visible = false
	_rhythm_on = true
	var g: int = await rhythm_done
	rhythm.visible = false
	message.visible = true
	rhythm_title.text = ""
	return g


func _rhythm_tick() -> void:
	if not _rhythm_on:
		return
	var t := Time.get_ticks_usec() / 1e6 - _rhythm_start
	var target := Rhythm.BEAT * _beats
	var beat := int(floor(t / Rhythm.BEAT)) - 1
	if beat > _lit and beat < _beats:
		_lit = beat
		_sfx.stream = _tock if beat == _beats - 1 else _tick
		_sfx.play()
	rhythm.set_meta("t", t)
	rhythm.queue_redraw()
	if not _judged:
		var offset := t - target
		var pressed := Input.is_action_just_pressed(&"jump") and offset > -Rhythm.LISTEN_FROM
		if auto_grade >= 0 and offset >= [0.0, 0.1, 0.4][auto_grade]:
			pressed = true
		if pressed:
			_judge(Rhythm.grade(offset))
		elif offset > Rhythm.LISTEN_FROM:
			_judge(Rhythm.Grade.MISS)
	elif Time.get_ticks_usec() / 1e6 > _done_at:
		_rhythm_on = false
		rhythm_done.emit(_grade)


func _judge(g: Rhythm.Grade) -> void:
	_judged = true
	_grade = g
	grade_label.text = Rhythm.NAMES[g]
	grade_label.add_theme_color_override("font_color", [Color(1.0, 0.9, 0.4), Color(0.7, 0.95, 0.7), Color(0.75, 0.75, 0.8)][g])
	grade_label.scale = Vector2(1.6, 1.6)
	create_tween().tween_property(grade_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_sfx.stream = _miss if g == Rhythm.Grade.MISS else _perfect
	_sfx.play()
	_done_at = Time.get_ticks_usec() / 1e6 + 0.45


func _draw_rhythm() -> void:
	var t: float = rhythm.get_meta("t", 0.0)
	var gap := 34.0
	var x0 := -gap * (_beats - 1) / 2.0
	for i in _beats:
		var last := i == _beats - 1
		var c := Vector2(x0 + i * gap, 0)
		var r := 10.0 if last else 6.0
		var lit := i <= _lit
		var pulse := 1.0
		if i == _lit:
			var since := t - (i + 1) * Rhythm.BEAT
			pulse = 1.0 + maxf(0.0, 0.35 - since) * 0.9
		rhythm.draw_circle(c, (r + 2.0) * pulse, INK)
		rhythm.draw_circle(c, r * pulse, _color if lit else Color("d8d1c1"))
		if last and not lit:
			rhythm.draw_arc(c, r, 0, TAU, 24, _color, 2.0)
	# The ring closes in on the big beat, landing exactly on it.
	if not _judged:
		var target := Rhythm.BEAT * _beats
		var k := clampf((target - t) / (Rhythm.BEAT * 2.0), 0.0, 1.0)
		if t < target + Rhythm.GOOD_WINDOW:
			rhythm.draw_arc(Vector2(x0 + (_beats - 1) * gap, 0), 10.0 + k * 18.0, 0, TAU, 40, _color.darkened(0.15), 2.0)


# --- building blocks -----------------------------------------------------------------

func _wipe_to(v: float, dur: float) -> void:
	var m := wipe.material as ShaderMaterial
	var t := create_tween()
	t.tween_method(_set_wipe, m.get_shader_parameter("progress"), v, dur)
	await t.finished


func _set_wipe(v: float) -> void:
	(wipe.material as ShaderMaterial).set_shader_parameter("progress", v)
	wipe.visible = v > 0.0


func _pad(at: Vector2, w: int) -> void:
	var s := Sprite2D.new()
	var img := Image.create(w, w / 4, false, Image.FORMAT_RGBA8)
	var c := Vector2(w, w / 4.0) / 2.0
	for y in img.get_height():
		for x in w:
			var d := (Vector2(x + 0.5, y + 0.5) - c) / c
			var l := d.length_squared()
			if l <= 1.0:
				img.set_pixel(x, y, Color("5d5a62") if l > 0.7 else Color("6b6870"))
				if y < img.get_height() / 2 and l < 0.55:
					img.set_pixel(x, y, Color("76737b"))
	s.texture = PixelArt.tex(img)
	s.position = at + Vector2(0, -4)
	root.add_child(s)


func _fighter_sprite() -> Sprite2D:
	var s := Sprite2D.new()
	s.material = TownMap._shader("res://shaders/sprite_fx.gdshader")
	root.add_child(s)
	return s


func _status(at: Vector2, show_hp: bool) -> Dictionary:
	var p := _panel(at, Vector2(220, 52 if show_hp else 44))
	var name := Label.new()
	name.position = Vector2(10, 5)
	_ink(name, 13)
	p.add_child(name)
	var lv := Label.new()
	lv.position = Vector2(150, 5)
	lv.size = Vector2(60, 16)
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ink(lv, 11)
	p.add_child(lv)
	var hp_tag := Label.new()
	hp_tag.text = "HP"
	hp_tag.position = Vector2(10, 23)
	_ink(hp_tag, 9)
	hp_tag.add_theme_color_override("font_color", Color("b8862f"))
	p.add_child(hp_tag)
	var back := ColorRect.new()
	back.position = Vector2(30, 27)
	back.size = Vector2(178, 8)
	back.color = INK
	p.add_child(back)
	var fill := ColorRect.new()
	fill.position = Vector2(1, 1)
	fill.size = Vector2(176, 6)
	back.add_child(fill)
	var hp := Label.new()
	hp.position = Vector2(100, 33)
	hp.size = Vector2(108, 14)
	hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ink(hp, 10)
	hp.visible = show_hp
	p.add_child(hp)
	return { "name": name, "lv": lv, "fill": fill, "hp": hp }


func _fill_status(box: Dictionary, f: Battle.Fighter) -> void:
	box.name.text = f.name
	box.name.add_theme_color_override("font_color", _type_ink(f.type))
	box.lv.text = "Lv %d" % f.level
	_set_bar(box, f, false)


func _type_ink(type: StringName) -> Color:
	return INK if type == &"self" else MemoryBook.TYPES[type].darkened(0.4)


func _update_hp() -> void:
	_set_bar(foe_box, _foe, true)
	_set_bar(ally_box, _ally, true)


func _set_bar(box: Dictionary, f: Battle.Fighter, animate: bool) -> void:
	var ratio := clampf(float(f.hp) / f.max_hp, 0.0, 1.0)
	var fill: ColorRect = box.fill
	var col := Color("6cc46a") if ratio > 0.5 else (Color("e3b23c") if ratio > 0.2 else Color("d9534f"))
	box.hp.text = "%d / %d" % [f.hp, f.max_hp]
	if animate:
		var t := create_tween().set_parallel()
		t.tween_property(fill, "size:x", 176.0 * ratio, 0.5)
		t.tween_property(fill, "color", col, 0.5)
	else:
		fill.size.x = 176.0 * ratio
		fill.color = col


func _panel(at: Vector2, size: Vector2) -> Panel:
	var p := Panel.new()
	p.position = at
	p.size = size
	p.add_theme_stylebox_override("panel", Hud.box_style())
	root.add_child(p)
	return p


func _ink(l: Label, size: int) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK)


func _outlined(at: Vector2, size: Vector2, font: int) -> Label:
	var l := Label.new()
	l.position = at
	l.size = size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 5)
	root.add_child(l)
	return l
