extends RefCounted

const HEIGHTS = preload("res://art/archipelago/relevos.png")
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
# Terrain tiles follow the numbered collection. Tile 9 is from the Skull Island pack.
const TERRAIN_BY_PORT := [6, 3, 5, 8, 0, 5, 4, 2, 1, 1, 7, 9]
const TILE_SIZE := 31
static var heightfield: Image

static func relief(index: int, point: Vector3) -> float:
	if heightfield == null:
		heightfield = HEIGHTS.get_image()
	var x := clampf(15.0 + point.x * 1.16, 0, 30)
	var y := clampf(15.0 - (point.z + 10.0) * 1.25, 0, 30)
	var column := floori(x)
	var row := floori(y)
	var next_column := mini(column + 1, TILE_SIZE - 1)
	var next_row := mini(row + 1, TILE_SIZE - 1)
	var origin: int = TERRAIN_BY_PORT[index] * TILE_SIZE
	var upper := lerpf(heightfield.get_pixel(column, origin + row).r,
		heightfield.get_pixel(next_column, origin + row).r, x - column)
	var lower := lerpf(heightfield.get_pixel(column, origin + next_row).r,
		heightfield.get_pixel(next_column, origin + next_row).r, x - column)
	return lerpf(upper, lower, y - row)

static func place(parent: Node3D, shape: Mesh, point: Vector3, dimensions: Vector3, yaw: float = 0.0) -> void:
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.position = point
	piece.scale = dimensions
	piece.rotation.y = yaw
	parent.add_child(piece)
