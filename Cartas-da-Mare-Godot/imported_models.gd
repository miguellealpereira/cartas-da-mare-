extends RefCounted

static func place(scene: PackedScene, parent: Node3D, position_: Vector3,
		scale_: Vector3 = Vector3.ONE, yaw: float = 0.0) -> Node3D:
	var model := scene.instantiate() as Node3D
	model.position = position_
	model.scale = scale_
	model.rotation.y = yaw
	parent.add_child(model, true)
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var geometry := child as MeshInstance3D
		for surface in geometry.mesh.get_surface_count():
			var finish := geometry.mesh.surface_get_material(surface) as StandardMaterial3D
			if finish != null:
				finish.vertex_color_use_as_albedo = true
	return model

static func loop(model: Node3D, clip: String, speed: float = 1.0) -> AnimationPlayer:
	var player := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var animation := player.get_animation(clip)
	animation.loop_mode = Animation.LOOP_LINEAR
	player.play(clip, -1.0, speed)
	return player
