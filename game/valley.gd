extends "res://game/exploration.gd"

const Kit = preload("res://game/village_kit.gd")
const PINE := preload("res://game/assets/nature/tree_pineTallA_detailed.glb")
const FLOWER := preload("res://game/assets/nature/flower_purpleA.glb")
const CRYSTAL := preload("res://demo/assets/models/CrystalC.tscn")
const CAMPSITE := Vector3(215, 0, -1812)
const CLEARINGS := [
	Vector3(193, 0, -1808),
	Vector3(202, 0, -1787),
	Vector3(244, 0, -1781)
]
const CLEARING_NAMES := ["崖边水晶", "山坡水晶", "高地水晶"]

@onready var terrain: Terrain3D = $Terrain3D

func prepare() -> void:
	for path in ["UI", "Player", "Terrain3DParticles"]:
		get_node(path).free()
	var mountain := get_node("Terrain3D") as Terrain3D
	mountain.tessellation_level = 0
	# Height queries keep the walking route on the existing Terrain3D heightmap.
	mountain.collision_mode = 0

func ground_height(point: Vector3) -> float:
	return terrain.data.get_height(point)

func _ready() -> void:
	setup_walker(CAMPSITE, 1.75, Rect2(173, -1854, 94, 100), 6700)
	terrain.clipmap_target = walker
	for index in CLEARINGS.size():
		var group := add_find(CLEARINGS[index], CLEARING_NAMES[index])
		var crystal := CRYSTAL.instantiate() as Node3D
		group.add_child(crystal)
		crystal.scale = Vector3.ONE * 0.34
		crystal.position.y = 0.67
	_landscape_trail()
	var cabin := Vector3(205, 0, -1823.6)
	cabin.y = ground_height(cabin)
	var waystation := Kit.building(self, cabin, 0.38, 0.76, Kit.COTTAGE)
	add_marker(waystation, Vector3(0, 7.1, 0.6), "高地驿站")
	var world_environment := $Environment/WorldEnvironment as WorldEnvironment
	var air := world_environment.environment.duplicate() as Environment
	air.fog_enabled = true
	air.fog_light_color = Color("#b1cbd2")
	air.fog_density = 0.00010
	world_environment.environment = air
	_update_camera(1.0)

func _landscape_trail() -> void:
	var route := [CAMPSITE, CLEARINGS[0], Vector3(195, 0, -1799), CLEARINGS[1],
		Vector3(216, 0, -1785), Vector3(230, 0, -1782), CLEARINGS[2]]
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = Color("#babb9b")
	stone_material.roughness = 0.95
	var stepping_stone := CylinderMesh.new()
	stepping_stone.top_radius = 0.28
	stepping_stone.bottom_radius = 0.42
	stepping_stone.height = 0.14
	stepping_stone.radial_segments = 6
	stepping_stone.material = stone_material
	var random := RandomNumberGenerator.new()
	random.seed = 98
	for leg in range(1, route.size()):
		var from: Vector3 = route[leg - 1]
		var to: Vector3 = route[leg]
		var count := ceili(from.distance_to(to) / 2.0)
		for step in range(1, count):
			var point := from.lerp(to, float(step) / count)
			point.x += random.randf_range(-0.32, 0.32)
			point.z += random.randf_range(-0.30, 0.30)
			var marker := MeshInstance3D.new()
			marker.mesh = stepping_stone
			point.y = terrain.data.get_height(point)
			marker.position = point
			marker.rotation.y = random.randf_range(0, TAU)
			add_child(marker)
	for point in [Vector3(207, 0, -1820), Vector3(198, 0, -1816), Vector3(189, 0, -1805),
		Vector3(200, 0, -1802), Vector3(205, 0, -1778), Vector3(218, 0, -1792),
		Vector3(219, 0, -1777), Vector3(231, 0, -1774), Vector3(246, 0, -1792), Vector3(251, 0, -1776)]:
		_place_asset(PINE, point, random.randf_range(2.9, 5.3), random.randf_range(0, TAU))
		for index in 3:
			var offset := Vector3(random.randf_range(-3.0, 3.0), 0, random.randf_range(-3.0, 3.0))
			_place_asset(FLOWER, point + offset, random.randf_range(1.55, 2.75), float(index))

func _place_asset(scene: PackedScene, point: Vector3, size: float, angle: float) -> void:
	var model := scene.instantiate() as Node3D
	model.position = point
	model.position.y = terrain.data.get_height(point)
	model.scale = Vector3.ONE * size
	model.rotation.y = angle
	add_child(model)
