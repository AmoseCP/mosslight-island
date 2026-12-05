extends RefCounted

# Dimensions are in the kit's native two-meter wall grid.
const COTTAGE := {"size": Vector2i(2, 2), "roof": "Roof_RoundTiles_4x4", "floors": 1,
	"front": ["plaster_flat_door", "plaster_flat_window"], "upper": [], "side": ["plaster_grid", "plaster_thin"],
	"corner": "Corner_Exterior_Wood", "chimney": "Prop_Chimney", "vine": "Prop_Vine2"}
const WAREHOUSE := {"size": Vector2i(2, 3), "roof": "Roof_RoundTiles_4x6", "floors": 1,
	"front": ["stone_round_door", "stone_round_window"], "upper": [], "side": ["stone", "stone_thin", "stone_flat_window"],
	"corner": "Corner_Exterior_Brick", "chimney": "Prop_Chimney2", "vine": "Prop_Vine5", "awning": true}
const INN := {"size": Vector2i(3, 3), "roof": "Roof_RoundTiles_6x6", "floors": 2,
	"front": ["stone_thin", "stone_flat_door", "stone_flat_window"], "upper": ["plaster_round_window", "plaster_round_door", "plaster_flat_window2"],
	"side": ["plaster_thin", "plaster_grid", "plaster_flat_window"], "corner": "Corner_ExteriorWide_Brick",
	"chimney": "Prop_Chimney", "vine": "Prop_Vine1", "balcony": "Balcony_Cross_Straight"}
const WORKSHOP := {"size": Vector2i(2, 2), "roof": "Roof_RoundTiles_4x4", "floors": 2,
	"front": ["plaster_round_door", "plaster_round_window"], "upper": ["plaster_thin", "plaster_flat_window2"],
	"side": ["plaster_plain", "plaster_grid"], "corner": "Corner_ExteriorWide_Wood",
	"chimney": "Prop_Chimney2", "vine": "Prop_Vine4", "balcony": "Balcony_Simple_Straight"}
const HALL := {"size": Vector2i(3, 4), "roof": "Roof_RoundTiles_6x8", "floors": 2,
	"front": ["stone_flat_window", "plaster_round_inset", "stone_thin"], "upper": ["plaster_grid", "plaster_round_window", "plaster_flat_window"],
	"side": ["stone_thin", "stone", "plaster_flat_window2", "plaster_grid"], "corner": "Corner_ExteriorWide_Wood",
	"chimney": "Prop_Chimney", "vine": "Prop_Vine6", "balcony": "Balcony_Cross_Straight"}
const TOWER := {"size": Vector2i(2, 2), "roof": "Roof_Tower_RoundTiles", "floors": 3,
	"front": ["stone_round_door", "stone_thin"], "upper": ["stone_thin", "stone_round_window"], "side": ["stone", "stone_thin"],
	"corner": "Corner_ExteriorWide_Brick", "vine": "Prop_Vine9", "tower": true}

# Each opening pairs its wall with the fitting that closes it.
const WALLS := {
	"plaster_plain": ["Wall_Plaster_Straight", "", ""],
	"plaster_grid": ["Wall_Plaster_WoodGrid", "", ""],
	"stone": ["Wall_UnevenBrick_Straight", "", ""],
	"plaster_flat_door": ["Wall_Plaster_Door_Flat", "DoorFrame_Flat_WoodDark", "Door_2_Flat"],
	"plaster_round_door": ["Wall_Plaster_Door_Round", "DoorFrame_Round_WoodDark", "Door_1_Round"],
	"plaster_round_inset": ["Wall_Plaster_Door_RoundInset", "DoorFrame_Round_Brick", "Door_2_Round"],
	"stone_flat_door": ["Wall_UnevenBrick_Door_Flat", "DoorFrame_Flat_Brick", "Door_4_Flat"],
	"stone_round_door": ["Wall_UnevenBrick_Door_Round", "DoorFrame_Round_Brick", "Door_4_Round"],
	"plaster_flat_window": ["Wall_Plaster_Window_Wide_Flat", "Window_Wide_Flat1", "WindowShutters_Wide_Flat_Open"],
	"plaster_flat_window2": ["Wall_Plaster_Window_Wide_Flat2", "Window_Wide_Flat1", "WindowShutters_Wide_Flat_Closed"],
	"plaster_round_window": ["Wall_Plaster_Window_Wide_Round", "Window_Wide_Round1", "WindowShutters_Wide_Round_Open"],
	"plaster_thin": ["Wall_Plaster_Window_Thin_Round", "Window_Thin_Round1", "WindowShutters_Thin_Round_Open"],
	"stone_flat_window": ["Wall_UnevenBrick_Window_Wide_Flat", "Window_Wide_Flat1", "WindowShutters_Wide_Flat_Closed"],
	"stone_round_window": ["Wall_UnevenBrick_Window_Wide_Round", "Window_Wide_Round1", "WindowShutters_Wide_Round_Closed"],
	"stone_thin": ["Wall_UnevenBrick_Window_Thin_Round", "Window_Thin_Round1", "WindowShutters_Thin_Round_Closed"]
}

static var scenes: Dictionary[String, PackedScene] = {}

static func part(parent: Node3D, asset: String, at: Vector3, angle: float = 0.0,
		dimensions: Vector3 = Vector3.ONE) -> Node3D:
	if not scenes.has(asset):
		scenes[asset] = load("res://glTF/%s.gltf" % asset) as PackedScene
	var scene := scenes[asset]
	var model := scene.instantiate() as Node3D
	model.position = at
	model.rotation.y = angle
	model.scale = dimensions
	model.set_meta("village_asset", asset)
	parent.add_child(model)
	return model

static func group(parent: Node, at: Vector3, angle: float = 0.0, factor: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = angle
	root.scale = Vector3.ONE * factor
	parent.add_child(root)
	return root

static func building(parent: Node, at: Vector3, angle: float, factor: float, design: Dictionary) -> Node3D:
	var root := group(parent, at, angle, factor)
	var size: Vector2i = design.size
	var top := float(design.floors) * 3.0
	for floor_index in int(design.floors):
		var y := floor_index * 3.0
		var facade: Array = design.front if floor_index == 0 else design.upper
		for bay in size.x:
			var x := -float(size.x) + bay * 2.0 + 1.0
			_fitting(root, facade[bay], Vector3(x, y, size.y), 0.0)
			var back_wall := "stone" if design.get("tower", false) else ("plaster_grid" if floor_index > 0 else "plaster_plain")
			_fitting(root, back_wall, Vector3(x, y, -size.y), PI)
		for bay in size.y:
			var z := -float(size.y) + bay * 2.0 + 1.0
			var side: String = design.side[(bay + floor_index) % design.side.size()]
			_fitting(root, side, Vector3(size.x, y, z), PI * 0.5)
			_fitting(root, side, Vector3(-size.x, y, -z), -PI * 0.5)
		for x in [-size.x, size.x]:
			for z in [-size.y, size.y]:
				var turn := atan2(float(x), float(z)) + PI * 0.25
				part(root, design.corner, Vector3(x, y, z), turn)
	part(root, design.roof, Vector3(0, top, 0))
	if not design.get("tower", false):
		var gable := "Roof_Front_Brick%d" % (size.x * 2)
		part(root, gable, Vector3(0, top, size.y - 0.10))
		part(root, gable, Vector3(0, top, -size.y + 0.10), PI)
		part(root, design.chimney, Vector3(-size.x * 0.54, top + 1.3, -size.y * 0.37))
	part(root, design.vine, Vector3(-size.x * 0.65, minf(top - 0.2, 4.7), size.y + 0.22), 0.0, Vector3.ONE * 0.75)
	for bay in size.x:
		var x := -float(size.x) + bay * 2.0 + 1.0
		part(root, "Wall_BottomCover", Vector3(x, 0.03, size.y))
		part(root, "Prop_ExteriorBorder_Straight1", Vector3(x, 0.04, size.y + 0.18))
	_door_step(root, size, design.front)
	if design.get("awning", false):
		_loading_awning(root, size.x)
	if design.has("balcony"):
		var at_front := float(size.y)
		part(root, "Floor_WoodDark_OverhangCorner", Vector3(0, 3.05, at_front))
		part(root, design.balcony, Vector3(0, 3.05, at_front))
		part(root, "Balcony_Simple_Corner", Vector3(0.95, 3.05, at_front), PI * 0.5)
		part(root, "Prop_Support", Vector3(-0.91, 0.1, at_front))
		part(root, "Prop_Support", Vector3(0.91, 0.1, at_front))
		part(root, "Roof_Dormer_RoundTile", Vector3(size.x * 0.65, top + 0.75, size.y * 0.32),
			0.0, Vector3.ONE * 0.61)
	return root

static func _loading_awning(parent: Node3D, wall_distance: float) -> void:
	var porch := group(parent, Vector3(wall_distance, 0.0, 0), PI * 0.5)
	var panels := ["Roof_Wooden_2x1_L", "Roof_Wooden_2x1_Center", "Roof_Wooden_2x1_R"]
	for index in panels.size():
		var x := (index - 1) * 2.0
		part(porch, panels[index], Vector3(x, 2.28, 0.07), 0, Vector3(1, 0.61, 1))
		part(porch, "Floor_WoodDark_Half1", Vector3(x + 0.04, 0.04, 1.16), PI * 0.5)
		part(porch, "Wall_Arch", Vector3(x, 0.06, 1.26), 0, Vector3(1, 0.77, 1))
	part(porch, "Prop_Crate", Vector3(-1.28, 0.08, 0.85), 0.18, Vector3.ONE * 0.60)

static func _fitting(parent: Node3D, kind: String, at: Vector3, angle: float) -> void:
	var spec: Array = WALLS[kind]
	var bay := group(parent, at, angle)
	part(bay, spec[0], Vector3.ZERO)
	if spec[1].is_empty():
		return
	part(bay, spec[1], Vector3(0, 0, 0.025))
	if kind.contains("door") or kind.ends_with("inset"):
		var depth := -0.36 if kind.ends_with("inset") else 0.085
		part(bay, spec[2], Vector3(-0.51, 0, depth))
	else:
		part(bay, spec[2], Vector3(0, 0, 0.02))

static func _door_step(root: Node3D, size: Vector2i, facade: Array) -> void:
	for index in facade.size():
		var entry: String = facade[index]
		if not (entry.contains("door") or entry.ends_with("inset")):
			continue
		var x := -float(size.x) + index * 2.0 + 1.0
		var step := "Stairs_Exterior_Straight" if size.x >= 3 else "Stairs_Exterior_Straight_Center"
		part(root, step, Vector3(x, -0.12, size.y + 0.37), 0.0, Vector3(0.82, 0.23, 0.36))

static func stall(parent: Node, at: Vector3, turn: float, size: float) -> Node3D:
	var root := group(parent, at, turn, size)
	part(root, "Wall_Arch", Vector3(0, 0, 0))
	part(root, "Wall_Arch", Vector3(0, 0, -1.8))
	part(root, "Roof_2x4_RoundTile", Vector3(0, 2.78, -0.88), 0.0, Vector3(0.93, 0.62, 0.69))
	part(root, "Floor_WoodLight", Vector3(0, 0.06, -0.8))
	part(root, "Roof_Front_Brick2", Vector3(0, 2.75, 0.26), 0.0, Vector3(0.85, 0.66, 0.72))
	part(root, "Prop_Crate", Vector3(-0.54, 0.07, -0.76), 0.30, Vector3.ONE * 0.78)
	return root
