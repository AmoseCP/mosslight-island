extends "res://game/exploration.gd"

const BAY_WATER := preload("res://game/coastal_water.gdshader")
const ROCK := preload("res://demo/assets/models/RockA.glb")
const PINE := preload("res://game/assets/nature/tree_pineTallA_detailed.glb")
const GRASS := preload("res://game/assets/nature/grass_large.glb")
const FLOWER := preload("res://game/assets/nature/flower_yellowA.glb")

func build_sky(top: Color, horizon: Color, fog: float, light: Color) -> void:
	var sky_paint := ProceduralSkyMaterial.new()
	sky_paint.sky_top_color = top
	sky_paint.sky_horizon_color = horizon
	sky_paint.ground_horizon_color = horizon
	sky_paint.ground_bottom_color = top.darkened(0.3)
	sky_paint.sun_angle_max = 38
	var sky := Sky.new()
	sky.sky_material = sky_paint
	var weather := Environment.new()
	weather.background_mode = Environment.BG_SKY
	weather.sky = sky
	weather.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	weather.ambient_light_color = Color("#e7eef0")
	weather.ambient_light_energy = 0.49
	weather.fog_enabled = true
	weather.fog_light_color = horizon
	weather.fog_density = fog
	weather.fog_sky_affect = 0.0
	var air := WorldEnvironment.new()
	air.environment = weather
	add_child(air)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-39, -37, 0)
	sun.light_color = light
	sun.light_energy = 1.01
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 122
	add_child(sun)

func surface(tint: Color, glow: float = 0.0, use_vertex_color: bool = false) -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = tint
	skin.roughness = 0.9
	skin.vertex_color_use_as_albedo = use_vertex_color
	skin.vertex_color_is_srgb = use_vertex_color
	if glow > 0.0:
		skin.emission_enabled = true
		skin.emission = tint
		skin.emission_energy_multiplier = glow
	return skin

func piece(mesh: Mesh, at: Vector3, skin: Material, parent: Node = null) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.position = at
	model.material_override = skin
	(self if parent == null else parent).add_child(model)
	return model

func box(at: Vector3, dimensions: Vector3, skin: Material, parent: Node = null) -> MeshInstance3D:
	var form := BoxMesh.new()
	form.size = dimensions
	return piece(form, at, skin, parent)

func column(at: Vector3, top: float, bottom: float, height: float, skin: Material, sides: int = 12, parent: Node = null) -> MeshInstance3D:
	var form := CylinderMesh.new()
	form.top_radius = top
	form.bottom_radius = bottom
	form.height = height
	form.radial_segments = sides
	return piece(form, at, skin, parent)

func stone(at: Vector3, size: Vector3, skin: Material, parent: Node = null) -> MeshInstance3D:
	var form := SphereMesh.new()
	form.radius = 0.5
	form.height = 1.0
	form.rings = 4
	form.radial_segments = 9
	var node := piece(form, at, skin, parent)
	node.scale = size
	return node

func plant(scene: PackedScene, point: Vector3, size: float, angle: float) -> void:
	var model := scene.instantiate() as Node3D
	model.position = Vector3(point.x, ground_height(point), point.z)
	model.scale = Vector3.ONE * size
	model.rotation.y = angle
	add_child(model)

func water(dimensions: Vector2, at: Vector3, river: bool = false) -> void:
	var form := PlaneMesh.new()
	form.size = dimensions
	var liquid := ShaderMaterial.new()
	liquid.shader = BAY_WATER
	liquid.set_shader_parameter("river", river)
	piece(form, at, liquid).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func triangle(builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	for p in [a, b, c]:
		builder.set_color(tint)
		builder.add_vertex(p)

func path_stones(route: Array, tint: Color, spacing: float) -> void:
	var flag := CylinderMesh.new()
	flag.top_radius = 0.29
	flag.bottom_radius = 0.38
	flag.height = 0.105
	flag.radial_segments = 7
	var skin := surface(tint)
	for leg in range(1, route.size()):
		var from: Vector3 = route[leg - 1]
		var to: Vector3 = route[leg]
		var count := ceili(from.distance_to(to) / spacing)
		for step in range(1, count):
			var point := from.lerp(to, step / float(count))
			point.x += 0.29 * sin(step * 2.7)
			point.y = walk_height(point) + 0.04
			if is_finite(point.y):
				piece(flag, point, skin)
