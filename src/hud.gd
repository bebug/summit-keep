class_name Hud
extends CanvasLayer
## Parchment UI: resources on top, tools at the bottom, cell info bottom-left.

const INK := Color(0.16, 0.11, 0.08)
const RES_ORDER := ["stone", "coal", "iron_ore", "gold", "crystal"]
const RES_LABEL := {"stone": "Stone", "coal": "Coal", "iron_ore": "Iron ore", "gold": "Gold", "crystal": "Crystal"}
const RES_COL := {"stone": Color(0.62, 0.58, 0.52), "coal": Color(0.15, 0.14, 0.15), "iron_ore": Color(0.74, 0.38, 0.19), "gold": Color(0.95, 0.76, 0.2), "crystal": Color(0.35, 0.85, 0.95)}

var main: Node
var res_labels := {}
var info: Label
var status: Label
var tool_btns := {}
var speed_btns := []


func _sb(bg: Color, border := INK, w := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(w)
	sb.set_corner_radius_all(7)
	sb.set_content_margin_all(8)
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(2, 3)
	return sb


func setup(m: Node) -> void:
	main = m
	layer = 60
	var th := Theme.new()
	th.default_font_size = 19
	th.set_stylebox("panel", "PanelContainer", _sb(Color(0.95, 0.89, 0.76, 0.96)))
	th.set_stylebox("normal", "Button", _sb(Color(0.9, 0.82, 0.66), INK, 2))
	th.set_stylebox("hover", "Button", _sb(Color(0.98, 0.9, 0.72), INK, 2))
	th.set_stylebox("pressed", "Button", _sb(Color(0.78, 0.55, 0.3), INK, 2))
	th.set_stylebox("hover_pressed", "Button", _sb(Color(0.82, 0.6, 0.34), INK, 2))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		th.set_color(k, "Button", INK)
	th.set_color("font_color", "Label", INK)

	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = th
	for s in ["left", "right", "top", "bottom"]:
		root.add_theme_constant_override("margin_" + s, 14)
	add_child(root)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(col)

	# top bar
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)
	var rp := PanelContainer.new()
	top.add_child(rp)
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 18)
	rp.add_child(rh)
	for k in RES_ORDER:
		var box := HBoxContainer.new()
		var ic := ColorRect.new()
		ic.custom_minimum_size = Vector2(14, 14)
		ic.color = RES_COL[k]
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.add_child(ic)
		var l := Label.new()
		l.text = "%s 0" % RES_LABEL[k]
		box.add_child(l)
		rh.add_child(box)
		res_labels[k] = l
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(sp)
	var stp := PanelContainer.new()
	top.add_child(stp)
	status = Label.new()
	stp.add_child(status)

	var mid := Control.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(mid)

	# bottom bar
	var bot := HBoxContainer.new()
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bot)
	var ip := PanelContainer.new()
	ip.custom_minimum_size = Vector2(380, 0)
	bot.add_child(ip)
	info = Label.new()
	info.text = ""
	ip.add_child(info)
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot.add_child(sp2)
	var tp := PanelContainer.new()
	bot.add_child(tp)
	var th2 := HBoxContainer.new()
	th2.add_theme_constant_override("separation", 8)
	tp.add_child(th2)
	var grp := ButtonGroup.new()
	for t in [["dig", "Dig  [E]"], ["cancel", "Cancel  [X]"]]:
		var b := Button.new()
		b.text = t[1]
		b.toggle_mode = true
		b.button_group = grp
		b.custom_minimum_size = Vector2(130, 44)
		b.pressed.connect(main.set_mode.bind(t[0]))
		th2.add_child(b)
		tool_btns[t[0]] = b
	tool_btns["dig"].button_pressed = true
	var sep := VSeparator.new()
	th2.add_child(sep)
	var sgrp := ButtonGroup.new()
	for s in [[0.0, "||"], [1.0, ">"], [2.0, ">>"], [4.0, ">>>"]]:
		var b := Button.new()
		b.text = s[1]
		b.toggle_mode = true
		b.button_group = sgrp
		b.custom_minimum_size = Vector2(52, 44)
		b.pressed.connect(main.set_speed.bind(s[0]))
		th2.add_child(b)
		speed_btns.append([s[0], b])
	speed_btns[1][1].button_pressed = true
	var sp3 := Control.new()
	sp3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot.add_child(sp3)


func show_mode(m: String) -> void:
	if tool_btns.has(m):
		tool_btns[m].button_pressed = true


func show_speed(s: float) -> void:
	for e in speed_btns:
		if is_equal_approx(e[0], s):
			e[1].button_pressed = true


func refresh(res: Dictionary, st: String, inf: String) -> void:
	for k in res_labels:
		res_labels[k].text = "%s %d" % [RES_LABEL[k], res.get(k, 0)]
	status.text = st
	info.text = inf
