class_name Hud
extends CanvasLayer
## Parchment UI: resources on top, tools at the bottom, cell info bottom-left.

const INK := Color(0.16, 0.11, 0.08)
const RES_ORDER := ["stone", "coal", "iron_ore", "iron", "gold", "crystal", "food"]
const RES_LABEL := {"stone": "Stone", "coal": "Coal", "iron_ore": "Iron ore", "iron": "Iron", "gold": "Gold", "crystal": "Crystal", "food": "Food"}
const RES_COL := {"stone": Color(0.62, 0.58, 0.52), "coal": Color(0.15, 0.14, 0.15), "iron_ore": Color(0.74, 0.38, 0.19), "iron": Color(0.62, 0.68, 0.76), "gold": Color(0.95, 0.76, 0.2), "crystal": Color(0.35, 0.85, 0.95), "food": Color(0.45, 0.65, 0.3)}

var main: Node
var res_labels := {}
var info: Label
var status: Label
var tool_btns := {}
var speed_btns := []
var build_row: PanelContainer
var build_btns := {}
var pick_btn: Button
var work_panel: PanelContainer
var work_label: Label
var work_btn: Button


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
	th.set_stylebox("disabled", "Button", _sb(Color(0.85, 0.79, 0.68), Color(INK, 0.4), 2))
	th.set_color("font_disabled_color", "Button", Color(INK, 0.5))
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

	_add_build_row(col)
	_add_work_panel(col)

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
	for t in [["dig", "Dig  [E]"], ["build", "Build  [B]"], ["cancel", "Cancel  [X]"]]:
		var b := Button.new()
		b.text = t[1]
		b.toggle_mode = true
		b.button_group = grp
		b.custom_minimum_size = Vector2(130, 44)
		b.focus_mode = Control.FOCUS_NONE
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
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(main.set_speed.bind(s[0]))
		th2.add_child(b)
		speed_btns.append([s[0], b])
	speed_btns[1][1].button_pressed = true
	var sp3 := Control.new()
	sp3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot.add_child(sp3)


## Buildings with their price, plus the pick order for the forge. Shown in build mode.
func _add_build_row(col: VBoxContainer) -> void:
	build_row = PanelContainer.new()
	build_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	build_row.visible = false
	col.add_child(build_row)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	build_row.add_child(row)
	var grp := ButtonGroup.new()
	for type in Building.ORDER:
		var def: Dictionary = Building.TYPES[type]
		var b := _build_button(row, "%s\n%s" % [def["name"], main.cost_text(def["cost"])])
		b.tooltip_text = "%s\nChamber: %d x %d cells" % [def["tip"], def["size"].x, def["size"].y]
		b.toggle_mode = true
		b.button_group = grp
		b.button_pressed = type == main.build_type
		b.pressed.connect(func(): main.build_type = type)
		build_btns[type] = b
	row.add_child(VSeparator.new())
	pick_btn = _build_button(row, "")
	pick_btn.custom_minimum_size.x = 210
	pick_btn.pressed.connect(main.order_pick)


## Shown for the selected building: who works there, and a button to change that.
func _add_work_panel(col: VBoxContainer) -> void:
	work_panel = PanelContainer.new()
	work_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	work_panel.visible = false
	col.add_child(work_panel)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	work_panel.add_child(box)
	work_label = Label.new()
	work_label.custom_minimum_size.x = 210
	box.add_child(work_label)
	work_btn = _build_button(box, "")
	work_btn.pressed.connect(_on_work_btn)


func _on_work_btn() -> void:
	var b: Building = main.selected
	if b and b.worker:
		main.release_worker(b)
	elif b:
		main.assign_worker(b)


func _refresh_work_panel() -> void:
	var b: Building = main.selected
	work_panel.visible = b != null
	if b == null:
		return
	work_btn.visible = b.needs_worker()
	var who := "No workers needed"
	if not b.built:
		who = "Under construction"
	elif b.needs_worker():
		who = "Worker: " + (b.worker.dname if b.worker else "none")
	work_label.text = b.title() + "\n" + who
	work_btn.text = "Send away" if b.worker else "Assign\nnearest dwarf"


func _build_button(row: HBoxContainer, text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150, 62)
	b.focus_mode = Control.FOCUS_NONE
	row.add_child(b)
	return b


func _refresh_build_row() -> void:
	for type in build_btns:
		build_btns[type].modulate.a = 1.0 if main.can_afford(Building.TYPES[type]["cost"]) else 0.5
	var tier: int = main.pick_tier
	if tier >= Building.PICK_COST.size():
		pick_btn.text = "Best pick made"
	elif main.pick_ordered:
		pick_btn.text = "%s\nin the forge" % World.PICK_NAME[tier + 1]
	else:
		pick_btn.text = "Forge %s\n%s" % [World.PICK_NAME[tier + 1].to_lower(), main.cost_text(Building.PICK_COST[tier])]
	pick_btn.tooltip_text = "" if main.count_built("forge") > 0 else "Build a forge first."
	pick_btn.disabled = not main.can_order_pick()


func show_mode(m: String) -> void:
	build_row.visible = m == "build"
	if tool_btns.has(m):
		tool_btns[m].button_pressed = true


func show_speed(s: float) -> void:
	for e in speed_btns:
		if is_equal_approx(e[0], s):
			e[1].button_pressed = true


func refresh(res: Dictionary, st: String, inf: String) -> void:
	for k in res_labels:
		res_labels[k].text = "%s %d/%d" % [RES_LABEL[k], res[k], main.cap()]
	status.text = st
	info.text = inf
	_refresh_work_panel()
	if build_row.visible:
		_refresh_build_row()
