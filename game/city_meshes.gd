extends RefCounted

const CHUNK_SIZE := 24.0

static func batch_kit_geometry(city: Node) -> void:
	var groups := {}
	_gather(city, groups)
	for instances: Array in groups.values():
		if instances.size() < 2:
			continue
		var first := instances[0] as MeshInstance3D
		var world_origin := first.global_position
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = first.mesh
		batch.instance_count = instances.size()
		for index in instances.size():
			var instance := instances[index] as MeshInstance3D
			var pose := instance.global_transform
			pose.origin -= world_origin
			batch.set_instance_transform(index, pose)
			instance.hide()
			instance.queue_free()

		var geometry := MultiMeshInstance3D.new()
		geometry.multimesh = batch
		geometry.cast_shadow = first.cast_shadow
		city.add_child(geometry)
		geometry.global_position = world_origin

static func _gather(node: Node, groups: Dictionary) -> void:
	if node is MeshInstance3D and node.get_parent().has_meta("village_asset"):
		var instance := node as MeshInstance3D
		var at := instance.global_position
		var square := Vector2i(floori(at.x / CHUNK_SIZE), floori(at.z / CHUNK_SIZE))
		var key := Vector3i(square.x, square.y, instance.mesh.get_instance_id())
		if not groups.has(key):
			groups[key] = []
		groups[key].append(instance)
	for child in node.get_children():
		_gather(child, groups)
