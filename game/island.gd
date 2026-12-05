extends Node3D

signal selected(kind: String, index: int)

const State = preload("res://game/garden_state.gd")
const Kit = preload("res://game/village_kit.gd")
const FONT = preload("res://game/assets/fonts/NotoSansSC.ttf")
const PINE = preload("res://game/assets/nature/tree_pineTallA_detailed.glb")
const ROUND_PINE = preload("res://game/assets/nature/tree_pineRoundA.glb")
const GRASS = preload("res://game/assets/nature/grass_large.glb")
const BUSH = preload("res://game/assets/nature/plant_bush.glb")
const MUSHROOM = preload("res://game/assets/nature/mushroom_redGroup.glb")
const GOLD_FLOWER = preload("res://game/assets/nature/flower_yellowA.glb")
const MOON_FLOWER = preload("res://game/assets/nature/flower_purpleA.glb")
const KEEPER = preload("res://game/assets/keeper/island_keeper.glb")
const ROCK_A = preload("res://demo/assets/models/RockA.tscn")
const ROCK_B = preload("res://demo/assets/models/RockB.tscn")
const ROCK_C = preload("res://demo/assets/models/RockC.tscn")
const CRYSTAL = preload("res://demo/assets/models/CrystalC.tscn")
const PLOT_ORIGIN := Vector3(2.55, 0.1, 1.05)
const PET_HOME := Vector3(-1.55, 0.08, 0.65)
const SPRING := Vector3(-5.75, 0.1, -1.35)
const LODGE := Vector3(1.55, 0.08, -3.50)
const PLANT_COLORS := [Color("#f08c66"), Color("#f5be65"), Color("#ab9af4")]

var camera: Camera3D
var sun: DirectionalLight3D
var atmosphere: Environment
var water_material: ShaderMaterial
var pet: Node3D
var pet_body: Node3D
var pet_eyes: Array[MeshInstance3D] = []
var pet_growth: Array[Node3D] = []
var keeper: Node3D
var keeper_animation: AnimationPlayer
var keeper_target := Vector3(-3.20, 0.08, 1.72)
var keeper_gesture := &""
var plots: Array[Node3D] = []
var plot_visuals: Array[Node3D] = []
var plot_grounds: Array[MeshInstance3D] = []
var motes: Array[Node3D] = []
var rng := RandomNumberGenerator.new()
var yaw := 0.0
var zoom := 15.6
var clock := 0.0
var pet_reaction := 0.0
var phase := 0.0
var desired_phase := 0.0
var drag_active := false
var pet_color: StandardMaterial3D
var pet_leaf: StandardMaterial3D
var spring_gems: Array[Node3D] = []

func _ready() -> void:
	rng.seed = 11258
	_build_light()
	_build_island()
	_build_spring()
	_build_lodge()
	_build_plots()
	_build_details()
	_build_pet()
	_build_keeper()
	for index in 28:
		var orb := _sphere(self, Vector3(rng.randf_range(-9, 9), rng.randf_range(0.4, 2.8), rng.randf_range(-6, 6)),
			Vector3.ONE * rng.randf_range(0.025, 0.063), _material(Color("#ffe6a0"), 0.84), 8, 4)
		orb.set_meta("origin", orb.position)
		motes.append(orb)
	_update_camera()

func _build_light() -> void:
	atmosphere = Environment.new()
	atmosphere.background_mode = Environment.BG_COLOR
	atmosphere.background_color = Color("#75adad")
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color("#d6eaf0")
	atmosphere.ambient_light_energy = 0.43
	atmosphere.fog_enabled = true
	atmosphere.fog_light_color = Color("#94c0b3")
	atmosphere.fog_density = 0.014
	var environment := WorldEnvironment.new()
	environment.name = "WorldEnvironment"
	environment.environment = atmosphere
	add_child(environment)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -31, 0)
	sun.light_color = Color("#fff0cb")
	sun.light_energy = 0.99
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 46.0
	add_child(sun)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	camera.far = 110.0
	add_child(camera)

func _build_island() -> void:
	var lake := PlaneMesh.new()
	lake.size = Vector2(190, 190)
	water_material = ShaderMaterial.new()
	water_material.shader = preload("res://game/water.gdshader")
	_mesh(self, lake, Vector3(0, -0.38, 0), water_material).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ground_material := ShaderMaterial.new()
	ground_material.shader = preload("res://game/ground.gdshader")
	ground_material.set_shader_parameter("soil", preload("res://demo/assets/textures/ground037_alb_ht.png"))
	var grass_colors := [Color("#567f46"), Color("#577f46"), Color("#597f47"), Color("#577f48")]
	_mesh(self, _island_mesh(grass_colors, false), Vector3.ZERO, ground_material)
	var shore_colors := [Color("#8a7d55"), Color("#8b8055"), Color("#887d57"), Color("#8a8058")]
	_mesh(self, _island_mesh(shore_colors, true), Vector3.ZERO, ground_material)

	var stepping := _material(Color("#bcb58a"))
	var path := [Vector2(-4.8, -1.25), Vector2(-3.9, -0.65), Vector2(-2.8, -0.43),
		Vector2(-1.7, -0.68), Vector2(-0.65, -0.9), Vector2(0.46, -1.0), Vector2(1.28, -1.53),
		Vector2(1.58, -2.22), Vector2(1.68, -2.86), Vector2(1.22, -0.53), Vector2(1.18, 0.4),
		Vector2(1.1, 1.34), Vector2(1.06, 2.35), Vector2(1.28, 3.25)]
	for p: Vector2 in path:
		var flagstone := _cylinder(self, Vector3(p.x, 0.065, p.y), 0.36, 0.41, 0.11, stepping, 6)
		flagstone.scale.z = 0.76
		flagstone.rotation.y = rng.randf_range(0, TAU)

	for position_and_scale in [Vector3(-7.8, 1.65, -2.7), Vector3(-6.75, 2.2, -4.35),
		Vector3(-4.45, 2.25, -4.8), Vector3(-3.3, 1.55, -3.94), Vector3(-0.85, 2.4, -5.48),
		Vector3(3.85, 2.42, -4.62), Vector3(5.33, 1.72, -3.8), Vector3(6.81, 2.0, -2.5),
		Vector3(7.84, 1.40, -0.55), Vector3(-7.3, 1.15, 2.35), Vector3(6.85, 1.2, 2.9)]:
		var point: Vector3 = position_and_scale
		var tree := PINE if rng.randf() > 0.42 else ROUND_PINE
		_asset(self, tree, Vector3(point.x, 0.025, point.z), point.y, rng.randf_range(0, TAU))

	for index in 84:
		var angle := rng.randf_range(0, TAU)
		var radius := sqrt(rng.randf_range(0.53, 0.91))
		var p := Vector3(cos(angle) * 9.3 * radius, 0.04, sin(angle) * 5.8 * radius)
		var asset: PackedScene = [GRASS, BUSH, MUSHROOM, GOLD_FLOWER, MOON_FLOWER][index % 5]
		_asset(self, asset, p, rng.randf_range(0.55, 1.65), rng.randf_range(0, TAU))

	var boulders := [ROCK_A, ROCK_B, ROCK_C]
	for p in [Vector3(-8.6, -0.23, 0.85), Vector3(-6.95, -0.02, -3.5), Vector3(-6.3, -0.15, 3.75),
		Vector3(-2.8, -0.24, 5.22), Vector3(4.96, -0.28, 4.85), Vector3(8.0, -0.22, 1.65),
		Vector3(7.55, -0.26, -2.9), Vector3(0.96, -0.30, -5.68)]:
		_asset(self, boulders[rng.randi_range(0, boulders.size() - 1)], p, rng.randf_range(0.13, 0.23), rng.randf_range(0, TAU))

	for index in 16:
		var angle := float(index) * TAU / 13.0 + rng.randf_range(-0.1, 0.1)
		var distance := rng.randf_range(13, 31)
		var position_on_lake := Vector3(cos(angle) * distance, -0.38, sin(angle) * distance)
		var shoal := _cylinder(self, position_on_lake, rng.randf_range(1.0, 3.2), 3.2, 0.22, _material(Color("#527e6a")), 9)
		shoal.scale.z = 0.74
		for tree_index in 3:
			_asset(self, ROUND_PINE, position_on_lake + Vector3((tree_index - 1) * 0.86, 0.11, rng.randf_range(-0.5, 0.5)),
				rng.randf_range(0.85, 1.65), rng.randf_range(0, TAU))

func _island_mesh(colors: Array, shore: bool) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [0.0, 0.32, 0.62, 0.83, 0.945] if not shore else [0.945, 1.02, 1.055]
	var heights := [0.025, 0.041, 0.049, 0.036, 0.020] if not shore else [0.020, -0.13, -0.61]
	const SEGMENTS := 64
	for ring in range(1, rings.size()):
		for segment in SEGMENTS:
			var theta := TAU * segment / SEGMENTS
			var next := TAU * (segment + 1) / SEGMENTS
			var a := _ring_point(rings[ring - 1], theta, heights[ring - 1])
			var b := _ring_point(rings[ring - 1], next, heights[ring - 1])
			var c := _ring_point(rings[ring], theta, heights[ring])
			var d := _ring_point(rings[ring], next, heights[ring])
			var color: Color = colors[rng.randi_range(0, colors.size() - 1)]
			if a != b:
				_triangle(surface, a, c, b, color)
			_triangle(surface, b, c, d, color)
	surface.generate_normals()
	return surface.commit()

func _ring_point(radius: float, angle: float, height: float) -> Vector3:
	var warp := 1.0 + 0.047 * sin(3.0 * angle + 0.6) + 0.027 * cos(7.0 * angle)
	return Vector3(cos(angle) * 9.65 * radius * warp, height, sin(angle) * 6.45 * radius * warp)

func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	for vertex in [a, b, c]:
		surface.set_color(color)
		surface.add_vertex(vertex)

func _build_spring() -> void:
	var root := _node(self, SPRING)
	var stone := _material(Color("#7a9280"))
	var water := _material(Color("#58c5b3"), 0.38)
	_cylinder(root, Vector3(0, 0.05, 0), 1.52, 1.62, 0.16, stone, 20)
	_cylinder(root, Vector3(0, 0.14, 0), 1.27, 1.27, 0.06, water, 24)
	for index in 15:
		var a := index * TAU / 15.0
		var rock := _sphere(root, Vector3(cos(a) * 1.42, 0.17, sin(a) * 1.42),
			Vector3(0.29, rng.randf_range(0.17, 0.33), 0.21), stone, 6, 3)
		rock.rotation.y = -a
	_asset(root, CRYSTAL, Vector3(-0.49, 0.15, -0.58), 0.14, 0.42)
	var crystal_material := _material(Color("#a8ffe4"), 0.72)
	for index in State.MAX_FORAGE:
		var gem := _sphere(root, Vector3((index - 1) * 0.46 + 0.2, 0.42, 0.33), Vector3(0.12, 0.20, 0.11), crystal_material, 4, 3)
		gem.set_meta("base_height", gem.position.y)
		spring_gems.append(gem)
	_marker(root, "星泉", Vector3(0, 1.57, 0))
	_hotspot(root, "spring", 0, Vector3(0, 0.55, 0), Vector3(2.82, 1.15, 2.75))

func _build_lodge() -> void:
	var lodge := Kit.building(self, LODGE, -0.11, 0.54, Kit.COTTAGE)
	Kit.part(lodge, "Prop_Crate", Vector3(2.18, 0.02, 1.58), -0.18, Vector3.ONE * 0.63)
	_marker(self, "小屋", LODGE + Vector3(0, 4.17, 0.65))
	_hotspot(lodge, "rest", 0, Vector3(0, 3.35, 0.1), Vector3(4.7, 6.7, 4.6))

func _build_plots() -> void:
	for index in State.PLOT_COUNT:
		var root := _node(self, PLOT_ORIGIN + Vector3(float(index % 3) * 1.53, 0, floorf(index / 3.0) * 1.49))
		plots.append(root)
		var frame := _material(Color("#826344"))
		_box(root, Vector3(0, 0.055, 0), Vector3(1.30, 0.20, 1.19), frame)
		for x in [-0.64, 0.64]:
			for z in [-0.59, 0.59]:
				_box(root, Vector3(x, 0.12, z), Vector3(0.12, 0.27, 0.12), _material(Color("#c49d61")))
		plot_grounds.append(_box(root, Vector3(0, 0.15, 0), Vector3(1.14, 0.06, 1.02), _material(Color("#6d5341"))))
		plot_visuals.append(_node(root, Vector3(0, 0.20, 0)))
		_hotspot(root, "plot", index, Vector3(0, 0.33, 0), Vector3(1.35, 0.70, 1.27))

func update_plots(state: State, active: int) -> void:
	for index in plots.size():
		var plot := state.plots[index]
		var ground := plot_grounds[index].material_override as StandardMaterial3D
		ground.albedo_color = Color("#4a443b") if plot.watered else Color("#7b5e45")
		if index == active:
			ground.albedo_color = ground.albedo_color.lightened(0.23)
		var visual := plot_visuals[index]
		for child in visual.get_children():
			visual.remove_child(child)
			child.queue_free()
		if plot.crop < 0:
			for x in [-0.33, 0.0, 0.33]:
				_box(visual, Vector3(x, 0.0, 0), Vector3(0.055, 0.04, 0.82), _material(Color("#5a4535")))
			continue
		if state.is_ripe(index):
			var color: Color = PLANT_COLORS[plot.crop]
			if plot.crop == 0:
				for x in [-0.31, 0.04, 0.32]:
					_sphere(visual, Vector3(x, 0.26, 0.0), Vector3(0.32, 0.43, 0.33), _material(Color("#739653")), 7, 4)
					for z in [-0.13, 0.13]:
						_sphere(visual, Vector3(x + 0.02, 0.33, z), Vector3.ONE * 0.14, _material(color), 7, 4)
			else:
				var flower := GOLD_FLOWER if plot.crop == 1 else MOON_FLOWER
				for x in [-0.31, 0.0, 0.31]:
					_asset(visual, flower, Vector3(x, 0, x * x), 1.7 + (0.25 if x == 0 else 0.0), x)
			_sphere(visual, Vector3(0, 0.79, 0), Vector3.ONE * 0.086, _material(Color("#ffe29f"), 0.98), 5, 3)
		else:
			for x in [-0.29, 0.0, 0.29]:
				_asset(visual, GRASS, Vector3(x, 0, 0), 0.42 + 0.23 * plot.growth, x * 3.0)

func _build_details() -> void:
	var timber := _material(Color("#806449"))
	var wood := _material(Color("#af8e62"))
	var honey := _material(Color("#f8bf64"), 0.30)
	var metal := _material(Color("#414f3b"))
	# A small dock and fence give the shoreline and garden distinct landmarks.
	var dock := _node(self, Vector3(-3.55, -0.04, 4.58))
	dock.rotation.y = -0.22
	for index in 8:
		_box(dock, Vector3(0, 0.08, 0.25 + index * 0.25), Vector3(1.35, 0.12, 0.22), wood)
	for x in [-0.55, 0.55]:
		for z in [0.27, 1.18, 2.0]:
			_cylinder(dock, Vector3(x, -0.06, z), 0.075, 0.095, 0.82, timber, 7)
	_marker(dock, "航线码头", Vector3(0, 0.92, 1.37))
	_hotspot(dock, "travel", 0, Vector3(0, 0.49, 1.24), Vector3(1.6, 1.1, 2.34))
	var fence := _node(self, Vector3(2.04, 0.05, -0.07))
	for index in 5:
		var name: String = ["Prop_WoodenFence_Single", "Prop_WoodenFence_Extension1",
			"Prop_WoodenFence_Extension2", "Prop_WoodenFence_Extension1", "Prop_WoodenFence_Single"][index]
		Kit.part(fence, name, Vector3(index * 0.98, 0, 0), 0, Vector3.ONE * 0.49)
	Kit.part(dock, "Floor_WoodLight_OverhangCorner", Vector3(0.02, 0.15, 0.45), 0, Vector3(0.62, 1, 0.49))
	Kit.part(dock, "Prop_Crate", Vector3(-0.43, 0.16, 0.40), 0.07, Vector3.ONE * 0.35)
	for p in [Vector3(-2.39, 0.05, -1.62), Vector3(1.27, 0.05, 3.83), Vector3(2.99, 0.05, -2.63)]:
		var lantern := _node(self, p)
		_cylinder(lantern, Vector3(0, 0.40, 0), 0.042, 0.065, 0.80, timber, 7)
		_cylinder(lantern, Vector3(0, 0.77, 0), 0.16, 0.12, 0.08, metal, 6)
		_cylinder(lantern, Vector3(0, 0.91, 0), 0.11, 0.11, 0.24, honey, 6)
		_cylinder(lantern, Vector3(0, 1.07, 0), 0.04, 0.18, 0.15, metal, 6)
		var glow := OmniLight3D.new()
		glow.position.y = 1.0
		glow.light_color = Color("#ffcc81")
		glow.light_energy = 0.36
		glow.omni_range = 1.67
		lantern.add_child(glow)
	for p in [Vector3(-3.6, 0.04, -2.35), Vector3(-3.22, 0.04, -2.62), Vector3(-2.94, 0.04, -2.48),
		Vector3(4.7, 0.04, -0.45), Vector3(5.12, 0.04, -0.62), Vector3(5.65, 0.04, -0.63),
		Vector3(-3.55, 0.04, 3.57), Vector3(-3.25, 0.04, 3.92)]:
		_asset(self, GOLD_FLOWER if rng.randf() > 0.5 else MOON_FLOWER, p, rng.randf_range(0.91, 1.55), rng.randf_range(0, TAU))

func _build_pet() -> void:
	pet = _node(self, PET_HOME)
	pet_body = _node(pet, Vector3.ZERO)
	pet_color = _material(Color("#8ed1a1"))
	pet_leaf = _material(Color("#4f9b6c"))
	var cream := _material(Color("#e4edb5"))
	var eye := _material(Color("#233f3a"))
	var shine := _material(Color("#efffe2"), 0.45)
	var pink := _material(Color("#f7a681"))
	_sphere(pet_body, Vector3(0, 0.64, 0), Vector3(1.47, 1.27, 1.26), pet_color, 28, 15)
	_sphere(pet_body, Vector3(0, 0.54, 0.50), Vector3(0.79, 0.65, 0.31), cream, 20, 12)
	for side in [-1, 1]:
		var ear := _sphere(pet_body, Vector3(side * 0.48, 1.25, 0.04), Vector3(0.34, 0.82, 0.28), pet_color, 20, 12)
		ear.rotation.z = side * -0.40
		var inside := _sphere(pet_body, Vector3(side * 0.50, 1.32, 0.155), Vector3(0.16, 0.55, 0.075), cream, 14, 8)
		inside.rotation.z = ear.rotation.z
		_sphere(pet_body, Vector3(side * 0.45, 0.16, 0.39), Vector3(0.38, 0.24, 0.47), pet_leaf, 16, 8)
		_sphere(pet_body, Vector3(side * 0.32, 0.59, 0.595), Vector3(0.17, 0.085, 0.045), pink, 14, 8)
		var pupil := _sphere(pet_body, Vector3(side * 0.235, 0.765, 0.589), Vector3(0.145, 0.193, 0.077), eye, 16, 10)
		pet_eyes.append(pupil)
		_sphere(pupil, Vector3(-0.16, 0.20, 0.43), Vector3(0.27, 0.22, 0.49), shine, 9, 6)
	_sphere(pet_body, Vector3(0, 0.671, 0.674), Vector3(0.083, 0.069, 0.041), eye, 12, 6)
	var sprout := _node(pet_body, Vector3(0, 1.19, 0.01))
	_cylinder(sprout, Vector3(0, 0.18, 0), 0.032, 0.044, 0.36, pet_leaf, 8)
	for side in [-1, 1]:
		var leaf := _sphere(sprout, Vector3(side * 0.13, 0.35 + side * 0.044, 0), Vector3(0.32, 0.14, 0.18), pet_leaf, 14, 8)
		leaf.rotation.z = side * 0.40
	var bloom := _node(sprout, Vector3(0, 0.46, 0))
	var petals := _material(Color("#f7c86d"), 0.25)
	for index in 5:
		var angle := index * TAU / 5.0
		_sphere(bloom, Vector3(cos(angle) * 0.13, 0, sin(angle) * 0.13), Vector3.ONE * 0.16, petals, 10, 7)
	_sphere(bloom, Vector3(0, 0.045, 0), Vector3.ONE * 0.16, cream, 10, 7)
	pet_growth.append(bloom)
	var crown := _node(pet_body, Vector3(0, 1.78, 0))
	for index in 5:
		var angle := TAU * index / 5.0
		_sphere(crown, Vector3(cos(angle) * 0.38, sin(angle * 2) * 0.08, sin(angle) * 0.38),
			Vector3(0.07, 0.19, 0.085), _material(Color("#ffe3a0"), 0.8), 4, 4)
	pet_growth.append(crown)
	_marker(pet, "苔灵", Vector3(0, 2.22, 0.03))
	_hotspot(pet, "pet", 0, Vector3(0, 0.9, 0), Vector3(1.80, 1.8, 1.43))
	set_level(1)

func _build_keeper() -> void:
	keeper = _asset(self, KEEPER, keeper_target, 0.91, 0.28)
	var players := keeper.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		keeper_animation = players[0] as AnimationPlayer
		for clip in [&"Idle", &"Walk"]:
			if keeper_animation.has_animation(clip):
				keeper_animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		if keeper_animation.has_animation(&"Dance"):
			keeper_animation.get_animation(&"Dance").loop_mode = Animation.LOOP_NONE
		keeper_animation.animation_finished.connect(func(_name: StringName) -> void: _keeper_play(&"Idle"))
		_keeper_play(&"Idle")

func _keeper_play(clip: StringName) -> void:
	if keeper_animation and keeper_animation.has_animation(clip) and keeper_animation.current_animation != clip:
		keeper_animation.play(clip, 0.20)

func _process(delta: float) -> void:
	clock += delta
	phase = move_toward(phase, desired_phase, delta * 0.36)
	var light := Color("#fff0cb").lerp(Color("#ffc394"), phase)
	sun.light_color = light
	sun.light_energy = lerpf(0.99, 0.59, phase)
	sun.rotation_degrees.x = lerpf(-48, -25, phase)
	atmosphere.ambient_light_color = Color("#d6eaf0").lerp(Color("#a69acc"), phase)
	atmosphere.fog_light_color = Color("#94c0b3").lerp(Color("#9188aa"), phase)
	water_material.set_shader_parameter("dusk_tint", Color("#438c87").lerp(Color("#555f87"), phase))
	var hopping := 0.0
	if pet_reaction > 0.0:
		pet_reaction = maxf(0.0, pet_reaction - delta)
		hopping = absf(sin(pet_reaction * 8.5)) * pet_reaction * 0.32
	pet_body.position.y = sin(clock * 2.4) * 0.033 + hopping
	pet_body.rotation.y = lerp_angle(pet_body.rotation.y, yaw + sin(clock * 0.7) * 0.12, delta * 3.5)
	var blink := fmod(clock, 4.8)
	for eye in pet_eyes:
		eye.scale.y = 0.025 if blink > 4.66 else 0.193
	for index in motes.size():
		var orb := motes[index]
		var origin: Vector3 = orb.get_meta("origin")
		orb.position = origin + Vector3(sin(clock * 0.60 + index) * 0.34, cos(clock * 1.04 + index) * 0.22, sin(clock * 0.41 + index) * 0.25)
	for index in spring_gems.size():
		var gem := spring_gems[index]
		gem.position.y = float(gem.get_meta("base_height")) + sin(clock * 2.8 + index) * 0.07
		gem.rotation.y = clock * 0.73 + index
	var toward := keeper_target - keeper.position
	if toward.length() > 0.055:
		keeper.rotation.y = lerp_angle(keeper.rotation.y, atan2(toward.x, toward.z), delta * 8.0)
		keeper.position = keeper.position.move_toward(keeper_target, delta * 3.1)
		_keeper_play(&"Walk")
	elif keeper_gesture != &"":
		_keeper_play(keeper_gesture)
		keeper_gesture = &""
	elif keeper_animation and keeper_animation.current_animation == &"Walk":
		_keeper_play(&"Idle")

func set_level(level: int) -> void:
	pet_color.albedo_color = [Color("#8ed1a1"), Color("#82cbb4"), Color("#ab9fe0")][level - 1]
	pet_leaf.albedo_color = [Color("#4f9b6c"), Color("#488e82"), Color("#7770b5")][level - 1]
	pet_body.scale = Vector3.ONE * (1.0 + (level - 1) * 0.11)
	for index in pet_growth.size():
		pet_growth[index].visible = level > index + 1

func react(kind: String, index: int = 0, gesture: StringName = &"Interact") -> void:
	match kind:
		"pet":
			pet_reaction = 0.95
			keeper_target = PET_HOME + Vector3(-1.56, 0.0, 0.62)
		"plot":
			keeper_target = plots[index].position + Vector3(-0.64, -0.02, 0.65)
		"spring":
			keeper_target = SPRING + Vector3(1.47, -0.02, 1.04)
		"rest":
			keeper_target = LODGE + Vector3(0.05, 0.0, 1.31)
	keeper_gesture = gesture

func set_forage(amount: int) -> void:
	for index in spring_gems.size():
		spring_gems[index].visible = index >= amount

func _update_camera() -> void:
	var focus := Vector3(1.80, 0.50, 0.12)
	camera.position = focus + Vector3(sin(yaw) * 17.5, 12.6, cos(yaw) * 17.5)
	camera.look_at(focus)
	camera.size = zoom

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			drag_active = event.pressed
			return
		if not event.pressed:
			return
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				var target := _pick(event.position)
				if target:
					selected.emit(str(target.get_meta("kind")), int(target.get_meta("index")))
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				zoom = clampf(zoom + (-0.8 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8), 12.9, 20.0)
				_update_camera()
	elif event is InputEventMouseMotion:
		if drag_active and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			yaw = clampf(yaw - event.relative.x * 0.005, -0.88, 0.88)
			_update_camera()
		else:
			drag_active = false
			var target := _pick(event.position)
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if target else Input.CURSOR_ARROW)

func _pick(at: Vector2) -> Area3D:
	var origin := camera.project_ray_origin(at)
	var ray := PhysicsRayQueryParameters3D.create(origin, origin + camera.project_ray_normal(at) * 70, 4)
	ray.collide_with_bodies = false
	ray.collide_with_areas = true
	return get_world_3d().direct_space_state.intersect_ray(ray).get("collider") as Area3D

func _hotspot(parent: Node3D, kind: String, index: int, at: Vector3, size: Vector3) -> void:
	var target := Area3D.new()
	target.position = at
	target.collision_layer = 4
	target.collision_mask = 0
	target.monitoring = false
	target.set_meta("kind", kind)
	target.set_meta("index", index)
	parent.add_child(target)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	target.add_child(collision)

func _marker(parent: Node3D, title: String, at: Vector3) -> void:
	var label := Label3D.new()
	label.add_to_group("hud_marker")
	label.position = at
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var lettering := FontVariation.new()
	lettering.base_font = FONT
	lettering.variation_opentype = {2003265652: 650}
	label.font = lettering
	label.font_size = 56
	label.outline_size = 13
	label.modulate = Color("#fbf0c8")
	label.outline_modulate = Color("#30463d")
	label.pixel_size = 0.0067
	label.text = title
	parent.add_child(label)

func _node(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node

func _asset(parent: Node3D, scene: PackedScene, at: Vector3, size: float, angle: float = 0.0) -> Node3D:
	var node := scene.instantiate() as Node3D
	node.position = at
	node.scale = Vector3.ONE * size
	node.rotation.y = angle
	parent.add_child(node)
	return node

func _material(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.87
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	return material

func _mesh(parent: Node3D, shape: Mesh, at: Vector3, surface_material: Material) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = shape
	model.material_override = surface_material
	model.position = at
	parent.add_child(model)
	return model

func _sphere(parent: Node3D, at: Vector3, size: Vector3, surface_material: Material, sides: int, rings: int) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1.0
	shape.radial_segments = sides
	shape.rings = rings
	var model := _mesh(parent, shape, at, surface_material)
	model.scale = size
	return model

func _cylinder(parent: Node3D, at: Vector3, top: float, bottom: float, height: float, surface_material: Material, sides: int = 12) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = height
	shape.radial_segments = sides
	return _mesh(parent, shape, at, surface_material)

func _box(parent: Node3D, at: Vector3, size: Vector3, surface_material: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return _mesh(parent, shape, at, surface_material)

func set_active(active: bool) -> void:
	visible = active
	process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	$WorldEnvironment.environment = atmosphere if active else null
	if active:
		camera.make_current()
