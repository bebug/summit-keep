extends SceneTree
## Makes the icon of the program from the finished keep: godot --headless --path . --script tools/make_icon.gd


func _initialize() -> void:
	var keep := Image.load_from_file("res://art/sprites/keep_4.png")
	keep.convert(Image.FORMAT_RGBA8)
	var used := keep.get_used_rect()
	keep = keep.get_region(used)
	var side := maxi(used.size.x, used.size.y)
	var icon := Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	icon.blit_rect(keep, Rect2i(Vector2i.ZERO, used.size), Vector2i((side - used.size.x) / 2, side - used.size.y))
	icon.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	icon.save_png("res://art/icon.png")
	quit()
