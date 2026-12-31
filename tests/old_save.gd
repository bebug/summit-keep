extends SceneTree
const Main2 := preload("res://src/main.gd")
var m; var n := 0; var t0; var tun
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize():
	var d = SaveGame.read(OS.get_cmdline_user_args()[0]); ck("read", not d.is_empty()); Main2.next_start = {"load": d}
	print("buildings ", d.world.buildings.map(func(b): return [b.type, b.get("spent", false)])); tun = d.world.cell.count(7)
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); m.args = {"x": 1}; m.playing = true
func _process(_d):
	n += 1
	if n == 2: t0 = m.res.duplicate(); m.set_speed(6.0); print(m.world.peak_x, " ", m.world.hall, " cave ", m.world.cave_x0, " wave ", m.raid.wave, " dwarves ", m.dwarves.size())
	if n < 2: return false
	if n == 1500:
		var w = m.world; ck("knows all plans", m.plans.size() == 6); ck("copper and wolfram added", w.vein.has(6) and w.vein.has(7)); ck("new goods", m.res.has("steel")); ck("tunnels kept", w.cell.count(7) >= tun); ck("sealed", range(240).all(func(x): return w.get_c(x,139) in [0,1,7]))
		print(t0, "\n", m.res); var data = {"v": m.world.to_save()}; ck("saves again", SaveGame.write(m, "user://test_old.dat")); ck("reads again", not SaveGame.read("user://test_old.dat").is_empty()); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_old.dat"))
		return true
	return false
