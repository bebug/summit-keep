class_name Particles
extends Node2D
## Dust and the fire on burning pitch. Godot moves the particles, the shaders paint them.
## The colour of a particle tells its shader: r = how much of its life is over, g = a number of its own,
## b = kind (dust: pale to dark, fire: flame or spark).

const DUST := 22.0  ## pixels across one cloud
const FLAME := 19.0
const FADE := 1.7  ## seconds until the last smoke above a fire is gone

static var _mats := {}
static var _blank := {}
static var _age: Gradient
static var _own: Gradient

var main: Node
var waiting := []  ## dust that rises in a moment
var fires := []  ## each: pool, nodes, seconds since it went out


func _init(m: Node) -> void:
	main = m


## A cloud of dust at this place, in cells. `side`: blown to the left (-1) or right (1), `wait` in seconds.
func dust(at: Vector2, size := 1.0, side := 0.0, wait := 0.0) -> void:
	waiting.append([wait, at, size, side])


## Called each frame with the pitch on the path. `points` gives the places of a pool.
func burn(pools: Array, points: Callable, dt: float) -> void:
	for p: Dictionary in pools:
		if p["fire"] and not fires.any(func(f: Dictionary): return is_same(f["pool"], p)):
			_light(p, points.call(p))
	for f: Dictionary in fires:
		if f["pool"]["t"] > 0.4 and pools.any(func(p: Dictionary): return is_same(p, f["pool"])):
			continue
		f["out"] += dt
		for n: CPUParticles2D in f["nodes"]:
			n.emitting = false
			if f["out"] > FADE:
				n.queue_free()
	fires = fires.filter(func(f: Dictionary): return f["out"] <= FADE)


func run(dt: float) -> void:
	for w: Array in waiting:
		w[0] -= dt
		if w[0] <= 0.0:
			_burst(w[1], w[2], w[3])
	waiting = waiting.filter(func(w: Array): return w[0] > 0.0)


func _process(_dt: float) -> void:
	for n: CPUParticles2D in get_children():
		n.speed_scale = main.speed


func _burst(at: Vector2, size: float, side: float) -> void:
	var n := _make("dust", DUST, 12, 1.1)
	n.one_shot = true
	n.explosiveness = 0.9
	n.position = at * World.CELL + Vector2(0, -5)
	n.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	n.emission_sphere_radius = 5.0 * size
	n.direction = Vector2(side, -0.45 if side != 0.0 else -1.0)
	n.spread = 35.0 if side != 0.0 else 85.0
	n.initial_velocity_min = 10.0 * size
	n.initial_velocity_max = 62.0 * size
	n.damping_min = 45.0
	n.damping_max = 75.0
	n.gravity = Vector2(0, -9)
	n.scale_amount_min = 0.45 * size
	n.scale_amount_max = 1.05 * size
	n.scale_amount_curve = _curve([0.35, 0.85, 1.1])
	n.finished.connect(n.queue_free)
	n.emitting = true


func _light(p: Dictionary, points: PackedVector2Array) -> void:
	if points.is_empty():
		return
	var smoke := _make("dust", DUST, maxi(points.size() / 2, 3), 1.6)
	smoke.color = Color(1, 1, 0.12)
	smoke.gravity = Vector2(7, -26)
	smoke.initial_velocity_min = 14.0
	smoke.initial_velocity_max = 26.0
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.1
	smoke.scale_amount_curve = _curve([0.4, 0.8, 1.2])
	var flames := _make("flames", FLAME, points.size() * 4, 0.72)
	flames.color = Color(1, 1, 0)
	flames.spread = 14.0
	flames.gravity = Vector2(0, -34)
	flames.initial_velocity_min = 5.0
	flames.initial_velocity_max = 24.0
	flames.scale_amount_min = 0.45
	flames.scale_amount_max = 1.1
	flames.scale_amount_curve = _curve([0.55, 1.0, 0.55])
	var sparks := _make("flames", 2.6, maxi(points.size() / 2, 3), 1.0)
	sparks.spread = 32.0
	sparks.gravity = Vector2(10, -30)
	sparks.initial_velocity_min = 18.0
	sparks.initial_velocity_max = 48.0
	sparks.scale_amount_min = 0.5
	var nodes := [smoke, flames, sparks]
	for n: CPUParticles2D in nodes:
		n.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
		n.emission_points = points
		n.lifetime_randomness = 0.35
		n.emitting = true
	fires.append({"pool": p, "nodes": nodes, "out": 0.0})


func _make(paint: String, size: float, amount: int, life: float) -> CPUParticles2D:
	if _age == null:
		_age = Gradient.new()
		_age.set_color(0, Color(0, 1, 1))
		_age.set_color(1, Color(1, 1, 1))
		_own = Gradient.new()
		_own.set_color(0, Color(1, 0, 1))
		_own.set_color(1, Color(1, 1, 1))
	if not _mats.has(paint):
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/%s.gdshader" % paint)
		_mats[paint] = mat
	if not _blank.has(size):
		var tex := PlaceholderTexture2D.new()  # only for the size, the shader paints everything
		tex.size = Vector2(size, size)
		_blank[size] = tex
	var n := CPUParticles2D.new()
	n.emitting = false
	n.texture = _blank[size]
	n.material = _mats[paint]
	n.amount = amount
	n.lifetime = life
	n.direction = Vector2.UP
	n.color_ramp = _age
	n.color_initial_ramp = _own
	n.speed_scale = main.speed
	add_child(n)
	return n


func _curve(values: Array) -> Curve:
	var c := Curve.new()
	c.max_value = 2.0
	for k in values.size():
		c.add_point(Vector2(k / (values.size() - 1.0), values[k]))
	return c
