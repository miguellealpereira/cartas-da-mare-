extends RefCounted

const PINE = preload("res://art/models/pine.glb")
const COTTAGE = preload("res://art/models/cottage.glb")
const ORCHARD = preload("res://art/models/orchard.glb")
const MODELS = preload("res://imported_models.gd")

static func tree(parent: Node3D, position: Vector3, seed_: int, orchard: bool, size_: float) -> void:
	var dimensions := Vector3(0.65, 0.95, 0.66) if orchard else Vector3(0.29, 0.30, 0.29)
	MODELS.place(ORCHARD if orchard else PINE, parent, position, dimensions * size_, seed_ * 1.38)

static func timber_cottage(parent: Node3D, position: Vector3, size_: float, yaw: float) -> void:
	var cottage := COTTAGE.instantiate() as Node3D
	cottage.name = "Casa enxaimel"
	parent.add_child(cottage)
	cottage.position = position
	cottage.scale = Vector3.ONE * 0.51 * size_
	cottage.rotation.y = yaw
