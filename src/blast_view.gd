class_name BlastView
extends Node2D
## Explosions of the blast funnels and of gas. The shader paints them, this only says where and how far they are.

const LASTS := 1.3
const SIZE := 9.5  ## of the square, in cells; the shock wave reaches its edge

var raid: Raid
var white: Texture2D


func _init(r: Raid) -> void:
	raid = r
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/blast.gdshader")
	material = mat
	var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	white = ImageTexture.create_from_image(img)


func _draw() -> void:
	var side := SIZE * World.CELL
	for p: Dictionary in raid.booms:
		var mid: Vector2 = p["p"] * World.CELL + Vector2(0, -8)
		var own := fposmod(p["p"].x * 0.37 + p["p"].y * 0.61, 1.0)
		draw_texture_rect(white, Rect2(mid - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, Color(p["t"] / LASTS, own, 0.0))
