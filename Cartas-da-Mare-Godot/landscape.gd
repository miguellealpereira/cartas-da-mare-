extends RefCounted

const SEGMENTS := 48
const SCULPT = preload("res://mesh_craft.gd")
const ARCHIPELAGO = preload("res://archipelago_assets.gd")
# West and east headlands, rear depth, and erosion strength.
const SHAPES := [
	Vector4(1.08, 0.94, 1.02, 0.12), # Porto da Linha
	Vector4(1.32, 1.22, 0.92, 0.25), # Estaleiro das Conchas
	Vector4(0.96, 1.33, 1.16, 0.17), # Casa das Lanternas
	Vector4(0.95, 1.09, 1.45, 0.15), # Farol do Vidro
	Vector4(0.89, 1.38, 0.87, 0.08), # Doca da Agulha
	Vector4(1.23, 1.19, 1.35, 0.12), # Ilha do Pomar
	Vector4(1.02, 0.91, 1.35, 0.17), # Estação do Sal
	Vector4(1.27, 1.10, 1.13, 0.17), # Ilha da Cerâmica
	Vector4(1.18, 0.97, 1.46, 0.23), # Ponta dos Sinos
	Vector4(0.91, 1.27, 1.21, 0.21), # Ilha da Pedra Azul
	Vector4(1.24, 1.31, 1.07, 0.29), # Enseada dos Vagalumes
	Vector4(1.30, 1.24, 1.42, 0.23), # Ilha da Caveira
]
const RIDGES := [
	Vector2(2.2, 1.0), Vector2(0.7, 1.5), Vector2(1.3, 3.4),
	Vector2(3.8, 2.2), Vector2(0.5, 0.8), Vector2(1.1, 1.4),
	Vector2(6.5, 1.0), Vector2(2.1, 3.0), Vector2(4.8, 4.2),
	Vector2(1.2, 7.8), Vector2(2.4, 2.7), Vector2(2.7, 3.2),
]
const STONE := [
	"#6b6559", "#767565", "#605e64", "#626c70", "#80735c", "#787258",
	"#a09c83", "#92644e", "#69646c", "#42596f", "#4b6156", "#454c52",
]
const SAND := [
	"#bb9973", "#aa9779", "#baab87", "#b6a285", "#ccaa77", "#baa979",
	"#beb38f", "#bf8c67", "#ab9a88", "#82959a", "#a3aa7d", "#747b77",
]
const COVER := [
	"#687854", "#737858", "#606750", "#697767", "#8f805e", "#75904e",
	"#918e75", "#986e50", "#69766c", "#626f67", "#4f7656", "#555950",
]

static func outline(index: int, angle: float) -> Vector2:
	var shape: Vector4 = SHAPES[index]
	var x := cos(angle)
	var z := sin(angle)
	var sides := smoothstep(0.20, 0.92, absf(x))
	var rear := maxf(-z, 0.0)
	var lobes := shape.w * sides * cos(angle * 3.0 + index * 1.62)
	var x_scale := lerpf(1.0, shape.x if x < 0.0 else shape.y, sides)
	var z_scale := lerpf(1.0, shape.z, rear)
	var erosion := 1.0 + lobes + 0.026 * sin(angle * 11.0 + index)
	# The foreground center meets the existing dock approach.
	return Vector2(x * x_scale, z * z_scale) * erosion

static func perimeter(index: int, level: float, radius: Vector2) -> Array[Vector3]:
	var ring: Array[Vector3] = []
	for i in SEGMENTS:
		var rim := outline(index, TAU * i / SEGMENTS) * radius
		ring.append(Vector3(rim.x, level, -10.0 + rim.y))
	return ring

static func coast(game: Node3D, island: Node3D, index: int) -> PackedVector2Array:
	var base := perimeter(index, -1.3, Vector2(13.8, 8.5))
	var shore := perimeter(index, 0.42, Vector2(13.25, 8.25))
	var shelf := perimeter(index, 1.78, Vector2(12.4, 7.4))
	var turf := perimeter(index, 3.48, Vector2(11.75, 6.85))
	var stone := Color(STONE[index])
	var cover := Color(COVER[index])
	var sand := Color(SAND[index])
	# Only the dry terrain changes. The collision and wave shoreline stays on the shore ring.
	for i in SEGMENTS:
		var angle := TAU * i / SEGMENTS
		var gate := smoothstep(0.02, 0.30, absf(cos(angle))) if sin(angle) > 0.0 else 1.0
		var bluff := 0.53 + sin(angle * 3.0 + index * 1.7) * 0.29 + cos(angle * 7.0 - index) * 0.13
		var tidal_flat := smoothstep(0.45, 0.85, sin(angle + index * 1.21))
		shelf[i] = shelf[i].lerp(shore[i], tidal_flat * gate * 0.65)
		shelf[i].y += gate * ((bluff - 0.45) * 0.84)
		turf[i].y += gate * ((bluff - 0.36) * 2.55 - tidal_flat * 0.39)
		var erode := gate * (0.23 * sin(angle * 9.0 - index) + 0.17 * sin(angle * 17.0 + index))
		turf[i].x *= 1.0 + erode * 0.14
		turf[i].z = -10.0 + (turf[i].z + 10.0) * (1.0 + erode * 0.16)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	band(mesh, base, shore, stone.darkened(0.25))
	band(mesh, shore, shelf, sand, stone, index)
	# An uneven seam follows the rock bedding without shifting the collision shoreline.
	var bedding := shelf.duplicate()
	var upper_bedding := shelf.duplicate()
	for i in SEGMENTS:
		var height := 0.38 + sin(i * 0.70 + index * 1.31) * 0.13
		bedding[i] = shelf[i].lerp(turf[i], height)
		upper_bedding[i] = shelf[i].lerp(turf[i], height + 0.12)
	band(mesh, shelf, bedding, stone.darkened(0.075))
	band(mesh, bedding, upper_bedding, stone.lightened(0.14), sand.darkened(0.22), index)
	band(mesh, upper_bedding, turf, stone)
	# Back the joint between the cliff ring and the imported grid with an inset lip.
	var lip: Array[Vector3] = []
	for edge in turf:
		var inset := edge.lerp(Vector3(0, edge.y, -10), 0.025)
		inset.y -= 0.035
		lip.append(inset)
	band(mesh, turf, lip, cover.darkened(0.15))
	add_imported_terrain(mesh, index, turf, cover)
	var boundary := PackedVector2Array()
	for i in SEGMENTS:
		var next := (i + 1) % SEGMENTS
		triangle(mesh, Vector3(0, -1.3, -10), base[next], base[i], stone.darkened(0.25))
		var point := island.to_global(shore[i])
		boundary.append(Vector2(point.x, point.z))
	mesh.generate_normals()
	mesh.index()
	var land := MeshInstance3D.new()
	land.name = "Costa"
	land.mesh = mesh.commit()
	var material: ShaderMaterial = game.material("#ffffff", 0.88)
	material.set_shader_parameter("use_vertex_tint", true)
	land.material_override = material
	island.add_child(land)
	dress_coast(game, island, land, index, stone, cover, sand)
	return boundary

static func fit_terrain_point(point: Vector3, rim: Array[Vector3], index: int) -> Vector3:
	var radial := maxf(absf(point.x), absf(point.z))
	var round_point := Vector2(point.x * sqrt(1.0 - point.z * point.z * 0.5),
		point.z * sqrt(1.0 - point.x * point.x * 0.5))
	var angle := fposmod(round_point.angle(), TAU) * SEGMENTS / TAU
	var sector := floori(angle) % SEGMENTS
	var edge := rim[sector].lerp(rim[(sector + 1) % SEGMENTS], fposmod(angle, 1.0))
	var center := Vector3(0, 3.48, -10)
	var result := center.lerp(edge, radial)
	result.y = lerpf(center.y, edge.y, smoothstep(0.80, 1.0, radial))
	var hinterland := smoothstep(0.8, 5.7, -result.z - 10.0)
	var shoulder := smoothstep(5.0, 9.0, absf(result.x)) * 0.42
	var borders := 1.0 - smoothstep(0.73, 1.0, radial)
	var crest: Vector2 = RIDGES[index]
	var scale_height := 2.2 + lerpf(crest.x, crest.y, smoothstep(-5, 5, result.x))
	result.y += point.y * scale_height * maxf(hinterland, shoulder) * borders
	return result

static func add_imported_terrain(mesh: SurfaceTool, index: int, rim: Array[Vector3], cover: Color) -> void:
	var source := ARCHIPELAGO.terrain(index)
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var fitted := PackedVector3Array()
		for point in vertices:
			fitted.append(fit_terrain_point(point, rim, index))
		var material := source.surface_get_material(surface) as StandardMaterial3D
		var tint := cover if material == null else cover.lerp(material.albedo_color, 0.80)
		for i in range(0, indices.size(), 3):
			var a := fitted[indices[i]]
			var b := fitted[indices[i + 1]]
			var c := fitted[indices[i + 2]]
			var shading := 0.07 * sin(a.x * 1.3 + a.z * 0.8)
			# The dry ground faces upward regardless of the OBJ import winding.
			if (b - a).cross(c - a).y > 0:
				triangle(mesh, a, c, b, tint.lightened(shading))
			else:
				triangle(mesh, a, b, c, tint.lightened(shading))

static func dress_coast(game: Node3D, island: Node3D, land: MeshInstance3D, index: int,
		stone: Color, cover: Color, sand: Color) -> void:
	var scenery := SCULPT.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8533 + 457 * index
	# Each silhouette keeps the settled center open and puts relief on its flanks.
	var strata := [5.0, 3.7, 5.9, 7.1, 2.6, 2.9, 7.8, 4.9, 5.7, 8.4, 4.0, 4.5]
	if index != 11:
		var flank := -1.0 if index % 3 == 0 else 1.0
		for i in range(4):
			var x := flank * (6.1 + i * 0.62)
			var z := -13.75 - i * 0.86
			var base := ground_height(land, x, z)
			if base < 2.0:
				continue
			var height: float = strata[index] * (0.93 - i * 0.14)
			var width := 1.55 + i * 0.15
			var lean := Vector3(flank * 0.43, 0, rng.randf_range(-0.35, 0.35))
			var foot := Vector3(x, base - 0.46, z)
			scenery.taper([foot, foot + Vector3.UP * height * 0.43,
				foot + Vector3.UP * height * 0.85 + lean, foot + Vector3.UP * height + lean * 1.28],
				[width, width * 0.89, width * 0.61, 0.12], stone.darkened(0.08 + i * 0.042), 7, 0.81)
			scenery.ellipsoid(foot + Vector3.UP * (height * 0.48),
				Vector3(width * 0.83, height * 0.31, width * 0.79), stone.lightened(0.10), 7, 5, 0.21)
	if index == 3 or index == 8:
		var start := Vector2(-9.0 if index == 3 else 5.3, -10.7 if index == 3 else -14.1)
		var finish := start + Vector2(4.7, -0.6)
		var left := Vector3(start.x, maxf(2.05, ground_height(land, start.x, start.y)) - 0.85, start.y)
		var right := Vector3(finish.x, maxf(2.05, ground_height(land, finish.x, finish.y)) - 0.85, finish.y)
		var span := right - left
		var crown := maxf(left.y, right.y) + 5.05
		var center := left.lerp(right, 0.51)
		center.y = crown
		var shoulder_left := left + span * 0.11
		shoulder_left.y = crown - 1.44
		var shoulder_right := right - span * 0.11
		shoulder_right.y = crown - 1.22
		scenery.taper([left, left.lerp(shoulder_left, 0.48), shoulder_left, center,
			shoulder_right, right.lerp(shoulder_right, 0.51), right],
			[1.04, 0.87, 0.90, 0.96, 0.82, 0.79, 0.97], stone.lightened(0.12), 8, 0.82)
		scenery.ellipsoid(center + Vector3(0.15, 0.47, -0.2),
			Vector3(1.68, 0.43, 0.92), stone.darkened(0.025), 7, 4, 0.19)
	for i in (7 if index == 11 else 26):
		var angle := rng.randf_range(0.0, TAU)
		var rim := outline(index, angle) * Vector2(11.6, 6.78) * rng.randf_range(0.70, 0.98)
		var x := rim.x
		var z := rim.y - 10.0
		if z > -8.0 and absf(x) < 2.65:
			continue
		var y := ground_height(land, x, z)
		if y < 1.24:
			continue
		var size := rng.randf_range(0.38, 1.20)
		var stone_patch := i % 3 == 0 or index == 11
		var tint := stone.lerp(sand, 0.26) if stone_patch else cover.lerp(Color("#a9ad65"), rng.randf_range(0.06, 0.37))
		scenery.ellipsoid(Vector3(x, y + size * 0.12, z),
			Vector3(size * 1.11, size * (0.48 if stone_patch else 0.68), size * 0.70),
			tint, 7, 4, 0.25)
	if index in [0, 3, 5, 10]:
		for i in 4:
			var side := -1.0 if i < 2 else 1.0
			var x := side * (7.5 + (i % 2) * 1.1)
			var z := -9.36 - (i % 2) * 1.42
			var y := ground_height(land, x, z)
			if y > 1.58:
				coastal_palm(scenery, Vector3(x, y - 0.10, z), 2.9 + i * 0.46, i * 3.1 + index)
	SCULPT.attach(game, island, scenery.finish(), "Formações e vegetação da ilha", 0.50)

static func coastal_palm(mesh: RefCounted, root: Vector3, height: float, heading: float) -> void:
	var wind := Vector3(cos(heading), 0, sin(heading))
	var crown := root + Vector3.UP * height + wind * 0.72
	mesh.taper([root, root + Vector3.UP * height * 0.40 + wind * 0.13,
		root + Vector3.UP * height * 0.75 + wind * 0.42, crown],
		[0.19, 0.15, 0.115, 0.085], Color("#82694f"), 7)
	var leaves := [Color("#536f4c"), Color("#67834e"), Color("#779459")]
	for i in 7:
		var bearing := heading + TAU * i / 7.0
		var axis := Vector3(cos(bearing), 0, sin(bearing))
		var side := Vector3(-axis.z, 0, axis.x)
		var reach := 1.49 + sin(i * 2.64) * 0.34
		var rib := crown + axis * reach * 0.52 + Vector3.UP * 0.23
		var tip := crown + axis * reach - Vector3.UP * (0.42 + 0.12 * sin(i))
		var tint: Color = leaves[i % leaves.size()]
		mesh.quad(crown, rib + side * 0.29 - Vector3.UP * 0.12, tip, rib, tint, Vector3.UP)
		mesh.quad(crown, rib, tip, rib - side * 0.31 - Vector3.UP * 0.13, tint.darkened(0.22), Vector3.UP)

static func ground_height(land: MeshInstance3D, x: float, z: float) -> float:
	var origin := Vector3(x, 30.0, z)
	var faces := land.mesh.get_faces()
	for i in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(origin, Vector3.DOWN,
			faces[i], faces[i + 1], faces[i + 2])
		if hit != null:
			return hit.y
	return -1.0

static func triangle(mesh: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	for point in [a, b, c]:
		mesh.set_color(tint)
		mesh.add_vertex(point)

static func band(mesh: SurfaceTool, lower: Array[Vector3], upper: Array[Vector3], tint: Color,
		detail: Color = Color(0, 0, 0, 0), seed_: int = 0) -> void:
	for i in SEGMENTS:
		var next := (i + 1) % SEGMENTS
		var grain := 0.50 + 0.50 * sin(i * 0.63 + seed_ * 1.4)
		var blend := grain * 0.82 * detail.a
		var tone := tint.lerp(detail, blend).darkened(0.05 + 0.06 * sin(i * 1.31))
		triangle(mesh, lower[i], lower[next], upper[next], tone)
		triangle(mesh, lower[i], upper[next], upper[i], tone.lightened(0.035 * grain))
