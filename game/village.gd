extends "res://game/scenic_area.gd"

const Kit = preload("res://game/village_kit.gd")
const CityMeshes = preload("res://game/city_meshes.gd")
const CANAL_Z := -60.0
const BRIDGES := [-34.0, 0.0, 34.0]
const BRIDGE_HALF_WIDTH := 2.55
const BRIDGE_DECK := 0.12
const AVENUES := [-50, -34, -18, 0, 18, 34, 50]
const CROSS_STREETS := [20, 6, -14, -32, -46, -74, -92, -112]
const WEST_QUARTER := ["西市广场", "面包坊", "工匠会馆"]
const EAST_QUARTER := ["东园广场", "种子栈", "社区花园"]
const ROUND_PINE := preload("res://game/assets/nature/tree_pineRoundA.glb")
const BUSH := preload("res://game/assets/nature/plant_bush.glb")
const CAMPSITE := Vector3(0, 0, 24)
const STORES := [Vector3(1.8, 0, 12.8), Vector3(-3.7, 0, -4.7), Vector3(4.2, 0, -22.6)]
const STORE_NAMES := ["村口物资", "市集物资", "钟楼物资"]

var buildings: Array[Dictionary] = []
var overview := false
var house_count := 0

func ground_height(point: Vector3) -> float:
	var outside := maxf(absf(point.x) - 64.0, absf(point.z + 42.0) - 80.0)
	var pasture := smoothstep(0.0, 35.0, outside)
	var terrain_height := pasture * (2.0 + sin(point.x * 0.095 + point.z * 0.048) * 2.0 + cos(point.z * 0.146) * 1.4)
	var channel := 1.0 - smoothstep(4.65, 7.05, absf(point.z - CANAL_Z))
	return terrain_height - 3.65 * channel

func walk_height(point: Vector3) -> float:
	if absf(point.z - CANAL_Z) < 7.05:
		for bridge_x in BRIDGES:
			if absf(point.x - bridge_x) < BRIDGE_HALF_WIDTH:
				return BRIDGE_DECK
		return NAN
	for structure in buildings:
		var at: Vector3 = structure.at
		var local := (point - at).rotated(Vector3.UP, -float(structure.turn))
		var half_size: Vector2 = structure.half_size
		if absf(local.x) <= half_size.x and absf(local.z) <= half_size.y:
			return NAN
	return ground_height(point)

func _ready() -> void:
	# Keep long streets and the far bank legible from the city overview camera.
	build_sky(Color("#527ead"), Color("#b4cbd0"), 0.00125, Color("#ffebcb"))
	_build_pasture()
	_build_streets()
	_build_houses()
	_build_market()
	_build_avenues()
	_build_districts()
	_build_canal()
	_build_city_landscape()
	_build_greens()
	CityMeshes.batch_kit_geometry(self)
	setup_walker(CAMPSITE, -0.06, Rect2(-61, -119, 122, 149), 800)
	camera_pitch = 0.23
	_update_camera(1.0)
	for index in STORES.size():
		var stack := add_find(STORES[index], STORE_NAMES[index])
		Kit.part(stack, "Prop_Crate", Vector3(0, 0.02, 0), 0.16)
		Kit.part(stack, "Prop_Crate", Vector3(0.74, 0.04, -0.16), -0.09, Vector3.ONE * 0.57)
		stone(Vector3(0, 1.19, 0), Vector3(0.36, 0.48, 0.35), surface(Color("#f7bc6f"), 0.5), stack)

func _build_pasture() -> void:
	var turf := SurfaceTool.new()
	turf.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEP := 3
	for x in range(-43, 43):
		for z in range(-59, 26):
			var a := Vector3(x * STEP, 0, z * STEP)
			var b := a + Vector3(STEP, 0, 0)
			var c := a + Vector3(0, 0, STEP)
			var d := b + Vector3(0, 0, STEP)
			a.y = ground_height(a)
			b.y = ground_height(b)
			c.y = ground_height(c)
			d.y = ground_height(d)
			var tint := Color("#628452").lerp(Color("#859765"), 0.30 + sin(x * 0.77 + z * 0.32) * 0.23)
			if absf(a.z + STEP * 0.5 - CANAL_Z) < 7.0:
				tint = Color("#686d64")
			triangle(turf, a, b, c, tint)
			triangle(turf, b, d, c, tint)
	turf.generate_normals()
	piece(turf.commit(), Vector3.ZERO, surface(Color.WHITE, 0.0, true))

func _build_streets() -> void:
	var tiles := Kit.group(self, Vector3.ZERO)
	var types := ["Floor_UnevenBrick", "Floor_UnevenBrick", "Floor_Brick", "Floor_RedBrick"]
	for z in range(-19, 15):
		for x in range(-1, 2):
			var tile := "Floor_RedBrick" if absi(x) == 1 and z >= -6 and z <= 1 else "Floor_UnevenBrick"
			Kit.part(tiles, tile, Vector3(x * 2, 0.034, z * 2), (z % 2) * PI)
		if z >= -8 and z <= 3:
			for x in [-4, -3, -2, 2, 3, 4]:
				var tile: String = types[posmod(x * x + z, types.size())]
				Kit.part(tiles, tile, Vector3(x * 2, 0.035, z * 2))
		if z in [-18, -17, -11, -10, 6, 7, 8, 9]:
			for x in [-3, -2, 2, 3]:
				Kit.part(tiles, "Floor_Brick", Vector3(x * 2, 0.030, z * 2))
	for z in range(-34, 23, 2):
		if z < -17 or z > 8:
			for side in [-1, 1]:
				var name := "Prop_ExteriorBorder_Straight1" if z % 4 == 0 else "Prop_ExteriorBorder_Straight2"
				Kit.part(tiles, name, Vector3(side * 3.25, 0.017, z), side * PI * 0.5)
	for side in [-1, 1]:
		Kit.part(tiles, "Prop_ExteriorBorder_Corner", Vector3(side * 8.75, 0, -16.5), (side + 1) * PI * 0.5)
		Kit.part(tiles, "Prop_ExteriorBorder_Corner", Vector3(side * 8.75, 0, 7.2), (1 - side) * PI * 0.5)

func _build_houses() -> void:
	_house(Vector3(-8.1, 0, 15), PI * 0.42, 1.04, Kit.COTTAGE)
	_house(Vector3(8.9, 0, 15.2), -PI * 0.28, 1.13, Kit.WAREHOUSE)
	_house(Vector3(-10.8, 0, 3.5), PI * 0.39, 1.08, Kit.INN)
	_house(Vector3(10.4, 0, 0.9), -PI * 0.26, 1.05, Kit.WORKSHOP)
	_house(Vector3(-11.8, 0, -10.9), PI * 0.43, 1.02, Kit.WORKSHOP)
	_house(Vector3(12.8, 0, -11.5), -PI * 0.27, 1.10, Kit.HALL)
	_house(Vector3(-8.7, 0, -23.8), PI * 0.33, 1.11, Kit.WAREHOUSE)
	_house(Vector3(9.1, 0, -23.2), -PI * 0.33, 0.98, Kit.COTTAGE)
	_house(Vector3(0.2, 0, -34), 0.05, 1.22, Kit.TOWER)
	_house(Vector3(-14.2, 0, -34.2), PI * 0.18, 1.01, Kit.INN)
	_house(Vector3(15.3, 0, -35.3), -PI * 0.15, 0.95, Kit.COTTAGE)

func _house(at: Vector3, turn: float, factor: float, plan: Dictionary, caption: String = "") -> void:
	at.y = ground_height(at)
	var house := Kit.building(self, at, turn, factor, plan)
	var size: Vector2i = plan.size
	house_count += 1
	buildings.append({"at": at, "turn": turn, "half_size": Vector2(size) * factor + Vector2.ONE * 0.09})
	if not caption.is_empty():
		add_marker(house, Vector3(0, minf(float(plan.floors) * 2.6, 8.1), size.y + 0.6), caption)
	if plan.get("tower", false):
		if caption.is_empty():
			add_marker(house, Vector3(0, 8.1, size.y + 0.4), "钟楼")
		var approach := Kit.group(house, Vector3(0, 0, 2.4))
		Kit.part(approach, "Stairs_Exterior_Straight_L", Vector3(-0.62, -0.12, 0.44), 0, Vector3(0.61, 0.24, 0.61))
		Kit.part(approach, "Stairs_Exterior_Straight_R", Vector3(0.59, -0.12, 0.44), 0, Vector3(0.61, 0.24, 0.61))
		return
	Kit.part(house, "Prop_Crate", Vector3(size.x - 0.36, 0.04, size.y + 0.42), 0.13,
		Vector3.ONE * 0.68)
	if plan.has("balcony"):
		_lantern(house, Vector3(size.x - 0.43, 2.59, size.y + 0.42))

func _build_market() -> void:
	Kit.stall(self, Vector3(-6.7, 0, -3.5), PI * 0.34, 0.90)
	Kit.stall(self, Vector3(6.7, 0, -10.4), -PI * 0.38, 0.88)
	var cart := Kit.group(self, Vector3(4.8, 0, -1.8), 0.45)
	Kit.part(cart, "Prop_Wagon", Vector3.ZERO)
	Kit.part(cart, "Prop_Crate", Vector3(0.09, 0.61, -0.32), 0.18, Vector3.ONE * 0.66)
	Kit.part(cart, "Prop_Crate", Vector3(0.53, 0, 1.36), 0.12)
	var fountain := Kit.group(self, Vector3(3.9, 0, -6.5))
	var masonry := surface(Color("#838a83"))
	column(Vector3(0, 0.12, 0), 1.43, 1.50, 0.25, masonry, 16, fountain)
	column(Vector3(0, 0.28, 0), 1.20, 1.25, 0.10, surface(Color("#70afac"), 0.13), 18, fountain)
	column(Vector3(0, 0.58, 0), 0.16, 0.30, 0.75, masonry, 10, fountain)
	column(Vector3(0, 1.02, 0), 0.43, 0.34, 0.17, masonry, 14, fountain)
	stone(Vector3(0, 1.20, 0), Vector3(0.30, 0.48, 0.30), surface(Color("#9de1cc"), 0.35), fountain)
	var props := Kit.group(self, Vector3.ZERO)
	for side in [-1, 1]:
		for i in 3:
			var id: String = ["Prop_MetalFence_Simple", "Prop_MetalFence_Ornament", "Prop_MetalFence_Simple"][i]
			Kit.part(props, id, Vector3(side * 4.1, 0, -30.0 - i * 1.2), PI * 0.5, Vector3(0.61, 0.49, 0.62))
		for i in 4:
			var id: String = ["Prop_WoodenFence_Single", "Prop_WoodenFence_Extension1",
				"Prop_WoodenFence_Extension2", "Prop_WoodenFence_Single"][i]
			Kit.part(props, id, Vector3(side * 5.8, 0, 21.0 - i * 2.0), PI * 0.5)
	for i in 4:
		Kit.part(props, "Prop_Brick%d" % (i + 1), Vector3(-5.35 - i * 0.23, 0.08, 6.1 + 0.22 * sin(i)), i * 0.92)
	_lantern(props, Vector3(3.7, 2.42, 6.3), true)
	_lantern(props, Vector3(-4.6, 2.42, -12.7), true)
	buildings.append({"at": cart.position, "turn": cart.rotation.y, "half_size": Vector2(0.86, 1.24)})
	buildings.append({"at": fountain.position, "turn": 0.0, "half_size": Vector2(1.17, 1.17)})

func _lantern(parent: Node3D, at: Vector3, has_post: bool = false) -> void:
	var metal := surface(Color("#4a5246"))
	if has_post:
		column(at * Vector3(1, 0.5, 1), 0.065, 0.11, at.y, surface(Color("#6c503b")), 7, parent)
	column(at, 0.23, 0.21, 0.32, surface(Color("#ffce86"), 0.36), 6, parent)
	column(at + Vector3(0, 0.20, 0), 0.03, 0.27, 0.18, metal, 6, parent)
	column(at - Vector3(0, 0.19, 0), 0.24, 0.19, 0.05, metal, 6, parent)
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = Color("#ffca77")
	lamp.light_energy = 0.24
	lamp.omni_range = 2.65
	parent.add_child(lamp)

func _build_greens() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 709
	for index in 49:
		var side := -1 if index % 2 == 0 else 1
		var point := Vector3(random.randf_range(61, 86) * side, 0, random.randf_range(-117, 32))
		plant(ROUND_PINE if index % 4 != 0 else PINE, point, random.randf_range(3.3, 8.8), random.randf_range(0, TAU))
	for index in 54:
		var z := random.randf_range(-38.5, 24.5)
		var x := random.randf_range(3.55, 12.3) * (-1 if index % 2 == 0 else 1)
		if z > -16.3 and z < 7.4 and absf(x) < 8.8:
			continue
		var point := Vector3(x, 0, z)
		if is_finite(walk_height(point)):
			var greenery: PackedScene = [GRASS, FLOWER, BUSH][index % 3]
			plant(greenery, point, random.randf_range(0.7, 2.5), random.randf_range(0, TAU))

func _build_avenues() -> void:
	var streets := Kit.group(self, Vector3.ZERO)
	for z in range(-116, 27, 2):
		if absf(z - CANAL_Z) < 8:
			continue
		for x in range(-58, 59, 2):
			if _historic_paving(x, z):
				continue
			var narrow := _near_avenue(x) or _near_crossing(z)
			var civic_square := absi(x) <= 8 and z >= -108 and z <= -92
			var district_square := z >= -16 and z <= -10 and absf(absf(x) - 26) <= 5
			if not (narrow or civic_square or district_square):
				continue
			var paved := "Floor_UnevenBrick"
			if (civic_square and (absi(x) == 8 or z in [-108, -92])) or (district_square and (x % 4 == 0)):
				paved = "Floor_RedBrick"
			elif posmod(x + z * 2, 14) == 0:
				paved = "Floor_Brick"
			Kit.part(streets, paved, Vector3(x, 0.035, z), float(posmod(x + z, 4)) * PI * 0.5)
	for road_z in [-44, -76, -90, -108]:
		for x in range(-54, 55, 4):
			if not _near_avenue(x):
				Kit.part(streets, "Prop_ExteriorBorder_Straight1", Vector3(x, 0.045, road_z))
	for x in [-34, 34]:
		for z in [-39, -23, -3, 17, -82, -100]:
			_lantern(streets, Vector3(x + 2.12, 2.45, z), true)

func _historic_paving(x: int, z: int) -> bool:
	return (absi(x) <= 2 and z >= -38 and z <= 28) or (
		absi(x) <= 8 and z >= -16 and z <= 6) or (
		absi(x) <= 6 and z in [-36, -34, -22, -20, 12, 14, 16, 18])

func _near_avenue(x: int) -> bool:
	for avenue in AVENUES:
		if absi(x - avenue) <= (2 if avenue in [0, -34, 34] else 0):
			return true
	return false

func _near_crossing(z: int) -> bool:
	for street in CROSS_STREETS:
		if absi(z - street) <= (2 if street in [-32, -74, -112] else 0):
			return true
	return false

func _build_districts() -> void:
	var plans := [Kit.COTTAGE, Kit.INN, Kit.WORKSHOP, Kit.WAREHOUSE]
	var west_names := ["", "面包坊", "工匠会馆", "西岸仓库"]
	var east_names := ["", "种子栈", "园丁会馆", "东岸仓库"]
	for row in 4:
		var z: float = [13.2, -4.1, -23.0, -40.0][row]
		for side in [-1, 1]:
			var inner_plan: Dictionary = plans[(row + (0 if side < 0 else 1)) % plans.size()]
			var outer_plan: Dictionary = plans[(row + (2 if side < 0 else 3)) % plans.size()]
			var name: String = west_names[row] if side < 0 else east_names[row]
			_house(Vector3(side * 25.8, 0, z), -side * PI * 0.49, 0.96 + row * 0.036, inner_plan, name)
			_house(Vector3(side * 43.3, 0, z - 1.1), -side * PI * 0.5, 1.03 + (row % 2) * 0.04, outer_plan)
	for row in 3:
		var z: float = [-81.8, -100.3, -115.0][row]
		for side in [-1, 1]:
			for lane in 3:
				var x: float = [10.7, 26.0, 43.3][lane]
				var plan: Dictionary = plans[(row * 3 + lane + (1 if side > 0 else 0)) % plans.size()]
				if lane == 0 and row == 2:
					plan = Kit.COTTAGE
				var title := ""
				if row == 0 and lane == 0:
					title = "河畔旅店" if side < 0 else "阅览馆"
				if row == 1 and lane == 1:
					title = "陶器工坊" if side < 0 else "织布工坊"
				_house(Vector3(side * x, 0, z + side * 0.55), -side * PI * (0.42 if lane == 0 else 0.5),
					0.94 + 0.055 * ((lane + row) % 3), plan, title)
	for side in [-1, 1]:
		_house(Vector3(side * 10.2, 0, -49.2), -side * 0.25, 0.80, Kit.WAREHOUSE, "河运货栈")
		_house(Vector3(side * 56.3, 0, -100.1), 0.16 * side, 0.90, Kit.WORKSHOP)
		_house(Vector3(side * 13.5, 0, -68.8), PI + side * 0.12, 0.95, Kit.INN)
	_house(Vector3(0, 0, -116.6), 0.0, 1.20, Kit.HALL, "市政厅")
	var corner := Kit.group(self, Vector3(54.2, 0, -72.0), 0)
	Kit.part(corner, "Prop_Wagon", Vector3(0, 0, 0), -0.52)
	Kit.part(corner, "Prop_Crate", Vector3(-1.2, 0, 1.45), -0.53)

func _build_canal() -> void:
	water(Vector2(150, 10), Vector3(0, -2.68, CANAL_Z), true)
	var canal := Kit.group(self, Vector3(0, 0, CANAL_Z))
	var retaining := surface(Color("#7c8276"))
	var trim := surface(Color("#b1a78a"))
	for shore in [-1, 1]:
		# Split the retaining walls at the three bridge crossings.
		for section in [Vector2(-64, -37), Vector2(-31, -3), Vector2(3, 31), Vector2(37, 64)]:
			var length: float = section.y - section.x
			box(Vector3((section.x + section.y) * 0.5, -1.47, CANAL_Z + shore * 5.60), Vector3(length, 2.82, 0.53), retaining)
			box(Vector3((section.x + section.y) * 0.5, -0.04, CANAL_Z + shore * 5.60), Vector3(length, 0.22, 0.73), trim)
		for x in range(-58, 60, 2):
			if [_near_avenue(x), x in [-36, -32, -2, 2, 32, 36]].has(true):
				continue
			Kit.part(canal, "Prop_ExteriorBorder_Straight2", Vector3(x, 0.06, shore * 7.35), PI if shore < 0 else 0)
	for index in BRIDGES.size():
		var x: float = BRIDGES[index]
		_build_bridge(x, canal)
		var names := ["西市桥", "钟楼桥", "东园桥"]
		add_marker(canal, Vector3(x, 3.0, 7.7), names[index])

func _build_bridge(x: float, canal: Node3D) -> void:
	var crossing := Kit.group(canal, Vector3(x, 0, 0))
	var ballast := surface(Color("#827f6b"))
	box(Vector3(0, BRIDGE_DECK - 0.20, 0), Vector3(5.8, 0.45, 15.4), ballast, crossing)
	for z in [-6, -4, -2, 0, 2, 4, 6]:
		for lane in [-2, 0, 2]:
			var tile := "Floor_Brick" if lane == 0 else "Floor_UnevenBrick"
			Kit.part(crossing, tile, Vector3(lane, BRIDGE_DECK + 0.025, z))
		for side in [-1, 1]:
			Kit.part(crossing, "Prop_MetalFence_Simple", Vector3(side * 2.72, BRIDGE_DECK, z),
				PI * 0.5, Vector3(1.02, 0.33, 1))
	for z in [-5.1, 0.0, 5.1]:
		for side in [-1, 1]:
			box(Vector3(side * 2.1, -1.60, z), Vector3(0.84, 2.75, 0.88), ballast, crossing)
		if z != 0.0:
			for side in [-1, 1]:
				_lantern(crossing, Vector3(side * 2.68, 1.96, z), true)

func _build_city_landscape() -> void:
	_district_square(Vector3(-26, 0, -13.2), WEST_QUARTER[0], false)
	_district_square(Vector3(26, 0, -13.2), EAST_QUARTER[0], true)
	_district_square(Vector3(0, 0, -102.1), "市政广场", false)
	var garden := Kit.group(self, Vector3(12.3, 0, -49))
	add_marker(garden, Vector3(2.2, 3.2, 0), EAST_QUARTER[2])
	for index in 4:
		var along := -3.0 + 1.85 * index
		Kit.part(garden, "Prop_WoodenFence_Single", Vector3(along, 0, 2.65), 0, Vector3.ONE * 0.77)
		Kit.part(garden, "Prop_WoodenFence_Extension1", Vector3(along, 0, -2.65), 0, Vector3.ONE * 0.77)
		for side in [-1, 1]:
			plant(FLOWER, garden.position + Vector3(along, 0, side * 1.40), 1.66, index * 0.38)
	for side in [-1, 1]:
		for z in [-85, -96, -105, -18, 2, 17]:
			var x: float = side * (54.4 if z > -70 else 22.1)
			plant(ROUND_PINE, Vector3(x, 0, z), 3.66 + sin(x + z) * 0.81, z * 0.64)

func _district_square(at: Vector3, title: String, planted: bool) -> void:
	var square := Kit.group(self, at)
	add_marker(square, Vector3(0, 3.0, 1.9), title)
	var edging := surface(Color("#a39b83"))
	var fill := surface(Color("#789064")) if planted else surface(Color("#7ab4b0"), 0.12)
	# Keep the fountain on a side of the paved approach so pedestrians can pass it.
	column(Vector3(0, 0.18, 0), 1.88, 1.97, 0.36, edging, 16, square)
	column(Vector3(0, 0.35, 0), 1.65, 1.70, 0.08, fill, 18, square)
	if planted:
		for x in [-0.8, -0.4, 0.0, 0.4, 0.8]:
			plant(FLOWER, at + Vector3(x, 0, cos(2.4 * x) * 0.65), 2.25, x)
	else:
		column(Vector3(0, 0.64, 0), 0.23, 0.34, 0.71, edging, 10, square)
		column(Vector3(0, 1.05, 0), 0.52, 0.39, 0.19, edging, 14, square)
		stone(Vector3(0, 1.28, 0), Vector3(0.27, 0.50, 0.27), fill, square)
	buildings.append({"at": at, "turn": 0.0, "half_size": Vector2(1.75, 1.75)})
	var wood := surface(Color("#815e43"))
	for side in [-1, 1]:
		box(Vector3(side * 3.1, 0.50, 2.1), Vector3(1.8, 0.14, 0.48), wood, square)
		for leg in [-0.63, 0.63]:
			box(Vector3(side * 3.1 + leg, 0.25, 2.1), Vector3(0.15, 0.46, 0.35), edging, square)

func toggle_overview() -> bool:
	overview = not overview
	return true

func _physics_process(delta: float) -> void:
	if overview:
		if animations.current_animation != &"Idle":
			animations.play(&"Idle", 0.12)
		_update_camera(minf(1.0, delta * 6.0))
		return
	super._physics_process(delta)

func _update_camera(weight: float) -> void:
	if not overview:
		camera.fov = lerpf(camera.fov, 65.0, weight)
		super._update_camera(weight)
		return
	camera.fov = lerpf(camera.fov, 49.0, weight)
	camera.position = camera.position.lerp(Vector3(87, 116, 72), weight)
	camera.look_at(Vector3(1.5, 0, -48))
