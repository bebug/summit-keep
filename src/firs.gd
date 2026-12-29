class_name Firs
extends Node2D
## Fir trees on the outside of the mountain. They follow from its outline, so they are not saved.
## Drawn behind the rock: the ground covers their feet, and nothing on the path is hidden.

## Each picture around the foot of the trunk, in game units. Written by tools/trees.py.
const AREA := {
	"fir_1": Rect2(-27, -92, 54, 102), "fir_2": Rect2(-33, -82, 66, 92), "fir_3": Rect2(-26, -66, 52, 76),
	"fir_4": Rect2(-25, -74, 50, 84), "fir_5": Rect2(-21, -46, 42, 56), "fir_6": Rect2(-16, -27, 32, 37),
}
const TALL := ["fir_1", "fir_2", "fir_3", "fir_4", "fir_3", "fir_5"]
const LOW := ["fir_3", "fir_5", "fir_5", "fir_6"]
const HIGH_UP := 26  ## rows below the summit in which only small ones grow
const CLEAR := 5  ## columns beside the keep without trees

var world: World
var trees: Array[Dictionary] = []  ## foot, kind, size, beat and haze, the far ones first


func setup(w: World) -> void:
	world = w
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	material = ShaderMaterial.new()
	material.shader = load("res://shaders/fir.gdshader")
	_plant()


## First row of rock in this column, or -1 where no tree can stand.
func _ground(x: int) -> int:
	for y in World.H:
		if world.backdrop.has(Vector2i(x, y)):
			return -1
		if world.get_c(x, y) != World.AIR:
			return y
	return -1


func _plant() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(world.floor_row)
	var woods := FastNoiseLite.new()
	woods.seed = rng.randi() % 10000
	woods.frequency = 0.035
	for far: bool in [true, false]:
		var x := rng.randf_range(2.0, 4.0)
		while x < World.W - 2:
			var thick := smoothstep(-0.25, 0.3, woods.get_noise_1d(x))  # 1 = in the middle of a wood
			_stand(x, far, thick, rng)
			x += lerpf(rng.randf_range(6.0, 13.0), rng.randf_range(1.5, 3.2), thick) * (1.25 if far else 1.0)


func _stand(x: float, far: bool, thick: float, rng: RandomNumberGenerator) -> void:
	var c := int(x)
	if absi(c - world.peak_x) <= World.KEEP_HALF + CLEAR:
		return
	var y := _ground(c)
	var left := _ground(c - 1)
	var right := _ground(c + 1)
	var steep := maxi(absi(left - y), absi(right - y))
	if y < 0 or left < 0 or right < 0 or steep > 2:
		return  # next to a wall or a drop
	var small := steep > 1 or y < world.keep_cell.y + HIGH_UP or rng.randf() > 0.45 + 0.4 * thick
	var kind: String = (LOW if small else TALL)[rng.randi() % (LOW if small else TALL).size()]
	var foot := Vector2(x, maxf(y, maxf(left, right))) * World.CELL + Vector2(0.0, 6.0 if far else 3.0)
	trees.append({"at": foot, "kind": kind, "size": rng.randf_range(0.9, 1.2) * (1.0 if small else 1.18) * (0.85 if far else 1.0),
		"beat": rng.randf(), "haze": rng.randf_range(0.22, 0.34) if far else rng.randf_range(0.0, 0.08)})


func _draw() -> void:
	for t in trees:
		var r: Rect2 = AREA[t["kind"]]
		var tex := Art.tex(t["kind"])
		draw_texture_rect_region(tex, Rect2(t["at"] + r.position * t["size"], r.size * t["size"]),
			Rect2(Vector2.ZERO, tex.get_size() * Vector2(0.5, 1.0)), Color(t["beat"], t["haze"], 0.0))
