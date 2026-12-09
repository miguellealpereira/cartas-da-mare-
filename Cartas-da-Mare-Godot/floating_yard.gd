extends RefCounted

const CRAFT = preload("res://mesh_craft.gd")
const MODELS = preload("res://imported_models.gd")
const SHED = preload("res://art/models/boathouse.glb")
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
	var metal := Color("#546065")
	var rust := Color("#965941")
	var wood := Color("#936f4d")
	var frame := CRAFT.new()
	for x in [-8.8, 8.8]:
		frame.taper([Vector3(x, -0.18, -15.4), Vector3(x, -0.18, 0.2)], [2.1, 2.1], metal, 10)
		for z in [-12.6, -7.6, -2.6]:
			frame.taper([Vector3(x, -0.18, z - 0.22), Vector3(x, -0.18, z + 0.22)], [2.18, 2.18], rust, 10)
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
	frame.box(Vector3(3.1, 7.80, -3.7), Vector3(7.8, 0.32, 0.48), rust)
	frame.taper([Vector3(6.6, 5.75, -3.7), Vector3(2.4, 7.8, -3.7)], [0.18, 0.18], metal, 4)
	frame.taper([Vector3(0.3, 7.8, -3.7), Vector3(0.3, 4.16, -3.7)], [0.035, 0.035], Color("#383936"), 5)
	frame.taper([Vector3(0.3, 4.16, -3.7), Vector3(0.3, 3.75, -3.7), Vector3(0.56, 3.71, -3.7), Vector3(0.65, 3.95, -3.7)], [0.09, 0.09, 0.09, 0.07], metal, 6)
	CRAFT.attach(game, island, frame.finish(), "Pontões de aço, assoalho e guindaste", 0.48)
	MODELS.place(SHED, island, Vector3(-4.5, 0.93, -9.9), Vector3(1.45, 1.15, 1.25))
	MODELS.place(JETTY, island, Vector3(0, -0.03, 5.45), Vector3(1.58, 0.8, 1.18))
	for x: float in [-8.4, 8.3]:
		MODELS.place(CRATE, island, Vector3(x, 1.02, -3.2), Vector3.ONE * 0.8, x * 0.24)
		game.add_harbor_lamp(island, Vector3(x, 2.34, -3.0), 9.0, 1.45)
	for x: float in [-1.1, 1.1]:
		game.block(island, Vector3(x, 0.77, 5.8), Vector3(0.18, 0.86, 0.18), "#725840")
		game.add_harbor_lamp(island, Vector3(x, 1.2, 5.8), 7.0, 1.4)
	var center := Vector2(island.position.x, island.position.z)
	game.harbor_collision.add_dock(Rect2(center + Vector2(-10.8, -15.8) * game.ISLAND_SCALE, Vector2(21.6, 16.4) * game.ISLAND_SCALE))
	game.harbor_collision.add_dock(Rect2(center + Vector2(-1.4, 0.6) * game.ISLAND_SCALE, Vector2(2.8, 5.8) * game.ISLAND_SCALE))
