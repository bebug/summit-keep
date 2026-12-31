extends SceneTree
# args: save, kind (king, none, boss), wave, trap levels added, seed
var kh := -1.0; var kf := 0; var m; var a; var n := 0; var up := 0.0; var t := 0.0; var most := {}; var prep := true
func _initialize():
	a = OS.get_cmdline_user_args(); seed(int(a[4])); load("res://src/main.gd").next_start = {"load": SaveGame.read(a[0])}
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func _process(d) -> bool:
	n += 1; var r = m.raid
	if n < 3: return false
	if n == 3:
		m.menu.visible = false; m.set_speed(2.0); r.wave = int(a[2]) - 1; r.boss_due = int(a[2]) if a[1] in Raid.BOSSES else 99; r.next_for = 0; r.queue = []; r.elves.clear()
		if a[1] in Raid.BOSSES: r.bosses = Raid.BOSSES.find(a[1])
		for b in m.world.buildings: if Building.DEFENCE.has(b.type): b.level += int(a[3]); b.ammo = b.ammo_cap() if Building.AMMO.has(b.type) else b.ammo
		if a[1] == "king": m.keep_level = 4; r.keep_hp = r.max_hp(); r.call_last_assault()
		r._plan_wave(); r.timer = 16.0; return false
	if prep:
		if not r.calm(): prep = false
		return false
	t += d
	if m.has_method("_land") and r.has_method("manned"):
		for b in m.world.buildings: if b.needs_worker() and Building.DEFENCE.has(b.type): most.get_or_add(b.type + str(b.exit_s as int), [0.0, 0.0])[0 if r.manned(b) else 1] += d
	for e in r.elves: if e.kind == "king": kh = e.hp / e.max_hp; kf = e.fury
	if r.calm() or r.keep_hp <= 0.0 or n > 40000:
		print("%s wave %s +%s seed %s: %s keep %d%% after %d s, king last fury %d %.2f; %s" % [a[1], a[2], a[3], a[4], "LOST" if r.keep_hp <= 0 else "held", maxf(r.keep_hp, 0) / r.max_hp() * 100, t, kf, kh, m.world.buildings.filter(func(b): return b.dealt_wave > 0).map(func(b): return "%s %d" % [b.type, b.dealt_wave])])
		if not most.is_empty(): print("   manned/not ", most.keys().map(func(k): return "%s %d/%d" % [k, most[k][0], most[k][1]]), " stars ", m.dwarves.filter(func(x): return x.stars() > 0).map(func(x): return x.stars()))
		return true
	return false
