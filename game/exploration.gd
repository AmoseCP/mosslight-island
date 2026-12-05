extends Node

const KEEPER := preload("res://game/assets/keeper/island_keeper.glb")
const FONT := preload("res://game/assets/fonts/NotoSansSC.ttf")
const COLLECT_DISTANCE := 5.0

var walker := Node3D.new()
var camera := Camera3D.new()
var actor: Node3D
var animations: AnimationPlayer
var finds: Array[Node3D] = []
var camera_yaw := 0.0
var camera_pitch := 0.31
var camera_distance := 10.5
var walk_bounds := Rect2()
var paused := false

func prepare() -> void:
	pass

func toggle_overview() -> bool:
	return false

func ground_height(_point: Vector3) -> float:
	return NAN

func walk_height(point: Vector3) -> float:
	return ground_height(point)

func setup_walker(spawn: Vector3, yaw: float, bounds: Rect2, far_distance: float) -> void:
	walk_bounds = bounds
	camera_yaw = yaw
	add_child(walker)
	walker.position = Vector3(spawn.x, walk_height(spawn), spawn.z)
	actor = KEEPER.instantiate() as Node3D
	walker.add_child(actor)
	actor.scale = Vector3.ONE * 1.7
	actor.rotation.y = yaw + PI
	var players := actor.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		animations = players[0] as AnimationPlayer
		for clip in [&"Walk", &"Idle"]:
			animations.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		animations.play(&"Idle")
	add_child(camera)
	camera.fov = 65
	camera.far = far_distance
	camera.make_current()
	_update_camera(1.0)

func add_find(point: Vector3, caption: String) -> Node3D:
	var group := Node3D.new()
	group.position = Vector3(point.x, walk_height(point), point.z)
	add_child(group)
	finds.append(group)
	add_marker(group, Vector3(0, 3.25, 0), caption)
	return group

func add_marker(parent: Node3D, at: Vector3, caption: String) -> void:
	var lettering := FontVariation.new()
	lettering.base_font = FONT
	lettering.variation_opentype = {2003265652: 650}
	var marker := Label3D.new()
	marker.add_to_group("hud_marker")
	marker.position = at
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.text = caption
	marker.font = lettering
	marker.font_size = 42
	marker.outline_size = 12
	marker.modulate = Color("#fbf0c8")
	marker.outline_modulate = Color("#27554e")
	marker.pixel_size = 0.013
	parent.add_child(marker)

func _physics_process(delta: float) -> void:
	var forward := Vector3(-sin(camera_yaw), 0, -cos(camera_yaw))
	var right := Vector3(-forward.z, 0, forward.x)
	var direction := Vector3.ZERO if paused else (
		forward * _axis(KEY_W, KEY_UP, KEY_S, KEY_DOWN) + right * _axis(KEY_D, KEY_RIGHT, KEY_A, KEY_LEFT))
	var moved := false
	if not direction.is_zero_approx():
		var speed := 16.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 10.0
		var next := walker.position + direction.normalized() * speed * delta
		next.x = clampf(next.x, walk_bounds.position.x, walk_bounds.end.x)
		next.z = clampf(next.z, walk_bounds.position.y, walk_bounds.end.y)
		var height := walk_height(next)
		if is_finite(height) and absf(height - walker.position.y) < 1.4:
			next.y = height
			moved = not next.is_equal_approx(walker.position)
			if moved:
				walker.position = next
				actor.rotation.y = lerp_angle(actor.rotation.y, atan2(direction.x, direction.z), minf(1.0, delta * 12.0))
	var clip: StringName = &"Walk" if moved else &"Idle"
	if animations and animations.current_animation != clip:
		animations.play(clip, 0.15)
	_update_camera(minf(1.0, delta * 12.0))

func _axis(positive: Key, alternate_positive: Key, negative: Key, alternate_negative: Key) -> float:
	return float(Input.is_physical_key_pressed(positive) or Input.is_physical_key_pressed(alternate_positive)) - float(
		Input.is_physical_key_pressed(negative) or Input.is_physical_key_pressed(alternate_negative))

func _update_camera(weight: float) -> void:
	var focus := walker.position + Vector3(0, 2.2, 0)
	var offset := Vector3(sin(camera_yaw) * cos(camera_pitch), sin(camera_pitch),
		cos(camera_yaw) * cos(camera_pitch)) * camera_distance
	var point := focus + offset
	var floor_height := ground_height(point)
	if is_finite(floor_height):
		point.y = maxf(point.y, floor_height + 1.65)
	camera.position = camera.position.lerp(point, weight)
	camera.look_at(focus)

func _unhandled_input(event: InputEvent) -> void:
	if paused:
		return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		camera_yaw = wrapf(camera_yaw - event.relative.x * 0.006, -PI, PI)
		camera_pitch = clampf(camera_pitch + event.relative.y * 0.004, 0.13, 0.72)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_distance = maxf(6.5, camera_distance - 1.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_distance = minf(19.0, camera_distance + 1.0)

func refresh_finds(mask: int) -> void:
	for index in finds.size():
		finds[index].visible = (mask & (1 << index)) == 0

func nearest_find(mask: int) -> int:
	var best := -1
	var distance := INF
	for index in finds.size():
		if mask & (1 << index):
			continue
		var current := distance_to_find(index)
		if current < distance:
			distance = current
			best = index
	return best

func distance_to_find(index: int) -> float:
	var p := finds[index].position - walker.position
	return Vector2(p.x, p.z).length()
