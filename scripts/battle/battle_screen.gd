class_name BattleScreen
extends CanvasLayer
## A fight with a memory, on a rainy street in the fog. You stand with your memory on the left; the wild one
## hangs in the air on the right. Every move is a phrase: the attacker plays it, and you echo it back.

enum Result { WON, RAN, LOST }
enum Action { MOVE_A, MOVE_B, SWAP, RUN }
enum Phase { OFF, LISTEN, ECHO, SHOW }

signal picked(action: int)
signal rhythm_done(grade: int)

const INK := Color("17121f")
const PALE := Color("ece6f2")
const GROUND := 262.0                       ## the waterline of the wet street
const KID_AT := Vector2(74, GROUND)
const ALLY_AT := Vector2(186, GROUND - 14)
const FOE_AT := Vector2(474, GROUND - 18)
const STRIP := Rect2(200, 44, 240, 26)      ## the echo strip: one bar, left to right
const PITCHES := [523.3, 587.3, 659.3, 784.0, 880.0, 1046.5]

var auto_pick := -1                  ## for capture runs: pick this action automatically
var auto_grade := -1                 ## and echo with this grade
var hit_shot := ""                   ## for capture runs: save a screenshot just after the first hit
var echo_shot := ""                  ## for capture runs: save a screenshot halfway through the first echo

var music: Music
var book: MemoryBook

var root: Control
var bg: ColorRect
var kid: Sprite2D
var foe_sprite: Sprite2D
var ally_sprite: Sprite2D
var _mirrors := {}                   ## sprite -> its reflection in the wet street
var _halos := {}                     ## sprite -> its glow
var foe_info: Dictionary
var ally_info: Dictionary
var subtitle: Label
var prompt: Label
var menu: HBoxContainer
var buttons: Array[Button] = []
var strip: Node2D
var strip_label: Label
var grade_label: Label
var wipe: ColorRect

var _team: Array[Battle.Fighter] = []
var _ally: Battle.Fighter
var _foe: Battle.Fighter

var _phase := Phase.OFF
var _start := 0.0
var _beats: Array = []
var _played: Array = []
var _judged: Array = []
var _strays := 0
var _fade := 0.0
var _color := Color.WHITE
var _grade := Rhythm.Grade.MISS
var _done_at := 0.0
var _notes: Array[AudioStreamWAV] = []
var _perfect: AudioStreamWAV
var _miss: AudioStreamWAV
var _stray: AudioStreamWAV
var _sfx: Array[AudioStreamPlayer] = []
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

	kid = Sprite2D.new()
	kid.texture = PlayerArt.frames().get_frame_texture(&"idle_side", 0)
	kid.flip_h = true
	kid.scale = Vector2(3, 3)
	kid.offset = Vector2(0, -11)
	kid.position = KID_AT
	ally_sprite = _fighter_sprite()
	foe_sprite = _fighter_sprite()
	_add_mirror(kid)
	root.add_child(kid)

	ally_info = _info(Vector2(14, 12), false)
	foe_info = _info(Vector2(466, 12), true)

	var band := TextureRect.new()
	var grad := GradientTexture2D.new()
	grad.fill_from = Vector2(0, 0)
	grad.fill_to = Vector2(0, 1)
	grad.gradient = Gradient.new()
	grad.gradient.set_color(0, Color(INK, 0.0))
	grad.gradient.set_color(1, Color(INK, 0.92))
	grad.width = 8
	grad.height = 64
	band.texture = grad
	band.position = Vector2(0, 286)
	band.size = Vector2(640, 74)
	band.stretch_mode = TextureRect.STRETCH_SCALE
	root.add_child(band)
	subtitle = _text(Vector2(40, 306), Vector2(560, 20), 12, PALE)
	prompt = _text(Vector2(40, 300), Vector2(560, 16), 10, Color(PALE, 0.7))
	menu = HBoxContainer.new()
	menu.position = Vector2(80, 322)
	menu.size = Vector2(480, 22)
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_theme_constant_override("separation", 14)
	root.add_child(menu)
	for i in 4:
		var b := Button.new()
		b.flat = true
		b.custom_minimum_size = Vector2(100, 20)
		b.add_theme_font_size_override("font_size", 12)
		b.add_theme_color_override("font_outline_color", INK)
		b.add_theme_constant_override("outline_size", 4)
		var empty := StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, empty)
		b.pressed.connect(_on_button.bind(i))
		b.focus_entered.connect(_refresh_cursor)
		b.focus_exited.connect(_refresh_cursor)
		b.mouse_entered.connect(_on_hover.bind(b))
		menu.add_child(b)
		buttons.append(b)

	strip = Node2D.new()
	strip.draw.connect(_draw_strip)
	root.add_child(strip)
	strip_label = _text(Vector2(STRIP.position.x, STRIP.position.y - 18), Vector2(STRIP.size.x, 14), 10, PALE)
	grade_label = _text(Vector2(0, 0), Vector2(200, 30), 20, Color.WHITE)
	grade_label.pivot_offset = Vector2(100, 15)

	wipe = ColorRect.new()
	wipe.size = root.size
	wipe.material = TownMap._shader("res://shaders/transition.gdshader")
	wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wipe)

	for i in 4:
		var p := AudioStreamPlayer.new()
		p.volume_db = -4.0
		add_child(p)
		_sfx.append(p)
	for f: float in PITCHES:
		_notes.append(Synth.tone(f, 0.3, 9.0, 0.32))
	_perfect = Synth.tone(1760.0, 0.3, 9.0, 0.28, 0.0, 300.0)
	_miss = Synth.tone(170.0, 0.25, 10.0, 0.3, 0.45)
	_stray = Synth.tone(240.0, 0.08, 30.0, 0.25, 0.6)
	root.visible = false
	_set_wipe(0.0)


# --- the fight -----------------------------------------------------------------

func run(foe_id: StringName, level: int) -> Result:
	_foe = Battle.Fighter.new(foe_id, level)
	_team.clear()
	for id in book.team():
		_team.append(Battle.Fighter.new(id, book.levels.get(id, 5)))   # healed for every fight in the prototype
	_ally = _team[0]
	_fade = clampf((level - 5) / 5.0, 0.0, 0.85)   # in thicker fog, the echo's guide fades: trust your ears

	music.play("meet")
	await _wipe_to(1.0, 0.6)
	root.visible = true
	_hide_ui()
	(bg.material as ShaderMaterial).set_shader_parameter("tint", MemoryBook.TYPES[_foe.type])
	_show_foe()
	_show_ally()
	music.play_fight(_foe.type)
	foe_sprite.modulate.a = 0.0
	ally_sprite.position.x = KID_AT.x
	ally_sprite.scale = Vector2(0.5, 0.5)
	await _wipe_to(0.0, 0.6)
	var t := create_tween()
	t.tween_property(foe_sprite, "modulate:a", 1.0, 0.8)
	await say("Something takes shape in the rain. %s." % _foe.name, 0.9)
	await _step_out()

	var result := Result.LOST
	while true:
		var action := await choose()
		if action == Action.RUN:
			await say("You back away into the fog.", 0.7)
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

	await _wipe_to(1.0, 0.6)
	root.visible = false
	music.play_town()
	_wipe_to(0.0, 0.6)
	return result


func _ally_turn(move: StringName) -> void:
	var m: Dictionary = Battle.MOVES[move]
	await say("%s: %s" % [_ally.name, m.name], 0.3)
	var g := await play_echo(move, true, MemoryBook.TYPES[m.type])
	var dmg := Battle.damage(_ally, _foe, move, Rhythm.attack_mult(g), 1.0, randf_range(0.9, 1.0))
	await _hit(ally_sprite, foe_sprite, dmg, MemoryBook.TYPES[m.type], g == Rhythm.Grade.PERFECT)
	_foe.hurt(dmg)
	_update_hp()
	var fx := Battle.effect_text(move, _foe)
	if fx != "":
		await say(fx, 0.6)


func _foe_turn() -> void:
	var move := Battle.ai_move(_foe, _ally)
	var m: Dictionary = Battle.MOVES[move]
	await say("%s: %s" % [_foe.name, m.name], 0.3)
	var g := await play_echo(move, false, MemoryBook.TYPES[m.type])
	var dmg := Battle.damage(_foe, _ally, move, 1.0, Rhythm.defend_mult(g), randf_range(0.9, 1.0))
	await _hit(foe_sprite, ally_sprite, dmg, MemoryBook.TYPES[m.type], false)
	_ally.hurt(dmg)
	_update_hp()
	if g == Rhythm.Grade.PERFECT:
		await say("You held on.", 0.5)
	var fx := Battle.effect_text(move, _ally)
	if fx != "":
		await say(fx, 0.6)


func _alive_others() -> Array[Battle.Fighter]:
	var out: Array[Battle.Fighter] = []
	for f in _team:
		if f != _ally and not f.fainted():
			out.append(f)
	return out


## Your memory comes out of you and floats forward.
func _step_out() -> void:
	ally_sprite.position = Vector2(KID_AT.x, GROUND - 40)
	ally_sprite.scale = Vector2(0.4, 0.4)
	ally_sprite.modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(ally_sprite, "position", ALLY_AT, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(ally_sprite, "scale", Vector2(2, 2), 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(ally_sprite, "modulate:a", 1.0, 0.3)
	music.play("blip", 0.7)
	await say("%s steps out of you." % _ally.name, 0.5)


func _swap_to(f: Battle.Fighter) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(ally_sprite, "position", Vector2(KID_AT.x, GROUND - 40), 0.3)
	t.tween_property(ally_sprite, "scale", Vector2(0.4, 0.4), 0.3)
	t.tween_property(ally_sprite, "modulate:a", 0.0, 0.3)
	await t.finished
	_ally = f
	_show_ally()
	await _step_out()


# --- presentation -----------------------------------------------------------------

func _hide_ui() -> void:
	menu.visible = false
	prompt.text = ""
	subtitle.text = ""
	strip.visible = false
	strip_label.text = ""
	grade_label.text = ""


func _show_foe() -> void:
	foe_sprite.texture = CreatureArt.texture(_foe.id, 56)
	foe_sprite.flip_h = false
	foe_sprite.position = FOE_AT
	_reset_fx(foe_sprite)
	_set_halo(foe_sprite, MemoryBook.TYPES[_foe.type])
	_fill_info(foe_info, _foe)


func _show_ally() -> void:
	ally_sprite.texture = CreatureArt.texture(_ally.id, 48)
	ally_sprite.flip_h = true
	ally_sprite.position = ALLY_AT
	_reset_fx(ally_sprite)
	_set_halo(ally_sprite, MemoryBook.TYPES[_ally.type])
	_fill_info(ally_info, _ally)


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
	t.tween_property(attacker, "position", start + (target.position - start) * 0.3, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(attacker, "position", start, 0.22)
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
	var top := target.position.y - target.texture.get_height() * 2.0
	_sparks(Vector2(target.position.x, target.position.y - target.texture.get_height()), color, 26 if big else 14)
	var label := _text(Vector2(target.position.x - 50, top - 6), Vector2(100, 22), 18 if big else 15, Color(1.0, 0.95, 0.6) if big else Color.WHITE)
	label.text = str(dmg)
	var rise := create_tween().set_parallel()
	rise.tween_property(label, "position:y", label.position.y - 20, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rise.tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.45)
	rise.chain().tween_callback(label.queue_free)
	if hit_shot != "":
		await get_tree().create_timer(0.12).timeout
		_save(hit_shot)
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
		foe_sprite.offset.y = -28 - roundf(sin(t * 1.8) * 2.0)
		ally_sprite.offset.y = -24 - roundf(sin(t * 1.8 + 1.3) * 2.0)
		for s: Sprite2D in _mirrors:
			_sync_mirror(s)
	_echo_tick()


# --- the wet street: reflections and glows -----------------------------------------

func _fighter_sprite() -> Sprite2D:
	var s := Sprite2D.new()
	s.material = TownMap._shader("res://shaders/sprite_fx.gdshader")
	var halo := Sprite2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halo.material = m
	root.add_child(halo)
	_halos[s] = halo
	_add_mirror(s)
	root.add_child(s)
	return s


func _add_mirror(s: Sprite2D) -> void:
	var r := Sprite2D.new()
	r.flip_v = true
	root.add_child(r)
	_mirrors[s] = r


func _set_halo(s: Sprite2D, col: Color) -> void:
	(_halos[s] as Sprite2D).texture = PixelArt.glow(150, Color(col.r, col.g, col.b, 0.28), 1.8)


## A sprite's upside-down twin in the puddles, dim and a little blue.
func _sync_mirror(s: Sprite2D) -> void:
	var r: Sprite2D = _mirrors[s]
	r.texture = s.texture
	r.flip_h = s.flip_h
	r.scale = s.scale
	r.visible = s.visible
	var h := float(s.texture.get_height()) if s.texture else 0.0
	var bottom := s.position.y + (s.offset.y + h / 2.0) * s.scale.y
	r.offset = Vector2(s.offset.x, h / 2.0)
	r.position = Vector2(s.position.x, 2.0 * GROUND - bottom)
	var m := s.material as ShaderMaterial
	var gone: float = m.get_shader_parameter("dissolve") if m and m.get_shader_parameter("dissolve") != null else 0.0
	r.modulate = Color(0.55, 0.62, 0.8, 0.28 * s.modulate.a * (1.0 - gone))
	if _halos.has(s):
		var halo: Sprite2D = _halos[s]
		halo.position = s.position + Vector2(0, s.offset.y * s.scale.y)
		halo.modulate.a = s.modulate.a * (1.0 - gone)


# --- the echo ------------------------------------------------------------------------

## The attacker plays the move's phrase (LISTEN); then you echo it (ECHO). Returns a Rhythm.Grade.
func play_echo(move: StringName, attack: bool, color: Color) -> int:
	_beats = Rhythm.phrase(move, randi())
	_played.clear()
	_judged.clear()
	for i in _beats.size():
		_played.append(false)
		_judged.append(-1)
	_strays = 0
	_color = color
	grade_label.text = ""
	subtitle.text = ""
	var now := Time.get_ticks_usec() / 1e6
	var mt := music.fight_time()
	var wait := 0.0 if mt < 0.0 else Rhythm.BEAT - fmod(mt, Rhythm.BEAT)
	if wait < 0.15:
		wait += Rhythm.BEAT
	_start = now + wait
	strip_label.set_meta("attack", attack)
	_phase = Phase.LISTEN
	strip.visible = true
	strip_label.text = "Listen..."
	strip_label.add_theme_color_override("font_color", PALE)
	var g: int = await rhythm_done
	strip.visible = false
	strip_label.text = ""
	return g


func _bar() -> float:
	return Rhythm.BAR_BEATS * Rhythm.BEAT


func _echo_tick() -> void:
	if _phase == Phase.OFF:
		return
	var now := Time.get_ticks_usec() / 1e6
	var t := now - _start
	strip.queue_redraw()
	if _phase == Phase.LISTEN:
		for i in _beats.size():
			if not _played[i] and t >= _beats[i] * Rhythm.BEAT:
				_played[i] = true
				_play(_notes[i % _notes.size()])
				_pulse(_singer())
		if t >= _bar() - 0.3 and strip_label.text != "Your turn!":
			strip_label.text = "Your turn!"
			strip_label.add_theme_color_override("font_color", _color.lightened(0.3))
		if t >= _bar():
			_phase = Phase.ECHO
			if echo_shot != "":
				get_tree().create_timer(_bar() * 0.55).timeout.connect(func(): _save(echo_shot))
	elif _phase == Phase.ECHO:
		var times := []
		for b: float in _beats:
			times.append(_bar() + b * Rhythm.BEAT)
		var pressed := Input.is_action_just_pressed(&"jump")
		var at := t
		if auto_grade >= 0 and auto_grade < 2:
			for i in _beats.size():
				if _judged[i] < 0 and t >= times[i] + (0.0 if auto_grade == 0 else 0.1):
					pressed = true
					at = times[i] + (0.0 if auto_grade == 0 else 0.1)
					break
		if pressed:
			var i := Rhythm.match_press(times, _judged, at)
			if i >= 0:
				var g := Rhythm.grade(at - times[i])
				_judged[i] = g
				_play(_notes[i % _notes.size()] if g != Rhythm.Grade.MISS else _miss)
				_pulse(kid)
			else:
				_strays += 1
				_play(_stray)
		for i in _beats.size():
			if _judged[i] < 0 and t > times[i] + Rhythm.GOOD_WINDOW:
				_judged[i] = Rhythm.Grade.MISS
		if not _judged.has(-1):
			_grade = Rhythm.combine(_judged, _strays)
			_show_grade()
			_phase = Phase.SHOW
			_done_at = now + 0.55
	elif _phase == Phase.SHOW and now >= _done_at:
		_phase = Phase.OFF
		rhythm_done.emit(_grade)


func _singer() -> Sprite2D:
	return ally_sprite if strip_label.get_meta("attack", true) else foe_sprite


func _show_grade() -> void:
	grade_label.text = Rhythm.NAMES[_grade]
	grade_label.add_theme_color_override("font_color", [Color(1.0, 0.9, 0.4), Color(0.7, 0.95, 0.7), Color(0.7, 0.7, 0.78)][_grade])
	grade_label.position = Vector2(STRIP.get_center().x - 100, STRIP.end.y + 4)
	grade_label.scale = Vector2(1.6, 1.6)
	create_tween().tween_property(grade_label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_play(_miss if _grade == Rhythm.Grade.MISS else _perfect)


func _pulse(s: Sprite2D) -> void:
	var base := s.scale
	var t := create_tween()
	t.tween_property(s, "scale", base * Vector2(1.1, 0.92), 0.05)
	t.tween_property(s, "scale", base, 0.12)


## One bar, left to right. Listening, the notes light up as they sound. Echoing, they wait as rings
## (fainter in thicker fog) and fill in gold, green or grey as you hit them.
func _draw_strip() -> void:
	var r := STRIP
	var t := Time.get_ticks_usec() / 1e6 - _start
	var echo := _phase != Phase.LISTEN
	var head := clampf((t - (_bar() if echo else 0.0)) / _bar(), 0.0, 1.0)
	strip.draw_rect(r.grow(4), Color(INK, 0.55))
	var mid := r.position.y + r.size.y / 2.0
	strip.draw_line(Vector2(r.position.x, mid), Vector2(r.end.x, mid), Color(PALE, 0.25), 1.0)
	for b in 4:
		var x := r.position.x + r.size.x * b / 4.0
		strip.draw_line(Vector2(x, mid - 5), Vector2(x, mid + 5), Color(PALE, 0.35), 1.0)
	for i in _beats.size():
		var x: float = r.position.x + r.size.x * float(_beats[i]) / Rhythm.BAR_BEATS
		var c := Vector2(x, mid)
		if not echo:
			if _played[i]:
				var since: float = t - float(_beats[i]) * Rhythm.BEAT
				var grow := maxf(0.0, 0.25 - since) * 10.0
				strip.draw_circle(c, 5.0 + grow, _color)
		elif _judged[i] >= 0:
			strip.draw_circle(c, 5.0, [Color(1.0, 0.88, 0.4), Color(0.6, 0.9, 0.6), Color(0.45, 0.42, 0.5)][_judged[i]])
		else:
			strip.draw_arc(c, 5.0, 0, TAU, 20, Color(_color, 1.0 - _fade), 1.5)
	var hx := r.position.x + r.size.x * head
	strip.draw_line(Vector2(hx, r.position.y - 2), Vector2(hx, r.end.y + 2), Color(1, 1, 1, 0.85), 2.0)


func _play(stream: AudioStream) -> void:
	for p in _sfx:
		if not p.playing:
			p.stream = stream
			p.play()
			return
	_sfx[0].stream = stream
	_sfx[0].play()


# --- subtitles and the command row ----------------------------------------------------

func say(text: String, wait := 1.0) -> void:
	menu.visible = false
	prompt.text = ""
	grade_label.text = ""
	subtitle.position.y = 312
	subtitle.text = text
	subtitle.visible_ratio = 0.0
	var t := create_tween()
	t.tween_property(subtitle, "visible_ratio", 1.0, text.length() * 0.018)
	await t.finished
	await get_tree().create_timer(wait).timeout


func choose() -> int:
	subtitle.text = ""
	prompt.text = "What will %s do?" % _ally.name
	for i in 2:
		var m: Dictionary = Battle.MOVES[_ally.moves[i]]
		buttons[i].set_meta("label", m.name)
		buttons[i].set_meta("color", MemoryBook.TYPES[m.type])
	buttons[2].set_meta("label", "Swap")
	buttons[2].set_meta("color", PALE)
	buttons[2].disabled = _alive_others().is_empty()
	buttons[3].set_meta("label", "Run")
	buttons[3].set_meta("color", PALE)
	menu.visible = true
	buttons[0].grab_focus()
	_refresh_cursor()
	if auto_pick >= 0:
		get_tree().create_timer(0.4).timeout.connect(func(): picked.emit(auto_pick))
	var a: int = await picked
	music.play("blip")
	menu.visible = false
	prompt.text = ""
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
		var col: Color = b.get_meta("color", PALE)
		var on := b.has_focus()
		b.text = ("◆ " if on else "") + label
		var shown := col if on else Color(PALE, 0.55)
		for st in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			b.add_theme_color_override(st, shown)
		b.add_theme_color_override("font_disabled_color", Color(PALE, 0.2))


func _unhandled_key_input(event: InputEvent) -> void:
	if not menu.visible or not event.is_pressed():
		return
	var k := (event as InputEventKey).physical_keycode
	if k >= KEY_1 and k <= KEY_4 and not buttons[k - KEY_1].disabled:
		picked.emit(k - KEY_1)
		get_viewport().set_input_as_handled()


# --- names and threads of light ---------------------------------------------------------

func _info(at: Vector2, right: bool) -> Dictionary:
	var align := HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_LEFT
	var name := _text(at, Vector2(160, 16), 12, PALE)
	name.horizontal_alignment = align
	var back := ColorRect.new()
	back.position = at + Vector2(0, 19)
	back.size = Vector2(160, 3)
	back.color = Color(INK, 0.6)
	root.add_child(back)
	var fill := ColorRect.new()
	fill.size = Vector2(160, 3)
	back.add_child(fill)
	var hp := _text(at + Vector2(0, 24), Vector2(160, 12), 9, Color(PALE, 0.7))
	hp.horizontal_alignment = align
	return { "name": name, "fill": fill, "hp": hp, "right": right }


func _fill_info(info: Dictionary, f: Battle.Fighter) -> void:
	info.name.text = ("Lv%d  %s" if info.right else "%s  Lv%d") % ([f.level, f.name] if info.right else [f.name, f.level])
	info.name.add_theme_color_override("font_color", PALE if f.type == &"self" else MemoryBook.TYPES[f.type].lightened(0.25))
	(info.fill as ColorRect).color = MemoryBook.TYPES[f.type].lightened(0.1)
	_set_bar(info, f, false)


func _update_hp() -> void:
	_set_bar(foe_info, _foe, true)
	_set_bar(ally_info, _ally, true)


func _set_bar(info: Dictionary, f: Battle.Fighter, animate: bool) -> void:
	var ratio := clampf(float(f.hp) / f.max_hp, 0.0, 1.0)
	var fill: ColorRect = info.fill
	var w := 160.0 * ratio
	var x := 160.0 - w if info.right else 0.0           # the foe's thread shortens toward the edge of the screen
	info.hp.text = "%d / %d" % [f.hp, f.max_hp]
	if animate:
		var t := create_tween().set_parallel()
		t.tween_property(fill, "size:x", w, 0.5)
		t.tween_property(fill, "position:x", x, 0.5)
	else:
		fill.size.x = w
		fill.position.x = x


# --- building blocks ---------------------------------------------------------------------

func _wipe_to(v: float, dur: float) -> void:
	var m := wipe.material as ShaderMaterial
	var now: Variant = m.get_shader_parameter("progress")
	var t := create_tween()
	t.tween_method(_set_wipe, 0.0 if now == null else float(now), v, dur)
	await t.finished


func _set_wipe(v: float) -> void:
	(wipe.material as ShaderMaterial).set_shader_parameter("progress", v)
	wipe.visible = v > 0.0


func _text(at: Vector2, size: Vector2, font: int, col: Color) -> Label:
	var l := Label.new()
	l.position = at
	l.size = size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 4)
	root.add_child(l)
	return l


func _save(path: String) -> void:
	get_viewport().get_texture().get_image().save_png(path)
	print("captured ", path)
	get_tree().quit()
