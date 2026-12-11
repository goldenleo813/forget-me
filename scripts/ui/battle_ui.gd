class_name BattleUI
extends CanvasLayer
## On-screen parts of a fight: health bars, the move menu, messages, and the rhythm prompt.

signal picked(action: int)          ## 0, 1 = moves, 2 = swap, 3 = run
signal rhythm_done(grade: int)
signal message_done

enum Action { MOVE_A, MOVE_B, SWAP, RUN }

var auto_pick := -1                  ## for capture runs: pick this action automatically
var auto_grade := -1                 ## and press with this grade

var foe_box: Control
var ally_box: Control
var foe_name: Label
var ally_name: Label
var foe_bar: ProgressBar
var ally_bar: ProgressBar
var ally_hp: Label
var message: Label
var menu: VBoxContainer
var buttons: Array[Button] = []
var rhythm_box: Control
var rhythm_title: Label
var dots: Array[Panel] = []
var ring: Panel
var grade_label: Label

var _sfx: AudioStreamPlayer
var _tick: AudioStreamWAV
var _tock: AudioStreamWAV
var _perfect: AudioStreamWAV
var _miss: AudioStreamWAV

var _waiting_message := false
var _rhythm_on := false
var _rhythm_start := 0.0
var _beats := 4
var _attack := true
var _lit := -1
var _judged := false
var _grade := Rhythm.Grade.MISS
var _done_at := 0.0


func _ready() -> void:
	layer = 5
	foe_box = _status_box(Vector2(820, 40))
	foe_name = foe_box.get_child(0).get_child(0)
	foe_bar = foe_box.get_child(0).get_child(1)
	ally_box = _status_box(Vector2(60, 380))
	ally_name = ally_box.get_child(0).get_child(0)
	ally_bar = ally_box.get_child(0).get_child(1)
	ally_hp = Label.new()
	ally_hp.add_theme_font_size_override("font_size", 16)
	ally_box.get_child(0).add_child(ally_hp)

	var panel := _panel(Vector2(40, 520), Vector2(1200, 170))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	panel.add_child(row)
	message = Label.new()
	message.add_theme_font_size_override("font_size", 24)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size = Vector2(760, 120)
	message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(message)
	menu = VBoxContainer.new()
	menu.custom_minimum_size.x = 360
	row.add_child(menu)
	for i in 4:
		var b := Button.new()
		b.add_theme_font_size_override("font_size", 20)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_on_button.bind(i))
		menu.add_child(b)
		buttons.append(b)

	rhythm_box = Control.new()
	rhythm_box.position = Vector2(340, 130)
	rhythm_box.size = Vector2(600, 160)
	add_child(rhythm_box)
	rhythm_title = Label.new()
	rhythm_title.add_theme_font_size_override("font_size", 22)
	rhythm_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rhythm_title.size = Vector2(600, 30)
	rhythm_title.add_theme_color_override("font_outline_color", Color.BLACK)
	rhythm_title.add_theme_constant_override("outline_size", 6)
	rhythm_box.add_child(rhythm_title)
	ring = Panel.new()
	rhythm_box.add_child(ring)
	grade_label = Label.new()
	grade_label.add_theme_font_size_override("font_size", 40)
	grade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grade_label.size = Vector2(600, 50)
	grade_label.position = Vector2(0, 110)
	grade_label.add_theme_color_override("font_outline_color", Color.BLACK)
	grade_label.add_theme_constant_override("outline_size", 8)
	rhythm_box.add_child(grade_label)

	_sfx = AudioStreamPlayer.new()
	_sfx.max_polyphony = 4
	add_child(_sfx)
	_tick = Synth.tone(880.0, 0.08, 40.0, 0.35)
	_tock = Synth.tone(1320.0, 0.14, 25.0, 0.45)
	_perfect = Synth.tone(1760.0, 0.35, 8.0, 0.35, 0.0, 400.0)
	_miss = Synth.tone(180.0, 0.25, 10.0, 0.35, 0.4)
	visible = false


# --- status --------------------------------------------------------------------

func show_fighters(ally: Battle.Fighter, foe: Battle.Fighter) -> void:
	visible = true
	rhythm_box.visible = false
	foe_name.text = "%s   Lv %d" % [foe.name, foe.level]
	foe_name.add_theme_color_override("font_color", MemoryBook.TYPES[foe.type])
	ally_name.text = "%s   Lv %d" % [ally.name, ally.level]
	ally_name.add_theme_color_override("font_color", MemoryBook.TYPES[ally.type])
	foe_bar.max_value = foe.max_hp
	ally_bar.max_value = ally.max_hp
	foe_bar.value = foe.hp
	ally_bar.value = ally.hp
	ally_hp.text = "%d / %d" % [ally.hp, ally.max_hp]


func update_hp(ally: Battle.Fighter, foe: Battle.Fighter) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(foe_bar, "value", float(foe.hp), 0.4)
	t.tween_property(ally_bar, "value", float(ally.hp), 0.4)
	ally_hp.text = "%d / %d" % [ally.hp, ally.max_hp]


# --- messages and menu ---------------------------------------------------------

func say(text: String, wait := 1.1) -> void:
	menu.visible = false
	message.text = text
	await get_tree().create_timer(wait).timeout


func choose(ally: Battle.Fighter, can_swap: bool) -> int:
	message.text = "What will %s do?" % ally.name
	for i in 2:
		var m: Dictionary = Battle.MOVES[ally.moves[i]]
		buttons[i].text = "%d   %s   (%s)" % [i + 1, m.name, String(m.type).to_upper()]
	buttons[2].text = "3   Swap"
	buttons[2].disabled = not can_swap
	buttons[3].text = "4   Run"
	menu.visible = true
	buttons[0].grab_focus()
	if auto_pick >= 0:
		get_tree().create_timer(0.4).timeout.connect(func(): picked.emit(auto_pick))
	var a: int = await picked
	menu.visible = false
	return a


func _on_button(i: int) -> void:
	if menu.visible:
		picked.emit(i)


func _unhandled_key_input(event: InputEvent) -> void:
	if not menu.visible or not event.is_pressed():
		return
	var k := (event as InputEventKey).physical_keycode
	if k >= KEY_1 and k <= KEY_4 and not buttons[k - KEY_1].disabled:
		picked.emit(k - KEY_1)
		get_viewport().set_input_as_handled()


# --- rhythm --------------------------------------------------------------------

## Counts in `beats` beats; the player presses on the last one. Returns a Rhythm.Grade.
func play_rhythm(beats: int, attack: bool, color: Color) -> int:
	_beats = beats
	_attack = attack
	_lit = -1
	_judged = false
	_done_at = 0.0
	rhythm_box.visible = true
	grade_label.text = ""
	rhythm_title.text = ("Strike!  SPACE on the last beat" if attack else "Brace!  SPACE on the last beat")
	rhythm_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5) if attack else Color(0.6, 0.85, 1.0))
	for d in dots:
		d.queue_free()
	dots.clear()
	var gap := 110.0
	var x0 := 300.0 - gap * (beats - 1) / 2.0
	for i in beats:
		var d := Panel.new()
		var last := i == beats - 1
		var r := 34.0 if last else 22.0
		d.size = Vector2(r * 2, r * 2)
		d.position = Vector2(x0 + i * gap - r, 75 - r)
		d.add_theme_stylebox_override("panel", _circle(Color(0.25, 0.25, 0.28, 0.9), color if last else Color(0.7, 0.7, 0.7), 3))
		rhythm_box.add_child(d)
		dots.append(d)
	ring.add_theme_stylebox_override("panel", _circle(Color(0, 0, 0, 0), color, 4))
	ring.visible = true
	_rhythm_start = Time.get_ticks_usec() / 1e6
	_rhythm_on = true
	var g: int = await rhythm_done
	rhythm_box.visible = false
	return g


func _process(_delta: float) -> void:
	if not _rhythm_on:
		return
	var t := Time.get_ticks_usec() / 1e6 - _rhythm_start
	var target := Rhythm.BEAT * _beats                 # beat k lands at (k + 1) beats; the last is the target
	var beat := int(floor(t / Rhythm.BEAT)) - 1
	if beat > _lit and beat < _beats:
		_lit = beat
		_sfx.stream = _tock if beat == _beats - 1 else _tick
		_sfx.play()
		var d := dots[beat]
		var t2 := create_tween()
		t2.tween_property(d, "scale", Vector2(1.25, 1.25), 0.05)
		t2.tween_property(d, "scale", Vector2.ONE, 0.15)
		d.pivot_offset = d.size / 2
		var sb := d.get_theme_stylebox("panel") as StyleBoxFlat
		sb.bg_color = sb.border_color if beat == _beats - 1 else Color(0.95, 0.95, 0.92)
	# The ring closes in on the last dot, landing exactly on the beat.
	var last := dots[_beats - 1]
	var c := last.position + last.size / 2
	var k := clampf((target - t) / (Rhythm.BEAT * 2.0), 0.0, 1.0)
	var r := last.size.x / 2 + k * 70.0
	ring.size = Vector2(r * 2, r * 2)
	ring.position = c - Vector2(r, r)
	ring.visible = not _judged and t < target + Rhythm.GOOD_WINDOW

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
	grade_label.add_theme_color_override("font_color", [Color(1.0, 0.9, 0.4), Color(0.7, 0.95, 0.7), Color(0.7, 0.7, 0.75)][g])
	_sfx.stream = _miss if g == Rhythm.Grade.MISS else _perfect
	_sfx.play()
	_done_at = Time.get_ticks_usec() / 1e6 + 0.45


# --- building blocks -----------------------------------------------------------

func _status_box(at: Vector2) -> Control:
	var p := _panel(at, Vector2(400, 0))
	var v := VBoxContainer.new()
	p.add_child(v)
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 24)
	v.add_child(l)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(360, 16)
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.15, 0.15, 0.18)
	bg.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.55, 0.9, 0.6)
	fill.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	v.add_child(bar)
	return p


func _panel(at: Vector2, size: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.position = at
	p.custom_minimum_size = size
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.05, 0.06, 0.08, 0.86)
	s.border_color = Color(0.85, 0.85, 0.8, 0.5)
	s.set_border_width_all(2)
	s.set_corner_radius_all(10)
	s.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", s)
	add_child(p)
	return p


func _circle(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(999)
	s.anti_aliasing = true
	return s
