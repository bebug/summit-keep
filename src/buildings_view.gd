extends Node2D
## Draws the buildings, or the placement preview when `ghost` is set.

const INK := Color(0.16, 0.10, 0.12)
const LAND := 420.0  ## ms a finished building takes to settle
const SHINE := 550.0  ## ms it shines after a new level
const TRAP_SIZE := 0.8  ## of the traps, leaves some air around them
## Tint of the stone frames, by the rock they are cut into.
const ROCK := [Color.WHITE, Color(0.80, 0.84, 0.80), Color(0.86, 0.62, 0.42), Color(1.0, 0.88, 0.64), Color(0.88, 0.70, 0.72), Color(0.56, 0.68, 0.84), Color(0.68, 0.52, 0.82)]
const FRAME := {"storage": "frame_room", "house": "frame_house", "farm": "frame_farm", "mine": "", "rockfall": "", "thrower": "", "roller": "", "trapdoor": "", "spout": "", "steam": "", "blast": "", "prism": "", "pitch": "frame_room", "powder": "frame_room", "kitchen": "frame_room", "brewery": "frame_room", "grove": "frame_grove", "sawmill": "frame_room", "quarry": "frame_room", "stonecutter": "frame_room", "workshop": "frame_room", "smelter": "frame_smelter", "copper_smelter": "frame_smelter", "steelworks": "frame_room", "coppersmith": "frame_room", "forge": "frame_room"}

## Workplaces with an open fire, and the cell it burns in.
const FIRE := {"forge": Vector2i(0, 1), "smelter": Vector2i(1, 1), "copper_smelter": Vector2i(1, 1), "kitchen": Vector2i(1, 1), "steelworks": Vector2i(0, 1), "pitch": Vector2i(1, 1)}

var main: Node
var world: World
var ghost := false
var t := 0.0
var others: Node2D  ## draws the buildings of all other kinds, in grey, while one kind is being placed
var of: Node2D  ## set in `others`: the view it belongs to
var focus := ""  ## kind that keeps its colours
var grey := 0.0  ## 0..1, how far the others have lost theirs
var signs: Node2D  ## marks for the player, in front of everything and not dimmed by the darkness


func _ready() -> void:
	if not ghost and of == null:
		material = material.duplicate()
		material.set_shader_parameter("own", 1.0)
		others = get_script().new()
		others.main = main
		others.world = world
		others.of = self
		others.material = material.duplicate()
		add_child(others)
		signs = Node2D.new()
		signs.z_index = 10
		signs.draw.connect(_draw_signs)
		add_child(signs)


func _process(dt: float) -> void:
	t += dt
	queue_redraw()
	if not ghost and of == null:
		_fade(dt)
		signs.queue_redraw()
		var fires: Array[Vector2i] = []
		for b: Building in world.buildings:
			if b.built and FIRE.has(b.type) and (b.type == "forge" or b.stock > 0):
				fires.append(b.rect.position + FIRE[b.type])
		world.set_fires(fires)


## The kind in hand keeps its colours, so one sees at a glance where it stands already.
func _fade(dt: float) -> void:
	var kind: String = main.build_type if main.mode == "build" and main.build_type != "floor" else ""
	if kind != "":
		focus = kind
	grey = move_toward(grey, 1.0 if kind != "" else 0.0, dt / Engine.time_scale * 6.0 if Engine.time_scale > 0.0 else 1.0)
	if grey == 0.0:
		focus = ""
	others.material.set_shader_parameter("grey", grey)
	var far := 1.0 - smoothstep(1.8, 4.5, main.cam.zoom.x)
	material.set_shader_parameter("far", far)
	others.material.set_shader_parameter("far", far)


func _draw() -> void:
	if ghost:
		if main.mode == "build" and main.build_type not in ["", "floor"]:
			var r: Rect2i = main.ghost_rect()
			var ok: bool = main.build_error(r) == ""
			_building(main.build_type, r, true, null)
			var px := Rect2(Vector2(r.position) * World.CELL, Vector2(r.size) * World.CELL)
			var col := Color(0.35, 0.9, 0.4) if ok else Color(0.95, 0.25, 0.2)
			draw_rect(px, Color(col, 0.3))
			draw_rect(px, col, false, 2.0)
			if Building.DEFENCE.has(main.build_type):
				_aim(main.build_type, r)
		return
	var kept: String = of.focus if of else focus
	for b: Building in world.buildings:
		if (kept != "" and b.type != kept) != (of != null):
			continue
		_building(b.type, b.rect, b.built, b)
		_pile(b)


func _draw_signs() -> void:
	for b: Building in world.buildings:
		_bars(b)
	for b: Building in world.buildings:
		var px := Rect2(Vector2(b.rect.position) * World.CELL, Vector2(b.rect.size) * World.CELL)
		if b.type == focus:  # as wide on the screen at every zoom
			signs.draw_rect(px.grow(1.0), Color(1.0, 0.82, 0.35, 0.16 * grey))
			signs.draw_rect(px.grow(1.0), Color(1.0, 0.82, 0.35, grey), false, 2.5 / main.cam.zoom.x)
		if b == main.selected:
			signs.draw_rect(px, Color(1.0, 0.8, 0.3), false, 1.6)
		if b.vines:
			var top := Vector2(px.get_center().x, px.position.y - 1.0 + sin(t * 3.0) * 1.2)
			Art.put(signs, "bubble", top, Color.WHITE, 1.25)
			signs.draw_texture_rect(Art.tex("roots"), Rect2(top + Vector2(-6.4, -18.9), Vector2(12.8, 12.8)), false)
			continue
		if b.needs_worker() and b.worker == null:
			Art.put(signs, "vacancy", Vector2(px.get_center().x, px.position.y - 8.0 + sin(t * 3.0) * 1.2), Color.WHITE, 0.85)
			continue
		var gone: String = main.lacking(b)
		if gone != "":  # waits for a good that has run out
			var tip := Vector2(px.get_center().x, px.position.y - 1.0 + sin(t * 3.0) * 1.2)
			Art.put(signs, "bubble", tip, Color.WHITE, 1.25)
			signs.draw_texture_rect(Hud.icon(gone), Rect2(tip + Vector2(-5.8, -18.3), Vector2(11.6, 11.6)), false)
	for d: Dwarf in main.dwarves:
		d.draw_mark(signs)

	main.raid.draw_drops(signs)
	# scrolls mark the halls where plans hang
	for k in world.pockets.size():
		if world.pockets[k]["known"] and main.plan_in(k) != "":
			var at := (world.pocket_middle(k) + Vector2(0.5, 0.5)) * World.CELL
			Art.put_glow(signs, at, 34.0, Color(1.0, 0.8, 0.4, 0.45))
			Art.put(signs, "plan", at + Vector2(0, sin(t * 2.4) * 2.0), Color.WHITE, 1.5)
			_point_to(at)

	# all texts last: switching between pictures and font is slow
	var font := ThemeDB.fallback_font
	for b: Building in world.buildings:
		var top := Vector2(b.rect.position.x + b.rect.size.x * 0.5, b.rect.position.y) * World.CELL
		if b.works:
			var w := b.rect.size.x * World.CELL - 10.0
			signs.draw_rect(Rect2(top + Vector2(-w * 0.5, -5.5), Vector2(w, 3.5)), INK)
			signs.draw_rect(Rect2(top + Vector2(-w * 0.5 + 0.8, -4.7), Vector2((w - 1.6) * clampf(b.works.progress / b.works.work_need(), 0.0, 1.0), 1.9)), Color(0.55, 0.85, 1.0))
		if b.level > 1:
			Art.put_text(signs, Vector2(b.rect.position.x, b.rect.end.y) * World.CELL + Vector2(1.0, -2.0), str(b.level), Color(1.0, 0.93, 0.66), 10)
		if b.dealt >= 0.5:
			var s := Num.short(b.dealt)
			Art.put_text(signs, top + Vector2(-font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x * 0.5, 7.0), s, Color(1.0, 0.70, 0.50), 10)


## Work done on a site, or ammunition left in a trap.
func _bars(b: Building) -> void:
	var o := Vector2(b.rect.position.x + b.rect.size.x * 0.5, b.rect.end.y) * World.CELL
	if not b.built:
		var w := b.rect.size.x * World.CELL - 8.0
		var top := o + Vector2(-w * 0.5, 5.0 - b.rect.size.y * World.CELL - 6.0)
		signs.draw_rect(Rect2(top, Vector2(w, 3.5)), INK)
		signs.draw_rect(Rect2(top + Vector2(0.8, 0.8), Vector2((w - 1.6) * clampf(b.progress / b.work_need(), 0.0, 1.0), 1.9)), Color(1.0, 0.78, 0.3))
	elif b.type == "trapdoor":
		Art.put_dot(signs, o + Vector2(0, 3.2), 2.6, INK)
		Art.put_dot(signs, o + Vector2(0, 3.2), 1.8, Color(0.45, 0.85, 0.35) if b.ammo > 0 else Color(0.95, 0.3, 0.2))
	elif Building.DEFENCE.has(b.type):
		var full: float = minf(float(b.ammo) / b.ammo_cap(), 1.0)
		signs.draw_rect(Rect2(o + Vector2(-13, 1.5), Vector2(26, 3)), INK)
		signs.draw_rect(Rect2(o + Vector2(-12.4, 2.1), Vector2(24.8 * full, 1.8)), Color(1.0, 0.78, 0.3) if full > 0.2 else Color(0.95, 0.3, 0.2))


## A small scroll with an arrow at the edge of the screen, if the hall lies outside.
func _point_to(at: Vector2) -> void:
	var view: Rect2 = main.view_rect()
	if view.has_point(at):
		return
	var px: float = 1.0 / main.cam.zoom.x
	# clear of the boxes at the top and at the bottom
	var free := view.grow_individual(-60.0 * px, -230.0 * px, -60.0 * px, -170.0 * px)
	var from := at.clamp(free.position, free.end)
	var dir := (at - from).normalized()
	var tip := from + dir * (46.0 + 4.0 * sin(t * 4.0)) * px
	var side := dir.orthogonal() * 13.0 * px
	Art.put_glow(signs, from, 60.0 * px, Color(1.0, 0.8, 0.4, 0.5))
	Art.put(signs, "plan", from, Color.WHITE, 2.6 * px)
	signs.draw_colored_polygon(PackedVector2Array([tip, tip - dir * 18.0 * px + side, tip - dir * 18.0 * px - side]), Color(1.0, 0.8, 0.3))


## Finished goods in front of the workplace, and picks at the forge.
func _pile(b: Building) -> void:
	var o := Vector2(b.rect.end.x - 0.55, b.rect.end.y) * World.CELL
	var k := 0
	for good: String in b.out:
		var tex := Hud.icon(good)
		for n in mini(b.out[good], 5):
			draw_texture_rect(tex, Rect2(o + Vector2(-5.0 - k % 3 * 5.0 - k / 3 * 2.5, -7.5 - k / 3 * 5.0), Vector2(8, 8)), false)
			k += 1
	for n in b.picks.size():
		draw_set_transform(Vector2(b.rect.position.x + 0.4 + n * 0.45, b.rect.end.y) * World.CELL + Vector2(0, -2.5), 0.15, Vector2(0.8, 0.8))
		draw_texture_rect(Art.tex("dwarf/" + Dwarf.PICK_PIC[b.picks[n]]), Art.HELD, false)
	draw_set_transform(Vector2.ZERO)


## Where a trap would reach.
func _aim(type: String, r: Rect2i) -> void:
	var raid: Raid = main.raid
	var e := raid.trap_exit(r, type)
	if e["s"] < 0.0:
		return
	if type == "trapdoor":
		raid.draw_hatch(self, e["s"], true, Color(1.0, 0.95, 0.8, 0.9))
		return
	var from := (Vector2(e["cell"]) + Vector2(0.5, 0.5)) * World.CELL
	Art.put(self, "embrasure", from)
	var round: float = {"thrower": Raid.BOLT_RANGE, "blast": Raid.BLAST_REACH, "steam": Raid.STEAM_REACH, "prism": Raid.PRISM_RANGE}.get(type, 0.0)
	if round > 0.0:
		if type in ["blast", "steam"]:
			from = raid.at(e["s"]) * World.CELL
		draw_circle(from, round * World.CELL, Color(1.0, 0.8, 0.3, 0.10))
		draw_arc(from, round * World.CELL, 0, TAU, 64, Color(1.0, 0.8, 0.3, 0.7), 1.5)
	else:
		var reach := Raid.ROLL_REACH if type == "roller" else (Raid.PITCH_LONG if type == "spout" else Raid.ROCK_REACH)
		for k in 24:
			var a: float = e["s"] - k * reach / 24.0
			if a > 0.0:
				Art.put_dot(self, raid.at(a) * World.CELL + Vector2(0, -5), 2.6, Color(1.0, 0.8, 0.3, 1.0 - k / 30.0))


## Local origin is the middle of the floor line.
func _building(type: String, r: Rect2i, built: bool, b: Building) -> void:
	var o := Vector2(r.position.x + r.size.x * 0.5, r.end.y) * World.CELL
	_footing(r)
	var fresh := 1.0
	var shine := 0.0
	if b and built and not Bounce.calm:
		var now := Time.get_ticks_msec()
		fresh = clampf((now - b.landed) / LAND, 0.0, 1.0)
		shine = 1.0 - clampf((now - b.shone) / SHINE, 0.0, 1.0)
	draw_set_transform(o, 0.0, _settle(fresh) * (1.0 + 0.09 * sin(shine * PI) * shine))
	var tint := Color(1.0 + shine, 1.0 + shine * 0.9, 1.0 + shine * 0.6)
	var under := world.get_c(r.position.x + r.size.x / 2, r.end.y)
	var rock: Color = ROCK[under] if world.is_solid(under) else ROCK[World.LIME]
	if built:
		Art.put(self, type, Vector2.ZERO, tint, TRAP_SIZE if Building.DEFENCE.has(type) else 1.0)
		if FRAME[type] != "":
			Art.put(self, FRAME[type], Vector2.ZERO, rock * tint)
		_life(type, b)
		if shine > 0.0:
			Art.put_glow(self, Vector2(0, -r.size.y * World.CELL * 0.5), r.size.x * World.CELL * 0.9, Color(1.0, 0.86, 0.45, 0.6 * shine))
	else:
		_site(r, b.progress / b.work_need(), rock)
	draw_set_transform(Vector2.ZERO)


## A new building comes down tall, is squeezed on the floor, and springs back.
static func _settle(u: float) -> Vector2:
	if u >= 1.0:
		return Vector2.ONE
	var tall := lerpf(1.22, 0.84, u / 0.35) if u < 0.35 else 1.0 - 0.16 * cos((u - 0.35) / 0.65 * PI * 1.5) * (1.0 - (u - 0.35) / 0.65)
	return Vector2(2.0 - tall, tall).lerp(Vector2(1.0, tall), 0.4)


## Stones under the floor line, and a pier of blocks where the rock ends beside the building.
func _footing(r: Rect2i) -> void:
	var y := r.end.y
	for x in range(r.position.x, r.end.x):
		var under := world.get_c(x, y)
		if not world.is_solid(under):
			continue  # stands on a wooden floor
		var p := Vector2(x + 0.5, y) * World.CELL
		draw_set_transform(p, 0.0, Vector2(1 if (x + y) % 2 == 0 else -1, 1))
		Art.put(self, "footing", Vector2.ZERO, ROCK[under])
		for side in [-1, 1]:
			if (x == r.position.x if side < 0 else x == r.end.x - 1) and not world.is_solid(world.get_c(x + side, y)):
				draw_set_transform(p, 0.0, Vector2(side, 1))
				Art.put(self, "footing_end", Vector2.ZERO, ROCK[under])
	draw_set_transform(Vector2.ZERO)


## Everything that moves or changes in a finished building.
func _life(type: String, b: Building) -> void:
	match type:
		"house":
			for x in [-15.5, 15.5]:
				Art.put_glow(self, Vector2(x, -12), 13.0, Color(1.0, 0.76, 0.36, 0.14 + 0.04 * sin(t * 2.0 + x)))
		"farm":
			var f := b.progress / b.work_need() if b else 1.0
			for row: Array in [[-17.5, 40.0, 5], [-4.5, 50.0, 6]]:
				for k: int in row[2]:
					var g := clampf(f * 1.3 - 0.06 * k, 0.18, 1.0)
					var p := Vector2(-row[1] * 0.5 + (k + 0.5) * row[1] / row[2], row[0])
					Art.put_glow(self, p + Vector2(0, -4), 8.0 * g, Color(0.45, 0.85, 0.95, 0.25))
					Art.put(self, "mushroom_red" if k % 2 == 0 else "mushroom_blue", p, Color.WHITE, 0.92 * g)
		"grove":
			var f := b.progress / b.work_need() if b else 1.0
			for g: Array in [[7.0, 0.62, 0.3], [-12.0, 0.86, 0.0], [13.0, 0.78, 0.15]]:
				var size: float = g[1] * clampf(f * 1.2 - g[2], 0.2, 1.0)
				Art.put_glow(self, Vector2(g[0], -28.0 * size), 16.0 * size, Color(1.0, 0.7, 0.4, 0.16))
				Art.put(self, "giant", Vector2(g[0], -3.0), Color.WHITE, size)
		"prism":
			if (b == null or b.ammo > 0 or b.reload > 0.0):
				Art.put_glow(self, Vector2(0.4, -18.4) * TRAP_SIZE, 17.0 + 3.0 * sin(t * 2.0), Color(0.4, 0.95, 1.0, 0.7 if b and b.beam_at else 0.3))
		"pitch":
			if b and b.stock > 0:
				Art.put_glow(self, Vector2(-4, -3), 24.0, Color(1.0, 0.5, 0.18, 0.5))
				for x in [-7.5, -0.5, -4.0]:
					Art.put_flame(self, Vector2(x, -1.8), 0.4 if x != -4.0 else 0.55, t + x)
				for k in 3:
					var u := fmod(t * 0.9 + k * 0.37, 1.0)
					Art.put_dot(self, Vector2(-8.0 + k * 4.0, -15.0 - u * 1.6), 1.5 * sin(u * PI), Color(0.32, 0.26, 0.36))
		"steelworks":
			if b and b.stock > 0:
				Art.put_glow(self, Vector2(-10, -14), 24.0, Color(1.0, 0.72, 0.35, 0.32))
				Art.put_flame(self, Vector2(-10.0, -18.6), 0.8, t)
				Art.put_glow(self, Vector2(8, -4), 12.0 + 2.0 * sin(t * 7.0), Color(1.0, 0.55, 0.2, 0.6))
				for k in 4:
					var u := fmod(t * 1.3 + k * 0.29, 1.0)
					Art.put_dot(self, Vector2(-1.0 + u * (6.0 + k * 3.0), -9.0 - sin(u * PI) * (5.0 + k)), 0.8 * (1.0 - u), Color(1.0, 0.9, 0.5))
		"kitchen":
			if b and b.stock > 0:
				Art.put_glow(self, Vector2(-9, -4), 18.0, Color(1.0, 0.5, 0.18, 0.5))
				for x in [-10.6, -7.4]:
					Art.put_flame(self, Vector2(x, -1.6), 0.42, t + x)
				for k in 2:
					var u := fmod(t * 0.35 + k * 0.5, 1.0)
					Art.put(self, "smoke", Vector2(-8.5 + sin(t + k * 2.0) * 1.5, -20.0 - u * 8.0), Color(1, 1, 1, 0.4 * (1.0 - u)), 0.3 + u * 0.4)
		"smelter", "copper_smelter":
			if b and b.stock > 0:
				Art.put_glow(self, Vector2(0, -8), 30.0, Color(1.0, 0.5, 0.18, 0.55))
				for x in [-5.0, 5.0, 0.0]:
					Art.put_flame(self, Vector2(x, -4.5), 0.8 if x != 0.0 else 1.05, t + x)
				for k in 3:
					var u := fmod(t * 0.4 + k / 3.0, 1.0)
					Art.put(self, "smoke", Vector2(0.5 + sin(t + k) * 2.0, -31 - u * 15.0), Color(1, 1, 1, 0.5 * (1.0 - u)), 0.35 + u * 0.6)
		"forge":
			var hot := b != null and b.progress > 0.0
			Art.put_glow(self, Vector2(-10.5, -13), 26.0 if hot else 15.0, Color(1.0, 0.5, 0.18, 0.5))
			Art.put_flame(self, Vector2(-10.5, -10.5), 0.85 if hot else 0.5, t)


## The hollow is chiselled deeper as work goes on.
func _site(r: Rect2i, f: float, rock: Color) -> void:
	var w := r.size.x * World.CELL - 8.0
	var h := r.size.y * World.CELL - 5.0
	var high := h / 27.0
	var g := 0.3 + 0.7 * clampf(f, 0.0, 1.0)
	var wide := w / 41.0
	var o := Vector2(r.position.x + r.size.x * 0.5, r.end.y) * World.CELL
	draw_set_transform(o, 0.0, Vector2(wide * g, high * g))
	Art.put(self, "niche")
	Art.put(self, "frame_room", Vector2.ZERO, rock)
	draw_set_transform(o, 0.0, Vector2(wide, 1.0))
	Art.put(self, "rubble", Vector2.ZERO, rock)
