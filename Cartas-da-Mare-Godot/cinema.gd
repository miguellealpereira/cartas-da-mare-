extends RefCounted

static func frame(camera: Camera3D, port: Vector3, boat: Vector3, site: int, shot: int, elapsed: float) -> void:
	var t := smoothstep(0.0, 8.0, elapsed)
	var foreground := boat.lerp(port, 0.3)
	var look := port + Vector3(0.0, 2.4, -5.5)
	if site == 3:
		look = port + Vector3(3.6, 7.2, -12.0)
	match shot % 3:
		0:
			var wide := Vector3(25.0, 12.0, 45.0) if site >= 0 else Vector3(13.0, 6.0, 21.0)
			camera.position = port + wide + Vector3(-5.0, -2.0, -6.0) * t
			camera.look_at(look.lerp(foreground + Vector3.UP * 3.0, 0.22))
			camera.fov = lerpf(54.0, 50.0, t)
		1:
			camera.position = port + Vector3(-13.5, 4.1, 13.0) + Vector3(3.1, 0.9, -2.4) * t
			camera.look_at(look)
			camera.fov = lerpf(44.0, 41.0, t)
		2:
			camera.position = boat + Vector3(6.0, 2.9, 7.8) + Vector3(2.8, 1.4, -1.8) * t
			camera.look_at(foreground + Vector3.UP * 2.6)
			camera.fov = lerpf(47.0, 50.0, t)
