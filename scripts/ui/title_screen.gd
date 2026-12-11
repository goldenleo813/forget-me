class_name TitleScreen
extends CanvasLayer
## The name of the game over the foggy town. Any key starts.

signal started(resume: bool)

const INK := Color("2a2230")

var _ready_for_input := false
var _has_save := false


func _init(has_save := false) -> void:
	_has_save = has_save


func _ready() -> void:
	layer = 15
	var shade := ColorRect.new()
	shade.size = Vector2(640, 360)
	shade.color = Color(0.09, 0.07, 0.14, 0.35)
	add_child(shade)
	var title := _text("Forget-Me", Vector2(0, 104), 44, Color("f4eedf"), 10)
	title.add_theme_color_override("font_shadow_color", Color(0.09, 0.07, 0.14, 0.6))
	title.add_theme_constant_override("shadow_offset_y", 4)
	_text("Every monster in this town is something you forgot.", Vector2(0, 166), 11, Color("dcd6e6"), 4)
	var press := _text("SPACE: continue      N: new game" if _has_save else "Press SPACE", Vector2(0, 250), 12, Color("ffe6a0"), 4)
	var blink := press.create_tween().set_loops()
	blink.tween_property(press, "modulate:a", 0.25, 0.8)
	blink.tween_property(press, "modulate:a", 1.0, 0.8)
	get_tree().create_timer(0.4).timeout.connect(func(): _ready_for_input = true)


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_for_input:
		return
	var fresh: bool = event is InputEventKey and event.pressed and (event as InputEventKey).physical_keycode == KEY_N
	if event.is_action_pressed(&"jump") or event.is_action_pressed(&"ui_accept") or fresh:
		var resume: bool = _has_save and not fresh
		_ready_for_input = false
		get_viewport().set_input_as_handled()
		var t := create_tween()
		for c in get_children():
			if c is CanvasItem:
				t.parallel().tween_property(c, "modulate:a", 0.0, 0.6)
		t.tween_callback(func():
			started.emit(resume)
			queue_free())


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
