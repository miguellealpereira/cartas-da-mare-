extends RefCounted

const CRAFT = preload("res://mesh_craft.gd")
const MODELS = preload("res://imported_models.gd")
const LANTERN = preload("res://art/models/lantern.glb")
const JETTY = preload("res://art/models/jetty.glb")
const CRATE = preload("res://art/models/crate.glb")
const PAINTS := {
	"original": {"name": "Pintura original", "color": Color.WHITE, "cost": 0},
	"copper": {"name": "Cobre queimado", "color": Color("#bf8167"), "cost": 4},
	"algae": {"name": "Verde de maré", "color": Color("#83ad89"), "cost": 4},
	"blue": {"name": "Azul de cobalto", "color": Color("#7daed8"), "cost": 4},
}
const BOOST_PRICE := 8
const BOOST_TIME := 5.0
const COOLDOWN := 16.0

static func build(game: Node3D, island: Node3D) -> void:
	var metal := Color("#344649")
	var rust := Color("#a96747")
	var wood := Color("#8c684a")
	var frame := CRAFT.new()
	for x in [-8.8, 8.8]:
		frame.taper([Vector3(x, -0.48, -15.8), Vector3(x, -0.32, -14.6), Vector3(x, -0.22, -12.9),
			Vector3(x, -0.22, -2.1), Vector3(x, -0.37, -0.4), Vector3(x, -0.48, 0.5)],
			[0.05, 1.35, 2.1, 2.1, 1.38, 0.05], metal, 12)
		for z in [-12.6, -7.6, -2.6]:
			frame.taper([Vector3(x, -0.18, z - 0.22), Vector3(x, -0.18, z + 0.22)], [2.18, 2.18], rust, 10)
	frame.box(Vector3(0, 0.70, -8.08), Vector3(20.96, 0.20, 13.88), wood.darkened(0.22))
	for n in 28:
		var z := -14.8 + n * 0.49
		frame.box(Vector3(0, 0.87, z), Vector3(21.0, 0.23, 0.47), wood.darkened(float(n % 5) * 0.035))
	for x in [-10.5, 10.5]:
		for z in [-14.4, -10.6, -6.8, -3.0, -1.5]:
			frame.box(Vector3(x, 1.6, z), Vector3(0.20, 1.49, 0.22), metal)
		frame.box(Vector3(x, 2.22, -8.0), Vector3(0.13, 0.15, 13.2), rust)
		frame.box(Vector3(x, 1.72, -8.0), Vector3(0.11, 0.11, 13.0), metal)
	for z in [-10.9, -3.7]:
		frame.box(Vector3(6.6, 4.51, z), Vector3(0.49, 7.14, 0.49), rust)
		frame.taper([Vector3(6.6, 2.0, z - 1.3), Vector3(6.6, 4.1, z)], [0.17, 0.17], metal, 4)
	frame.taper([Vector3(7.0, 2.05, -10.9), Vector3(7.0, 7.64, -3.7)], [0.14, 0.14], rust, 4)
	frame.taper([Vector3(7.0, 2.05, -3.7), Vector3(7.0, 7.64, -10.9)], [0.14, 0.14], rust, 4)
	frame.box(Vector3(6.6, 7.8, -7.3), Vector3(0.50, 0.31, 7.8), metal)
	frame.ellipsoid(Vector3(0.3, 7.59, -3.7), Vector3(0.32, 0.32, 0.20), metal, 10, 4)
	frame.box(Vector3(3.1, 7.80, -3.7), Vector3(7.8, 0.32, 0.48), rust)
	frame.taper([Vector3(6.6, 5.75, -3.7), Vector3(2.4, 7.8, -3.7)], [0.18, 0.18], metal, 4)
	frame.taper([Vector3(0.3, 7.8, -3.7), Vector3(0.3, 4.16, -3.7)], [0.035, 0.035], Color("#383936"), 5)
	frame.taper([Vector3(0.3, 4.16, -3.7), Vector3(0.3, 3.75, -3.7), Vector3(0.56, 3.71, -3.7), Vector3(0.65, 3.95, -3.7)], [0.09, 0.09, 0.09, 0.07], metal, 6)
	CRAFT.attach(game, island, frame.finish(), "Pontões de aço, assoalho e guindaste", 0.48)
	build_workshop(game, island)
	MODELS.place(JETTY, island, Vector3(0, -0.03, 5.45), Vector3(1.58, 0.8, 1.18))
	for x: float in [-8.4, 8.3]:
		MODELS.place(CRATE, island, Vector3(x, 1.02, -3.2), Vector3.ONE * 0.8, x * 0.24)
		game.block(island, Vector3(x, 1.65, -3.0), Vector3(0.15, 1.35, 0.15), "#584531")
		hang_lamp(game, island, Vector3(x, 2.30, -3.0))
	for x: float in [-1.1, 1.1]:
		game.block(island, Vector3(x, 0.77, 5.8), Vector3(0.18, 0.86, 0.18), "#725840")
		hang_lamp(game, island, Vector3(x, 1.2, 5.8))
	var center := Vector2(island.position.x, island.position.z)
	game.harbor_collision.add_dock(Rect2(center + Vector2(-10.8, -15.8) * game.ISLAND_SCALE, Vector2(21.6, 16.4) * game.ISLAND_SCALE))
	game.harbor_collision.add_dock(Rect2(center + Vector2(-1.4, 0.6) * game.ISLAND_SCALE, Vector2(2.8, 5.8) * game.ISLAND_SCALE))

static func hang_lamp(game: Node3D, island: Node3D, point: Vector3) -> void:
	var lantern := MODELS.place(LANTERN, island, point, Vector3.ONE * 0.85)
	game.light_lantern(lantern)
	game.add_harbor_lamp(island, point + Vector3.UP * 0.14, 7.5, 1.6)

static func build_workshop(game: Node3D, island: Node3D) -> void:
	var wall := Color("#53746a")
	var trim := Color("#cab18a")
	var roof := Color("#a3664f")
	var steel := Color("#3c4844")
	var joinery := CRAFT.new()
	joinery.box(Vector3(-5.1, 2.53, -12.70), Vector3(9.14, 3.00, 0.10), wall)
	joinery.box(Vector3(-9.70, 2.53, -8.10), Vector3(0.10, 3.00, 9.15), wall)
	joinery.box(Vector3(-0.50, 2.53, -8.10), Vector3(0.10, 3.00, 9.15), wall)
	joinery.box(Vector3(-7.6, 2.53, -3.50), Vector3(4.18, 3.00, 0.11), wall)
	joinery.box(Vector3(-1.4, 2.53, -3.50), Vector3(1.88, 3.00, 0.11), wall)
	joinery.box(Vector3(-4.55, 3.72, -3.5), Vector3(2.11, 0.60, 0.12), wall)
	for j in 11:
		var y := 1.13 + j * 0.27
		var board := wall.lightened(fmod(j * 0.037, 0.16))
		joinery.box(Vector3(-5.1, y, -12.7), Vector3(9.2, 0.269, 0.18), board)
		joinery.box(Vector3(-9.7, y, -8.1), Vector3(0.18, 0.269, 9.2), board)
		joinery.box(Vector3(-0.5, y, -8.1), Vector3(0.18, 0.269, 9.2), board)
		joinery.box(Vector3(-7.6, y, -3.5), Vector3(4.2, 0.269, 0.16), board)
		joinery.box(Vector3(-1.4, y, -3.5), Vector3(1.9, 0.269, 0.16), board)
		if j > 7:
			joinery.box(Vector3(-4.55, y, -3.5), Vector3(2.10, 0.269, 0.16), board)
	for x: float in [-9.7, -5.52, -3.49, -0.50]:
		joinery.box(Vector3(x, 2.52, -3.38), Vector3(0.18, 3.14, 0.20), trim)
	joinery.box(Vector3(-5.1, 4.18, -3.34), Vector3(9.55, 0.26, 0.24), trim)
	joinery.box(Vector3(-7.4, 2.55, -3.365), Vector3(2.60, 1.47, 0.18), trim)
	for x: float in [-8.22, -7.41, -6.60]:
		for y: float in [2.22, 2.88]:
			game.block(island, Vector3(x, y, -3.23), Vector3(0.73, 0.58, 0.06), "#c48e45", 1.4)
	joinery.box(Vector3(-4.53, 2.05, -3.66), Vector3(1.81, 2.1, 0.21), steel)
	for z: float in [-12.9, -3.28]:
		var outward := Vector3.FORWARD if z < -8.0 else Vector3.BACK
		joinery.triangle(Vector3(-10.0, 4.12, z), Vector3(-5.10, 6.035, z),
			Vector3(-0.22, 4.12, z), wall.darkened(0.05), outward)
	for side: float in [-1.0, 1.0]:
		var ridge_under := Vector3(-5.10, 5.99, -13.25)
		var eave_under := Vector3(-5.10 + side * 5.19, 4.15, -13.25)
		var lengthwise := Vector3.BACK * 10.52
		joinery.quad(ridge_under, eave_under, eave_under + lengthwise, ridge_under + lengthwise, roof.darkened(0.30), Vector3.DOWN)
		joinery.quad(ridge_under, ridge_under + Vector3.UP * 0.09, eave_under + Vector3.UP * 0.09, eave_under, trim, Vector3.FORWARD)
		joinery.quad(ridge_under + lengthwise, eave_under + lengthwise, eave_under + lengthwise + Vector3.UP * 0.09,
			ridge_under + lengthwise + Vector3.UP * 0.09, trim, Vector3.BACK)
		for i in 24:
			var z := -13.25 + i * 0.438
			var ridge := Vector3(-5.1, 6.08, z)
			var eave := Vector3(-5.1 + side * 5.2, 4.24, z)
			var out := Vector3.BACK * 0.445
			var patina := roof.darkened(fmod(i * 0.086, 0.24))
			joinery.quad(ridge, ridge + out, eave + out, eave, patina, Vector3.UP)
			joinery.taper([ridge, eave], [0.036, 0.041], patina.lightened(0.035), 5)
	joinery.taper([Vector3(-5.1, 6.11, -13.34), Vector3(-5.1, 6.11, -2.67)], [0.14, 0.14], roof.darkened(0.13), 8)
	joinery.box(Vector3(-3.03, 5.3, -9.0), Vector3(0.57, 2.8, 0.59), steel)
	joinery.taper([Vector3(-3.03, 6.70, -9.0), Vector3(-3.03, 6.98, -9.0)], [0.43, 0.43], steel, 8)
	joinery.box(Vector3(-4.5, 3.57, -3.21), Vector3(3.25, 0.64, 0.17), steel)
	for x: float in [-9.5, -0.69]:
		joinery.taper([Vector3(x, 2.56, -4.07), Vector3(x, 3.42, -2.8)], [0.065, 0.065], steel, 5)
		hang_lamp(game, island, Vector3(x, 3.16, -2.84))
	var sign := Label3D.new()
	sign.text = "OFICINA DA ZITA"
	sign.font_size = 54
	sign.outline_size = 0
	sign.pixel_size = 0.0052
	sign.modulate = Color("#f0d6a0")
	sign.position = Vector3(-4.5, 3.57, -3.11)
	island.add_child(sign)
	CRAFT.attach(game, island, joinery.finish(), "Oficina de madeira com telhado de cobre", 0.63)
