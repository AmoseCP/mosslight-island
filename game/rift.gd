extends "res://game/scenic_area.gd"

const Kit = preload("res://game/village_kit.gd")
const RIDGE_FINDS := [Vector3(9, 0, 17), Vector3(-1.8, 0, 1.0), Vector3(-8.4, 0, -25)]
const BRIDGE_END := 15.0
const BRIDGE_WIDTH := 2.28
const STRATA := [Color("#c58d65"), Color("#ab694e"), Color("#914939"), Color("#b77c59"), Color("#78504c"), Color("#694241")]

func centerline(x: float) -> float:
	return sin(x * 0.057) * 3.3 + sin(x * 0.12) * 2.1

func lip(x: float) -> float:
	return 10.7 + 2.0 * sin(x * 0.067 + 0.24)

func plateau(x: float, z: float) -> float:
	var distant := 0.40 * sin(x * 0.23 + z * 0.13) + 0.32 * cos(x * 0.16 - z * 0.25)
	return 1.4 + distant + smoothstep(15.0, 70.0, absf(z)) * (3.2 + 1.8 * sin(x * 0.074))

func ground_height(point: Vector3) -> float:
	var edge := point.z - centerline(point.x)
	if absf(edge) >= lip(point.x):
		return plateau(point.x, point.z)
	var depth := smoothstep(0.0, 1.0, (lip(point.x) - absf(edge)) / 5.8)
	return lerpf(plateau(point.x, point.z), -24.0, depth)

func bridge_height(z: float) -> float:
	var amount := clampf((z + BRIDGE_END) / (2.0 * BRIDGE_END), 0.0, 1.0)
	var ramp := lerpf(plateau(0, -BRIDGE_END), plateau(0, BRIDGE_END), amount)
	return ramp + 0.12 - 2.0 * sin(amount * PI)

func on_bridge(point: Vector3) -> bool:
	return absf(point.x) < BRIDGE_WIDTH and absf(point.z) <= BRIDGE_END

func walk_height(point: Vector3) -> float:
	if on_bridge(point):
		return bridge_height(point.z)
	return ground_height(point) if absf(point.z - centerline(point.x)) >= lip(point.x) + 0.2 else NAN

func _ready() -> void:
	build_sky(Color("#626caa"), Color("#f2b48a"), 0.0022, Color("#ffd9aa"))
	water(Vector2(390, 30), Vector3(0, -23.11, 0), true)
	_build_cut()
	_build_bridge()
	_build_gatehouses()
	_build_buttes()
	setup_walker(Vector3(9, 0, 27.0), 0.38, Rect2(-55, -50, 108, 87), 1150)
	camera_pitch = 0.42
	_update_camera(1.0)
	path_stones([Vector3(9, 0, 27), RIDGE_FINDS[0], Vector3(2.7, 0, 19.7), Vector3(0, 0, 15)], Color("#c89162"), 2.15)
	path_stones([Vector3(0, 0, -15), Vector3(-4, 0, -20), RIDGE_FINDS[2]], Color("#c89162"), 2.15)
	for index in RIDGE_FINDS.size():
		var caption: String = ["南崖琥珀", "桥心琥珀", "北岭琥珀"][index]
		_build_amber(add_find(RIDGE_FINDS[index], caption))

func _build_cut() -> void:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for xi in range(-145, 145):
		var x := float(xi) * 1.5
		var next := x + 1.5
		for side in [-1.0, 1.0]:
			var layers := [0.0, 0.5, 1.15, 2.0, 3.2, 4.5, 5.8]
			for row in range(layers.size() - 1):
				var p := _wall_point(x, side, layers[row])
				var q := _wall_point(next, side, layers[row])
				var r := _wall_point(x, side, layers[row + 1])
				var t := _wall_point(next, side, layers[row + 1])
				var color: Color = STRATA[row]
				color = color.lerp(Color("#e3a976"), (0.5 + 0.5 * sin(x * 0.48 + row * 0.85)) * 0.18)
				_quad(builder, p, q, r, t, color, side > 0)
			for row in range(32):
				var p := _wall_point(x, side, -row * 3.2)
				var q := _wall_point(next, side, -row * 3.2)
				var r := _wall_point(x, side, -(row + 1) * 3.2)
				var t := _wall_point(next, side, -(row + 1) * 3.2)
				var stain := 0.5 + 0.5 * sin(x * 0.23 + row * 0.62) * cos(row * 0.53 - x * 0.13)
				var color := Color("#a97552").lerp(Color("#bb8a61"), stain * 0.65)
				_quad(builder, p, q, r, t, color, side < 0)
	builder.generate_normals()
	piece(builder.commit(), Vector3.ZERO, surface(Color.WHITE, 0, true))

func _quad(builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, reverse: bool) -> void:
	if reverse:
		triangle(builder, a, c, b, tint)
		triangle(builder, b, c, d, tint)
	else:
		triangle(builder, a, b, c, tint)
		triangle(builder, b, d, c, tint)

func _wall_point(x: float, side: float, inset: float) -> Vector3:
	var z := centerline(x) + (lip(x) - inset) * side
	var y := ground_height(Vector3(x, 0, z))
	if inset > 0.0:
		z += sin(x * 0.32 + inset * 4.20) * 0.52 * sin(inset * PI / 5.8)
		y += sin(x * 0.37 + inset) * 0.8 * sin(inset * PI / 5.8)
	return Vector3(x, y, z)

func _build_bridge() -> void:
	var timber := surface(Color("#75462d"))
	var rope := surface(Color("#a5703d"))
	var plank_colors := [surface(Color("#bd8350")), surface(Color("#a96f42")), surface(Color("#ca945a"))]
	var amber := surface(Color("#efce8d"), 0.4)
	const BOARDS := 59
	for index in BOARDS:
		var z := lerpf(-BRIDGE_END, BRIDGE_END, index / float(BOARDS - 1))
		var board := box(Vector3(0, bridge_height(z) - 0.11, z), Vector3(4.65, 0.18, 0.494), plank_colors[index % 3])
		board.rotation.x = -atan2(bridge_height(z + 0.15) - bridge_height(z - 0.15), 0.30)
	for side in [-1, 1]:
		var x: float = side * BRIDGE_WIDTH
		for index in 13:
			var z := lerpf(-BRIDGE_END, BRIDGE_END, index / 12.0)
			var y := bridge_height(z)
			var end := index in [0, 12]
			column(Vector3(x, y + (1.1 if end else 0.62), z), 0.11, 0.17, 2.4 if end else 1.55, timber, 8)
			if end:
				stone(Vector3(x, y + 2.33, z), Vector3(0.30, 0.27, 0.30), amber)
			if index == 12:
				continue
			for level in [0.55, 1.22]:
				var next_z := z + 2.5
				var a := Vector3(x, y + level, z)
				var b := Vector3(x, bridge_height(next_z) + level, next_z)
				var cable := box((a + b) * 0.5, Vector3(0.075, 0.08, a.distance_to(b) + 0.06), rope)
				cable.look_at(b, Vector3.UP)
	var sign := Node3D.new()
	sign.position = Vector3(-3.4, ground_height(Vector3(-3.4, 0, 17.1)), 17.1)
	add_child(sign)
	box(Vector3(0, 0.73, 0), Vector3(0.14, 1.49, 0.17), timber, sign)
	box(Vector3(0.10, 1.39, 0), Vector3(1.28, 0.34, 0.14), plank_colors[0], sign)
	add_marker(sign, Vector3(0, 2.4, 0), "跨谷吊桥")

func _build_gatehouses() -> void:
	var gate := Kit.group(self, Vector3(0, ground_height(Vector3(0, 0, 18)), 18), 0, 1.12)
	Kit.part(gate, "Wall_Arch", Vector3.ZERO, 0, Vector3(1.28, 1.15, 1))
	Kit.part(gate, "Roof_2x4_RoundTile", Vector3(0, 3.36, 0), 0, Vector3(1.12, 0.67, 0.49))
	Kit.part(gate, "Roof_Front_Brick2", Vector3(0, 3.36, 0.63), 0, Vector3(1.22, 0.68, 0.62))
	Kit.part(gate, "Prop_Vine4", Vector3(0.91, 2.77, 0.08), 0, Vector3.ONE * 0.75)
	var hut_at := Vector3(-5.0, 0, 24.7)
	hut_at.y = ground_height(hut_at)
	var hut := Kit.stall(self, hut_at, 0.13, 0.86)
	Kit.part(hut, "Prop_Brick4", Vector3(-1.3, 0.04, 0.32), -0.19)
	var tower_at := Vector3(11.1, 0, -29.5)
	tower_at.y = ground_height(tower_at)
	Kit.building(self, tower_at, -0.22, 0.87, Kit.TOWER)

func _build_buttes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var shale := surface(Color.WHITE, 0, true)
	for p in [Vector3(-42, 0, 9), Vector3(-60, 0, -1), Vector3(-94, 0, -12), Vector3(53, 0, 4),
		Vector3(90, 0, -4), Vector3(124, 0, 9), Vector3(-33, 0, -22), Vector3(-38, 0, -36)]:
		var ground := ground_height(p)
		var lower := maxf(ground, -20.0)
		var height := rng.randf_range(13.0, 29.0)
		var width := rng.randf_range(2.8, 6.1)
		_build_butte(Vector3(p.x, lower, p.z), height, width, shale)
	for index in 40:
		var x := rng.randf_range(-37.0, 37.0)
		var z := rng.randf_range(19.5, 41.0) * (-1 if index % 2 == 0 else 1)
		plant(GRASS if index % 3 != 0 else FLOWER, Vector3(x, 0, z), rng.randf_range(0.9, 2.9), rng.randf_range(0, TAU))

func _build_butte(at: Vector3, height: float, width: float, shale: Material) -> void:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radii := [1.20, 1.04, 0.97, 0.82, 0.73, 0.48, 0.40, 0.0]
	var elevations := [0.0, 0.12, 0.25, 0.40, 0.60, 0.76, 0.96, 1.0]
	for layer in range(radii.size() - 1):
		for side in 9:
			var angle := side * TAU / 9.0
			var next := (side + 1) * TAU / 9.0
			var lower_center := _butte_center(at, height, width, elevations[layer])
			var upper_center := _butte_center(at, height, width, elevations[layer + 1])
			var a := _butte_ring(lower_center, angle, width * radii[layer], layer)
			var b := _butte_ring(lower_center, next, width * radii[layer], layer)
			var c := _butte_ring(upper_center, angle, width * radii[layer + 1], layer + 1)
			var d := _butte_ring(upper_center, next, width * radii[layer + 1], layer + 1)
			var tint: Color = STRATA[(layer + 1) % STRATA.size()]
			tint = tint.lerp(Color("#b77e59"), (0.5 + 0.5 * sin(angle + at.x)) * 0.34)
			if radii[layer + 1] == 0.0:
				triangle(builder, a, b, c, tint)
			else:
				_quad(builder, a, b, c, d, tint, false)
	builder.generate_normals()
	piece(builder.commit(), Vector3.ZERO, shale)

func _butte_center(at: Vector3, height: float, width: float, fraction: float) -> Vector3:
	return at + Vector3(sin(fraction * 8.0 + at.x) * width * 0.13,
		height * fraction, cos(fraction * 7.0 + at.z) * width * 0.20)

func _butte_ring(center: Vector3, angle: float, radius: float, layer: int) -> Vector3:
	var warp := 1.0 + 0.19 * sin(angle * 3.0 + center.x) + 0.1 * cos(angle * 5.0 + layer * 0.55)
	return center + Vector3(cos(angle) * warp, sin(angle * 2.0 + layer) * 0.15, sin(angle) * warp) * radius

func _build_amber(group: Node3D) -> void:
	var gold := surface(Color("#ffc072"), 0.38)
	var orange := surface(Color("#dd7d4b"), 0.28)
	var base := surface(Color("#8e6650"))
	if not on_bridge(group.position):
		stone(Vector3(0, 0.11, 0), Vector3(1.67, 0.44, 1.33), base, group)
	for side in [-1, 0, 1]:
		var center := Vector3(side * 0.32, 0.55 if side == 0 else 0.42, 0)
		var nugget := column(center, 0.10, 0.25, 0.98 if side == 0 else 0.68, gold if side == 0 else orange, 5, group)
		nugget.rotation.z = -side * 0.34
