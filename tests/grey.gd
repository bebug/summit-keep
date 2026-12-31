extends SceneTree
var m; var n := 0; var v; var home; var kind := ""
func _initialize():
	load("res://src/main.gd").next_start = {"load": SaveGame.read(OS.get_cmdline_user_args()[0])}; m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func shot(f): await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[1] + f)
func ok(w, t): print("ok  " if w else "FAIL ", t)
func pick(k): m.set_mode("build"); m.build_type = k; m.hud.show_mode("build")
func _process(_d) -> bool:
	n += 1
	if n == 5:
		m.menu.visible = false
		var c = {}
		for b in m.world.buildings: c[b.type] = c.get(b.type, 0) + 1
		print(c)
		for c2 in m.get_children(): if c2.get("others"): v = c2
		var mid := Vector2.ZERO
		for b in m.world.buildings: mid += Vector2(b.rect.get_center())
		m.cam.position = mid / m.world.buildings.size() * 16.0; m.cam.zoom = Vector2.ONE * 1.1
	if n == 20: ok(v.grey == 0.0 and v.focus == "", "normal: all coloured"); shot("grey0.png")
	if n == 25: m.set_mode("build")
	if n == 45: ok(v.grey == 0.0, "open menu: all coloured"); pick("house")
	if n == 90: ok(v.grey == 1.0 and v.focus == "house", "house in hand"); shot("grey1.png"); 
	if n == 95: pick("farm")
	if n == 100: ok(v.grey == 1.0 and v.focus == "farm", "switch kind"); m.cam.zoom = Vector2.ONE * 2.2
	if n == 105: shot("grey2.png")
	if n == 110: pick("floor")
	if n == 150: ok(v.grey == 0.0, "floor: all coloured"); m.set_speed(0.0); pick("farm")
	if n == 155: ok(v.grey == 1.0, "works while paused"); m.set_mode("dig")
	if n == 160: ok(v.grey == 0.0 and v.focus == "", "colours back")
	return n > 162
