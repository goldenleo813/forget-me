class_name Hud
extends CanvasLayer
## The team, the fog meter, and the keep-or-remember choice when you meet a memory.

signal chose(kept: bool)

var team_label: Label
var fog_label: Label
var hint: Label
var panel: PanelContainer
var title: Label
var body: Label
var choice_row: HBoxContainer
var _open := false
var _showing_result := false
var _team_full := false


func _ready() -> void:
	team_label = _label(22, Vector2(24, 18), HORIZONTAL_ALIGNMENT_LEFT)
	fog_label = _label(22, Vector2(24, 48), HORIZONTAL_ALIGNMENT_LEFT)
	hint = _label(18, Vector2(0, 0), HORIZONTAL_ALIGNMENT_CENTER)
	hint.anchor_left = 0.0
	hint.anchor_right = 1.0
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_top = -40
	hint.offset_bottom = -12
	hint.text = "WASD move   SHIFT run   SPACE jump (keep running and jump again to go higher)   Q/E or drag: camera   Touch a memory to face it"

	panel = PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -440
	panel.offset_right = 440
	panel.offset_top = -260
	panel.offset_bottom = -60
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.08, 0.88)
	style.border_color = Color(0.85, 0.85, 0.8, 0.6)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	title = Label.new()
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	body = Label.new()
	body.add_theme_font_size_override("font_size", 20)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = 830
	box.add_child(body)
	choice_row = HBoxContainer.new()
	choice_row.add_theme_constant_override("separation", 40)
	box.add_child(choice_row)
	choice_row.add_child(_choice("[K]  KEEP IT", "It joins your team.  You forget it.  The fog here thickens.", Color(0.95, 0.75, 0.4)))
	choice_row.add_child(_choice("[R]  REMEMBER IT", "It fades away.  You get the memory back.  The fog thins.", Color(0.6, 0.85, 1.0)))
	panel.visible = false
	add_child(panel)


func show_encounter(data: Dictionary, team_full := false) -> void:
	_open = true
	_showing_result = false
	_team_full = team_full
	title.text = "%s  (%s)" % [data.name, String(data.type).to_upper()]
	title.add_theme_color_override("font_color", MemoryBook.TYPES[data.type])
	body.text = "It has stopped struggling. It looks at you as if it knows you."
	if team_full:
		body.text += "  (Your team is full: you can only remember it.)"
	choice_row.visible = true
	choice_row.get_child(0).modulate.a = 0.35 if team_full else 1.0
	panel.visible = true


func show_result(data: Dictionary, kept: bool) -> void:
	_showing_result = true
	choice_row.visible = false
	if kept:
		title.text = "%s joined you." % data.name
		body.text = "Something is missing now. You can't quite say what.\n\n[SPACE] continue"
	else:
		title.text = "You remember."
		body.text = "\"%s\"\n\n[SPACE] continue" % data.memory


func close() -> void:
	_open = false
	panel.visible = false


func is_open() -> bool:
	return _open


func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if _showing_result:
		if event.is_action_pressed(&"jump") or event.is_action_pressed(&"ui_accept"):
			close()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"keep") and not _team_full:
		chose.emit(true)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"remember"):
		chose.emit(false)
		get_viewport().set_input_as_handled()


func show_status(on: bool) -> void:
	team_label.visible = on
	fog_label.visible = on
	hint.visible = on


func set_status(team: Array[StringName], fog: float, district: String) -> void:
	var names: PackedStringArray = []
	for id in team:
		names.append(MemoryBook.get_data(id).name)
	team_label.text = "TEAM   " + (", ".join(names) if names.size() > 0 else "-")
	fog_label.text = "%s   FOG %d%%" % [district.to_upper(), roundi(fog * 100.0)]


func _choice(head: String, sub: String, col: Color) -> Control:
	var v := VBoxContainer.new()
	var h := Label.new()
	h.text = head
	h.add_theme_font_size_override("font_size", 22)
	h.add_theme_color_override("font_color", col)
	v.add_child(h)
	var s := Label.new()
	s.text = sub
	s.add_theme_font_size_override("font_size", 15)
	s.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.custom_minimum_size.x = 380
	v.add_child(s)
	return v


func _label(size: int, at: Vector2, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.position = at
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.9, 0.9, 0.88))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l
