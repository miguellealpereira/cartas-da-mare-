extends RefCounted

const SKULL = preload("res://art/archipelago/caveira.obj")
const ROCKS := [
	preload("res://art/archipelago/rocha_01.obj"),
	preload("res://art/archipelago/rocha_02.obj"),
	preload("res://art/archipelago/rocha_03.obj"),
	preload("res://art/archipelago/rocha_04.obj"),
	preload("res://art/archipelago/rocha_05.obj"),
	preload("res://art/archipelago/rocha_06.obj"),
	preload("res://art/archipelago/rocha_07.obj"),
	preload("res://art/archipelago/rocha_08.obj"),
	preload("res://art/archipelago/rocha_09.obj"),
	preload("res://art/archipelago/rocha_10.obj"),
	preload("res://art/archipelago/rocha_11.obj"),
	preload("res://art/archipelago/rocha_12.obj"),
	preload("res://art/archipelago/rocha_13.obj"),
]
const ISLANDS := [
	preload("res://art/archipelago/ilha_01.obj"),
	preload("res://art/archipelago/ilha_02.obj"),
	preload("res://art/archipelago/ilha_03.obj"),
	preload("res://art/archipelago/ilha_04.obj"),
	preload("res://art/archipelago/ilha_05.obj"),
	preload("res://art/archipelago/ilha_06.obj"),
	preload("res://art/archipelago/ilha_07.obj"),
	preload("res://art/archipelago/ilha_08.obj"),
	preload("res://art/archipelago/ilha_09.obj"),
	preload("res://art/archipelago/ilha_10.obj"),
]
const TERRAIN_BY_PORT := [6, 3, 5, 8, 0, 5, 4, 2, 1, 1, 7, 9]

static func terrain(index: int) -> Mesh:
	return ISLANDS[TERRAIN_BY_PORT[index]]

static func place_rock(parent: Node3D, index: int, point: Vector3, dimensions: Vector3, yaw: float) -> void:
	var shape: Mesh = ROCKS[index % ROCKS.size()]
	var piece := place(parent, shape, point, dimensions, yaw)
	for surface in shape.get_surface_count():
		var source := shape.surface_get_material(surface) as StandardMaterial3D
		if source == null:
			continue
		var finish := source.duplicate() as StandardMaterial3D
		finish.cull_mode = BaseMaterial3D.CULL_DISABLED
		finish.albedo_color = finish.albedo_color.lightened(0.12)
		piece.set_surface_override_material(surface, finish)

static func place(parent: Node3D, shape: Mesh, point: Vector3, dimensions: Vector3, yaw: float = 0.0) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.position = point
	piece.scale = dimensions
	piece.rotation.y = yaw
	parent.add_child(piece)
	return piece
