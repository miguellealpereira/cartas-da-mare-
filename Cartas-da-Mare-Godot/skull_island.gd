extends RefCounted

const CRAFT = preload("res://mesh_craft.gd")

const REEF_COUNT := 54
const CHANNEL := [
	Vector2(0.0, 8.5), Vector2(-5.6, 19.0), Vector2(-5.0, 27.5),
	Vector2(5.1, 38.0), Vector2(9.0, 51.0), Vector2(9.0, 60.0)
]
const CHANNEL_LIGHTS := [
	Vector2(-6.8, 13.1), Vector2(6.8, 13.1), Vector2(-8.6, 22.4), Vector2(8.6, 38.5)
]

static func channel_distance(point: Vector2) -> float:
	var nearest := INF
	for i in range(CHANNEL.size() - 1):
		var inside := Geometry2D.get_closest_point_to_segment(point, CHANNEL[i], CHANNEL[i + 1])
		nearest = minf(nearest, point.distance_to(inside))
	return nearest

static func reefs() -> Array[Vector4]:
	var random := RandomNumberGenerator.new()
	# A stable layout keeps charts, landmarks and saved positions consistent.
	random.seed = 825341
	var stones: Array[Vector4] = [
		Vector4(0.9, 23.5, 2.65, 5.7),
		Vector4(0.0, 42.0, 3.15, 4.2)
	]
	for attempt in 2500:
		if stones.size() >= REEF_COUNT:
			break
		var angle := random.randf_range(0.0, TAU)
		var range_ := sqrt(random.randf_range(19.0 * 19.0, 48.5 * 48.5))
		var point := Vector2(cos(angle) * range_, sin(angle) * range_ * 1.14 - 5.0)
		var radius := random.randf_range(1.20, 3.65)
		if channel_distance(point) < radius + 3.35:
			continue
		if CHANNEL_LIGHTS.any(func(light): return point.distance_to(light) < radius + 1.55):
			continue
		if stones.any(func(stone): return point.distance_to(Vector2(stone.x, stone.y)) < (stone.z + radius) * 0.91):
			continue
		stones.append(Vector4(point.x, point.y, radius, random.randf_range(2.25, 7.9)))
	return stones

static func build(game: Node3D, island: Node3D) -> void:
	var mesh := CRAFT.new()
	var stone := Color("#797870")
	mesh.ellipsoid(Vector3(0, 10.1, -10.5), Vector3(6.7, 6.9, 5.0), stone, 22, 12, 0.19)
	mesh.ellipsoid(Vector3(0, 5.15, -6.7), Vector3(4.8, 2.7, 3.35), stone.darkened(0.14), 17, 8, 0.21)
	for side in [-1.0, 1.0]:
		mesh.ellipsoid(Vector3(side * 3.46, 8.8, -6.31), Vector3(2.15, 1.37, 1.54),
			stone.lightened(0.06), 12, 6, 0.18)
		mesh.ellipsoid(Vector3(side * 2.52, 11.15, -5.95), Vector3(2.20, 1.83, 1.31),
			Color("#171c22"), 16, 8, 0.19, Basis(Vector3.BACK, side * 0.18))
		mesh.ellipsoid(Vector3(side * 2.65, 12.43, -5.48), Vector3(2.27, 0.53, 0.71),
			stone.lightened(0.12), 13, 6, 0.25, Basis(Vector3.BACK, side * 0.12))
	mesh.triangle(Vector3(0, 10.35, -4.95), Vector3(-1.13, 8.56, -5.08),
		Vector3(1.15, 8.52, -5.08), Color("#181e22"), Vector3.BACK)
	mesh.ellipsoid(Vector3(0, 6.32, -3.88), Vector3(3.65, 1.07, 0.94), Color("#24282a"), 14, 6, 0.20)
	for i in 7:
		var x := (i - 3) * 0.86
		mesh.ellipsoid(Vector3(x, 6.25 + sin(i * 1.4) * 0.17, -3.03 - absf(x) * 0.10),
			Vector3(0.35, 0.71 + cos(i) * 0.14, 0.53), stone.lightened(0.16), 7, 4, 0.18)
	CRAFT.attach(game, island, mesh.finish(), "Rocha em forma de caveira", 0.72)

static func bolt(parent: Node3D) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("#dce8ff")
	mesh.material_override = glow
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh)
	mesh.hide()
	return mesh

static func strike(mesh: MeshInstance3D, end: Vector3, random: RandomNumberGenerator) -> void:
	var path := CRAFT.new()
	var points: Array[Vector3] = [end]
	for i in range(1, 9):
		points.append(end + Vector3(random.randf_range(-5.0, 5.0), i * 8.0, random.randf_range(-4.0, 4.0)))
	path.taper(points, [0.07, 0.10, 0.11, 0.14, 0.16, 0.18, 0.20, 0.24, 0.22], Color.WHITE, 4)
	var branch := points[5] + Vector3(11.0, -19.0, 3.0)
	path.taper([points[5], points[5].lerp(branch, 0.5) + Vector3(2, 0, 0), branch],
		[0.11, 0.07, 0.022], Color.WHITE, 4)
	mesh.mesh = path.finish()
