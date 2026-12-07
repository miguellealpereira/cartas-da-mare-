extends Node3D

const MODEL = preload("res://art/models/coastal_fishing_boat.glb")
const CRAFT = preload("res://mesh_craft.gd")
const MODELS = preload("res://imported_models.gd")
const PASSAGE_TIME := 23.0

var random := RandomNumberGenerator.new()
var density := 0.0
var fog_target := 0.0
var until_change := -1.0
var until_ship := INF
var elapsed := PASSAGE_TIME
var start := Vector3.ZERO
var course := Vector3.ZERO
var ship: Node3D
var shade := StandardMaterial3D.new()

func _ready() -> void:
	random.randomize()
	ship = Node3D.new()
	add_child(ship)
	var silhouette := MODELS.place(MODEL, ship, Vector3(0, -0.26, 0), Vector3(1.15, 1.0, 1.40), PI / 2.0)
	var canvas := CRAFT.new()
	canvas.box(Vector3(0.15, 2.56, 0.0), Vector3(0.09, 3.8, 0.09), Color.WHITE)
	canvas.box(Vector3(0.12, 3.94, 0.0), Vector3(0.10, 0.10, 3.24), Color.WHITE)
	var left_top := Vector3(0.09, 3.9, -1.55)
	var right_top := Vector3(0.10, 3.9, 1.55)
	var belly := Vector3(0.53, 3.12, 0.0)
	canvas.triangle(left_top, right_top, belly, Color.WHITE, Vector3.RIGHT)
	canvas.triangle(left_top, belly, Vector3(0.18, 1.86, -1.26), Color.WHITE, Vector3.RIGHT)
	canvas.triangle(belly, right_top, Vector3(0.18, 2.35, 1.43), Color.WHITE, Vector3.RIGHT)
	canvas.triangle(Vector3(0.18, 1.86, -1.26), belly, Vector3(0.22, 2.16, 0.93), Color.WHITE, Vector3.RIGHT)
	var sail := MeshInstance3D.new()
	sail.mesh = canvas.finish()
	sail.material_override = shade
	sail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ship.add_child(sail)
	shade.cull_mode = BaseMaterial3D.CULL_DISABLED
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	shade.albedo_color = Color("#adcadc")
	for mesh in silhouette.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = shade
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ship.hide()

func tick(game: Node3D, delta: float, darkness: float) -> void:
	if game.title_open or darkness < 0.69:
		until_change = -1.0
		fog_target = 0.0
		elapsed = PASSAGE_TIME
		ship.hide()
	else:
		if until_change < 0.0:
			until_change = random.randf_range(12.0, 72.0)
		until_change -= delta
		if until_change <= 0.0:
			if fog_target > 0.1:
				fog_target = 0.0
				until_change = random.randf_range(25.0, 51.0)
			else:
				fog_target = random.randf_range(0.68, 1.0)
				until_change = random.randf_range(29.0, 52.0)
				until_ship = random.randf_range(7.0, 18.0) if random.randf() < 0.60 else INF
		if density > 0.45 and not ship.visible:
			until_ship -= delta
			if until_ship <= 0.0:
				until_ship = INF if launch(game) else 5.0
	density = lerpf(density, fog_target, 1.0 - exp(-delta * 0.38))
	if not ship.visible:
		return
	elapsed += delta
	if elapsed >= PASSAGE_TIME:
		ship.hide()
		return
	ship.position = start + course * elapsed
	ship.position.y = game.wave(ship.position) + 0.08
	ship.rotation.x = sin(elapsed * 0.86) * 0.032
	shade.albedo_color.a = 0.69 * smoothstep(0.0, 4.6, elapsed) * (1.0 - smoothstep(14.0, PASSAGE_TIME, elapsed))

func launch(game: Node3D) -> bool:
	var facing: Vector3 = game.forward(game.camera_heading)
	var side := Vector3(-facing.z, 0.0, facing.x)
	for attempt in 5:
		var direction := 1.0 if random.randf() > 0.5 else -1.0
		var midpoint: Vector3 = game.boat.position + facing * random.randf_range(27.0, 42.0)
		var crossing := side * direction * random.randf_range(1.55, 2.05) + facing * 0.58
		var origin := midpoint - crossing * (PASSAGE_TIME * 0.42)
		var open_water := true
		for i in 8:
			if not game.can_sail(origin + crossing * (PASSAGE_TIME * i / 7.0), false):
				open_water = false
				break
		if not open_water:
			continue
		start = origin
		course = crossing
		elapsed = 0.0
		ship.position = start
		ship.rotation.y = atan2(-course.z, course.x)
		shade.albedo_color.a = 0.0
		ship.show()
		return true
	return false
