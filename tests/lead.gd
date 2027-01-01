extends SceneTree
# on a long way without traps nobody passes a boss, and the king strikes the ground only close to a trap
var m; var n := 0
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize(): seed(5); load("res://src/main.gd").next_start = {"load": SaveGame.read(OS.get_cmdline_user_args()[0])}; m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func elf(kind, s, pack := -1, place := 0): var e = Elf.new(kind); e.s = s; e.pack = pack; e.place = place; m.raid.elves.append(e); return e
func run(secs, e = null): # seconds in which e stands for a blow
	var t := 0.0
	for k in int(secs / 0.05):
		m.raid._run_wave(0.05)
		for o in m.raid.elves: o.hp = o.max_hp
		if e and e.cast > 0.0: t += 0.05
	return t
func _process(_d) -> bool:
	n += 1
	if n < 3: return false
	var r = m.raid; var w = m.world; m.set_process(false); r.set_process(false); m.pages = false; r.wave = 20; r.timer = 1e6
	var traps = w.buildings.filter(func(b): return b.built and b.exit_s >= 0.0); var first: float = traps.map(func(b): return b.exit_s).min()
	var far := 0.0
	while not r.trap_near(r.at(far)): far += 0.25
	ck("a long way without traps: %d of %d cells" % [far, r.length], far > 80.0 and far < first)
	for kind in ["bulwark", "rider", "witch", "king"]:
		r.elves.clear(); r.queue = ["scout"]; r.spawn_t = 1e6; var from := far - 78.0
		var b = elf(kind, from); for k in 4: elf("warrior", from - 8.0 - k, 901, k)
		for k in 4: elf("scout", from - 20.0 - k, 902, k)
		var struck := 0.0; var t := 0.0
		while b.s < far - 4.0 and t < 120.0: struck += run(0.5, b); t += 0.5
		ck("%s leads, %d s for 74 cells" % [kind, t], r.elves.slice(1).all(func(o): return o.s < b.s) and t < 60.0 and struck == 0.0 and not b.resting)
	r.elves.clear(); var alone = elf("bulwark", far - 75.0); run(5.0); ck("alone it does not hurry", is_equal_approx(alone.stride, 1.2 * alone.pace))
	r.elves.clear(); var b2 = elf("bulwark", first); elf("scout", first - 1.0); run(0.1); ck("nor close to a trap", is_equal_approx(b2.stride, 1.2 * b2.pace))
	r.elves.clear(); var k1 = elf("king", first); k1.pace = 0.0
	while r.on_wall(k1.s): k1.s -= 0.25
	k1.turn_t = 0.0; run(0.1); ck("the king strikes at a trap", k1.cast > 0.0)
	# on his last way, but no trap left
	r.elves.clear(); var k2 = elf("king", r.length - 20.0); k2.fury = 2; k2.rise = 1.0; k2.turn_t = 0.0; k2.pace = 0.0
	while r.on_wall(k2.s): k2.s -= 0.25
	ck("not to be hurt before his first blow", r.proof(k2)); for t in traps: t.exit_s = -1.0
	ck("no blow without a trap, and then he can be hurt", run(3.0, k2) == 0.0 and not r.proof(k2)); return true
