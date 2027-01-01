class_name PriceButton
extends Button
## Button with a price below its title. Goods that the store lacks are written in red.

const LACKS := Color(0.74, 0.20, 0.14)
const TAG := Color(0.20, 0.45, 0.24)
const COLORS := ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]

var head := ""
var cost := {}
var tail := ""
var lacks := []  ## goods that are missing
var card := false  ## large, with pictures of the goods instead of their names
var badge: Texture2D  ## small picture at the lower right of a card
var on_way := 0:  ## so many are ordered and not there yet: a tag on the picture of a card
	set(n):
		if n != on_way:
			on_way = n
			queue_redraw()


## Shows a text without a price.
func plain(words: String) -> void:
	if card:
		for k in COLORS:
			add_theme_color_override(k, Color.TRANSPARENT)
		cost = {}
		lacks = []
		head = words
		text = words.get_slice("\n", 0)
		queue_redraw()
		return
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
	text = title if card else "%s\n%s%s" % [title, Hud.cost_text(goods), after]


func _draw_card() -> void:
	var ink := Color(Hud.INK, 0.6) if disabled else Hud.INK
	var font := get_theme_font("font")
	var fs := get_theme_font_size("font_size")
	var x := get_theme_stylebox("normal").get_margin(SIDE_LEFT) + get_theme_constant("icon_max_width") + get_theme_constant("h_separation")
	var low := size.y * 0.5 + 25.0  # line of the price
	if size.y < 70.0:  # low cards have title and price side by side
		low = size.y * 0.5 + 7.0
		draw_string(font, Vector2(x, low), head, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
		x = size.x - 118.0
	else:
		var top := head.get_slice("\n", 0)
		var fits := minf((size.x - x - 10.0) / maxf(font.get_string_size(top, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, 1.0), 1.0)
		draw_string(font, Vector2(x, size.y * 0.5 - 8.0), top, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 4.0, floori(fs * fits), ink)
	if cost.is_empty():
		draw_string(font, Vector2(x, low), head.get_slice("\n", 1) if "\n" in head else "", HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 2, ink)
		return
	var need := 0.0
	for k: String in cost:
		need += 40.0 + font.get_string_size(str(cost[k]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 1).x
	var tight := minf((size.x - x - 2.0) / need, 1.0)  # four goods stand closer together
	var high := roundi((fs - 1) * tight)
	for k: String in cost:
		draw_texture_rect(Hud.icon(k), Rect2(x, low - 7.0 - 13.0 * tight, 26.0 * tight, 26.0 * tight), false, Color(1, 1, 1, ink.a))
		var n := str(cost[k])
		draw_string(font, Vector2(x + 29.0 * tight, low), n, HORIZONTAL_ALIGNMENT_LEFT, -1, high, LACKS if lacks.has(k) else ink)
		x += 40.0 * tight + font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x
	draw_string(font, Vector2(x - 5.0, low), tail, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 3, ink)


func _draw_tag() -> void:
	var font := get_theme_font("font")
	var words := "+%d" % on_way
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 12.0
	var right := get_theme_stylebox("normal").get_margin(SIDE_LEFT) + get_theme_constant("icon_max_width") - 2.0
	var tag := StyleBoxFlat.new()
	tag.bg_color = TAG
	tag.border_color = Hud.INK
	tag.set_border_width_all(2)
	tag.set_corner_radius_all(11)
	draw_style_box(tag, Rect2(right - wide, size.y - 27.0, wide, 23.0))
	draw_string(font, Vector2(right - wide + 6.0, size.y - 10.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


func _draw() -> void:
	if badge:
		draw_texture_rect(badge, Rect2(size - Vector2(42, 42), Vector2(32, 32)), false, Color(1, 1, 1, 0.6 if disabled else 1.0))
	if card:
		_draw_card()
		if on_way > 0:
			_draw_tag()
		return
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
