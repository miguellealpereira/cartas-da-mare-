extends RefCounted

const CRAFT = preload("res://mesh_craft.gd")
const TIMBER := Color("#614737")
const IVORY := Color("#e7d4a6")

static func build(game: Node3D, island: Node3D, kind: String) -> void:
	var mesh := CRAFT.new()
	var title: String
	match kind:
		"home":
			title = "Retalhos da Iara"
			var left := Vector3(-6.5, 7.15, -5.9)
			var right := Vector3(-0.7, 6.8, -5.6)
			for top in [left, right]:
				mesh.taper([Vector3(top.x, 3.02, top.z), top], [0.13, 0.085], TIMBER, 6)
			var palette := [Color("#ba6753"), IVORY, Color("#588584"), Color("#bf944d")]
			for i in 8:
				var start := cloth_line(left, right, float(i) / 8.0)
				var end := cloth_line(left, right, float(i + 1) / 8.0)
				mesh.taper([start, end], [0.023, 0.023], TIMBER, 5)
				var mid := start.lerp(end, 0.48)
				var tip := mid + Vector3(0.12, -0.68 - 0.20 * float(i % 3), 0.22)
				var color: Color = palette[i % palette.size()]
				mesh.triangle(start, end, tip, color, Vector3.BACK)
				mesh.triangle(start, end, tip, color.darkened(0.18), Vector3.FORWARD)
		"workshop":
			title = "Pórtico do Estaleiro das Conchas"
			var steel := Color("#456564")
			for x in [1.8, 6.0]:
				mesh.box(Vector3(x, 5.35, -5.55), Vector3(0.37, 4.4, 0.4), steel)
				mesh.box(Vector3(x, 3.62, -5.55), Vector3(0.56, 0.43, 0.57), TIMBER)
				mesh.taper([Vector3(x, 5.9, -5.55), Vector3(3.9, 7.46, -5.55)], [0.16, 0.16], steel, 4)
			mesh.box(Vector3(3.9, 7.45, -5.55), Vector3(4.7, 0.37, 0.44), Color("#a46743"))
			mesh.taper([Vector3(3.9, 7.35, -5.55), Vector3(3.9, 5.95, -5.55)], [0.04, 0.04], TIMBER, 5)
			mesh.ellipsoid(Vector3(3.9, 5.91, -5.55), Vector3(0.30, 0.24, 0.22), Color("#c89758"), 8, 4)
		"lantern":
			title = "Pomar de lampiões"
			for i in 4:
				var x := 2.0 + i * 1.21
				var z := -5.0 - i * 0.6
				var height := 5.03 + float(i % 2) * 0.6
				mesh.taper([Vector3(x, 3.18, z), Vector3(x, height + 0.5, z),
					Vector3(x, height + 0.66, z + 0.34), Vector3(x, height + 0.41, z + 0.55)],
					[0.092, 0.084, 0.063, 0.043], TIMBER, 6)
				game.add_harbor_lamp(island, Vector3(x, height, z + 0.55), 5.2, 0.95)
		_:
			return
	CRAFT.attach(game, island, mesh.finish(), title, 0.48)

static func cloth_line(left: Vector3, right: Vector3, t: float) -> Vector3:
	return left.lerp(right, t) - Vector3.UP * 0.67 * sin(t * PI)

static func mark_boat(game: Node3D, hull: Node3D) -> void:
	var mesh := CRAFT.new()
	for side: float in [-1.0, 1.0]:
		var point := Vector3(-0.69, 0.52, side * 0.643)
		mesh.box(point, Vector3(0.51, 0.23, 0.034), Color("#284a51"))
		var sign := Label3D.new()
		sign.text = "CORREIO"
		sign.font_size = 46
		sign.outline_size = 0
		sign.pixel_size = 0.0017
		sign.modulate = IVORY
		sign.position = point + Vector3(0, 0, side * 0.020)
		sign.rotation.y = PI if side < 0.0 else 0.0
		hull.add_child(sign)
	CRAFT.attach(game, hull, mesh.finish(), "Placas do barco do correio", 0.35)
