extends SceneTree
## godot --headless --script res://tools/monster_sheet.gd -- <out.png>
## Every memory, big (as in a fight) and small (as in town), on a dark backdrop.
func _init() -> void:
	var ids := [&"paperboat", &"kitecat", &"drizzlet", &"lanternheart", &"slamjaw", &"hushmoth", &"shellshy", &"chalkwing", &"lilybell", &"undertow"]
	var cell := 76
	var sheet := Image.create(5 * cell, 2 * (cell + 28), false, Image.FORMAT_RGBA8)
	sheet.fill(Color("3a3448"))
	for i in ids.size():
		var x := (i % 5) * cell
		var y := (i / 5) * (cell + 28)
		var big := CreatureArt.texture(ids[i], 64).get_image()
		sheet.blend_rect(big, Rect2i(0, 0, 64, 64), Vector2i(x + 6, y + 4))
		var small := CreatureArt.texture(ids[i], 20).get_image()
		sheet.blend_rect(small, Rect2i(0, 0, 20, 20), Vector2i(x + 28, y + 72))
	sheet.resize(sheet.get_width() * 3, sheet.get_height() * 3, Image.INTERPOLATE_NEAREST)
	sheet.save_png(OS.get_cmdline_user_args()[0])
	quit()
