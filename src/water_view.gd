extends Node2D
## Water that has broken into the tunnels.

const BODY := Color(0.16, 0.42, 0.62, 0.62)
const TOP := Color(0.62, 0.86, 0.95, 0.75)

var world: World
var t := 0.0
var was_wet := false


func _process(dt: float) -> void:
	t += dt
	if was_wet or not world.water.is_empty():
		was_wet = not world.water.is_empty()
		queue_redraw()


func _draw() -> void:
	var cs := float(World.CELL)
	for i: int in world.water:
		var c := Vector2(i % World.W, i / World.W)
		var full: bool = world.water.get(i - World.W, 0.0) > 0.05
		var h := cs if full else cs * clampf(world.water[i], 0.0, 1.0)
		if not full:
			h = clampf(h + 0.6 * sin(t * 2.4 + c.x * 1.3), 0.8, cs)
		draw_rect(Rect2(c.x * cs, (c.y + 1.0) * cs - h, cs, h), BODY)
		if not full:
			draw_rect(Rect2(c.x * cs, (c.y + 1.0) * cs - h, cs, 1.2), TOP)
