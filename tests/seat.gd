extends SceneTree
# the name of the game is never cut off, the menu stands clear of it, and the picture fills the window
var m; var n := 0; var at := 0
const SIZES := [[1920, 1080], [1000, 750], [1152, 720], [1400, 600], [1600, 500], [700, 1000]]
func ck(t, ok): print("ok   " if ok else "FAIL ", t)
func _initialize(): load("res://src/intro.gd").seen = true; m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
func _process(_d) -> bool:
	n += 1
	if n == 3:
		m.menu.show_start()
		for k in 2: m.menu._button("one more", func(): pass)  # as with saved games
		root.size = Vector2i(SIZES[0][0], SIZES[0][1])
	if n < 13 or n % 10 != 3: return false
	var v := Rect2(Vector2.ZERO, root.get_visible_rect().size); var r: Rect2 = m.menu.scene.get_global_rect(); var p: Rect2 = m.menu.mid.get_child(0).get_global_rect()
	var name_: Rect2 = m.menu.name_pic.get_global_rect()
	if at == 0: ck("name and menu in the open sky", absf(name_.get_center().x / v.size.x - 0.335) < 0.02 and absf(p.get_center().x - name_.get_center().x) < 2.0)
	ck("%s: name %s, menu %s" % [SIZES[at], name_, p], v.encloses(name_) and v.encloses(p) and not p.intersects(name_) and name_.size.x >= 250.0 and r.grow(1.0).encloses(v))
	at += 1
	if at == SIZES.size(): return true
	root.size = Vector2i(SIZES[at][0], SIZES[at][1])
	return false
