extends RefCounted

const CRAFT = preload("res://mesh_craft.gd")
const ARCHIPELAGO = preload("res://archipelago_assets.gd")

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

static func build(island: Node3D) -> void:
	ARCHIPELAGO.place(island, ARCHIPELAGO.SKULL, Vector3(0, 6.0, -10.4), Vector3(3.1, 3.65, 3.2))
	var lantern_glow := OmniLight3D.new()
	lantern_glow.position = Vector3(2.8, 5.2, -2.9)
	lantern_glow.light_color = Color("#ffd29e")
	lantern_glow.light_energy = 2.3
	lantern_glow.omni_range = 16.0
	island.add_child(lantern_glow)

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
