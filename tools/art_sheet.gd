extends SceneTree
## godot --headless --script res://tools/art_sheet.gd -- <out.png>
func _init() -> void:
	var ids := [&"paperboat", &"kitecat", &"drizzlet", &"slamjaw", &"hushmoth", &"shellshy", &"lanternheart"]
	var sheet := Image.create(7 * 72, 72 + 28 + 24, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("8a8f96"))
	for i in ids.size():
		var big := CreatureArt.texture(ids[i], 64).get_image()
		sheet.blit_rect(big, Rect2i(0, 0, 64, 64), Vector2i(i * 72 + 4, 4))
		var small := CreatureArt.texture(ids[i], 20).get_image()
		sheet.blit_rect(small, Rect2i(0, 0, 20, 20), Vector2i(i * 72 + 4, 76))
	var sf := PlayerArt.frames()
	var x := 4
	for anim in [&"walk_down", &"walk_up", &"walk_side"]:
		for f in 3:
			var img := sf.get_frame_texture(anim, f).get_image()
			sheet.blit_rect(img, Rect2i(0, 0, 16, 20), Vector2i(x, 100))
			x += 18
	sheet.resize(sheet.get_width() * 3, sheet.get_height() * 3, Image.INTERPOLATE_NEAREST)
	sheet.save_png(OS.get_cmdline_user_args()[0])
	quit()
