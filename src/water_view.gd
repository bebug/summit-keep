extends Sprite2D
## Water that has broken into the tunnels. The shader paints it; this keeps its data texture:
## r = filling of a cell, g = water falling through it.

const EASE := 14.0  ## how quickly the picture follows the water

var world: World
var img: Image
var data: ImageTexture
var shown := {}  ## cell index -> Vector2(filling, falling)


## `rock` is the material of the terrain. The water shares its pictures and lights.
func setup(w: World, rock: ShaderMaterial) -> void:
	world = w
	img = Image.create(World.W, World.H, false, Image.FORMAT_RG8)
	data = ImageTexture.create_from_image(img)
	texture = world.tex
	centered = false
	scale = Vector2(World.CELL, World.CELL)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water.gdshader")
	for k in ["grid", "art", "light_tex", "fire_tex"]:
		mat.set_shader_parameter(k, rock.get_shader_parameter(k))
	mat.set_shader_parameter("water_tex", data)
	material = mat
	visible = false


func _process(dt: float) -> void:
	if world.water.is_empty() and world.falls.is_empty() and shown.is_empty():
		visible = false
		return
	visible = true
	for i: int in world.water:
		if not shown.has(i):
			shown[i] = Vector2.ZERO
	for i: int in world.falls:
		if not shown.has(i):
			shown[i] = Vector2.ZERO
	var part := 1.0 - exp(-EASE * dt)
	for i: int in shown.keys():
		var goal := Vector2(minf(world.water.get(i, 0.0), 1.0), world.falls.get(i, 0.0))
		var now: Vector2 = shown[i].lerp(goal, part)
		if goal == Vector2.ZERO and now.x < 0.01 and now.y < 0.01:
			now = Vector2.ZERO
			shown.erase(i)
		else:
			shown[i] = now
		img.set_pixel(i % World.W, i / World.W, Color(now.x, now.y, 0.0))
	data.update(img)
