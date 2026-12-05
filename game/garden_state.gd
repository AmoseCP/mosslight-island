extends RefCounted

const SAVE_PATH := "user://mosslight.json"
const CROPS := [
	{"name": "蜜露果", "price": 3, "days": 1, "value": 5, "level": 1, "note": "收获 2 颗可投喂的果实"},
	{"name": "金铃花", "price": 6, "days": 2, "value": 13, "level": 2, "note": "收获花朵，获得 13 滴露珠"},
	{"name": "月光兰", "price": 9, "days": 3, "value": 23, "level": 3, "note": "收获花朵，获得 23 滴露珠"}
]
const STAGES := ["幼芽苔灵", "月芽苔灵", "星冠苔灵"]
const GOALS := [
	{"text": "给苔灵喂一颗蜜露果", "field": "feeds", "target": 1, "reward": 4},
	{"text": "从花圃收获一株植物", "field": "harvests", "target": 1, "reward": 6},
	{"text": "培养苔灵到月芽阶段", "field": "level", "target": 2, "reward": 8},
	{"text": "收获一株金铃花", "field": "gold", "target": 1, "reward": 10},
	{"text": "培养苔灵到星冠阶段", "field": "level", "target": 3, "reward": 12},
	{"text": "种植并收获一株月光兰", "field": "orchid", "target": 1, "reward": 15}
]
const PLOT_COUNT := 6
const MAX_FORAGE := 3
const TRAIL_REWARD := 4
const TRAVEL_FIELDS := ["trail_mask", "coast_mask", "rift_mask", "village_mask"]

var day := 1
var dew := 12
var berries := 3
var bond := 0
var fullness := 66
var mood := 56
var energy := 82
var forage := 0
var activities := 0
var trail_mask := 0
var coast_mask := 0
var rift_mask := 0
var village_mask := 0
var feeds := 0
var harvests := 0
var gold := 0
var orchid := 0
var goal := 0
var muted := false
var plots: Array[Dictionary] = []

func _init() -> void:
	for i in PLOT_COUNT:
		plots.append(empty_plot())

func empty_plot() -> Dictionary:
	return {"crop": -1, "growth": 0, "watered": false}

func level() -> int:
	if bond >= 76:
		return 3
	return 2 if bond >= 30 else 1

func is_ripe(index: int) -> bool:
	var plot := plots[index]
	return plot.crop >= 0 and plot.growth >= CROPS[plot.crop].days

func care(action: String) -> String:
	match action:
		"feed":
			if berries < 1:
				return ""
			if fullness >= 92:
				return ""
			berries -= 1
			fullness = mini(100, fullness + 28)
			bond = mini(76, bond + 10)
			feeds += 1
			return "苔灵嚼起蜜露果，耳尖都翘了起来。"
		"play":
			if energy < 20 or fullness < 15 or mood >= 95:
				return ""
			energy -= 19
			fullness = maxi(0, fullness - 12)
			mood = mini(100, mood + 27)
			bond = mini(76, bond + 13)
			return "苔灵追着你的影子，转了一个圈。"
		"pet":
			if mood >= 95 or energy < 8:
				return ""
			mood = mini(100, mood + 13)
			energy -= 7
			bond = mini(76, bond + 6)
			return "苔灵往你的手心里蹭了蹭。"
	return ""

func forage_dew() -> String:
	if forage >= MAX_FORAGE:
		return ""
	dew += 2
	forage += 1
	if forage == 2:
		berries += 1
		return "在芦叶下找到 2 滴露珠和 1 颗蜜露果。"
	return "从星泉边收集了 2 滴露珠。"

func tend(index: int, crop: int) -> String:
	var plot := plots[index]
	if plot.crop < 0:
		var plant: Dictionary = CROPS[crop]
		if level() < plant.level or dew < plant.price:
			return ""
		dew -= plant.price
		plots[index] = {"crop": crop, "growth": 0, "watered": false}
		return "种下了%s。浇水后，第二天就会长大一些。" % plant.name
	if is_ripe(index):
		var harvested: int = plot.crop
		var plant: Dictionary = CROPS[harvested]
		plots[index] = empty_plot()
		harvests += 1
		dew += plant.value
		match harvested:
			0:
				berries += 2
				return "收获 2 颗蜜露果和 %d 滴露珠。" % plant.value
			1:
				gold += 1
			2:
				orchid += 1
		return "收获了%s，获得 %d 滴露珠。" % [plant.name, plant.value]
	if plot.watered:
		return ""
	plot.watered = true
	return "给%s浇了水。" % CROPS[plot.crop].name

func travel_mask(destination: int) -> int:
	return int(get(TRAVEL_FIELDS[destination]))

func collect_travel_find(destination: int, index: int) -> bool:
	var bit := 1 << index
	var mask := travel_mask(destination)
	if mask & bit:
		return false
	set(TRAVEL_FIELDS[destination], mask | bit)
	dew += TRAIL_REWARD
	return true

func rest() -> void:
	for plot in plots:
		if plot.crop >= 0 and plot.watered and plot.growth < CROPS[plot.crop].days:
			plot.growth += 1
		plot.watered = false
	day += 1
	activities = 0
	trail_mask = 0
	coast_mask = 0
	rift_mask = 0
	village_mask = 0
	forage = 0
	fullness = maxi(0, fullness - 22)
	mood = maxi(18, mood - 18)
	energy = 100

func goal_progress() -> int:
	if goal >= GOALS.size():
		return 0
	var field: String = GOALS[goal].field
	return level() if field == "level" else int(get(field))

func advance_goals() -> int:
	var reward := 0
	while goal < GOALS.size() and goal_progress() >= GOALS[goal].target:
		reward += GOALS[goal].reward
		goal += 1
	dew += reward
	return reward

func save_game(path: String = SAVE_PATH) -> bool:
	var data := {"version": 1, "plots": plots, "muted": muted}
	for field in ["day", "dew", "berries", "bond", "fullness", "mood", "energy", "forage", "activities", "trail_mask", "coast_mask", "rift_mask", "village_mask", "feeds", "harvests", "gold", "orchid", "goal"]:
		data[field] = get(field)
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	return DirAccess.rename_absolute(path + ".tmp", path) == OK

func load_game(path: String = SAVE_PATH) -> void:
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or data.get("version") != 1:
		return
	var limits := {"day": 99999999, "dew": 99999999, "berries": 99999999, "bond": 76,
		"fullness": 100, "mood": 100, "energy": 100, "forage": MAX_FORAGE, "activities": 12, "trail_mask": 7, "coast_mask": 7, "rift_mask": 7, "village_mask": 7,
		"feeds": 99999999, "harvests": 99999999, "gold": 99999999, "orchid": 99999999, "goal": GOALS.size()}
	for field in limits:
		set(field, safe_number(data.get(field), int(get(field)), 1 if field == "day" else 0, limits[field]))
	muted = data.get("muted") == true
	var saved_plots: Variant = data.get("plots")
	if not saved_plots is Array:
		return
	for index in mini(plots.size(), saved_plots.size()):
		var plot: Variant = saved_plots[index]
		if not plot is Dictionary:
			continue
		var crop := safe_number(plot.get("crop"), -1, -1, CROPS.size() - 1)
		if crop >= 0:
			plots[index] = {"crop": crop, "growth": safe_number(plot.get("growth"), 0, 0, CROPS[crop].days),
				"watered": plot.get("watered") == true}

func safe_number(value: Variant, fallback: int, low: int, high: int) -> int:
	if not (value is float or value is int) or not is_finite(float(value)):
		return fallback
	return int(clampf(float(value), low, high))
