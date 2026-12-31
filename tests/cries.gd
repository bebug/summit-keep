extends SceneTree
# voices of the elves: who cries when. A sound that has just played is in Sound.next
var m
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func heard(n) -> bool: var was = m.sound.next.has(n); m.sound.next.clear(); return was
func _process(_d):
	var r = m.raid; m.set_process(false); r.set_process(false); m.pages = false
	for n in Raid.CRY.values() + ["elf_dies", "boss_dies"]:
		if not Sound.takes.has(n): ck("file " + n, false)
	ck("all there, %d cries of elves" % Sound.takes["elf_dies"].size(), Sound.takes["elf_dies"].size() == 6)
	for kind in Raid.CRY:
		m.sound.next.clear(); r.elves.clear(); r.wave = 10; r.queue = [kind, "scout"]; r.spawn_t = 0.0; r._run_wave(0.01); ck(kind + " is heard coming", heard(Raid.CRY[kind]))
	var e = Elf.new("bulwark"); e.s = r.length; r.elves = [e] as Array[Elf]; r.queue = ["scout"]; r.spawn_t = 99.0; r._run_wave(0.01); ck("and at the gate", heard("cry_bulwark")); r._run_wave(0.01); ck("only once", not heard("cry_bulwark"))
	var s = Elf.new("scout"); s.s = 30.0; s.hp = 0.0; r.elves = [s] as Array[Elf]; r._run_wave(0.01); ck("an elf falls", m.sound.next.has("elf_dies") and not m.sound.next.has("boss_dies") or m.sound._heard(r.spot(s) * World.CELL) == 0.0); m.sound.next.clear()
	e = Elf.new("rider"); e.s = r.length * 0.7; e.resting = true; e.turn_t = 0.0; r.elves = [e] as Array[Elf]; r._fly(e, 0.01); ck("the eagle screams when it swoops", heard("cry_rider"))
	e.dive = 0.0; e.hp = 0.0; r._run_wave(0.01); ck("a boss falls", heard("boss_dies"))
	return true
