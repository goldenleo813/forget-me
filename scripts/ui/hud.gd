class_name Hud
extends CanvasLayer
## Where you are and how thick the fog is, who's with you, and the keep-or-remember choice.

signal chose(kept: bool)

const INK := Color("2a2230")
const CREAM := Color("f4eedf")

var status: Panel
var place_label: Label
var fog_fill: ColorRect
var team_row: HBoxContainer
var hint: Label
var panel: Panel
var portrait: TextureRect
var title: Label
var body: Label
var choice_row: HBoxContainer
var keep_card: Panel
var continue_label: Label
var _open := false
var _note := false
var note_panel: Panel
var note_label: Label
var note_more: Label
var prompt: Label
var _note_tween: Tween
var _queue: Array = []
var whisper_label: Label
var room_label: Label
var _indoors := false
var _showing_result := false
var _team_full := false
var _team_cache: Array[StringName] = []


static func box_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = CREAM
	s.border_color = INK
	s.set_border_width_all(2)
	s.set_corner_radius_all(3)
	s.anti_aliasing = false
	s.shadow_color = Color(0.09, 0.07, 0.14, 0.45)
	s.shadow_size = 0
	s.shadow_offset = Vector2(0, 3)
	return s


func _ready() -> void:
	layer = 10
	status = _panel(Vector2(8, 8), Vector2(150, 50))
	place_label = _label(status, Vector2(8, 4), 11)
	var fog_tag := _label(status, Vector2(8, 20), 8)
	fog_tag.text = "FOG"
	fog_tag.add_theme_color_override("font_color", Color("7a7484"))
	var back := ColorRect.new()
	back.position = Vector2(32, 24)
	back.size = Vector2(108, 6)
	back.color = INK
	status.add_child(back)
	fog_fill = ColorRect.new()
	fog_fill.position = Vector2(1, 1)
	fog_fill.size = Vector2(106, 4)
	fog_fill.color = Color("aab4c0")
	back.add_child(fog_fill)
	team_row = HBoxContainer.new()
	team_row.position = Vector2(6, 31)
	team_row.add_theme_constant_override("separation", 2)
	status.add_child(team_row)

	hint = Label.new()
	hint.position = Vector2(0, 344)
	hint.size = Vector2(640, 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 8)
	hint.add_theme_color_override("font_color", Color(0.95, 0.95, 0.92, 0.85))
	hint.add_theme_color_override("font_outline_color", INK)
	hint.add_theme_constant_override("outline_size", 4)
	hint.text = "WASD / arrows: walk      SHIFT: run      Touch a glowing memory to fight it"
	add_child(hint)

	panel = _panel(Vector2(80, 214), Vector2(480, 128))
	panel.add_theme_stylebox_override("panel", box_style())
	var frame := Panel.new()
	frame.position = Vector2(10, 10)
	frame.size = Vector2(60, 60)
	var fs := box_style()
	fs.bg_color = Color("ddd6c6")
	frame.add_theme_stylebox_override("panel", fs)
	panel.add_child(frame)
	portrait = TextureRect.new()
	portrait.position = Vector2(6, 6)
	portrait.size = Vector2(48, 48)
	frame.add_child(portrait)
	title = _label(panel, Vector2(82, 8), 15)
	body = _label(panel, Vector2(82, 30), 10)
	body.size = Vector2(388, 40)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	choice_row = HBoxContainer.new()
	choice_row.position = Vector2(10, 76)
	choice_row.add_theme_constant_override("separation", 8)
	panel.add_child(choice_row)
	keep_card = _choice("K", "KEEP IT", "It joins you. You forget it. The fog here thickens.", Color("c9832f"))
	choice_row.add_child(keep_card)
	choice_row.add_child(_choice("R", "REMEMBER IT", "It fades. The memory comes back. The fog thins.", Color("3f7fb8")))
	continue_label = _label(panel, Vector2(300, 106), 9)
	continue_label.size = Vector2(170, 14)
	continue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	continue_label.text = "SPACE ▶"
	panel.visible = false

	note_panel = _panel(Vector2(90, 282), Vector2(460, 56))
	note_label = _label(note_panel, Vector2(12, 8), 11)
	note_label.size = Vector2(436, 36)
	note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_more = _label(note_panel, Vector2(300, 40), 9)
	note_more.size = Vector2(150, 12)
	note_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note_more.text = "SPACE ▶"
	note_panel.visible = false
	prompt = Label.new()
	prompt.position = Vector2(0, 326)
	prompt.size = Vector2(640, 14)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 10)
	prompt.add_theme_color_override("font_color", Color("ffe6a0"))
	prompt.add_theme_color_override("font_outline_color", INK)
	prompt.add_theme_constant_override("outline_size", 4)
	add_child(prompt)
	whisper_label = Label.new()
	whisper_label.position = Vector2(60, 130)
	whisper_label.size = Vector2(520, 40)
	whisper_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	whisper_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	whisper_label.add_theme_font_size_override("font_size", 11)
	whisper_label.add_theme_color_override("font_color", Color("e8e4f4"))
	whisper_label.add_theme_color_override("font_outline_color", Color(0.1, 0.08, 0.16, 0.6))
	whisper_label.add_theme_constant_override("outline_size", 5)
	whisper_label.modulate.a = 0.0
	add_child(whisper_label)
	room_label = Label.new()
	room_label.position = Vector2(0, 14)
	room_label.size = Vector2(640, 24)
	room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	room_label.add_theme_font_size_override("font_size", 15)
	room_label.add_theme_color_override("font_color", CREAM)
	room_label.add_theme_color_override("font_outline_color", INK)
	room_label.add_theme_constant_override("outline_size", 6)
	room_label.modulate.a = 0.0
	add_child(room_label)


func show_encounter(data: Dictionary, team_full := false) -> void:
	_open = true
	_showing_result = false
	_team_full = team_full
	portrait.texture = CreatureArt.texture(data.id, 48)
	title.text = data.name
	title.add_theme_color_override("font_color", MemoryBook.TYPES[data.type].darkened(0.4))
	body.text = "It has stopped struggling. It looks at you as if it knows you."
	if team_full:
		body.text += " (Your team is full. You can only remember it.)"
	body.visible_ratio = 1.0
	choice_row.visible = true
	continue_label.visible = false
	keep_card.modulate.a = 0.35 if team_full else 1.0
	_pop_in()


func show_result(data: Dictionary, kept: bool) -> void:
	_showing_result = true
	choice_row.visible = false
	continue_label.visible = false
	if kept:
		title.text = "%s joined you." % data.name
		body.text = "Something is missing now. You can't quite say what."
	else:
		title.text = "You remember."
		body.text = "\"%s\"" % data.memory
	body.size.y = 70
	body.visible_ratio = 0.0
	var t := create_tween()
	t.tween_property(body, "visible_ratio", 1.0, body.text.length() * 0.025)
	t.tween_callback(func(): continue_label.visible = true)


func _pop_in() -> void:
	body.size.y = 40
	panel.visible = true
	panel.pivot_offset = panel.size / 2
	panel.scale = Vector2(0.9, 0.9)
	panel.modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(panel, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(panel, "modulate:a", 1.0, 0.12)


func close() -> void:
	_open = false
	panel.visible = false


func is_open() -> bool:
	return _open


## A line of text about something you looked at, or a door that won't open.
## Several notes in a row: each SPACE moves to the next.
func show_notes(lines: Array) -> void:
	_queue = lines.slice(1)
	show_note(lines[0])


## Words from far away, faint at the top of the screen, gone on their own. Doesn't stop you walking.
func whisper(text: String) -> void:
	whisper_label.text = text
	var t := whisper_label.create_tween()
	t.tween_property(whisper_label, "modulate:a", 0.85, 2.0)
	t.tween_interval(3.0 + text.length() * 0.04)
	t.tween_property(whisper_label, "modulate:a", 0.0, 2.5)


func show_note(text: String) -> void:
	_open = true
	_note = true
	prompt.text = ""
	note_label.text = text
	note_label.visible_ratio = 0.0
	note_more.visible = false
	note_panel.visible = true
	_note_tween = create_tween()
	_note_tween.tween_property(note_label, "visible_ratio", 1.0, text.length() * 0.022)
	_note_tween.tween_callback(func(): note_more.visible = true)


func set_hint(indoors: bool, goal := "") -> void:
	if goal != "" and not indoors:
		hint.text = goal
		hint.add_theme_color_override("font_color", Color("ffe6a0"))
		return
	hint.add_theme_color_override("font_color", Color(0.95, 0.95, 0.92, 0.85))
	hint.text = "WASD: walk    SPACE: look and talk    Walk out the door to leave    TAB: album" if indoors \
		else "WASD: walk    SHIFT: run    Touch a glowing memory to fight it    ↑ at a door: go in    TAB: album"


func set_prompt(text: String) -> void:
	prompt.text = "" if _open else text


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if _note:
		if event.is_action_pressed(&"jump") or event.is_action_pressed(&"ui_accept"):
			if note_more.visible and not _queue.is_empty():
				show_note(_queue.pop_front())
			elif note_more.visible:
				_note = false
				_open = false
				note_panel.visible = false
			else:
				_note_tween.kill()
				note_label.visible_ratio = 1.0
				note_more.visible = true
			get_viewport().set_input_as_handled()
		return
	if _showing_result:
		if (event.is_action_pressed(&"jump") or event.is_action_pressed(&"ui_accept")) and continue_label.visible:
			close()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"keep") and not _team_full:
		chose.emit(true)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"remember"):
		chose.emit(false)
		get_viewport().set_input_as_handled()


func show_status(on: bool) -> void:
	status.visible = on and not _indoors
	hint.visible = on


## Indoors there's no fog to measure, so the status box steps aside and the room's name shows briefly.
func set_indoors(room_name: String) -> void:
	_indoors = room_name != ""
	status.visible = hint.visible and not _indoors
	if not _indoors:
		return
	room_label.text = room_name
	var t := room_label.create_tween()
	room_label.modulate.a = 0.0
	t.tween_property(room_label, "modulate:a", 1.0, 0.5)
	t.tween_interval(1.6)
	t.tween_property(room_label, "modulate:a", 0.0, 0.8)


func set_status(team: Array[StringName], fog: float, district: String) -> void:
	place_label.text = district
	fog_fill.size.x = 106.0 * clampf(fog, 0.0, 1.0)
	if team != _team_cache:
		_team_cache = team.duplicate()
		for c in team_row.get_children():
			c.queue_free()
		for id in team:
			var icon := TextureRect.new()
			icon.texture = CreatureArt.texture(id, 16)
			team_row.add_child(icon)


func _choice(key: String, head: String, sub: String, col: Color) -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(226, 40)
	var s := box_style()
	s.bg_color = Color("ebe4d4")
	s.border_color = col.darkened(0.2)
	p.add_theme_stylebox_override("panel", s)
	var k := _label(p, Vector2(6, 4), 12)
	k.text = "[%s]" % key
	k.add_theme_color_override("font_color", col.darkened(0.2))
	var h := _label(p, Vector2(30, 4), 11)
	h.text = head
	h.add_theme_color_override("font_color", col.darkened(0.2))
	var d := _label(p, Vector2(6, 20), 8)
	d.text = sub
	d.size = Vector2(216, 18)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_color_override("font_color", Color("5a5464"))
	return p


func _panel(at: Vector2, size: Vector2) -> Panel:
	var p := Panel.new()
	p.position = at
	p.size = size
	p.add_theme_stylebox_override("panel", box_style())
	add_child(p)
	return p


func _label(parent: Control, at: Vector2, size: int) -> Label:
	var l := Label.new()
	l.position = at
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK)
	parent.add_child(l)
	return l
