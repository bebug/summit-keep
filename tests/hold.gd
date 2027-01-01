extends SceneTree
# the card of the keep takes a click however long the mouse is held, at every stage of the keep
var m; var n := 0; var k := 0
const HOLD := 12  ## frames
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize(): seed(5); m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func mouse(down):
	var at = m.hud.keep_btn.get_global_rect().get_center(); var v = InputEventMouseMotion.new(); v.position = at; v.global_position = at; root.push_input(v, true)
	var e = InputEventMouseButton.new(); e.button_index = 1; e.pressed = down; e.position = at; e.global_position = at; root.push_input(e, true)
func _process(_d) -> bool:
	n += 1
	if n == 5: m.menu.visible = false; m.pages = false; m.set_speed(1.0); m.set_mode("build")
	if n < 30: return false
	var t := (n - 30) % 30
	if t == 0:
		m.keep_level = k + 1; m.raid.wave = 15; m.world.keep_site = null; m.keep_later = null
		for q in m.res: m.res[q] = 500
	if t == 5: mouse(true)
	if t == 5 + HOLD: mouse(false)
	if t == 8 + HOLD:
		ck("stage %d ordered" % (k + 1), m.world.keep_site != null and m.world.keep_site.type == ("keep" if k < 3 else "reinforce")); k += 1
		if k == 4:
			m.world.keep_site = null; m.raid.keep_hp = 20.0; var e = InputEventKey.new(); e.keycode = KEY_R; e.pressed = true; root.push_input(e, true); ck("R repairs", m.repairing())
			ck("as large as the others", m.hud.keep_btn.size == m.hud.tree.boxes["house"].size)
			return true
	return false
