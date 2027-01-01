extends SceneTree
var m; var e; var a
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize():
	a = OS.get_cmdline_user_args()
	load("res://src/main.gd").next_start = {"load": SaveGame.read(a[0])}
	m = load("res://scenes/main.tscn").instantiate(); root.add_child(m); play()
func to(x):
	var i := 0
	while e.dive < x and i < 2000: m.raid._fly(e, 0.02); i += 1
func shot(f, p):
	for i in 6: m.cam.zoom = Vector2.ONE * 2.6; m.cam.position = p * 16.0; await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(a[1] + f)
	print(f, " dive ", e.dive, " spot ", m.raid.spot(e), " high ", e.high)
func play():
	await process_frame; await process_frame
	var r = m.raid
	m.set_speed(0.0); m.hud.visible = false; r.elves.clear(); r.queue = ["scout"]; r.spawn_t = 999.0; r.timer = 999.0; r.keep_hp = r.max_hp()
	e = Elf.new("rider", 3.0); e.s = r.length * 0.3; r.elves.append(e); e.high = 0.0; e.resting = true; e.turn_t = 0.0; r._fly(e, 0.01); ck("no swoop low down", e.dive == 0.0 and not e.resting)
	e.s = r.length * 0.7; e.resting = true; e.turn_t = 0.0; r._fly(e, 0.01); ck("swoops", e.dive > 0.0)
	to(0.5); await shot("dive0.png", r.spot(e)); ck("in the sky", r.spot(e).y < r._keep_foot().y + 12)
	to(1.0); ck("14.4 taken: %.1f" % (r.max_hp() - r.keep_hp), absf(r.max_hp() - r.keep_hp - 14.4) < 0.01); await shot("dive1.png", r._keep_foot() + Vector2(0, -2))
	to(1.35); await shot("dive2.png", r.spot(e)); ck("saved", r.to_save()["elves"][0][13] == e.dive)
	var i := 0
	while e.dive > 0.0 and i < 2000: r._fly(e, 0.02); i += 1
	ck("back on the path", e.dive == 0.0 and r.spot(e).distance_to(r.at(e.s)) < 5.0); quit()
