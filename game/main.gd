extends Node

const State = preload("res://game/garden_state.gd")
const Island = preload("res://game/island.gd")
const Journal = preload("res://game/journal.gd")
const Exploration = preload("res://game/exploration.gd")
const DESTINATIONS := [
	{"title": "晶雾谷", "route": "高地步道", "item": "水晶", "finds": ["崖边水晶", "山坡水晶", "高地水晶"],
		"summary": "沿高地石径寻找水晶。", "scene": preload("res://game/valley.tscn"), "color": Color("#6ba697")},
	{"title": "听潮湾", "route": "海岸与灯塔", "item": "贝壳", "finds": ["潮线贝壳", "灯塔贝壳", "远滩贝壳"],
		"summary": "沿沙滩走到灯塔，捡拾潮水留下的贝壳。", "scene": preload("res://game/coast.tscn"), "color": Color("#6ea8bb")},
	{"title": "赤岩大裂谷", "route": "岩壁与吊桥", "item": "琥珀", "finds": ["南崖琥珀", "桥心琥珀", "北岭琥珀"],
		"summary": "渡过跨谷吊桥，在分层岩壁间寻找琥珀。", "scene": preload("res://game/rift.tscn"), "color": Color("#b67752")},
	{"title": "柳桥镇", "route": "石巷与集市", "item": "村镇物资", "finds": ["村口物资", "市集物资", "钟楼物资"],
		"summary": "穿过市集、住宅区和运河，探访北岸市政广场。", "scene": preload("res://game/village.tscn"), "color": Color("#a38450"), "overview": true}
]
const AMBIENCE = preload("res://game/assets/audio/birds_and_wind.ogg")
const SOUNDS := {
	"soft": preload("res://game/assets/audio/click_003.ogg"),
	"water": preload("res://game/assets/audio/drop_004.ogg"),
	"reward": preload("res://game/assets/audio/confirmation_002.ogg"),
	"rest": preload("res://game/assets/audio/switch_002.ogg")
}

var state = State.new()
var island = Island.new()
var journal = Journal.new()
var audio := AudioStreamPlayer.new()
var ambience := AudioStreamPlayer.new()
var selected_plot := 0
var seed_choice := 0
var save_path = State.SAVE_PATH
var expedition = null
var destination := -1

func _ready() -> void:
	state.load_game(save_path)
	add_child(island)
	add_child(journal)
	add_child(audio)
	audio.volume_db = -13.0
	add_child(ambience)
	var loop := AMBIENCE.duplicate() as AudioStreamOggVorbis
	loop.loop = true
	ambience.stream = loop
	ambience.volume_db = -5.0
	if not state.muted:
		ambience.play()
	island.selected.connect(_on_world_selected)
	journal.command.connect(_command)
	journal.build_map(DESTINATIONS)
	_update()
	_update_world_markers()
	var greeting := "欢迎来到苔光岛。先喂苔灵一颗蜜露果吧。" if state.day == 1 and state.bond == 0 else "欢迎回来，苔灵正在岛上等你。"
	journal.show_notice(greeting, 8.0)

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or event.keycode != KEY_TAB or not event.pressed or event.echo:
		return
	if event.is_command_or_control_pressed() or event.alt_pressed or journal.map_panel.visible or journal.help_panel.visible:
		return
	_command("display", 0)
	get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or event.is_command_or_control_pressed() or event.alt_pressed:
		return
	if journal.help_panel.visible:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_H:
			_command("help", 0)
			get_viewport().set_input_as_handled()
		return
	if journal.map_panel.visible:
		if event.keycode in [KEY_1, KEY_2, KEY_3, KEY_4]:
			_command("destination", event.keycode - KEY_1)
		elif event.keycode in [KEY_ESCAPE, KEY_M]:
			_command("travel", 0)
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_M or (expedition and event.keycode == KEY_ESCAPE):
		_command("travel", 0)
		get_viewport().set_input_as_handled()
		return
	if expedition and event.keycode == KEY_V and DESTINATIONS[destination].get("overview", false):
		_command("overview", 0)
		get_viewport().set_input_as_handled()
		return
	if expedition and event.keycode == KEY_F:
		_command("collect", 0)
		get_viewport().set_input_as_handled()
		return
	var key_action := {KEY_1: "feed", KEY_2: "play", KEY_3: "pet", KEY_E: "tend",
		KEY_F: "forage", KEY_N: "rest", KEY_H: "help"}
	if key_action.has(event.keycode):
		var action: String = key_action[event.keycode]
		if action != "tend" or journal.tab == 1:
			_command(action, 0)
			get_viewport().set_input_as_handled()

func _on_world_selected(kind: String, index: int) -> void:
	if journal.help_panel.visible or journal.map_panel.visible:
		return
	match kind:
		"pet":
			if journal.tab == 0:
				_command("pet", 0)
			else:
				_command("tab", 0)
		"plot":
			_command("plot", index)
		"travel":
			_command("travel", 0)
		"spring":
			_command("forage", index)
		"rest":
			journal.show_notice("在小屋休息会进入明天。按 N 或点击下方的休息按钮。")

func _command(action: String, value: int) -> void:
	if action == "display":
		journal.set_hud_visible(not journal.hud.visible)
		_update_world_markers()
		return
	if action == "help":
		journal.toggle_help()
		if expedition:
			expedition.paused = journal.help_panel.visible
		return
	if journal.help_panel.visible:
		return
	if action == "travel":
		_travel()
		return
	if action == "destination" and journal.map_panel.visible:
		_open_destination(value)
		return
	if journal.map_panel.visible:
		return
	if expedition:
		match action:
			"collect":
				_collect_find()
			"overview":
				expedition.toggle_overview()
			"mute":
				_toggle_sound()
				_render_destination()
		return
	var old_level := state.level()
	var message := ""
	var sound := "soft"
	var animate_plot := false
	match action:
		"tab":
			animate_plot = value == 1 or journal.tab == 1
			journal.tab = value
		"plot":
			journal.tab = 1
			selected_plot = value
			animate_plot = true
		"crop":
			seed_choice = value
		"mute":
			_toggle_sound()
		"feed", "play", "pet":
			message = state.care(action)
			if message.is_empty():
				var hint := "苔灵需要休息一下，明天再来陪它。"
				if action == "feed":
					hint = "苔灵已经吃饱了。" if state.fullness >= 92 else "果实用完了。可以在星泉找果实，或种植蜜露果。"
				elif action == "play" and state.fullness < 15:
					hint = "苔灵饿了，先喂它一颗果实吧。"
				elif state.mood >= 95:
					hint = "苔灵现在很开心。休息后可以再来陪它。"
				journal.show_notice(hint)
				return
			island.react("pet", 0, &"Dance" if action == "play" else &"Interact")
		"forage":
			message = state.forage_dew()
			if message.is_empty():
				journal.show_notice("今天的露珠已经采完了。休息后星泉会重新蓄满。")
				return
			sound = "water"
			island.react("spring")
		"tend":
			var ripe := state.is_ripe(selected_plot)
			message = state.tend(selected_plot, seed_choice)
			if message.is_empty():
				journal.show_notice("今天已经浇过水了。" if state.plots[selected_plot].watered else "当前无法播种，看看露珠和种子的解锁条件。")
				return
			sound = "reward" if ripe else "water"
			animate_plot = true
			island.react("plot", selected_plot)
		"rest":
			state.rest()
			island.react("rest", 0, &"Interact")
			animate_plot = true
			message = "新的一天。星泉蓄满了，浇过水的植物也长大了。"
			sound = "rest"
	if not message.is_empty():
		if action != "rest":
			state.activities = mini(12, state.activities + 1)
		var reward := state.advance_goals()
		if state.level() != old_level:
			message = "苔灵成长为%s，解锁了%s！" % [State.STAGES[state.level() - 1], State.CROPS[state.level() - 1].name]
			sound = "reward"
		elif state.goal == State.GOALS.size() and reward > 0:
			message = "月光兰开花了。你完成了岛屿手记！"
			sound = "reward"
		elif reward > 0:
			message += " 手记奖励 +%d 露珠。" % reward
			sound = "reward"
		if not _save():
			message = "自动存档失败。请确认游戏拥有存档目录的写入权限。"
		journal.show_notice(message)
	_update(animate_plot)
	_play_sound(sound)

func _toggle_sound() -> void:
	state.muted = not state.muted
	if state.muted:
		audio.stop()
		ambience.stop()
	else:
		ambience.play()
	if not _save():
		journal.show_notice("声音设置未能保存。")

func _play_sound(sound: String) -> void:
	if not state.muted:
		audio.stream = SOUNDS[sound]
		audio.play()

func _travel() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if expedition:
		remove_child(expedition)
		expedition.queue_free()
		expedition = null
		destination = -1
		island.set_active(true)
		_update()
		journal.show_notice("回到苔光岛了。")
	else:
		journal.toggle_map()
	_play_sound("soft")

func _open_destination(index: int) -> void:
	destination = index
	var place: Dictionary = DESTINATIONS[index]
	var scene: PackedScene = place.scene
	expedition = scene.instantiate() as Exploration
	expedition.prepare()
	journal.toggle_map()
	island.set_active(false)
	add_child(expedition)
	_update_world_markers()
	expedition.refresh_finds(state.travel_mask(destination))
	_render_destination()
	journal.show_notice("%s  靠近后按 F 采集。" % place.summary)
	_play_sound("soft")

func _update_world_markers() -> void:
	for label in get_tree().get_nodes_in_group("hud_marker"):
		(label as Label3D).visible = journal.hud.visible

func _render_destination() -> void:
	journal.render_trail(state, DESTINATIONS[destination], state.travel_mask(destination))
	_refresh_trail_cue()

func _process(_delta: float) -> void:
	if expedition and not expedition.paused:
		_refresh_trail_cue()

func _refresh_trail_cue() -> void:
	var nearest: int = expedition.nearest_find(state.travel_mask(destination))
	if nearest == -1:
		journal.update_trail_cue("换日后，这条路线可再次采集。", false)
		return
	var distance: float = expedition.distance_to_find(nearest)
	var in_range: bool = distance <= Exploration.COLLECT_DISTANCE
	var object_name: String = DESTINATIONS[destination].finds[nearest]
	var cue := "身边有%s。" % object_name if in_range else "最近的是%s，约 %d 米。" % [object_name, roundi(distance)]
	journal.update_trail_cue(cue, in_range)

func _collect_find() -> void:
	var index: int = expedition.nearest_find(state.travel_mask(destination))
	if index == -1 or expedition.distance_to_find(index) > Exploration.COLLECT_DISTANCE:
		return
	if not state.collect_travel_find(destination, index):
		return
	expedition.refresh_finds(state.travel_mask(destination))
	_render_destination()
	var name: String = DESTINATIONS[destination].finds[index]
	journal.show_notice("从%s采集了 %d 滴露珠。" % [name, State.TRAIL_REWARD] if _save() else "已采集，但自动存档失败。")
	_play_sound("reward")

func _save() -> bool:
	var saved := state.save_game(save_path)
	if not saved:
		push_warning("Unable to write Mosslight save.")
	return saved

func _update(rebuild_plots: bool = true) -> void:
	journal.render(state, selected_plot, seed_choice)
	if rebuild_plots:
		island.update_plots(state, selected_plot if journal.tab == 1 else -1)
	island.set_level(state.level())
	island.set_forage(state.forage)
	island.desired_phase = clampf((state.activities - 2.0) / 8.0, 0.0, 1.0)
