extends SceneTree
var m
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func _process(_d):
	var R = m.raid; var w = m.world; m.set_process(false); R.set_process(false); m.playing = false; m.menu.visible = false
	for k in m.res: m.res[k] = 100
	m.hud._refresh_goal(); ck("stage 2 needs wave 3", not m.can_order_keep() and m.hud.goal_panel.visible and not m.hud.goal_btn.visible); print("  ", m.hud.goal_title.text, m.hud.goal_labels.values().map(func(l): return l.text))
	R.wave = 3; R.queue = ["scout"]; ck("wave 3 still running", not m.can_order_keep()); R.queue = []; ck("beaten", m.can_order_keep())
	m.res.meals = 9; ck("needs meals", not m.can_order_keep()); m.res.meals = 10
	m.hud._refresh_goal(); m.hud.goal_btn.pressed.emit(); m.hud._refresh_goal(); ck("button orders", w.keep_site != null and m.res.meals == 0 and m.res.gold == 90); print("  ", m.hud.goal_title.text)
	m.finish_site(w.keep_site, null); ck("stage 2, story", m.keep_level == 2 and m.hud.flash_text.contains("Druids"))
	m.hud._refresh_goal(); print("  ", m.hud.goal_title.text, m.hud.goal_labels.values().map(func(l): return l.text))
	# a repair does not stand in the way of the next stage, nor the other way round
	for k in m.res: m.res[k] = 100
	R.wave = 3; m.hud._refresh_build_row(); ck("card tells the wave", m.hud.keep_btn.disabled and m.hud.keep_btn.head == "Golden keep  (wave 10)"); ck("names steel and the way to it", m.hud.goal_text.tooltip_text.contains("8 steel") and m.hud.goal_text.tooltip_text.contains("Bulwark") and m.hud.keep_btn.tooltip_text.contains("Bulwark"))
	R.wave = 9; ck("not before the first boss", not m.can_order_keep()); R.wave = 10
	R.keep_hp = 20.0; m.order_repair(); m.hud._refresh_goal(); ck("repair ordered, next stage still offered", m.repairing() and m.can_order_keep() and m.hud.goal_btn.visible)
	m.hud.goal_btn.pressed.emit(); m.hud._refresh_goal(); ck("both ordered", m.repairing() and m.keep_later.type == "keep" and not m.can_order_keep() and not m.hud.goal_btn.visible and not m.can_repair())
	m.keep_later.progress = 2.0; SaveGame.write(m, "user://t_st.dat"); var d0 = SaveGame.read("user://t_st.dat"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://t_st.dat")); ck("both saved", d0.keep_type == "repair" and d0.later_type == "keep" and d0.later_progress == 2.0)
	var h0 = R.keep_hp; m.finish_site(w.keep_site, null); ck("repaired, then the stage goes on", R.keep_hp > h0 and w.keep_site.type == "keep" and w.keep_site.progress == 2.0 and m.keep_later == null)
	m.res.stone = 100; m.order_repair(); ck("repair goes first", m.repairing() and m.keep_later.progress == 2.0); m.finish_site(w.keep_site, null); w.keep_site = null
	for k in m.res: m.res[k] = 100
	R.wave = 10; m.order_keep(); m.finish_site(w.keep_site, null); ck("stage 3", m.keep_level == 3)
	for k in m.res: m.res[k] = 100
	R.wave = 15; m.order_keep(); m.finish_site(w.keep_site, null); m.hud._refresh_goal()
	ck("last assault called, no win yet", m.keep_level == 4 and R.last_stand == 1 and R.next_theme == "last" and R.timer == 300.0 and not m.menu.visible); print("  ", m.hud.goal_title.text, " ", Raid.crowd_text(R.next_wave), " | usual wave 10: ", Raid.crowd_text(Raid.wave_kinds(10,"assault")))
	SaveGame.write(m, "user://t_st.dat"); var d = SaveGame.read("user://t_st.dat"); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://t_st.dat")); ck("saved", d.raid.last_stand == 1 and d.raid.next_wave == R.next_wave)
	R.start_wave(); ck("on its way", R.theme == "last" and R.queue.size() > 30); R.queue = []; var e = Elf.new("scout"); e.hp = 0.0; R.elves = [e] as Array[Elf]; R._run_wave(0.05)
	ck("won", R.last_stand == 2 and m.menu.visible and m.menu.title.text.contains("stands")); ck("goes on as usual", R.next_theme != "last" and R.next_for == 17); m.hud._refresh_goal(); ck("goal gone", not m.hud.goal_panel.visible)
	return true
