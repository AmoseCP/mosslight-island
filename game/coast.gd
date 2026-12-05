extends "res://game/scenic_area.gd"

const Kit = preload("res://game/village_kit.gd")
const SHELL_SITES := [Vector3(6, 0, -5), Vector3(2.5, 0, -25), Vector3(5, 0, -48)]
const SHALE := Color("#657982")
var beacon: Node3D
var gulls: Array[Node3D] = []
var salt_time := 0.0
const WAREHOUSE_SITE := Vector3(-8.4, 0, -5.3)

func shore(z: float) -> float:
	return 8.0 + 3.7 * sin(z * 0.047) + 2.0 * cos(z * 0.105)

func ground_height(point: Vector3) -> float:
	var inland := shore(point.z) - point.x
	var slope := clampf(inland * 0.22, -4.0, 3.7)
	var dunes := smoothstep(5.0, 19.0, inland) * (0.8 + sin(point.z * 0.13 + point.x * 0.22) * 0.8)
	var upland := smoothstep(17.0, 80.0, inland) * (9.0 + 5.0 * sin(point.z * 0.08) + 3.0 * cos(point.x * 0.18))
	return slope + dunes + upland

func walk_height(point: Vector3) -> float:
	var height := ground_height(point)
	var relative := (point - WAREHOUSE_SITE).rotated(Vector3.UP, -0.87)
	if absf(relative.x) < 1.72 and absf(relative.z) < 2.51:
		return NAN
	return height if height > -0.34 else NAN

func _ready() -> void:
	build_sky(Color("#4187be"), Color("#a9dbe9"), 0.0021, Color("#fff0cf"))
	water(Vector2(1700, 1600), Vector3(122, 0.02, -80))
	_build_beach()
	_build_lighthouse()
	_build_supplies()
	_build_headlands()
	setup_walker(Vector3(-5, 0, 15), -0.44, Rect2(-34, -60, 48, 81), 1250)
	camera_pitch = 0.24
	_update_camera(1.0)
	path_stones([Vector3(-5, 0, 15), Vector3(-1, 0, 4), SHELL_SITES[0], Vector3(0.4, 0, -13),
		SHELL_SITES[1], Vector3(0.5, 0, -35), Vector3(1.7, 0, -42), SHELL_SITES[2]], Color("#7d8e87"), 3.2)
	for index in SHELL_SITES.size():
		_build_shell(add_find(SHELL_SITES[index], ["潮线贝壳", "灯塔贝壳", "远滩贝壳"][index]), index)

func _process(delta: float) -> void:
	salt_time += delta
	beacon.rotation.y = salt_time * 0.61
	for index in gulls.size():
		var t := salt_time * (0.30 + 0.039 * index) + index * 1.78
		var gull := gulls[index]
		gull.position = Vector3(25.0 + cos(t) * (21.0 + index), 9.5 + sin(t * 1.7) * 1.7 + index * 0.85, -24.0 + sin(t) * 32.0)
		gull.rotation.y = atan2(-sin(t) * 21.0, cos(t) * 32.0)
		gull.get_child(0).rotation.z = 0.22 + sin(salt_time * 6.2 + index) * 0.24
		gull.get_child(1).rotation.z = -gull.get_child(0).rotation.z

func _build_beach() -> void:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEP := 2.0
	for zi in range(-75, 46):
		for xi in range(-58, 11):
			var a := Vector3(xi * STEP, 0, zi * STEP)
			var b := a + Vector3(STEP, 0, 0)
			var c := a + Vector3(0, 0, STEP)
			var d := b + Vector3(0, 0, STEP)
			a.y = ground_height(a)
			b.y = ground_height(b)
			c.y = ground_height(c)
			d.y = ground_height(d)
			var dist := shore(a.z + 1.0) - a.x - 1.0
			var sand := Color("#ac977a").lerp(Color("#d9c198"), smoothstep(-2.0, 5.0, dist))
			var tint := sand.lerp(Color("#638854"), smoothstep(6.0, 17.0, dist + 1.8 * sin(a.z * 0.41)))
			tint = tint.lerp(Color("#4d7059"), smoothstep(30.0, 62.0, dist))
			tint = tint.lightened(0.026 * (0.5 + 0.5 * sin(a.x * 5.3 + a.z * 7.1)))
			triangle(builder, a, b, c, tint)
			triangle(builder, b, d, c, tint)
	builder.generate_normals()
	piece(builder.commit(), Vector3.ZERO, surface(Color.WHITE, 0, true))

func _build_headlands() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 187
	var shale := surface(SHALE)
	var dark := surface(Color("#5b7279"))
	var mist := surface(Color("#577b88"))
	for index in 68:
		var z := rng.randf_range(-80, 25)
		var x := shore(z) - rng.randf_range(10, 37)
		var point := Vector3(x, 0, z)
		plant(GRASS if index % 3 != 0 else FLOWER, point, rng.randf_range(1.3, 3.45), rng.randf_range(0, TAU))
	for p in [Vector3(-16, 0, 8), Vector3(-20, 0, -7), Vector3(-17, 0, -21), Vector3(-13, 0, -36),
		Vector3(-16, 0, -49), Vector3(-23, 0, -56), Vector3(-24, 0, -64)]:
		plant(PINE, p, rng.randf_range(3.35, 5.9), rng.randf_range(0, TAU))
	for spot in [Vector3(14, 0, -15), Vector3(20, 0, -25), Vector3(14, 0, -40), Vector3(20, 0, -54), Vector3(11, 0, -64),
		Vector3(25, 0, -69), Vector3(17, 0, 3), Vector3(24, 0, -11)]:
		var model := ROCK.instantiate() as Node3D
		model.position = spot
		model.scale = Vector3(rng.randf_range(0.60, 1.5), rng.randf_range(0.78, 1.85), rng.randf_range(0.60, 1.2))
		model.rotation.y = rng.randf_range(0, TAU)
		add_child(model)
		for node in model.find_children("*", "MeshInstance3D", true, false):
			node.material_override = shale
	_build_sea_arch(shale)
	for index in 10:
		var p := Vector3(85 + index * 21.2, -3.0, -152.0 - sin(index * 0.93) * 49.0)
		var peak := stone(p, Vector3(rng.randf_range(22, 57), rng.randf_range(12, 28), rng.randf_range(21, 37)), mist)
		peak.rotation.y = index * 0.8
		stone(p + Vector3(-6, -1, -4), Vector3(39, 13, 27), dark)
	for index in 5:
		var gull := Node3D.new()
		add_child(gull)
		gulls.append(gull)
		for side in [-1, 1]:
			var wing := Node3D.new()
			gull.add_child(wing)
			var feather := stone(Vector3(side * 0.43, 0, 0.11), Vector3(0.85, 0.09, 0.27), surface(Color("#f6f1db")), wing)
			feather.rotation.y = side * 0.28

func _build_sea_arch(shale: Material) -> void:
	var entrance := Vector3(25.5, 0, -49.0)
	var span := Vector3(0.85, 0, -0.5268)
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGMENTS := 13
	for step in SEGMENTS:
		var a := step * PI / SEGMENTS
		var b := (step + 1) * PI / SEGMENTS
		for side in 7:
			var h := side * TAU / 7.0
			var k := (side + 1) * TAU / 7.0
			var p := _arch_point(entrance, span, a, h)
			var q := _arch_point(entrance, span, b, h)
			var r := _arch_point(entrance, span, a, k)
			var t := _arch_point(entrance, span, b, k)
			triangle(builder, p, q, r, Color.WHITE)
			triangle(builder, q, t, r, Color.WHITE)
	builder.generate_normals()
	var rock_material := shale.duplicate() as StandardMaterial3D
	rock_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	piece(builder.commit(), Vector3.ZERO, rock_material)
	for side in [-1, 1]:
		stone(entrance + span * 6.25 * side + Vector3(0, 0.25, 0), Vector3(3.95, 4.6, 5.25), shale)

func _arch_point(center: Vector3, span: Vector3, arc: float, ring: float) -> Vector3:
	var crosswise := Vector3(-span.z, 0, span.x)
	var radial := span * cos(arc) + Vector3.UP * sin(arc)
	var profile := 1.45 + 0.26 * sin(arc * 7.0 + ring * 5.0)
	return center + span * (6.4 * cos(arc)) + Vector3.UP * (7.5 * sin(arc)) + (radial * cos(ring) + crosswise * sin(ring)) * profile

func _build_lighthouse() -> void:
	var p := Vector3(-5.8, 0, -30)
	p.y = ground_height(p)
	var paint := surface(Color("#f6e7c0"))
	var coral := surface(Color("#b7614e"))
	var trim := surface(Color("#374c50"))
	column(p + Vector3(0, 0.3, 0), 2.48, 2.66, 0.62, surface(SHALE), 16)
	for stripe in 5:
		var y := p.y + 1.2 + stripe * 1.5
		column(Vector3(p.x, y, p.z), 1.7 - stripe * 0.11, 1.81 - stripe * 0.11, 1.52, paint if stripe % 2 == 0 else coral, 16)
	column(p + Vector3(0, 8.2, 0), 1.82, 1.37, 0.43, trim, 16)
	column(p + Vector3(0, 9.16, 0), 1.11, 1.11, 1.65, surface(Color("#ffd780"), 0.45), 12)
	for index in 8:
		var angle := index * TAU / 8.0
		column(p + Vector3(cos(angle) * 1.12, 9.13, sin(angle) * 1.12), 0.045, 0.067, 1.72, trim, 5)
	column(p + Vector3(0, 10.4, 0), 0.07, 1.48, 1.35, coral, 16)
	box(p + Vector3(0, 1.10, 1.70), Vector3(1.07, 1.93, 0.16), trim)
	beacon = Node3D.new()
	beacon.position = p + Vector3(0, 9.16, 0)
	add_child(beacon)
	var lamp := SpotLight3D.new()
	lamp.rotation.y = PI * 0.5
	lamp.light_color = Color("#ffe3a0")
	lamp.light_energy = 2.2
	lamp.spot_range = 29.0
	lamp.spot_angle = 17.0
	beacon.add_child(lamp)

func _build_supplies() -> void:
	var at := WAREHOUSE_SITE
	at.y = ground_height(at) - 0.15
	var store := Kit.building(self, at, 0.87, 0.83, Kit.WAREHOUSE)
	add_marker(store, Vector3(0, 6.6, 0.5), "海岸补给站")
	Kit.part(store, "Prop_Wagon", Vector3(2.8, 0.32, 3.2), -0.50, Vector3.ONE * 0.72)
	Kit.part(store, "Prop_Crate", Vector3(1.3, 0.12, 3.42), 0.19)
	var coping := Vector3(-6.7, 0, -31.1)
	coping.y = ground_height(coping)
	var porch := Kit.group(self, coping, 0.4, 0.79)
	Kit.part(porch, "Floor_UnevenBrick", Vector3.ZERO)
	Kit.part(porch, "Prop_ExteriorBorder_Straight2", Vector3(0, 0, 0.95))
	Kit.part(porch, "Prop_Crate", Vector3(1.1, 0.03, 0.42), -0.47, Vector3.ONE * 0.64)

func _build_shell(group: Node3D, index: int) -> void:
	var pink := surface(Color("#efbca2"), 0.16)
	var edge := surface(Color("#ffe4c0"), 0.23)
	var base := stone(Vector3(0, 0.09, 0), Vector3(1.42, 0.35, 1.19), surface(Color("#b8c3b4")), group)
	base.rotation.y = index * 0.41
	var shell := stone(Vector3(0, 0.57, 0), Vector3(1.04, 1.03, 0.52), pink, group)
	shell.rotation.x = -0.30
	for rib in range(-3, 4):
		var relief := stone(Vector3(rib * 0.12, 0.63, 0.18), Vector3(0.14, 0.71, 0.24), edge, group)
		relief.rotation.z = -rib * 0.22
