extends SceneTree
# who reaches the gate stays until the elf or the keep falls; only a boss leaves, on the first visit
var m; var n := 0
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize(): seed(2); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func come(kind): var e = Elf.new(kind); e.hp = 1e6; e.max_hp = 1e6; e.s = m.raid.length; m.raid.elves = [e] as Array[Elf]; return e
func _process(_d):
	n += 1
	if n < 3: return false
	var r = m.raid; m.set_process(false); r.set_process(false); m.pages = false; r.wave = 5; r.queue = []; r.timer = 1e6; r.keep_hp = 1e6
	var e = come("warrior"); for k in 400: r._run_wave(0.05)
	ck("an elf is still there after 20 seconds", r.elves.has(e))
	var was = r.keep_hp; for k in 120: r._run_wave(0.05)
	var one = was - r.keep_hp; was = r.keep_hp; for k in 240: r._run_wave(0.05)
	ck("and goes on doing damage (%.1f in 6 s)" % one, one > 0.0 and absf((was - r.keep_hp) / one - 2.0) < 0.05)
	r.wave = 10; r.boss_back = false; come("bulwark"); for k in 130: r._run_wave(0.05)
	ck("a boss leaves the first time", r.elves.is_empty() and r.boss_back)
	e = come("bulwark"); for k in 400: r._run_wave(0.05)
	ck("but not the second time", r.elves.has(e))
	return true
