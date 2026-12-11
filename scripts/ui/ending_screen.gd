class_name EndingScreen
extends CanvasLayer
## The last scene: lines of text over a slow wash of colour, one at a time. SPACE moves on.
## At the very end, SPACE starts a new game.

const INK := Color("2a2230")

var ending: StringName
var _lines: Array
var _i := -1
var _label: Label
var _tween: Tween
var _done := false
var _ready_for_input := false
var _summary := ""


func _init(which: StringName, summary: String) -> void:
	ending = which
	_summary = summary


func _ready() -> void:
	layer = 18
	var e: Dictionary = Endings.ENDINGS[ending]
	_lines = e.lines
	var back := ColorRect.new()
	back.size = Vector2(640, 360)
	back.color = Color(0.06, 0.05, 0.09)
	back.modulate.a = 0.0
	add_child(back)
	var wash := ColorRect.new()
	wash.size = Vector2(640, 360)
	wash.color = (e.color as Color).darkened(0.72)
	wash.modulate.a = 0.0
	add_child(wash)
	var title := _text(e.title, Vector2(0, 70), 26, e.color, 8)
	title.modulate.a = 0.0
	_label = _text("", Vector2(70, 150), 13, Color("f4eedf"), 4)
	_label.modulate.a = 0.0
	_label.size = Vector2(500, 80)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var t := create_tween()
	t.tween_property(back, "modulate:a", 1.0, 1.6)
	t.tween_property(wash, "modulate:a", 1.0, 2.0)
	t.parallel().tween_property(title, "modulate:a", 1.0, 2.0)
	t.tween_callback(_next)


func _next() -> void:
	_i += 1
	if _i >= _lines.size():
		_finish()
		return
	_ready_for_input = false
	_tween = create_tween()
	if _i > 0:
		_tween.tween_property(_label, "modulate:a", 0.0, 0.5)
	_tween.tween_callback(func(): _label.text = _lines[_i])
	_tween.tween_property(_label, "modulate:a", 1.0, 1.2)
	_tween.tween_callback(func(): _ready_for_input = true)


func _finish() -> void:
	_done = true
	_ready_for_input = false
	var t := create_tween()
	t.tween_property(_label, "modulate:a", 0.0, 1.0)
	t.tween_callback(func():
		_label.text = ""
		_label.modulate.a = 1.0
		var end := _text("THE END", Vector2(0, 160), 18, Color("f4eedf"), 6)
		end.modulate.a = 0.0
		var sum := _text(_summary, Vector2(0, 196), 10, Color("b8b0c8"), 3)
		sum.modulate.a = 0.0
		var again := _text("SPACE: start again", Vector2(0, 300), 10, Color("ffe6a0"), 4)
		again.modulate.a = 0.0
		var t2 := create_tween()
		t2.tween_property(end, "modulate:a", 1.0, 1.4)
		t2.tween_property(sum, "modulate:a", 1.0, 1.0)
		t2.tween_property(again, "modulate:a", 1.0, 0.8)
		t2.tween_callback(func(): _ready_for_input = true))


func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed(&"jump") or event.is_action_pressed(&"ui_accept")):
		return
	get_viewport().set_input_as_handled()
	if _done:
		if _ready_for_input:
			get_tree().reload_current_scene()
		return
	if _i < 0:
		return
	if _ready_for_input:
		_next()
	elif _tween:
		_tween.kill()
		_label.text = _lines[_i]
		_label.modulate.a = 1.0
		_ready_for_input = true


func _text(s: String, at: Vector2, size: int, col: Color, outline: int) -> Label:
	var l := Label.new()
	l.text = s
	l.position = at
	l.size = Vector2(640, size + 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", outline)
	add_child(l)
	return l
