extends SceneTree
const Main2 := preload("res://src/main.gd")
var m; var n := 0; var st := 0; var bs := {}; var ok := 0; var no := 0; var t0 := 0.0; var trap; var roll; var e; var logs := {}; var t1 := Time.get_ticks_msec()
func ck(s, v):
	if v: ok += 1
	else: no += 1; print("FAIL ", s)
func _initialize():
	seed(3); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func put(t, c):
	var w = m.world; var z = Building.TYPES[t]["size"]; var r := Rect2i(c, z)
	var err = w.place_error(r, t); ck("place %s: %s" % [t, err], err == "")
	var b = w.place(t, r); b.built = true; return b
func dig(r):
	for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x): if m.world.get_c(x,y) != 7: m.world.dig(x,y)
func _process(_d):
	n += 1; var w = m.world; var R = m.raid
	if n < 3: return false
	if Time.get_ticks_msec() - t1 > 80000: print("TIMEOUT st ", st, " trap ", [trap.ammo, trap.reload, trap.builder, m.dwarves.map(func(d): return [d.state, d.cellp, d.home != null])] if trap else 0, " res ", m.res, bs.values().map(func(b): return [b.type,b.stock,b.batch,b.progress,b.worker != null])); return true
	match st:
		0:
			m.playing = true; m.menu.visible = false; m.set_speed(6.0); R.timer = 99999.0
			ck("start beams", m.res.beams == 10)
			var h = w.hall; var y = h.end.y + 2
			dig(Rect2i(h.position.x+4, h.end.y, 1, 6)); dig(Rect2i(h.position.x-2, y, 18, 4))
			for k in 16: w.dig(h.position.x-2+k, y) if false else null
			var x = h.position.x-2
			bs.stonecutter = put("stonecutter", Vector2i(x, y+2)); bs.sawmill = put("sawmill", Vector2i(x+3, y+2)); bs.workshop = put("workshop", Vector2i(x+6, y+2)); bs.grove = put("grove", Vector2i(x+9, y+1)); bs.smelter = put("smelter", Vector2i(x+12, y+2))
			m.res.stone = 55; m.res.iron_ore = 60; m.res.coal = 30; m.res.beams = 0
			for b in bs.values(): m.assign_worker(b); ck("worker " + b.type, b.worker != null)
			t0 = m.clock; st = 1
		1:
			if m.clock - t0 > 260:
				print("after 260s ", m.res); st = 2
				ck("wood->beams", m.res.beams > 0); ck("iron", m.res.iron > 0); ck("gears", m.res.gears > 0); ck("bolts", m.res.bolts > 0); ck("blocks", m.res.blocks > 0); ck("boulders", m.res.boulders > 0); ck("reserve", m.res.stone >= 20)
				bs.stonecutter.make = 1; bs.stonecutter.stock = 0; bs.stonecutter.out = {}; for q in m.dwarves: q.pack = {}
				m.res.stone = 60; m.res.boulders = 0; m.res.blocks = 0; logs.blk = 0; t0 = m.clock
		2:
			if m.clock - t0 > 90:
				print("only boulders ", m.res.blocks, " ", m.res.boulders); ck("only boulders", m.res.boulders >= 4 and m.res.blocks <= 3)
				# save round trip in the middle of the work
				var p = "user://t_craft.dat"; SaveGame.write(m, p); var a = [m.res.duplicate(), w.buildings.map(func(b): return b.to_save())]
				var d = SaveGame.read(p); DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
				root.remove_child(m); m.free(); Main2.next_start = {"load": d}; m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
				ck("round trip", a == [m.res, m.world.buildings.map(func(b): return b.to_save())])
				# old save: no new goods
				for k in ["wood","beams","blocks","gears","boulders"]: d.res.erase(k)
				d.world.buildings = d.world.buildings.map(func(b): var c = b.duplicate(); c.erase("batch"); c.erase("make"); c.erase("reload"); return c) if d.world.has("buildings") else []
				root.remove_child(m); m.free(); Main2.next_start = {"load": d}; m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
				ck("old save", m.res.beams == 10 and m.res.gears == 0); st = 3; n = 0
		3:
			m.playing = true; m.menu.visible = false; m.set_speed(1.0); R.timer = 99999.0
			for b in w.buildings: m.release_worker(b)
			# floors
			var x = w.hall.position.x-2; var y = w.hall.end.y+2
			var cells = w.floor_cells(Vector2i(x+15,y+1), Vector2i(x+17,y+1)); print("floor cells ", cells)
			m.res.beams = 1; m.mode = "build"; m.build_type = "floor"; m.drag_from = Vector2i(x+15,y+1); m.drag_to = Vector2i(x+17,y+1)
			m._lay_floor(); ck("too few beams", m.res.beams == 1 and w.marked.is_empty())
			m.res.beams = 5; m._lay_floor(); ck("floor paid", m.res.beams == 5 - cells.size() and w.marked.size() == cells.size())
			m.mode = "cancel"; m._apply_rect(); ck("floor refund", m.res.beams == 5 and w.marked.is_empty()); m.mode = "dig"
			# trap places
			var c := {"rockfall": 0, "thrower": 0, "roller": 0, "trapdoor": 0}; var first := {}
			for yy in w.H-2: for xx in w.peak_x:
				var r := Rect2i(xx, yy, 2, 2); var solid := true
				for q in [Vector2i(0,0),Vector2i(1,0),Vector2i(0,1),Vector2i(1,1)]: if not w.can_mark(xx+q.x, yy+q.y): solid = false
				if solid: for t in c: if R.trap_error(t, r) == "": c[t] += 1; first.get_or_add(t, []).append(r)
			print("trap places ", c); ck("roller places", c.roller > 10); ck("trapdoor places", c.trapdoor > 10)
			var tr = first.trapdoor[first.trapdoor.size()/2]; dig(tr); trap = w.place("trapdoor", tr); R.set_exit(trap); m.finish_site(trap, m.dwarves[0]); ck("armed when built", trap.ammo == 1)
			var ro = first.roller[first.roller.size()/2]; dig(ro); roll = w.place("roller", ro); R.set_exit(roll); roll.built = true; roll.ammo = 1; roll.refill = false; man(roll)
			print("hatch at ", R.at(trap.exit_s), " rect ", tr, " roller s ", roll.exit_s, " slope ", R.at(roll.exit_s-16).y - R.at(roll.exit_s).y)
			var tun = tr.position; # connect to the hall for the dwarves
			var pos = Vector2i(tr.end.x, tr.end.y-1)
			for k in 200:
				if pos.x < w.hall.position.x:
					if w.get_c(pos.x,pos.y) != 7: w.dig(pos.x,pos.y)
					pos.x += 1
				elif pos.y > w.hall.end.y-1:
					if w.get_c(pos.x,pos.y) != 7: w.dig(pos.x,pos.y)
					pos.y -= 1
			for d in m.dwarves.slice(0,3): d.pack = {}; d.cellp = Vector2i(tr.end.x+3, tr.end.y-1); d.position = d._cell_pos(d.cellp)
			st = 4; n = 0
			for k in 3: var q = Elf.new("scout" if k < 2 else "warrior"); q.s = trap.exit_s - 2.0 - k; R.elves.append(q)
			R.wave = 1; R.queue = ["scout"]; R.spawn_t = 9999; t0 = m.clock; roll.reload = 9.5
		4:
			if m.clock - t0 > 9:
				print("elves after hatch ", R.elves.map(func(q): return [q.kind, q.hp, snappedf(q.s - trap.exit_s, .1)]), " ammo ", trap.ammo)
				ck("hatch took elves", R.elves.size() == 1 and R.elves[0].kind == "warrior" and R.elves[0].hp < 11 and R.elves[0].s > trap.exit_s + 1); 
				R.elves.clear()
				for k in 4: var q = Elf.new("warrior"); q.s = roll.exit_s - 10.0 - k*2; R.elves.append(q)
				t0 = m.clock; st = 5
		5:
			if m.clock - t0 > 6:
				print("elves after boulder ", R.elves.map(func(q): return q.hp), " rocks ", R.rocks.size()); ck("boulder hits a row", R.elves.filter(func(q): return q.hp < 50).size() >= 3 and roll.ammo == 0)
				R.elves.clear(); R.queue.clear(); t0 = m.clock; st = 6; m.set_speed(6.0); roll.refill = true; m.res.boulders = 4; R.timer = 99999
		6:
			if m.clock - t0 > 200 or trap.ammo == 1:
				print("rewind t=", m.clock - t0, " trap ", trap.ammo, " roller ", roll.ammo); ck("rewound", trap.ammo == 1)
				var b0 = m.res.beams; m.demolish(trap); ck("half back", m.res.beams == b0 + 3); print("ok ", ok, " fail ", no); return true
	return false

func man(b):
	var d = Dwarf.new(); d.world = m.world; d.game = m; d.cellp = b.work_spot(); d.fare = 2; b.worker = d
