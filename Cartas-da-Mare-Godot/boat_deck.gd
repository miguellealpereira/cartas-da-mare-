extends RefCounted

const CRAFT = preload("res://mesh_craft.gd")
const SECTIONS := [
	Vector2(-2.03, 0.52), Vector2(-1.79, 0.69), Vector2(-1.28, 0.73),
	Vector2(0.52, 0.75), Vector2(1.19, 0.62), Vector2(1.64, 0.47),
	Vector2(1.94, 0.31), Vector2(2.17, 0.12)
]

static func build(game: Node3D, hull: Node3D) -> void:
	var timber := CRAFT.new()
	var shadow := Color("#51392c")
	var palette := [Color("#9c714e"), Color("#a37955"), Color("#906747"), Color("#ad815c")]
	for i in range(SECTIONS.size() - 1):
		var first: Vector2 = SECTIONS[i]
		var last: Vector2 = SECTIONS[i + 1]
		timber.quad(Vector3(first.x, 0.296, -first.y), Vector3(first.x, 0.296, first.y),
			Vector3(last.x, 0.296, last.y), Vector3(last.x, 0.296, -last.y), shadow, Vector3.UP)
		for plank in 7:
			var u := lerpf(-1.0, 1.0, float(plank) / 7.0)
			var v := lerpf(-1.0, 1.0, float(plank + 1) / 7.0)
			var seam := 0.008
			timber.quad(Vector3(first.x + seam, 0.302, first.y * u + seam),
				Vector3(first.x + seam, 0.302, first.y * v - seam),
				Vector3(last.x - seam, 0.302, last.y * v - seam),
				Vector3(last.x - seam, 0.302, last.y * u + seam),
				palette[(plank + i * 3) % palette.size()], Vector3.UP)
	CRAFT.attach(game, hull, timber.finish(), "Convés contínuo de madeira", 0.44)
