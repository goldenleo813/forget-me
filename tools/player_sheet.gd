extends SceneTree
## godot --headless --script res://tools/player_sheet.gd -- <out.png>   (the player's frames, 8x)
func _init() -> void:
	var sf := PlayerArt.frames()
	var sheet := Image.create(9 * 18 + 2, 26, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("566f4d"))
	var x := 2
	for anim in [&"walk_down", &"walk_up", &"walk_side"]:
		for f in 3:
			var img := sf.get_frame_texture(anim, f).get_image()
			sheet.blend_rect(img, Rect2i(0, 0, 16, 22), Vector2i(x, 2))
			x += 18
	sheet.resize(sheet.get_width() * 8, sheet.get_height() * 8, Image.INTERPOLATE_NEAREST)
	sheet.save_png(OS.get_cmdline_user_args()[0])
	quit()
