extends SceneTree
var m
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func trap(t, s): var b := Building.new(t, Rect2i(1, 1, 2, 2)); b.built = true; b.exit_s = s; b.exit = m.raid.at(s); b.ammo = 50; return b
func _process(_d):
	var r = m.raid; m.set_process(false); r.set_process(false)
	ck("first in wave 10", r.boss_of(9) == "" and r.boss_of(10) == "bulwark" and Raid.wave_kinds(10, "assault", 4, "bulwark").count("bulwark") == 1)
	ck("told before", Raid.wave_name("assault", Raid.wave_kinds(5, "assault", 4, "rider")) == "Great assault with an Eagle rider" and Raid.wave_name("assault", Raid.wave_kinds(5, "assault")) == "Great assault")
	r.wave = 10; r.queue = ["scout"]
	var flat = 0.0; var wall = 0.0
	for q in range(1, r.pts.size()): if r.pts[q].x == r.pts[q - 1].x: wall = (r.dist[q] + r.dist[q - 1]) / 2.0; flat = r.dist[q] + 4.0
	while r.on_wall(flat) or not r._under_sky(flat): flat += 0.25
	var e = Elf.new("bulwark", 1.0); e.s = flat; r.elves.append(e); var full = e.hp
	var ahead = trap("blast", flat + 1.0); var behind = trap("blast", flat - 1.0)
	r._hit(e, 50.0, "blast", ahead); ck("front: nothing", e.hp == full and ahead.dealt == 0.0)
	r._hit(e, 50.0, "", behind); ck("back: hit", e.hp == full - 50.0 and behind.dealt == 50.0)
	r._hit(e, 50.0, "storm"); r._hit(e, 9.0); ck("sky and keep: nothing", e.hp == full - 50.0)
	var tar = trap("spout", flat + 3.0); r._burn(e, 5.0, "fire", tar); ck("burning pitch creeps under the shield", e.hp == full - 55.0 and tar.dealt == 5.0); e.hp = full - 50.0
	ck("lightning refused: " + r.smite_error(e), r.smite_error(e) != "")
	e.pit = 2.0; r._hit(e, 40.0, "fall", ahead); ck("trapdoor", e.hp == full - 90.0); e.pit = 0.0
	e.s = wall; e.hp = full; r._hit(e, 30.0, "", trap("thrower", wall + 5.0)); r._hit(e, 30.0, "storm"); ck("climbing: hit from everywhere", e.hp == full - 60.0)
	e.s = flat; e.hp = full
	ck("traps do not wait", r._elf_below(trap("roller", flat + 5.0), 9.0) and r._elf_below(trap("spout", flat + 5.0), 9.0) and r.target(ahead) == e and r.target(behind) == e)
	m.overlay.sparks.clear(); m.overlay.pops.clear(); e.tell_t = 0.0; r._hit(e, 50.0, "", behind); ck("a hit without sparks", e.hp < full and m.overlay.sparks.is_empty()); e.hp = full
	e.tell_t = 0.0; r._hit(e, 50.0, "", ahead); ck("at the shield: sparks, no damage", e.hp == full and m.overlay.sparks.size() > 5 and m.overlay.pops.any(func(p): return p.t == "Blocked"))
	m.overlay.sparks.clear(); r._hit(e, 50.0, "", ahead); ck("with every shot", m.overlay.sparks.size() > 5)
	m.overlay.sparks.clear(); e.tell_t = 0.0; r._burn(e, 1.0, "beam", ahead); ck("a beam, too", m.overlay.sparks.size() > 5 and e.hp == full); m.overlay.sparks.clear(); r._burn(e, 1.0, "beam", ahead); ck("but not in every picture", m.overlay.sparks.is_empty())
	var kg = Elf.new("king"); kg.s = flat; kg.fury = 1; r.elves = [kg] as Array[Elf]; ck("nobody shoots at the king on his knee", r.target(ahead) == null and not r._elf_below(trap("roller", flat + 5.0), 9.0)); r.elves = [e] as Array[Elf]
	var after = Elf.new("scout", 1.0); after.s = flat - 0.8; r.elves.append(after)
	r.rocks.append({"s": flat + 0.2, "from": flat + 3.0, "v": 9.0, "wait": 0.0, "hits": [], "size": 2.1, "spin": 0.0, "big": true, "power": 1.0, "by": ahead})
	for k in 40: r._move_rocks(0.05)
	ck("boulder ends at the shield", after.hp == after.max_hp and e.hp == full and r.rocks.is_empty())
	for k in ["warrior", "captain"]: var x = Elf.new(k); x.s = flat; ck(k + " has no such shield", not r.shielded(x))
	e.hp = 77.0; SaveGame.write(m, "user://t_boss.dat"); var d = SaveGame.read("user://t_boss.dat"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://t_boss.dat")); ck("saved", d.raid.elves[0][0] == "bulwark" and d.raid.elves[0][2] == 77.0)
	return true
