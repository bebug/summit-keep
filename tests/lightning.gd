extends SceneTree
var m
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func elf(k, s): var e := Elf.new(k, Raid.toughness(m.raid.wave)); e.s = s; m.raid.elves.append(e); return e
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func _process(_d):
	var r = m.raid; m.set_process(false); r.set_process(false); for d in m.dwarves: d.set_process(false)
	var names = range(260).map(Dwarf.name_of); var seen = {}; for x in names: seen[x] = 1
	ck("%d names, none twice: %s, %s, %s" % [Dwarf.NAMES.size(), names[0], names[100], names[203]], seen.size() == 260 and names[100] == "Grimma II" and names[203] == "Hodd III")
	ck("roman", [1, 4, 9, 14, 40, 99].map(Num.roman) == ["I", "IV", "IX", "XIV", "XL", "XCIX"])
	var line = ""; for n in [1, 2, 3, 5, 8, 11, 15, 20, 30]:
		r.wave = n - 1; var loot = 0.0; for k in Raid.wave_kinds(n): loot += roundi(Elf.KINDS[k].loot * Raid.toughness(n))
		var p = r.smite_price(); line += "\n    wave %2d: loot %5d, strokes %s" % [n, loot / 2, [p, int(p * 1.5), int(p * 2.25), int(p * 3.375)]]
	print(line); var prices = range(0, 40).map(func(w): r.wave = w; return r.smite_price()); ck("dearer each wave", range(3, 39).all(func(k): return prices[k + 1] > prices[k]))
	m.res["gold"] = 10000; r.wave = 7; r.timer = 0.0; ck("none in calm", (func(): m.aim_smite(); return m.mode == "dig").call())
	r.start_wave(); r.queue = ["scout"]; var top = r.length - 6.0; var a = elf("ironclad", top); var b = elf("warrior", top - 2.0); var c = elf("captain", top - 9.0); var far = elf("scout", top - 20.0)
	m.aim_smite(); ck("aims", m.mode == "smite"); var g = m.res.gold; var p1 = r.smite_price()
	ck("nobody there", r.smite_error(r.smite_target(r.at(far.s) + Vector2(0, -30))) != "" and m.res.gold == g and r.smites == 0)
	ck("found", r.smite_target(r.at(top)) == a and r.smite_error(a) == ""); r.smite(a); ck("struck", a.hp <= 0.0 and b.hp <= 0.0 and c.hp == c.max_hp and m.res.gold == g - p1 and m.storm.strokes.size() == 1)
	var p2 = r.smite_price(); ck("next one dearer: %d, %d" % [p1, p2], absf(p2 - p1 * 1.5) <= 1.0)
	r.smite(c); ck("captain lives: %d of %d" % [c.hp, c.max_hp], c.hp > 0.0 and c.hp < c.max_hp * 0.7)
	m.res["gold"] = 3; ck("no gold: " + r.smite_error(c), r.smite_error(c) != "" and r.smites == 2)
	ck("ring", [0.0, 0.275, 0.55, 0.825, 1.1].map(func(x): return snappedf(Raid.smite_ring(x), 0.01)) == [1.0, 0.71, 0.0, 0.71, 1.0] and [0.0, 0.15, 0.3, 0.9].map(Raid.smite_factor) == [2.0, 2.0, 1.5, 1.0])
	var two = 0; var some = 0; for k in 1100: var f = Raid.smite_factor(Raid.smite_ring(k / 1000.0)); two += int(f == 2.0); some += int(f == 1.5)
	print("    perfect for %d ms, good for %d ms of 1100" % [two, some])
	for want in [[250, 1.0], [420, 1.5], [550, 2.0]]:
		m.res["gold"] = 99999; var x = elf("captain", top - 9.0); x.hp = 1e6; x.max_hp = 1e6; m.overlay.set_process(false)
		r.elves.erase(c); m.set_mode("smite"); m.mouse_at = m.get_canvas_transform() * ((r.at(x.s) - Vector2(0, 0.8)) * 16.0); var gold = m.res.gold
		m._smite_click(); var held = m.smite_elf == x and m.res.gold == gold and x.hp == 1e6; m._smite_click(); held = held and m.smite_elf == x; m.smite_t = Time.get_ticks_msec() - want[0]; m._smite_click()
		ck("second click after %d ms: %.2f times" % [want[0], (1e6 - x.hp) / (104.0 * Raid.toughness(8))], held and m.smite_elf == null and m.mode == "smite" and absf((1e6 - x.hp) / (104.0 * Raid.toughness(8)) - want[1]) < 0.01); r.elves.erase(x)
	r.smites = 2; var y = elf("scout", top - 9.0); m._lock_smite(y); m.set_mode("dig"); ck("letting go", m.smite_elf == null); m.res["gold"] = 3
	var under = range(0, int(r.length)).filter(func(s): return not r._under_sky(float(s))); if not under.is_empty(): m.res.gold = 9999; var h = elf("scout", float(under[0])); ck("rock shields", r.smite_target(r.at(h.s) - Vector2(0, 0.8)) != h)
	SaveGame.write(m, "user://t_smite.dat"); var d = SaveGame.read("user://t_smite.dat"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://t_smite.dat")); ck("saved", d.raid.smites == 2)
	r.elves.clear(); r.queue = []; m.wave_over(0); ck("back to digging", m.mode == "dig"); r.start_wave(); ck("counts anew", r.smites == 0)
	return true
