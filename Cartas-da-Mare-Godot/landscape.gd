extends RefCounted

const SEGMENTS := 36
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
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	band(mesh, base, shore, stone.darkened(0.25))
	band(mesh, shore, shelf, stone.lightened(0.09))
	# An uneven seam follows the rock bedding without shifting the collision shoreline.
	var bedding := shelf.duplicate()
	var upper_bedding := shelf.duplicate()
	for i in SEGMENTS:
		var height := 0.38 + sin(i * 0.70 + index * 1.31) * 0.13
		bedding[i] = shelf[i].lerp(turf[i], height)
		upper_bedding[i] = shelf[i].lerp(turf[i], height + 0.12)
	band(mesh, shelf, bedding, stone.darkened(0.075))
	band(mesh, bedding, upper_bedding, stone.lightened(0.085))
	band(mesh, upper_bedding, turf, stone)
	var crest: Vector2 = RIDGES[index]
	# Add rear relief to the terrain mesh. The central platform stays level for buildings.
	var inner := turf.duplicate()
	for i in SEGMENTS:
		inner[i] = Vector3(0, 3.48, -10).lerp(turf[i], 0.83)
		var rear := smoothstep(2.65, 7.0, -inner[i].z - 10.0)
		var elevation := lerpf(crest.x, crest.y, smoothstep(-4.0, 4.0, inner[i].x))
		inner[i].y += rear * elevation
	var platform := perimeter(index, 3.48, Vector2(7.9, 4.2))
	band(mesh, turf, inner, cover.darkened(0.05))
	band(mesh, inner, platform, cover)
	var boundary := PackedVector2Array()
	for i in SEGMENTS:
		var next := (i + 1) % SEGMENTS
		triangle(mesh, Vector3(0, 3.48, -10), platform[i], platform[next], cover.lightened(0.07 * sin(i * 1.8)))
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
	return boundary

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

static func band(mesh: SurfaceTool, lower: Array[Vector3], upper: Array[Vector3], tint: Color) -> void:
	for i in SEGMENTS:
		var next := (i + 1) % SEGMENTS
		var tone := tint.darkened(0.08 + 0.07 * sin(i * 1.31))
		triangle(mesh, lower[i], lower[next], upper[next], tone)
		triangle(mesh, lower[i], upper[next], upper[i], tone)
