extends SceneTree
var m; var n := 0
func ck(name, ok): print(("ok   " if ok else "FAIL ") + name)
func _initialize(): m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func mk(t, r): var b = Building.new(t, r); b.built = true; m.world.buildings.append(b); return b
func _process(_d):
	n += 1
	if n < 3: return false
	var h = m.hud; var f = mk("forge", Rect2i(180,18,3,2)); var t = mk("rockfall", Rect2i(176,18,2,2)); mk("house", Rect2i(184,18,3,2))
	m.selected = f; h._refresh_work_panel(); h._refresh_defence(); ck("forge panel", h.bolts_btn.visible and not h.refill_btn.visible); ck("bolts on", f.bolts_on and h.bolts_btn.text == "Bolts: on"); h.bolts_btn.pressed.emit(); h._refresh_work_panel(); h._refresh_defence(); ck("bolts off", not f.bolts_on and h.bolts_btn.text == "Bolts: off")
	m.selected = t; h._refresh_work_panel(); h._refresh_defence(); ck("trap panel", h.refill_btn.visible and not h.bolts_btn.visible and h.work_btn.visible); h.refill_btn.pressed.emit(); ck("refill off", not t.refill)
	m.res.stone = 30; Dispatcher.run(m.world, m, m.dwarves, m.res); ck("nobody supplies", t.supplier == null)
	h._refresh_work_panel(); h._refresh_defence(); ck("no repair when whole", not h.repair_btn.visible); m.raid.keep_hp = 40.0; h._refresh_work_panel(); h._refresh_defence(); ck("repair offered", h.repair_btn.visible and not h.repair_btn.disabled); h.repair_btn.pressed.emit(); h._refresh_work_panel(); h._refresh_defence(); ck("repair ordered", m.res.stone == 20 and h.repair_btn.disabled)
	var g = m.res.gold; var tm = m.raid.timer; h.horn_btn.pressed.emit(); h._refresh_work_panel(); h._refresh_defence(); ck("horn pays and calls", m.res.gold - g == int(tm/20) and m.raid.wave == 1 and h.horn_btn.text == "Show\nthe elves")
	m.raid._process(0.1); h.horn_btn.pressed.emit(); ck("far elves: camera stops at the limit and says so", m.cam.position.x >= m.world.dug.position.x * 16 and m.hud.flash_text.begins_with("The elves are still"))
	return true
