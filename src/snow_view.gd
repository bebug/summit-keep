class_name SnowView
extends Node2D
## Falling snow, and how much of it lies on the mountain. The shaders paint it.

const LAYS_IN := 14.0  ## seconds until everything is white
const THAWS_IN := 25.0
const BEYOND := 640.0  ## it also falls this far around the mountain, in game units

var main: Node
var cover := 0.0


func setup(m: Node) -> void:
	main = m
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/snow.gdshader")
	mat.set_shader_parameter("grid", Vector2(World.W, World.H))
	mat.set_shader_parameter("ground", main.world.tex)
	material = mat
	cover = 1.0 if main.raid.snowing() else 0.0  # a loaded game goes on in full winter
	_show()


func _process(dt: float) -> void:
	var goal := 1.0 if main.raid.snowing() else 0.0
	if cover != goal:
		cover = move_toward(cover, goal, dt / (LAYS_IN if goal > cover else THAWS_IN))
		_show()


func _show() -> void:
	visible = cover > 0.0
	material.set_shader_parameter("cover", cover)
	main.tmat.set_shader_parameter("snow", cover)
	main.firs.material.set_shader_parameter("snow", cover)
	main.sky_mat.set_shader_parameter("snow", cover)


func _draw() -> void:
	draw_rect(Rect2(0, 0, World.W * World.CELL, World.H * World.CELL).grow(BEYOND), Color.WHITE)
