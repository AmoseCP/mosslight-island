extends CanvasLayer

signal command(action: String, value: int)

const State = preload("res://game/garden_state.gd")
const FONT = preload("res://game/assets/fonts/NotoSansSC.ttf")
const INK := Color("#254639")
const MUTED := Color("#587165")
const PAPER := Color("#f6f3e4")
const GOLD := Color("#efcd87")
const DARK := Color("#193c33")

var root: Control
var hud: Control
var display_button: Button
var body: VBoxContainer
var goal_label: Label
var goal_sub: Label
var day_label: Label
var supply: Label
var notice_label: Label
var help_panel: PanelContainer
var map_panel: ColorRect
var mute_button: Button
var forage_button: Button
var rest_button: Button
var travel_button: Button
var controls: Label
var subtitle: Label
var tab_row: HBoxContainer
var desk_title: Label
var trail_cue: Label
var crystal_button: Button
var tabs: Array[Button] = []
var heading_font: FontVariation
var tab := 0
var notice_timer := 0.0

func _ready() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _make_theme()
	heading_font = FontVariation.new()
	heading_font.base_font = FONT
	heading_font.variation_opentype = {2003265652: 680}
	add_child(root)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud)

	var title_panel := _panel(hud, Rect2(32, 29, 245, 106), Color("#17382eef"), 20, 18)
	var title := _column(title_panel, 1)
	_label(title, "苔光岛", 37, PAPER)
	subtitle = _label(title, "苔灵与花圃的日常", 14, Color("#c5d8b8"))

	var counters := _panel(hud, Rect2(780, 29, 415, 64), Color("#17382eef"), 16, 13)
	var counter_row := _row(counters, 20)
	day_label = _label(counter_row, "", 17, PAPER)
	day_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	supply = _label(counter_row, "", 17, GOLD)

	var desk := _panel(hud, Rect2(956, 114, 292, 544), PAPER, 22, 15)
	var column := _column(desk, 13)
	desk_title = _label(column, "岛上手记", 25, INK)
	desk_title.custom_minimum_size.y = 39
	tab_row = _row(column, 5)
	for index in 3:
		var button := _button(tab_row, ["苔灵", "花圃", "图鉴"][index], "tab", index)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 39
		tabs.append(button)
	body = _column(column, 11)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var goal_panel := _panel(hud, Rect2(32, 578, 273, 80), Color("#17382eef"), 15, 10)
	var objective := _column(goal_panel, 4)
	goal_sub = _label(objective, "", 13, GOLD)
	goal_label = _label(objective, "", 16, PAPER)
	goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var notice := _panel(hud, Rect2(312, 663, 638, 49), Color("#17382eef"), 12, 8)
	notice_label = _label(notice, "", 15, PAPER, true)
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notice.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var footer := _panel(hud, Rect2(32, 722, 1216, 54), Color("#17382ef3"), 12, 6)
	var footer_row := _row(footer, 8)
	var help := _button(footer_row, "玩法", "help")
	help.custom_minimum_size.x = 66
	mute_button = _button(footer_row, "声音", "mute")
	mute_button.custom_minimum_size.x = 78
	controls = _label(footer_row, "点击岛上地点互动   ·   右键拖动旋转   ·   滚轮缩放", 15, Color("#c5d8b8"))
	controls.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	travel_button = _button(footer_row, "M  航线地图", "travel")
	travel_button.custom_minimum_size.x = 129
	forage_button = _button(footer_row, "F  收集露珠", "forage")
	forage_button.custom_minimum_size.x = 145
	rest_button = _button(footer_row, "N  休息到明天", "rest", 0, true)
	rest_button.custom_minimum_size.x = 155

	help_panel = _panel(root, Rect2(343, 213, 555, 344), PAPER, 25, 25)
	var guide := _column(help_panel, 11)
	_label(guide, "在苔光岛过日子", 27, INK)
	_label(guide, "喂食、玩耍和抚摸会增加羁绊。苔灵每次成长，都会解锁一种新作物。", 17, MUTED, true)
	_label(guide, "点花圃或在手记里选择一块地。播种后记得浇水，休息到明天时，浇过水的作物才会生长。", 17, MUTED, true)
	_label(guide, "按 Tab 或点击右上角图标，显示或收起画面提示。每次行动后自动存档。", 17, MUTED, true)
	_label(guide, "按 M 打开航线地图。到达后用 WASD 或方向键移动，靠近标记按 F 采集，再按 M 回岛。柳桥镇可按 V 俯瞰全城。", 17, MUTED, true)
	var close := _button(guide, "关闭说明", "help", 0, true)
	close.size_flags_vertical = Control.SIZE_SHRINK_END
	help_panel.hide()
	_build_display_button()
	set_hud_visible(false)

func _build_display_button() -> void:
	display_button = Button.new()
	display_button.name = "ToggleInterface"
	display_button.focus_mode = Control.FOCUS_NONE
	display_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	display_button.position = Vector2(1207, 30)
	display_button.size = Vector2(41, 41)
	display_button.add_theme_stylebox_override("normal", _style(Color("#193c33bb"), 10, 0, Color("#d0dbb38a"), 1))
	display_button.add_theme_stylebox_override("hover", _style(Color("#326653"), 10, 0, Color("#f6f3e4"), 1))
	display_button.add_theme_stylebox_override("pressed", _style(DARK, 10, 0, Color("#d0dbb3"), 1))
	display_button.draw.connect(_draw_display_icon)
	display_button.pressed.connect(func() -> void: command.emit("display", 0))
	root.add_child(display_button)

func _draw_display_icon() -> void:
	if hud.visible:
		display_button.draw_line(Vector2(14, 14), Vector2(27, 27), PAPER, 2.0, true)
		display_button.draw_line(Vector2(27, 14), Vector2(14, 27), PAPER, 2.0, true)
		return
	for offset in [14.0, 20.5, 27.0]:
		display_button.draw_line(Vector2(12, offset), Vector2(29, offset), PAPER, 2.0, true)

func set_hud_visible(shown: bool) -> void:
	hud.visible = shown
	display_button.accessibility_name = "隐藏画面提示（Tab）" if shown else "显示画面提示（Tab）"
	display_button.queue_redraw()

func build_map(places: Array) -> void:
	map_panel = ColorRect.new()
	map_panel.color = Color("#142b2ac4")
	map_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(map_panel)
	var sheet := _panel(map_panel, Rect2(153, 196, 974, 404), PAPER, 24, 25)
	var content := _column(sheet, 18)
	var heading := _row(content, 10)
	var title := _label(heading, "航线地图", 30, INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(heading, "关闭  Esc", "travel")
	_label(content, "选择从苔光岛出发的目的地。", 16, MUTED)
	var cards := _row(content, 13)
	for index in places.size():
		var place: Dictionary = places[index]
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(200, 215)
		card.add_theme_stylebox_override("panel", _style(place.color.lerp(PAPER, 0.79), 14, 13))
		cards.add_child(card)
		var items := _column(card, 10)
		_label(items, place.route, 14, MUTED)
		_label(items, place.title, 24, INK)
		var description := _label(items, place.summary, 16, INK, true)
		description.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_button(items, "%d   前往" % (index + 1), "destination", index, true)
	map_panel.hide()

func toggle_map() -> void:
	map_panel.visible = not map_panel.visible
	display_button.visible = not map_panel.visible

func show_notice(message: String, duration: float = 5.5) -> void:
	notice_label.text = message
	notice_label.get_parent().show()
	notice_timer = duration

func _process(delta: float) -> void:
	if notice_timer > 0.0 and hud.visible:
		notice_timer -= delta
		if notice_timer <= 0.0:
			notice_label.get_parent().hide()

func toggle_help() -> void:
	help_panel.visible = not help_panel.visible
	display_button.visible = not help_panel.visible

func render(state: State, selected_plot: int, crop_choice: int) -> void:
	set_trail_mode(false)
	_render_counters(state)
	forage_button.disabled = state.forage >= State.MAX_FORAGE
	forage_button.text = "星泉今日已采完" if forage_button.disabled else "F  采集露珠 %d/%d" % [State.MAX_FORAGE - state.forage, State.MAX_FORAGE]
	if state.goal < State.GOALS.size():
		var goal: Dictionary = State.GOALS[state.goal]
		goal_sub.text = "岛屿手记   %d / %d" % [state.goal + 1, State.GOALS.size()]
		goal_label.text = goal.text
	else:
		goal_sub.text = "岛屿手记   已完成"
		goal_label.text = "星冠绽放，岛上的日子仍在继续。"
	for index in tabs.size():
		_style_button(tabs[index], index == tab)
	_clear_body()
	match tab:
		0:
			_care_page(state)
		1:
			_plot_page(state, selected_plot, crop_choice)
		2:
			_collection_page(state)

func _render_counters(state: State) -> void:
	day_label.text = "第 %d 天  ·  %s" % [state.day, "傍晚" if state.activities >= 7 else "白昼"]
	supply.text = "露珠 %d  ·  果实 %d" % [state.dew, state.berries]
	mute_button.text = "声音关" if state.muted else "声音开"

func _clear_body() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()

func set_trail_mode(active: bool, place: Dictionary = {}) -> void:
	subtitle.text = "%s · %s" % [place.title, place.route] if active else "苔灵与花圃的日常"
	desk_title.text = place.title if active else "岛上手记"
	tab_row.visible = not active
	forage_button.visible = not active
	rest_button.visible = not active
	travel_button.text = "M  返回苔光岛" if active else "M  航线地图"
	controls.text = "WASD / 方向键移动   ·   Shift 快走   ·   右键拖动旋转" if active else "点击岛上地点互动   ·   右键拖动旋转   ·   滚轮缩放"

func render_trail(state: State, place: Dictionary, mask: int) -> void:
	set_trail_mode(true, place)
	var names: Array = place.finds
	_render_counters(state)
	_clear_body()
	_label(body, "散步采集", 22, INK)
	_label(body, place.summary, 16, MUTED, true)
	_label(body, "每处每天可采一次，获得 %d 滴露珠。" % State.TRAIL_REWARD, 14, MUTED, true)
	_spacer(body, 4)
	var collected := 0
	for index in names.size():
		var done := (mask & (1 << index)) != 0
		collected += int(done)
		_label(body, "%s  ·  %s" % [names[index], "已采集" if done else "待采集"], 16, MUTED if done else INK)
	_spacer(body, 6)
	trail_cue = _label(body, "", 15, MUTED, true)
	crystal_button = _button(body, "F  采集%s" % place.item, "collect", 0, true)
	if place.get("overview", false):
		_button(body, "V  切换步行／俯瞰", "overview")
	goal_sub.text = "%s   %d / %d" % [place.item, collected, names.size()]
	goal_label.text = "带露珠回岛上种植。" if collected < names.size() else "今日采集已完成。"

func update_trail_cue(text: String, in_range: bool) -> void:
	trail_cue.text = text
	crystal_button.disabled = not in_range

func _care_page(state: State) -> void:
	_label(body, State.STAGES[state.level() - 1], 25, INK)
	var progress := "羁绊 %d / %d" % [state.bond, 30 if state.level() == 1 else 76]
	_label(body, "最高阶段 · 羁绊已满" if state.level() == 3 else progress, 14, MUTED)
	_meter(body, "饱腹", state.fullness, Color("#cd945d"))
	_meter(body, "心情", state.mood, Color("#a77d9b"))
	_meter(body, "活力", state.energy, Color("#659770"))
	_spacer(body, 2)
	var feed := _button(body, "1   喂食  ·  1 颗蜜露果", "feed", 0, true)
	feed.disabled = state.berries == 0 or state.fullness >= 92
	feed.tooltip_text = "已经吃饱了" if state.fullness >= 92 else "在花圃种植，或在星泉旁寻找蜜露果"
	var play := _button(body, "2   玩耍  ·  消耗活力", "play")
	play.disabled = state.energy < 20 or state.fullness < 15 or state.mood >= 95
	play.tooltip_text = "玩耍需要至少 20 活力和 15 饱腹，心情接近满值时可以先休息"
	var pet := _button(body, "3   抚摸", "pet")
	pet.disabled = state.mood >= 95 or state.energy < 8
	pet.tooltip_text = "心情接近满值时可以先休息"

func _plot_page(state: State, selected_plot: int, crop_choice: int) -> void:
	_label(body, "花圃", 25, INK)
	var plots_grid := GridContainer.new()
	plots_grid.columns = 3
	plots_grid.add_theme_constant_override("h_separation", 6)
	plots_grid.add_theme_constant_override("v_separation", 6)
	body.add_child(plots_grid)
	for index in State.PLOT_COUNT:
		var plot := state.plots[index]
		var title := "空地"
		if state.is_ripe(index):
			title = "可收获"
		elif plot.crop >= 0:
			title = "已浇水" if plot.watered else "待浇水"
		var button := _button(plots_grid, "%d %s" % [index + 1, title], "plot", index, selected_plot == index)
		button.add_theme_font_size_override("font_size", 13)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 35
	var plot := state.plots[selected_plot]
	if plot.crop < 0:
		_label(body, "第 %d 块地 · 选择种子" % (selected_plot + 1), 16, INK)
		for index in State.CROPS.size():
			var crop: Dictionary = State.CROPS[index]
			var detail: String = "%d 滴露珠" % crop.price if state.level() >= crop.level else "%s解锁" % ["月芽" if crop.level == 2 else "星冠"]
			var button := _button(body, "%s  ·  %s" % [crop.name, detail], "crop", index, crop_choice == index)
			button.disabled = state.level() < crop.level
			button.custom_minimum_size.y = 34
		var plant := _button(body, "E   播种", "tend", 0, true)
		plant.disabled = state.dew < State.CROPS[crop_choice].price
	else:
		var plant: Dictionary = State.CROPS[plot.crop]
		_label(body, "第 %d 块地 · %s" % [selected_plot + 1, plant.name], 17, INK)
		_label(body, "生长 %d / %d 天" % [plot.growth, plant.days], 15, MUTED)
		var instruction := "成熟了，可以收获。" if state.is_ripe(selected_plot) else ("今天已浇水，休息后会生长。" if plot.watered else "浇水一次，休息后生长一天。")
		_label(body, instruction, 15, MUTED, true)
		var title := "E   收获" if state.is_ripe(selected_plot) else "E   浇水"
		var button := _button(body, title, "tend", 0, true)
		button.disabled = plot.watered and not state.is_ripe(selected_plot)

func _collection_page(state: State) -> void:
	_label(body, "岛屿图鉴", 25, INK)
	for index in State.CROPS.size():
		var entry := _column(body, 3)
		var crop: Dictionary = State.CROPS[index]
		_label(entry, "%s  ·  %s" % [crop.name, "已解锁" if state.level() >= crop.level else "未解锁"], 16, INK)
		_label(entry, "生长 %d 天 · %s" % [crop.days, crop.note], 13, MUTED, true)
		_spacer(body, 3)
	_label(body, "苔灵成长", 17, INK)
	_label(body, "幼芽  →  月芽  →  星冠\n羁绊达到 30 和 76 时成长。", 14, MUTED, true)

func _meter(parent: VBoxContainer, title: String, amount: int, color: Color) -> void:
	var group := _column(parent, 4)
	var line := _row(group, 3)
	var label := _label(line, title, 15, INK)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(line, "%d" % amount, 14, MUTED)
	var bar := ProgressBar.new()
	bar.value = amount
	bar.show_percentage = false
	bar.custom_minimum_size.y = 7
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _style(Color("#e0e5d7"), 4, 0))
	bar.add_theme_stylebox_override("fill", _style(color, 4, 0))
	group.add_child(bar)

func _make_theme() -> Theme:
	var result := Theme.new()
	var body_font := FontVariation.new()
	body_font.base_font = FONT
	body_font.variation_opentype = {2003265652: 455}
	result.default_font = body_font
	result.default_font_size = 15
	return result

func _panel(parent: Control, bounds: Rect2, color: Color, radius: int, padding: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(color, radius, padding, color.darkened(0.21), 1))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = bounds.position
	panel.size = bounds.size
	parent.add_child(panel)
	return panel

func _column(parent: Node, separation: int) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", separation)
	parent.add_child(column)
	return column

func _row(parent: Node, separation: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", separation)
	parent.add_child(row)
	return row

func _spacer(parent: Node, height: float) -> void:
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.custom_minimum_size.y = height
	parent.add_child(spacer)

func _label(parent: Node, title: String, font_size: int, color: Color, wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = title
	label.add_theme_font_size_override("font_size", font_size)
	if font_size >= 24:
		label.add_theme_font_override("font", heading_font)
	label.add_theme_color_override("font_color", color)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func _button(parent: Node, title: String, action: String, value: int = 0, accent: bool = false) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 39
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(func() -> void: command.emit(action, value))
	_style_button(button, accent)
	parent.add_child(button)
	return button

func _style_button(button: Button, accent: bool) -> void:
	var base := Color("#326653") if accent else Color("#e5eadb")
	var font := PAPER if accent else DARK
	button.add_theme_color_override("font_color", font)
	button.add_theme_color_override("font_hover_color", font)
	button.add_theme_color_override("font_pressed_color", font)
	button.add_theme_color_override("font_focus_color", font)
	button.add_theme_color_override("font_disabled_color", Color("#748072"))
	button.add_theme_stylebox_override("normal", _style(base, 8, 6))
	button.add_theme_stylebox_override("hover", _style(base.lightened(0.10), 8, 6))
	button.add_theme_stylebox_override("pressed", _style(base.darkened(0.10), 8, 6))
	button.add_theme_stylebox_override("disabled", _style(Color("#dce1d3"), 8, 6))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, 8, 6, Color("#d1a953"), 2))

func _style(color: Color, radius: int, padding: int, border: Color = Color.TRANSPARENT, line: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_border_width_all(line)
	style.border_color = border
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding
	style.content_margin_bottom = padding
	return style
