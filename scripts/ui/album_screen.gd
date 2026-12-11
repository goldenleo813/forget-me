class_name AlbumScreen
extends CanvasLayer
## The album: a photo for every memory. Remembered ones are in colour with their story; kept ones have
## lost their faces; ones still out in the fog are only fog. A kept memory can be let go of here.

signal released(id: StringName)
signal closed

const INK := Color("2a2230")
const CREAM := Color("f4eedf")
const COLS := 5

var book: MemoryBook
var fog: FogField
var _ids: Array[StringName] = []
var _cards: Array[Panel] = []
var _sel := 0
var _confirm := false
var _detail: Label
var _name: Label
var _keys: Label


func _init(memory_book: MemoryBook, fog_field: FogField) -> void:
	book = memory_book
	fog = fog_field


func _ready() -> void:
	layer = 16
	var shade := ColorRect.new()
	shade.size = Vector2(640, 360)
	shade.color = Color(0.06, 0.05, 0.09, 0.78)
	add_child(shade)
	var page := Panel.new()
	page.position = Vector2(40, 16)
	page.size = Vector2(560, 328)
	page.add_theme_stylebox_override("panel", Hud.box_style())
	add_child(page)
	var title := _label(page, "Album", Vector2(16, 8), 15)
	title.size.x = 200
	_ids.append(MemoryBook.STARTER)
	_ids.append_array(MemoryBook.wild_ids())
	for i in _ids.size():
		var card := _card(_ids[i])
		card.position = Vector2(20 + (i % COLS) * 106, 34 + (i / COLS) * 124)
		page.add_child(card)
		_cards.append(card)
	_name = _label(page, "", Vector2(20, 284), 11)
	_name.size.x = 520
	_detail = _label(page, "", Vector2(20, 268), 9)
	_detail.size = Vector2(520, 30)
	_detail.position = Vector2(20, 298)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.add_theme_color_override("font_color", INK.lightened(0.25))
	_keys = _label(page, "", Vector2(300, 8), 9)
	_keys.size.x = 244
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_select(0)


func _card(id: StringName) -> Panel:
	var d := MemoryBook.get_data(id)
	var fate: int = book.fate[id]
	var card := Panel.new()
	card.size = Vector2(98, 116)
	var st := StyleBoxFlat.new()
	st.bg_color = Color("fbf8ef")
	st.border_color = INK
	st.set_border_width_all(2)
	st.shadow_color = Color(0, 0, 0, 0.18)
	st.shadow_size = 2
	card.add_theme_stylebox_override("panel", st)
	var photo := ColorRect.new()
	photo.position = Vector2(7, 7)
	photo.size = Vector2(84, 70)
	card.add_child(photo)
	var col: Color = MemoryBook.TYPES[d.type]
	var pic := TextureRect.new()
	pic.texture = CreatureArt.texture(id, 64)
	pic.position = Vector2(10, 3)
	pic.size = Vector2(64, 64)
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	photo.add_child(pic)
	var caption := Label.new()
	caption.position = Vector2(4, 78)
	caption.size = Vector2(90, 34)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 9)
	caption.add_theme_color_override("font_color", INK)
	card.add_child(caption)
	if id == MemoryBook.STARTER:
		fate = MemoryBook.Fate.REMEMBERED
	match fate:
		MemoryBook.Fate.WILD:
			photo.color = Color("c9cbd2")
			pic.modulate = Color(1, 1, 1, 0.0 if id == MemoryBook.SHADOW and not book.shadow_ready() else 0.07)
			caption.text = "???"
		MemoryBook.Fate.KEPT:
			photo.color = Color("b8b8b8")
			pic.modulate = Color(0.55, 0.55, 0.58, 0.9)
			var blank := ColorRect.new()                     # the face, gone
			blank.color = Color(0.93, 0.92, 0.9, 0.9)
			blank.position = Vector2(26, 30)
			blank.size = Vector2(32, 18)
			photo.add_child(blank)
			caption.text = "%s\nKept · Lv %d" % [d.name, book.level_of(id)]
		_:
			photo.color = col.lerp(Color.WHITE, 0.55)
			caption.text = d.name if id != MemoryBook.STARTER else "%s\nLv %d" % [d.name, book.level_of(id)]
	return card


func _select(i: int) -> void:
	_sel = clampi(i, 0, _ids.size() - 1)
	_confirm = false
	for k in _cards.size():
		var st := _cards[k].get_theme_stylebox("panel") as StyleBoxFlat
		st.border_color = Color("e0a030") if k == _sel else INK
		st.set_border_width_all(3 if k == _sel else 2)
	var id := _ids[_sel]
	var d := MemoryBook.get_data(id)
	var fate: int = MemoryBook.Fate.REMEMBERED if id == MemoryBook.STARTER else book.fate[id]
	match fate:
		MemoryBook.Fate.WILD:
			_name.text = "???"
			_detail.text = "Something still out in the fog." if id != MemoryBook.SHADOW else "Something you don't want to find."
			_keys.text = "Arrows: look    TAB: close"
		MemoryBook.Fate.KEPT:
			_name.text = d.name
			_detail.text = "You kept this one. Whatever it was, it's gone. Only the shape of it is left."
			_keys.text = "R: let go    Arrows: look    TAB: close"
		_:
			_name.text = d.name
			_detail.text = d.memory
			_keys.text = "Arrows: look    TAB: close"


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventAction):
		return
	var handled := true
	if event.is_action_pressed(&"move_left"):
		_select(_sel - 1)
	elif event.is_action_pressed(&"move_right"):
		_select(_sel + 1)
	elif event.is_action_pressed(&"move_forward"):
		_select(_sel - COLS)
	elif event.is_action_pressed(&"move_back"):
		_select(_sel + COLS)
	elif event.is_action_pressed(&"remember"):
		_let_go()
	elif event.is_action_pressed(&"album") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"jump"):
		closed.emit()
		queue_free()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _let_go() -> void:
	var id := _ids[_sel]
	if id == MemoryBook.STARTER or book.fate[id] != MemoryBook.Fate.KEPT:
		return
	if not _confirm:
		_confirm = true
		_detail.text = "Let go of %s? You'll remember it, and it will leave your team. Press R again." % MemoryBook.get_data(id).name
		return
	book.release(id, fog)
	released.emit(id)
	for k in _cards.size():
		var at := _cards[k].position
		var parent := _cards[k].get_parent()
		_cards[k].queue_free()
		_cards[k] = _card(_ids[k])
		_cards[k].position = at
		parent.add_child(_cards[k])
	_select(_sel)


func _label(parent: Control, s: String, at: Vector2, size: int) -> Label:
	var l := Label.new()
	l.text = s
	l.position = at
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK)
	parent.add_child(l)
	return l
