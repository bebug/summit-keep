class_name PriceButton
extends Button
## Button with a price below its title. Goods that the store lacks are written in red.

const LACKS := Color(0.74, 0.20, 0.14)
const COLORS := ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]

var head := ""
var cost := {}
var tail := ""
var lacks := []  ## goods that are missing


## Shows a text without a price.
func plain(words: String) -> void:
	if not cost.is_empty():
		cost = {}
		lacks = []
		for k in COLORS:
			remove_theme_color_override(k)
	text = words


func price(title: String, goods: Dictionary, store: Dictionary, after := "") -> void:
	if cost.is_empty():
		for k in COLORS:
			add_theme_color_override(k, Color.TRANSPARENT)  # _draw writes instead
	var short := goods.keys().filter(func(k: String): return store[k] < goods[k])
	if title != head or goods != cost or short != lacks or after != tail:
		head = title
		cost = goods.duplicate()
		lacks = short
		tail = after
		queue_redraw()
	text = "%s\n%s%s" % [title, Hud.cost_text(goods), after]


func _draw() -> void:
	if cost.is_empty():
		return
	var ink := Color(Hud.INK, 0.6) if disabled else Hud.INK
	var lines := []  # each a list of [words, color]
	for l in head.split("\n"):
		lines.append([[l, ink]])
	var last := []
	for k: String in cost:
		last.append([Hud.good_text(k, cost[k]), LACKS if lacks.has(k) else ink])
		last.append([", ", ink])
	last[-1] = [tail, ink]
	lines.append(last)
	var font := get_theme_font("font")
	var fs := get_theme_font_size("font_size")
	var pad := get_theme_stylebox("normal").get_margin(SIDE_LEFT)
	var left := pad
	if icon:
		var most := get_theme_constant("icon_max_width")
		left += (mini(icon.get_width(), most) if most > 0 else icon.get_width()) + get_theme_constant("h_separation")
	var high := font.get_height(fs)
	var y := (size.y - high * lines.size()) * 0.5 + font.get_ascent(fs)
	for line: Array in lines:
		var wide := 0.0
		for w: Array in line:
			wide += font.get_string_size(w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x := left if alignment == HORIZONTAL_ALIGNMENT_LEFT else left + (size.x - pad - left - wide) * 0.5
		for w: Array in line:
			draw_string(font, Vector2(x, y), w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, w[1])
			x += font.get_string_size(w[0], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		y += high
