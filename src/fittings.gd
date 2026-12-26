extends Node2D
## Ladders, planks and lamps in the tunnels. Redrawn only when the world adds one.

var world: World
var drawn_version := -1


func _process(_dt: float) -> void:
	if drawn_version != world.fit_version:
		drawn_version = world.fit_version
		queue_redraw()


func _draw() -> void:
	for flag in [World.LADDER, World.PLANK, World.LAMP]:
		for i in world.fit.size():
			if world.fit[i] & flag:
				var c := Vector2i(i % World.W, i / World.W)
				var p := Vector2(c) * World.CELL
				match flag:
					World.LADDER:
						_ladder(c, p)
					World.PLANK:
						_plank(p)
					World.LAMP:
						_lamp(c, p)


func _ladder(c: Vector2i, p: Vector2) -> void:
	Art.put(self, "ladder", p)
	if not world.has_fit(c + Vector2i.UP, World.LADDER):
		# the top end sticks out into the cell above
		var tex := Art.tex("ladder")
		var cut := 0.4
		draw_texture_rect_region(tex, Rect2(p - Vector2(0, World.CELL * cut), Vector2(World.CELL, World.CELL * cut)),
			Rect2(0, tex.get_height() * (1.0 - cut), tex.get_width(), tex.get_height() * cut))


func _plank(p: Vector2) -> void:
	Art.put(self, "plank", p + Vector2(0, World.CELL))


func _lamp(c: Vector2i, p: Vector2) -> void:
	# beside the ladder if there is one, else in the middle of the back wall
	var x := 0.0 if world.has_fit(c, World.LADDER) else World.CELL * 0.5
	var o := p + Vector2(x, 6.0)
	Art.put_glow(self, o, 34.0, Color(1.0, 0.68, 0.28, 0.34))
	Art.put(self, "lamp", o)
	Art.put_glow(self, o + Vector2(0, 1), 6.0, Color(1.0, 0.85, 0.45, 0.22))
