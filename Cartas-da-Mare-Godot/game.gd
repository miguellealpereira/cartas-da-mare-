extends Node3D

const HARBOR_COLLISION = preload("res://harbor_collision.gd")
const LANDMARKS = preload("res://harbor_landmarks.gd")
const SKULL_ISLAND = preload("res://skull_island.gd")
const NIGHT_FOG = preload("res://night_fog.gd")
const OCEAN = preload("res://ocean_waves.gd")
const SAVE_SYSTEM = preload("res://save_system.gd")
const SAVE_PATH = "user://cartas.json"
const ADMIN_FILE = "user://cartas-admin.key"
const ADMIN_KEY_HASH = "3e79fe2025f48d01a568229a80a1797e6c51a813b608f8dba461c1d4232fa169"
const PAINT = preload("res://paint.gdshader")
const SEA = preload("res://sea.gdshader")
const SKY = preload("res://sky.gdshader")
const BEAM_SHADER = preload("res://lighthouse_beam.gdshader")
const HUD = preload("res://hud.gd")
const YARD = preload("res://floating_yard.gd")
const CINEMA = preload("res://cinema.gd")
const BOILER = preload("res://steam_boiler.gd")
const DOCK_CRAFT = preload("res://mesh_craft.gd")
const VOYAGE = preload("res://voyage.gd")
const COASTAL_MODELS = preload("res://coastal_models.gd")
const MARINE_MODELS = preload("res://marine_models.gd")
const LANDSCAPE = preload("res://landscape.gd")
const ARCHIPELAGO = preload("res://archipelago_assets.gd")
const MODELS = preload("res://imported_models.gd")
const FISHING_BOAT = preload("res://art/models/coastal_fishing_boat.glb")
const LIGHTHOUSE_MODEL = preload("res://art/models/lighthouse.glb")
const JETTY_MODEL = preload("res://art/models/jetty.glb")
const BOATHOUSE_MODEL = preload("res://art/models/boathouse.glb")
const LOGS_MODEL = preload("res://art/models/logs.glb")
const CRATE_MODEL = preload("res://art/models/crate.glb")
const BUOY_MODEL = preload("res://art/models/buoy.glb")
const COURIER_MODEL = preload("res://art/models/courier.glb")
const BELL_MODEL = preload("res://art/models/bell.glb")
const OVEN_MODEL = preload("res://art/models/oven.glb")
const LANTERN_MODEL = preload("res://art/models/lantern.glb")
const RADIO_MODEL = preload("res://art/models/radio.glb")
const SEA_RAIN = preload("res://sea_rain.gd")
const WORLD = Vector2(410, 485)
const DEPARTURE_PORT := 4
const LIGHTHOUSE_PORT := 3
const WAKE_POINTS := 10
const WAKE_LIFETIME := 1.9
const GRAPHICS_PATH := "user://graphics.cfg"
const RESOLUTION_SCALES := [0.62, 0.80, 1.0]
const LIMITS = Rect2(-650, -840, 1480, 1640)
const SKULL_PORT := 11
const YARD_PORT := 12
const DOCK_TIP := 6.4
const ISLAND_SCALE := 1.30
const BOAT_SCALE := 1.19

var data: Dictionary
var ports: Array
var postal_routes: Array
var postal_buoy: Node3D
var home_lantern: Node3D
const INITIAL_STATE := {
	"chapter": 0, "clock": 17.15, "wood": 0, "coal": 2, "coins": 5, "boiler_heat": 72.0, "steam_pressure": 0.65,
	"hull_condition": 100.0, "hull_paint": "original", "owned_paints": ["original"], "yard_supplies": false,
	"steam_economy": false, "anchored": false, "collected": [], "installed": [],
	"orchard": 0, "legend": 0, "heard": [], "sighted": {}, "target": "mail", "intro": false,
	"weather": 0.0, "storm_target": 0.0, "weather_timer": 0.0, "front_bearing": null, "panorama": false, "boarded": false,
	"sighting_places": {}, "ceramics": 0, "bells": 0, "found_relics": [],
	"dispatch": 0, "aurora_bag": false,
	"postal_route": "", "postal_observed": false, "postal_delivered": [],
	"postal_notes": [], "postal_trips": 0, "returned_letters": [],
	"guide_started": false, "known_ports": [], "known_fauna": [], "known_errands": [], "guide_seen": []
}
var state := INITIAL_STATE.duplicate(true)
var admin_snapshot: Dictionary
var test_speed := 1.0
var test_infinite_fuel := false
var test_weather := -1.0
var save_message := ""
var save_blocked := false
var save_error_reported := false
var inventory_nodes: Dictionary
var animal_nodes: Dictionary
var wildlife_dwell: Dictionary
var finishes: Dictionary
var boat: Node3D
var float_body: Node3D
var paint_materials: Array[StandardMaterial3D] = []
var boost_remaining := 0.0
var boost_cooldown := 0.0
var impact_lock := 0.0
const PAINT_SURFACE := 0
var hull_motion := Vector2.ZERO
var hull_turn_rate := 0.0
var water_drift_velocity := Vector3.ZERO
var camera: Camera3D
var lighting: DirectionalLight3D
var environment: Environment
var sky_material: ShaderMaterial
var sea_material: ShaderMaterial
var water_geometry: MeshInstance3D
var mobile_profile := OS.has_feature("mobile") or OS.get_cmdline_user_args().has("--mobile-profile")
var last_sky := Vector3(-1, -1, -1)
var last_sun := Vector3.ZERO
var sky_update_at := 0.0
var last_front := -1.0
var sea_rain: MultiMeshInstance3D
var trail_history: Array[Vector4] = []
var wake_uniform := PackedVector4Array()
var swimmer_waves := PackedVector4Array([Vector4.ZERO, Vector4.ZERO])
var wake_sample_at := 0.0
var coast_positions := PackedVector2Array()
var weather_random := RandomNumberGenerator.new()
var graphics_mode := 0
var frame_limit := 30
var smooth_edges := false
var cast_sun_shadows := false
var quality_level := 1
var quality_window := 0.0
var quality_frames := 0
var quality_good_windows := 0
var night_bank: Node3D
var beach_audio: AudioStreamPlayer
var rain_audio: AudioStreamPlayer
var surf: AudioStreamPlayer
var music: AudioStreamPlayer
var title_music: AudioStreamPlayer
var title_beam: MeshInstance3D
var beam_finish: ShaderMaterial
var restored_beacon: Material
var pilot_beacon: Material
var dock_stage: Node3D
var floating_yard: Node3D
var dock_portrait: MeshInstance3D
var dock_art: StandardMaterial3D
var dock_view_index := -1
var title_open := true
var title_elapsed := 0.0
var starting_hull_position := Vector3.ZERO
var starting_hull_heading := 0.0
var courier: Node3D
var mooring: MeshInstance3D
var voyage: Node3D
var beacon: MeshInstance3D
var beacon_unlit: Material
var beam: SpotLight3D
var bow_lamp: SpotLight3D
var chimney_smoke: CPUParticles3D
var emergency_canvas: MeshInstance3D
var on_emergency_sail := false
var lamp_pivot: Node3D
var lamp_angle := Vector2.ZERO
var lamp_velocity := Vector2.ZERO
var prior_lamp_speed := 0.0
var harbor_collision := HARBOR_COLLISION.new()
var harbor_lights: Array[OmniLight3D] = []
var skull_position := Vector3.ZERO
var skull_weather := 0.0
var skull_music: AudioStreamPlayer
var skull_thunder: AudioStreamPlayer3D
var skull_bolt: MeshInstance3D
var flash := 0.0
var next_strike := 1.5
var hud: CanvasLayer
var heading := -2.50
var speed := 0.0
var time := 0.0
var orbit := 0.0
var camera_heading := -2.50
var camera_look := Vector3.ZERO
var lookout := 0.0
var save_timer := 0.0
var clock_timer := 0.0
var film: Dictionary
var film_mix := 0.0
var film_frame_debt := 0.0
var chasing := false

func _ready() -> void:
	get_tree().quit_on_go_back = false
	load_graphics()
	data = JSON.parse_string(FileAccess.get_file_as_string("res://world.json"))
	ports = data.ports
	postal_routes = JSON.parse_string(FileAccess.get_file_as_string("res://postal_routes.json"))
	skull_position = at(ports[SKULL_PORT])
	skull_bolt = SKULL_ISLAND.bolt(self)
	for i in LANDSCAPE.SHAPES.size():
		var center := at(ports[i]) - Vector3(0, 0, 10) * ISLAND_SCALE
		coast_positions.append(Vector2(center.x, center.z))
	weather_random.randomize()
	build_sky()
	build_sea()
	apply_graphics()
	for i in ports.size():
		build_port(ports[i], i)
	build_pickups()
	build_wildlife()
	build_boat()
	build_courier()
	build_mooring()
	build_title_beam()
	build_dock_stage()
	night_bank = NIGHT_FOG.new()
	add_child(night_bank)
	restore()
	if state.front_bearing == null:
		state.front_bearing = weather_random.randf_range(-PI,PI)
	if not state.boarded:
		boat.position = at(ports[DEPARTURE_PORT]) + Vector3(3.7,0.0,5.8) * ISLAND_SCALE
		var departure := at(ports[0]) - boat.position
		heading = atan2(departure.z, departure.x)
	starting_hull_position = boat.position
	starting_hull_heading = heading
	place_title_boat()
	voyage = VOYAGE.new()
	voyage.program = sea_material
	add_child(voyage)
	if state.weather_timer <= 0.0:
		state.weather_timer = weather_random.randf_range(45.0, 90.0)
	camera = Camera3D.new()
	camera.fov = 67
	lookout = 1.0 if state.panorama else 0.0
	camera_look = boat.position + forward(heading) * 3.0 + Vector3.UP * 1.35
	camera.near = 0.62
	camera.far = 820
	add_child(camera)
	camera.make_current()
	sea_rain = SEA_RAIN.new()
	sea_rain.configure(mobile_profile)
	add_child(sea_rain)
	hud = HUD.new()
	hud.game = self
	add_child(hud)
	update_lamps()
	hud.show_title()
	_physics_process(0.0)
	if DisplayServer.get_name() != "headless":
		surf = ambient_loop(preload("res://audio/sea.ogg"), -23.0)
		beach_audio = ambient_loop(preload("res://audio/beach.ogg"), -70.0)
		rain_audio = ambient_loop(preload("res://audio/rain.ogg"), -70.0)
		music = AudioStreamPlayer.new()
		var melody: AudioStreamOggVorbis = preload("res://audio/long-stroll.ogg")
		melody.loop = true
		music.stream = melody
		music.volume_db = -17.5
		add_child(music)
		title_music = AudioStreamPlayer.new()
		var theme: AudioStreamOggVorbis = preload("res://audio/floating-cities.ogg")
		theme.loop = true
		title_music.stream = theme
		title_music.volume_db = -14.0
		add_child(title_music)
		skull_music = AudioStreamPlayer.new()
		var approach := preload("res://audio/dark-walk.ogg")
		approach.loop = true
		skull_music.stream = approach
		add_child(skull_music)
		skull_thunder = AudioStreamPlayer3D.new()
		skull_thunder.stream = preload("res://caveira-thunder.wav")
		skull_thunder.unit_size = 76.0
		skull_thunder.max_distance = 290.0
		add_child(skull_thunder)
		title_music.play()

func ambient_loop(stream: AudioStreamOggVorbis, level: float) -> AudioStreamPlayer:
	var channel := AudioStreamPlayer.new()
	stream.loop = true
	channel.stream = stream
	channel.volume_db = level
	add_child(channel)
	channel.play()
	return channel

func place_title_boat() -> void:
	var port := at(ports[LIGHTHOUSE_PORT])
	boat.position = port + Vector3(3.65,0,5.85) * ISLAND_SCALE
	heading = -2.01
	camera_heading = heading
	courier.hide()

func build_courier() -> void:
	courier = Node3D.new()
	courier.position = at(ports[DEPARTURE_PORT]) + Vector3(0,0.88,-1.10) * ISLAND_SCALE
	courier.rotation.y = 0.73
	add_child(courier)
	MODELS.place(COURIER_MODEL, courier, Vector3(0, 0.82, 0), Vector3.ONE * 0.86)

func build_mooring() -> void:
	var rope := CylinderMesh.new()
	rope.top_radius = .025
	rope.bottom_radius = .025
	rope.height = 1.0
	rope.radial_segments = 5
	rope.rings = 0
	mooring = model(self,rope,Vector3.ZERO,"#ad8862",0.15)
	mooring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func update_mooring() -> void:
	mooring.visible = title_open or not state.boarded
	if not mooring.visible:
		return
	var port := at(ports[LIGHTHOUSE_PORT if title_open else DEPARTURE_PORT])
	var cleat := port + Vector3(1.45, 1.13, DOCK_TIP - 0.38) * ISLAND_SCALE
	var tie := float_body.to_global(Vector3(1.91,0.55,0))
	var line := cleat - tie
	mooring.position = (cleat + tie) * 0.5
	mooring.transform.basis = Basis(Quaternion(Vector3.UP,line.normalized())).scaled_local(Vector3(1,line.length(),1))

func build_title_beam() -> void:
	var geometry := SurfaceTool.new()
	geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv := [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
	for blade in 3:
		var axis := Vector3(0,cos(blade * TAU/6.0)*0.72,sin(blade * TAU/6.0))
		var points := [-axis*0.72,axis*0.72,Vector3(63,-1.4,0)+axis*7.2,Vector3(63,-1.4,0)-axis*7.2]
		for i in [0,1,2,0,2,3]:
			geometry.set_uv(uv[i])
			geometry.add_vertex(points[i])
	title_beam = MeshInstance3D.new()
	title_beam.position = beacon.global_position
	title_beam.mesh = geometry.commit()
	beam_finish = ShaderMaterial.new()
	beam_finish.shader = BEAM_SHADER
	title_beam.material_override = beam_finish
	restored_beacon = material("#ffd079", 0.2, 2.0)
	pilot_beacon = material("#ffb765", 0.2, 0.8)
	title_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(title_beam)

func build_dock_stage() -> void:
	dock_stage = Node3D.new()
	add_child(dock_stage)
	# A shelter at the end of the pier sits in the same space as the island and water.
	block(dock_stage,Vector3(0.0,2.52,-0.24),Vector3(3.04,3.53,0.15),"#273b38")
	for x in [-1.61,1.61]:
		block(dock_stage,Vector3(x,2.05,0.06),Vector3(0.22,4.85,0.31),"#6f5743")
		block(dock_stage,Vector3(x,0.42,0.07),Vector3(0.31,0.36,0.35),"#554837")
	block(dock_stage,Vector3(0,4.36,0.02),Vector3(3.54,0.26,0.45),"#816c50")
	var trim := DOCK_CRAFT.new()
	trim.box(Vector3(0, 4.44, -0.12), Vector3(3.84, 0.12, 1.02), Color("#354e4e"))
	var shingles := [Color("#416367"), Color("#547777"), Color("#4b6869")]
	for row in 4:
		for column in 14:
			var x := (column - 6.5) * 0.276
			var z := (row - 1.5) * 0.26 - 0.12
			var y := 4.53 - z * 0.17 + sin(column * 2.9) * 0.017
			trim.box(Vector3(x, y, z), Vector3(0.269, 0.105, 0.273), shingles[(column + row) % 3])
	for side in [-1.0, 1.0]:
		var brace := [Vector3(side * 1.62, 3.71, 0.12), Vector3(side * 1.27, 4.31, 0.12)]
		trim.taper(brace, [0.067, 0.067], Color("#755747"), 4)
		trim.box(Vector3(side * 1.61, 1.11, 0.07), Vector3(0.25, 0.14, 0.34), Color("#4b6262"))
	DOCK_CRAFT.attach(self, dock_stage, trim.finish(), "Telhas e ferragens do cais", 0.37)
	for n in 7:
		block(dock_stage,Vector3(0,.71,-0.30+n*.20),Vector3(3.53,.17,.201),"#9a7853")
	dock_art = StandardMaterial3D.new()
	dock_art.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dock_art.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	dock_art.alpha_scissor_threshold = .35
	dock_art.cull_mode = BaseMaterial3D.CULL_DISABLED
	var canvas := QuadMesh.new()
	canvas.size = Vector2(3.00, 3.28)
	dock_portrait = MeshInstance3D.new()
	dock_portrait.mesh = canvas
	dock_portrait.position = Vector3(0, 2.42, 0.08)
	dock_portrait.material_override = dock_art
	dock_portrait.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dock_stage.add_child(dock_portrait)
	dock_stage.hide()

func view_dock(index: int, resident: String = "") -> void:
	var changed := dock_view_index != index
	dock_view_index = index
	speed = 0.0
	chasing = false
	water_drift_velocity = Vector3.ZERO
	position_dock_stage(index)
	dock_stage.visible = not resident.is_empty()
	if dock_stage.visible:
		var extension := "svg" if resident == "lidia" else "webp"
		var portrait_path := "res://art/residents/%s.%s" % [resident, extension]
		var portrait: Texture2D = load(portrait_path) if ResourceLoader.exists(portrait_path) else null
		dock_art.albedo_texture = portrait
		dock_stage.visible = portrait != null
		var warmth := Color("#ffeed0") if resident == "zita" else Color("#fff0db")
		dock_art.albedo_color = warmth.lerp(Color("#9daec6"), current_weather() * 0.48)
	if changed:
		update_camera(0.0)

func position_dock_stage(index: int) -> void:
	var offset := Vector3(-1.87, 0, 4.95)
	dock_stage.rotation = Vector3(0, 0.34, 0)
	if index == YARD_PORT:
		dock_stage.global_position = floating_yard.to_global(offset)
		dock_stage.global_basis = floating_yard.global_basis.orthonormalized() * Basis(Vector3.UP, 0.34)
	else:
		dock_stage.position = at(ports[index]) + offset * ISLAND_SCALE

func leave_dock() -> void:
	if dock_view_index < 0:
		return
	dock_view_index = -1
	dock_stage.hide()
	camera_look = boat.position + forward(camera_heading)*3.2 + Vector3.UP*1.3

func enter_game() -> void:
	if not title_open:
		return
	title_open = false
	sea_material.set_shader_parameter("title_sea", 0.0)
	sky_material.set_shader_parameter("title_sky", 0.0)
	boat.position = starting_hull_position
	heading = starting_hull_heading
	camera_heading = heading
	orbit = 0.0
	camera_look = boat.position + forward(heading) * 3.0 + Vector3.UP * 1.35
	camera.position = boat.position - forward(heading) * 8.5 + Vector3.UP * 3.2
	if title_music != null:
		title_music.stop()
		music.play()
	courier.visible = not state.boarded
	hud.close_title()
	update_lamps()
	if not state.intro and state.chapter == 0:
		start_film(data.prologue.title, data.prologue.lines, -1, "PRÓLOGO")
	else:
		hud.refresh()

func at(point: Dictionary) -> Vector3:
	return Vector3((float(point.x) - 0.5) * WORLD.x, 0, (float(point.y) - 0.5) * WORLD.y)

func material(tint: String, grain: float = 0.7, glow: float = 0.0) -> ShaderMaterial:
	var key := "%s/%s/%s" % [tint, grain, glow]
	if not finishes.has(key):
		var finish := ShaderMaterial.new()
		finish.shader = PAINT
		finish.set_shader_parameter("finish", Color(tint))
		finish.set_shader_parameter("grain", grain)
		finish.set_shader_parameter("glow", glow)
		finishes[key] = finish
	return finishes[key]

func model(parent: Node3D, shape: Mesh, position: Vector3, tint: String, grain: float = 0.7, glow: float = 0.0) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.material_override = material(tint, grain, glow)
	part.position = position
	parent.add_child(part)
	return part

func block(parent: Node3D, position: Vector3, dimensions: Vector3, tint: String, glow: float = 0.0) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = dimensions
	return model(parent, shape, position, tint, 0.8, glow)

func cone(parent: Node3D, position: Vector3, lower: float, upper: float, height: float, tint: String, sides: int = 7, glow: float = 0.0) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = upper
	shape.bottom_radius = lower
	shape.height = height
	shape.radial_segments = sides
	shape.rings = 0
	return model(parent, shape, position, tint, 0.82, glow)

func facets(parent: Node3D, points: Array[Vector3], triangles: PackedInt32Array, tint: String) -> MeshInstance3D:
	var mesh_builder := SurfaceTool.new()
	mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh_builder.set_smooth_group(-1)
	for index in triangles:
		mesh_builder.add_vertex(points[index])
	mesh_builder.generate_normals()
	return model(parent, mesh_builder.commit(), Vector3.ZERO, tint)

func build_sky() -> void:
	var world := WorldEnvironment.new()
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky_material = ShaderMaterial.new()
	sky_material.shader = SKY
	sky_material.set_shader_parameter("cloud_noise", preload("res://clouds.png"))
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#92abb0")
	environment.ambient_light_energy = 0.57
	environment.fog_enabled = true
	environment.fog_light_color = Color("#88a29e")
	environment.fog_density = 0.009
	environment.fog_sky_affect = 0.22
	world.environment = environment
	add_child(world)
	lighting = DirectionalLight3D.new()
	lighting.rotation_degrees = Vector3(-42, -36, 0)
	lighting.light_color = Color("#ffe1b7")
	lighting.directional_shadow_max_distance = 95
	lighting.shadow_bias = 0.14
	lighting.shadow_normal_bias = 1.35
	add_child(lighting)

func build_sea() -> void:
	# One continuous mesh, with smaller cells near the boat and larger cells further out.
	var steps: PackedFloat32Array = [0.0]
	var distance := 0.0
	var cell := 2.45 if mobile_profile else 1.78
	for i in (27 if mobile_profile else 36):
		var spacing := cell * pow(1.17, maxi(0, i - 13))
		var divisions := 4 if i < 2 else 1
		for part in range(1, divisions + 1):
			var offset := distance + spacing * part / divisions
			steps.append(offset)
			steps.insert(0, -offset)
		distance += spacing
	var edge: int = steps.size()
	# The largest outer cell reaches beyond the camera far plane.
	steps[0] = -1100.0
	steps[edge - 1] = 1100.0
	var vertices := PackedVector3Array()
	var indices := PackedInt32Array()
	for z in steps:
		for x in steps:
			vertices.append(Vector3(x, 0, z))
	for z in range(edge - 1):
		for x in range(edge - 1):
			var i := z * edge + x
			indices.append_array(PackedInt32Array([i, i+1, i+edge, i+1, i+edge+1, i+edge]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	var water := ArrayMesh.new()
	water.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	water_geometry = MeshInstance3D.new()
	water_geometry.mesh = water
	water_geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea_material = ShaderMaterial.new()
	sea_material.shader = SEA
	sea_material.set_shader_parameter("water_grain", preload("res://water-grain.png"))
	sea_material.set_shader_parameter("foam_noise", preload("res://clouds.png"))
	wake_uniform.resize(WAKE_POINTS)
	sea_material.set_shader_parameter("coast_centers", coast_positions)
	sea_material.set_shader_parameter("coast_shapes", PackedVector4Array(LANDSCAPE.SHAPES))
	sea_material.set_shader_parameter("hull_size", BOAT_SCALE)
	sea_material.set_shader_parameter("island_size", ISLAND_SCALE)
	sea_material.set_shader_parameter("swell_components", PackedVector4Array(OCEAN.WAVES))
	sea_material.set_shader_parameter("swell_offsets", PackedFloat32Array(OCEAN.OFFSETS))
	water_geometry.material_override = sea_material
	add_child(water_geometry)

func build_port(port: Dictionary, index: int) -> void:
	var island := Node3D.new()
	island.position = at(port)
	island.scale = Vector3.ONE * ISLAND_SCALE
	add_child(island)
	if index == 0:
		home_lantern = Node3D.new()
		island.add_child(home_lantern)
		block(home_lantern, Vector3(2.5, 1.0, 3.45), Vector3(0.14, 1.8, 0.14), "#785839")
		add_harbor_lamp(home_lantern, Vector3(2.5, 1.9, 3.45), 8.0, 1.9)
		home_lantern.hide()
	if port.kind == "floating_yard":
		floating_yard = island
		YARD.build(self, island)
		return
	harbor_collision.add_coast(LANDSCAPE.coast(self, island, index))
	var terrain := island.get_node("Costa") as MeshInstance3D
	for i in 4:
		var bearing := i * TAU / 4.0 + index * 0.74
		var rim := LANDSCAPE.outline(index, bearing) * Vector2(13.25, 8.25)
		var offshore := rim + rim.normalized() * 1.30
		var rock_position := Vector3(offshore.x, -0.15, -10.0 + offshore.y)
		if absf(rim.x) < 2.4 and rim.y > 0.0:
			continue
		ARCHIPELAGO.place_rock(island, index * 4 + i, rock_position, Vector3(1.67, 2.40, 1.67), bearing)
		harbor_collision.add_rock(island.to_global(rock_position), 1.67 * ISLAND_SCALE)
	if port.kind == "skull":
		SKULL_ISLAND.build(island)
		var heading_random := RandomNumberGenerator.new()
		heading_random.seed = 125591
		var reef_index := 0
		for reef in SKULL_ISLAND.reefs():
			var point := Vector3(reef.x, -0.42, reef.y)
			var shape := Vector3(reef.z, reef.w, reef.z * heading_random.randf_range(0.84, 1.0))
			ARCHIPELAGO.place_rock(island, reef_index, point, shape, heading_random.randf_range(-PI, PI))
			reef_index += 1
			harbor_collision.add_rock(island.to_global(point), reef.z * ISLAND_SCALE)
	var tree_counts: Array[int] = [6, 3, 8, 3, 2, 12, 0, 4, 5, 2, 10, 0]
	for i in tree_counts[index]:
		var angle := 3.25 + i * 2.40
		var radius := 0.48 + 0.37 * fmod(i * 0.618 + index * 0.29, 1.0)
		var grove := LANDSCAPE.outline(index, angle) * Vector2(10.6, 6.5) * radius
		var x := grove.x
		# Reserve the settlement frontage for houses and dock lamps.
		var z := -13.2 - absf(grove.y) * 0.72
		var height := LANDSCAPE.ground_height(terrain, x, z)
		if height < 3.0:
			continue
		var size := 0.72 + fmod(float(i + index) * 0.38, 0.46)
		COASTAL_MODELS.tree(island, Vector3(x, height - 0.05, z),
			i * 7 + index * 13, port.kind == "orchard", size)
	if port.kind == "lighthouse":
		var tower := MODELS.place(LIGHTHOUSE_MODEL, island, Vector3(2.84, 3.5, -10.7), Vector3.ONE * 0.51)
		beacon = tower.find_child("lens_lens", true, false) as MeshInstance3D
		beacon_unlit = beacon.material_override
		beam = SpotLight3D.new()
		beam.position = island.to_local(beacon.global_position)
		beam.light_color = Color("#ffd997")
		beam.light_energy = 6
		beam.spot_range = 122
		beam.spot_angle = 15
		island.add_child(beam)
	elif port.kind == "ceramics":
		COASTAL_MODELS.timber_cottage(island, Vector3(-3.6, 3.5, -8.5), 1.05, 0.12)
		MODELS.place(OVEN_MODEL, island, Vector3(4, 3.46, -8), Vector3.ONE * 1.08)
	elif port.kind == "bells":
		COASTAL_MODELS.timber_cottage(island, Vector3(-4.4, 3.5, -10), 0.88, -0.11)
		MODELS.place(BELL_MODEL, island, Vector3(4.5, 5.0, -9), Vector3.ONE * 1.5)
	elif port.kind == "radio":
		MODELS.place(RADIO_MODEL, island, Vector3(2.4, 3.45, -10.4), Vector3.ONE * 0.72)
		COASTAL_MODELS.timber_cottage(island, Vector3(-5.0, 3.5, -7.3), 0.79, 0.12)
	elif port.kind == "workshop":
		MODELS.place(BOATHOUSE_MODEL, island, Vector3(3.5, 2.65, -8.6), Vector3.ONE * 0.92)
		COASTAL_MODELS.timber_cottage(island, Vector3(-4.1, 3.48, -9.2), 0.91, 0.18)
	elif port.kind == "skull":
		MODELS.place(BOATHOUSE_MODEL, island, Vector3(-8.0, 2.9, -7.6), Vector3.ONE * 0.65, 0.12)
	else:
		COASTAL_MODELS.timber_cottage(island, Vector3(-3.15, 3.5, -8.5), 0.94, 0.12)
		if port.kind != "orchard":
			MODELS.place(BOATHOUSE_MODEL, island, Vector3(4.7, 3.0, -12.1), Vector3.ONE * 0.79, -0.19)
	MODELS.place(JETTY_MODEL, island, Vector3(0, -0.03, 5.45), Vector3(1.58, 0.80, 1.18))
	add_landing_steps(island)
	LANDMARKS.build(self, island, port.kind)
	harbor_collision.add_dock(Rect2(Vector2(island.position.x, island.position.z) - Vector2(1.40, 5.10) * ISLAND_SCALE, Vector2(2.80, DOCK_TIP + 5.10) * ISLAND_SCALE))
	if port.kind != "skull":
		block(island, Vector3(0, 3.69, -7.0), Vector3(0.16, 0.80, 0.16), "#684d38")
		add_harbor_lamp(island, Vector3(0, 4.09, -7.0), 11.0, 1.2)
	for side in [-1.0, 1.0]:
		var lantern_position := Vector3(0.18 + side * 0.93, 1.26, 5.72)
		block(island, lantern_position - Vector3.UP * 0.43, Vector3(0.19, 0.86, 0.19), "#684d38")
		block(island, lantern_position - Vector3.UP * 0.034, Vector3(0.32, 0.068, 0.31), "#74513a")
		add_harbor_lamp(island, lantern_position, 8.0, 1.4)
	if port.kind == "skull":
		for buoy in SKULL_ISLAND.CHANNEL_LIGHTS:
			var mark := Vector3(buoy.x, 2.34, buoy.y)
			block(island, mark - Vector3.UP * 1.35, Vector3(0.42, 2.7, 0.42), "#655547")
			harbor_collision.add_rock(island.to_global(mark), 0.33 * ISLAND_SCALE)
			add_harbor_lamp(island, mark, 11.0, 2.0)

func add_landing_steps(island: Node3D) -> void:
	var walkway := DOCK_CRAFT.new()
	var tread_colors := [Color("#82725b"), Color("#725f50"), Color("#93816a")]
	for step in 12:
		var y := 0.79 + step * 0.249
		var z := 0.17 - step * 0.30
		walkway.box(Vector3(0.03, y - 0.16, z), Vector3(2.18, 0.32, 0.41), tread_colors[step % 3])
		for side in [-1.0, 1.0]:
			walkway.box(Vector3(side * 1.11, y - 0.06, z),
				Vector3(0.13, 0.20, 0.36), Color("#604f42"))
	DOCK_CRAFT.attach(self, island, walkway.finish(), "Degraus entre o cais e a ilha", 0.68)

func add_harbor_lamp(parent: Node3D, position_: Vector3, reach: float, energy: float) -> void:
	var lamp := MODELS.place(LANTERN_MODEL, parent, position_, Vector3.ONE * 1.4)
	light_lantern(lamp)
	var light := OmniLight3D.new()
	light.position = position_ + Vector3.UP * 0.24
	light.light_color = Color("#ffd08a")
	light.light_energy = energy
	light.omni_range = reach
	parent.add_child(light)
	harbor_lights.append(light)

func light_lantern(lamp: Node3D) -> void:
	var flame := lamp.find_child("flame", true, false) as MeshInstance3D
	if flame != null:
		flame.material_override = material("#ffcb7d", 0.1, 2.2)

func build_boat() -> void:
	boat = Node3D.new()
	boat.position = at({"x":0.49,"y":0.83})
	add_child(boat)
	float_body = Node3D.new()
	float_body.scale = Vector3.ONE * BOAT_SCALE
	boat.add_child(float_body)
	var craft := MODELS.place(FISHING_BOAT, float_body, Vector3(-0.04, -0.30, 0), Vector3(0.86, 0.78, 0.85), PI / 2.0)
	for part in craft.find_children("*", "MeshInstance3D", true, false):
		var source := part.mesh.surface_get_material(PAINT_SURFACE) as StandardMaterial3D
		if source != null:
			var coating := source.duplicate() as StandardMaterial3D
			part.set_surface_override_material(PAINT_SURFACE, coating)
			paint_materials.append(coating)
	build_chimney()
	LANDMARKS.mark_boat(self, float_body)
	block(float_body, Vector3(-1.37, 0.94, 0.56), Vector3(0.068, 1.28, 0.068), "#614734")
	block(float_body, Vector3(-1.37, 1.55, 0.29), Vector3(0.068, 0.06, 0.60), "#614734")
	lamp_pivot = Node3D.new()
	lamp_pivot.position = Vector3(-1.37, 1.52, 0.04)
	float_body.add_child(lamp_pivot)
	block(lamp_pivot, Vector3(0, -0.132, 0), Vector3(0.020, 0.264, 0.020), "#554339")
	var lantern := MODELS.place(LANTERN_MODEL, lamp_pivot, Vector3(0, -0.60, 0), Vector3.ONE * 1.10)
	light_lantern(lantern)
	var oil := OmniLight3D.new()
	oil.position.y = -0.43
	oil.light_color = Color("#ffd191")
	oil.light_energy = 0.94
	oil.omni_range = 5.0
	lamp_pivot.add_child(oil)
	bow_lamp = SpotLight3D.new()
	bow_lamp.position.y = -0.43
	bow_lamp.rotation_degrees.y = -90
	bow_lamp.light_color = Color("#ffce82")
	bow_lamp.light_energy = 2.0
	bow_lamp.spot_range = 34
	bow_lamp.spot_angle = 27
	lamp_pivot.add_child(bow_lamp)

func build_chimney() -> void:
	var funnel := DOCK_CRAFT.new()
	var base := Vector3(-0.82, 1.14, -0.34)
	var outlet := base + Vector3.UP * 0.88
	funnel.taper([base, base + Vector3.UP * 0.20, outlet], [0.19, 0.135, 0.108], Color("#30494b"), 9)
	funnel.taper([outlet - Vector3.UP * 0.13, outlet - Vector3.UP * 0.055],
		[0.12, 0.12], Color("#c39556"), 9)
	funnel.ellipsoid(outlet - Vector3.UP * 0.02, Vector3(0.104, 0.035, 0.104), Color("#0f2021"), 9, 4)
	DOCK_CRAFT.attach(self, float_body, funnel.finish(), "Chaminé do vapor", 0.24)

	var canvas := DOCK_CRAFT.new()
	var mast := Vector3(0.84, 2.20, 0.12)
	var cleat := Vector3(0.92, 0.60, 0.12)
	canvas.taper([cleat, mast], [0.030, 0.024], Color("#655145"), 6)
	var corner := Vector3(2.10, 0.84, 0.12)
	var midpoint := Vector3(1.27, 1.17, 0.24)
	for normal in [Vector3.FORWARD, Vector3.BACK]:
		canvas.triangle(mast, cleat, midpoint, Color("#d7b67e"), normal)
		canvas.triangle(mast, midpoint, corner, Color("#edcf91"), normal)
		canvas.triangle(midpoint, cleat, corner, Color("#c29e6a"), normal)
	emergency_canvas = DOCK_CRAFT.attach(self, float_body, canvas.finish(), "Vela de emergência", 0.20)
	emergency_canvas.hide()

	chimney_smoke = CPUParticles3D.new()
	chimney_smoke.position = outlet
	chimney_smoke.amount = 15
	chimney_smoke.lifetime = 1.38
	chimney_smoke.emitting = false
	chimney_smoke.local_coords = false
	chimney_smoke.direction = Vector3.UP
	chimney_smoke.spread = 18.0
	chimney_smoke.gravity = Vector3(-0.46, 0.21, 0.0)
	chimney_smoke.initial_velocity_min = 0.35
	chimney_smoke.initial_velocity_max = 0.92
	chimney_smoke.scale_amount_min = 0.43
	chimney_smoke.scale_amount_max = 1.1
	var growth := Curve.new()
	growth.add_point(Vector2(0.0, 0.28))
	growth.add_point(Vector2(1.0, 1.0))
	chimney_smoke.scale_amount_curve = growth
	var fade := Gradient.new()
	fade.set_color(0, Color("#747068a8"))
	fade.set_color(1, Color("#b3afa300"))
	chimney_smoke.color_ramp = fade
	var puff := SphereMesh.new()
	puff.radius = 0.23
	puff.height = 0.46
	puff.radial_segments = 7
	puff.rings = 3
	var soot := StandardMaterial3D.new()
	soot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	soot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soot.vertex_color_use_as_albedo = true
	puff.material = soot
	chimney_smoke.mesh = puff
	chimney_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	float_body.add_child(chimney_smoke)

func apply_hull_paint() -> void:
	for finish in paint_materials:
		finish.albedo_color = YARD.PAINTS[state.hull_paint].color

func yard_service(service: String) -> bool:
	if dock_view_index != YARD_PORT or dock_distance(ports[YARD_PORT]) >= 5.0:
		return false
	match service:
		"boost":
			if state.installed.has("boost") or state.coins < YARD.BOOST_PRICE:
				return false
			state.coins -= YARD.BOOST_PRICE
			state.installed.append("boost")
		"repair":
			var price := repair_price()
			if price == 0 or state.coins < price:
				return false
			state.coins -= price
			state.hull_condition = 100.0
		"supplies":
			if state.yard_supplies or state.wood < 2:
				return false
			state.wood -= 2
			state.coins += 6
			state.yard_supplies = true
		_:
			if not YARD.PAINTS.has(service):
				return false
			if not state.owned_paints.has(service):
				var price: int = YARD.PAINTS[service].cost
				if state.coins < price:
					return false
				state.coins -= price
				state.owned_paints.append(service)
			state.hull_paint = service
			apply_hull_paint()
	save_game()
	return true

func repair_price() -> int:
	return ceili((100.0 - state.hull_condition) / 25.0)

func boost_ready() -> bool:
	return state.installed.has("boost") and boost_cooldown <= 0.0 and state.boiler_heat >= 12.0 \
		and state.hull_condition >= 30.0 and not state.anchored

func boost_engine() -> void:
	if not boost_ready() or title_open or not state.boarded or hud.modal_open() or not film.is_empty():
		return
	boost_remaining = YARD.BOOST_TIME
	boost_cooldown = YARD.COOLDOWN
	hud.refresh()

func fuel_seconds() -> float:
	return state.boiler_heat

func fuel_range_seconds() -> int:
	var throttle := 0.66 if state.steam_economy else 1.0
	return ceili(state.boiler_heat / BOILER.burn_rate(throttle, current_weather(), state.installed.has("engine")))

func toggle_anchor() -> void:
	if title_open or not state.boarded or hud.modal_open():
		return
	state.anchored = not state.anchored
	boost_remaining = 0.0
	if state.anchored:
		speed = 0.0
		water_drift_velocity = Vector3.ZERO
	hud.notice("Âncora baixada" if state.anchored else "Âncora recolhida")
	hud.refresh()
	save_game()

func stoke_boiler(fuel: String) -> bool:
	if not state.boarded or not BOILER.stoke(state, fuel):
		return false
	save_game()
	return true

func switch_steam_setting() -> void:
	state.steam_economy = not state.steam_economy
	save_game()

func buy_fuel(index: int, wood: bool) -> bool:
	if index < 0 or index >= ports.size() or dock_distance(ports[index]) >= 5.0:
		return false
	var price := BOILER.WOOD_PRICE if wood else BOILER.COAL_PRICE
	if state.coins < price:
		return false
	state.coins -= price
	if wood:
		state.wood += 2
	else:
		state.coal += 1
	save_game()
	return true

func swing_lamp(delta: float) -> void:
	var local_up := float_body.global_basis.orthonormalized().transposed() * Vector3.UP
	var acceleration := clampf((speed - prior_lamp_speed) / maxf(delta, 0.004), -9.0, 9.0)
	var target := Vector2(local_up.z + hull_turn_rate * speed * 0.065,
		-local_up.x - acceleration * 0.057).limit_length(0.37)
	prior_lamp_speed = speed
	var steps := maxi(1, ceili(delta * 90.0))
	var step := delta / steps
	for i in steps:
		lamp_velocity += ((target - lamp_angle) * 48.0 - lamp_velocity * 3.5) * step
		lamp_angle = (lamp_angle + lamp_velocity * step).limit_length(0.49)
	lamp_pivot.rotation = Vector3(lamp_angle.x, 0.0, lamp_angle.y)

func build_pickups() -> void:
	postal_buoy = Node3D.new()
	add_child(postal_buoy)
	MODELS.place(BUOY_MODEL, postal_buoy, Vector3(0, 0.53, 0), Vector3.ONE * 1.18)
	add_harbor_lamp(postal_buoy, Vector3(0, 1.01, 0), 5.5, 0.78)
	postal_buoy.hide()
	for item in data.supplies + data.signals + data.relics + data.drift_letters + [data.dispatch_marker]:
		var holder := Node3D.new()
		holder.position = at(item)
		add_child(holder)
		inventory_nodes[item.id] = holder
		if item.id.begins_with("bilhete_"):
			MODELS.place(BUOY_MODEL, holder, Vector3(0, 0.35, 0), Vector3.ONE * 0.53)
			block(holder, Vector3(0, 0.67, 0), Vector3(0.23, 0.41, 0.23), "#e9bd78", 0.8)
			holder.hide()
		elif item.id.begins_with("coal"):
			MODELS.place(CRATE_MODEL, holder, Vector3(0, 0.14, 0), Vector3.ONE * 1.36)
			block(holder, Vector3(0, 0.46, 0), Vector3(0.48, 0.22, 0.46), "#222d32")
		elif item.id.begins_with("wood"):
			MODELS.place(LOGS_MODEL, holder, Vector3(0, 0.14, 0), Vector3(0.26, 0.44, 0.40), 0.35)
		elif item.id.begins_with("badalo"):
			MODELS.place(CRATE_MODEL, holder, Vector3(0, 0.06, 0), Vector3(1.38, 0.67, 1.0))
			MODELS.place(BELL_MODEL, holder, Vector3(0, 0.66, 0), Vector3.ONE * 0.29, 0.56)
			holder.hide()
		else:
			MODELS.place(BUOY_MODEL, holder, Vector3(0, 0.64, 0), Vector3.ONE * 0.82)
			if item.id == data.dispatch_marker.id:
				holder.hide()

func build_wildlife() -> void:
	for creature in data.wildlife:
		var animal := Node3D.new()
		add_child(animal)
		animal_nodes[creature.id] = animal
		animal.hide()
		MARINE_MODELS.rig(self, animal, creature.id)

func update_lamps() -> void:
	bow_lamp.visible = state.installed.has("lamp")
	home_lantern.visible = state.chapter >= 4 or state.returned_letters.has("bilhete_vidro")

func drift_visible(letter: Dictionary) -> bool:
	return not title_open and state.boarded and state.chapter >= int(letter.chapter) and not state.collected.has(letter.id)

func update_drift_letters() -> void:
	for letter: Dictionary in data.drift_letters:
		var holder: Node3D = inventory_nodes[letter.id]
		holder.visible = drift_visible(letter) and sea_dist(letter) <= (65.0 if bow_lamp.visible else 28.0)
		if holder.visible:
			holder.position.y = wave(holder.position)
			holder.rotation.z = sin(time * 1.8) * 0.19

func return_drift_letter(letter: Dictionary) -> bool:
	if dock_distance(ports[0]) >= 5.0 or not state.collected.has(letter.id) or state.returned_letters.has(letter.id):
		return false
	state.returned_letters.append(letter.id)
	state.wood += 2
	update_lamps()
	save_game()
	return true

func update_lighthouse(night: float, weather: float) -> void:
	var restored: bool = state.chapter >= 4 and not (film.get("port", -1) == 3 and film.get("line", 0) == 0)
	var strength := 0.0
	if title_open:
		strength = 1.0
	elif restored:
		strength = clampf(night * 0.77 + weather * 0.50 + 0.12, 0.0, 1.0)
	else:
		strength = maxf(night, weather * 0.88) * 0.45
	var lit := strength > 0.08
	beam.visible = lit
	title_beam.visible = lit
	beacon.material_override = (restored_beacon if restored or title_open else pilot_beacon) if lit else beacon_unlit
	if not lit:
		return
	beam_finish.set_shader_parameter("intensity", strength)
	beam.light_energy = 6.0 * strength
	var heading_ := -0.18 + sin(title_elapsed * 0.19) * 0.29 if title_open else time * (TAU / 17.0)
	title_beam.rotation.y = heading_
	beam.look_at(beam.global_position + Vector3(cos(heading_), -0.048, -sin(heading_)))

func nearest_coast(point: Vector2) -> int:
	var closest := 0
	var distance_sq := INF
	for i in coast_positions.size():
		var candidate := point.distance_squared_to(coast_positions[i])
		if candidate < distance_sq:
			distance_sq = candidate
			closest = i
	return closest

func wave_exposure(point: Vector3) -> float:
	var location := Vector2(point.x, point.z)
	return smoothstep(13.0 * ISLAND_SCALE, 76.0, location.distance_to(coast_positions[nearest_coast(location)]))

func wave(point: Vector3) -> float:
	var location := Vector2(point.x, point.z)
	var coast := nearest_coast(location)
	var delta := location - coast_positions[coast]
	var distance := delta.length()
	var exposure := smoothstep(13.0 * ISLAND_SCALE, 76.0, distance)
	if title_open:
		exposure = pow(exposure, 0.56)
	var weather := current_weather()
	var surface := OCEAN.height(location, time, weather, exposure, float(title_open))
	if distance >= 1.0 and distance * distance < 2200.0 and distance <= 38.0 * ISLAND_SCALE:
		var extent := Vector2(13.25, 8.25) * ISLAND_SCALE
		var angle := (delta / extent).angle()
		var bearing := Vector2.from_angle(angle)
		var from_break := distance - (LANDSCAPE.outline(coast, angle) * extent).length() - 2.7
		var u := from_break / 6.8
		var falloff := maxf(0.0, 1.0 - u * u)
		var phase := from_break + time * 2.3 + bearing.dot(Vector2(1.9, -2.6))
		# Use the same breaking profile as the vertex shader for hull buoyancy.
		var remaining := 0.22 + 0.78 * smoothstep(-0.65, 2.2, from_break + 2.7)
		var profile := sin(phase) * (1.0 - 0.55 * cos(phase))
		surface += lerpf(0.27, 0.66, weather) * falloff * falloff * profile * remaining
	var strength := bow_wave_strength()
	if strength > 0.0:
		var offset := (point - boat.position) / BOAT_SCALE
		surface += OCEAN.bow_height(Vector2(offset.x, offset.z), travel_heading(forward(heading)), strength, time)
	return surface

func bow_wave_strength() -> float:
	return 0.82 * smoothstep(0.65, 7.0, absf(speed))

func travel_heading(direction: Vector3) -> Vector2:
	return Vector2(direction.x, direction.z) * (-1.0 if speed < 0.0 else 1.0)

func current_weather() -> float:
	return lerpf(0.37,0.98,smoothstep(0.3,20.0,title_elapsed)) if title_open else maxf(float(state.weather), skull_weather)

func hull_thrust_factor(forward_direction: Vector3) -> float:
	var weather := current_weather()
	var exposure := wave_exposure(boat.position)
	var span := 4.05 * BOAT_SCALE
	var fore := wave(boat.position + forward_direction * span * 0.58)
	var aft := wave(boat.position - forward_direction * span * 0.42)
	var grade := (fore - aft) / span
	var climb := maxf(0.0, grade)
	var descent := maxf(0.0, -grade)
	return clampf(1.0 - weather * (0.15 + exposure * 0.22)
		- minf(climb * 2.3, 0.48) + minf(descent * 0.35, 0.09), 0.33, 1.04)

func float_hull(delta: float, direction: Vector3) -> void:
	var side := Vector3(-direction.z, 0, direction.x)
	var bow := boat.position + direction * 1.74 * BOAT_SCALE
	var stern := boat.position - direction * 1.54 * BOAT_SCALE
	var bow_left := wave(bow - side * 0.52 * BOAT_SCALE)
	var bow_right := wave(bow + side * 0.52 * BOAT_SCALE)
	var stern_left := wave(stern - side * 0.72 * BOAT_SCALE)
	var stern_right := wave(stern + side * 0.72 * BOAT_SCALE)
	var fore := (bow_left + bow_right) * 0.5
	var aft := (stern_left + stern_right) * 0.5
	var port := (bow_left + stern_left) * 0.5
	var starboard := (bow_right + stern_right) * 0.5
	var center := wave(boat.position)
	# Heave follows the surface immediately. Keep the footprint average close to the center on steep crests.
	var height := clampf((fore + aft) * 0.38 + center * 0.24, center - 0.06, center + 0.06) + 0.04
	var acceleration := (speed - prior_lamp_speed) / delta if delta > 0.001 else 0.0
	var under_power := clampf(acceleration * 0.010, -0.085, 0.085)
	var trim := clampf(atan2(fore - aft, 3.28 * BOAT_SCALE) + under_power, -0.42, 0.42)
	var lean := clampf(hull_turn_rate * absf(speed) * 0.016, -0.15, 0.15)
	var heel := clampf(atan2(port - starboard, 1.24 * BOAT_SCALE) + lean, -0.48, 0.48)
	var target := Vector2(heel, trim)
	var pose := Vector2(float_body.rotation.x, float_body.rotation.z)
	if delta > 0.0:
		var frequency := Vector2(11.5, 14.5)
		var offset := pose - target
		var drift := hull_motion + frequency * offset
		var damping := Vector2(exp(-frequency.x * delta), exp(-frequency.y * delta))
		pose = target + (offset + drift * delta) * damping
		hull_motion = (hull_motion - frequency * drift * delta) * damping
	else:
		pose = target
		hull_motion = Vector2.ZERO
	boat.rotation.y = -heading
	float_body.position.y = height
	float_body.rotation.x = pose.x
	float_body.rotation.z = pose.y
	update_mooring()

func float_estaleiro(delta: float) -> void:
	var home := at(ports[YARD_PORT])
	var weather := current_weather()
	var heights := Vector4.ZERO
	for corner in 4:
		var offset := Vector2(-9.0 if corner % 2 == 0 else 9.0, -11.0 if corner < 2 else 1.0) * ISLAND_SCALE
		var sample := home + Vector3(offset.x, 0, offset.y)
		# A moored platform rides the same swell but averages it over both pontoons.
		heights[corner] = OCEAN.height(Vector2(sample.x, sample.z), time, weather, wave_exposure(sample), float(title_open))
	var aft := (heights.x + heights.y) * 0.5
	var fore := (heights.z + heights.w) * 0.5
	var port := (heights.x + heights.z) * 0.5
	var starboard := (heights.y + heights.w) * 0.5
	var blend := 1.0 - exp(-delta * 3.1) if delta > 0.0 else 1.0
	floating_yard.position.y = lerpf(floating_yard.position.y, (aft + fore) * 0.5, blend)
	floating_yard.rotation.x = lerpf(floating_yard.rotation.x,
		clampf(atan2(aft - fore, 12.0 * ISLAND_SCALE), -0.09, 0.09), blend)
	floating_yard.rotation.z = lerpf(floating_yard.rotation.z,
		clampf(atan2(starboard - port, 18.0 * ISLAND_SCALE), -0.09, 0.09), blend)
	if dock_view_index == YARD_PORT:
		position_dock_stage(YARD_PORT)

func update_wake(direction: Vector3) -> void:
	while not trail_history.is_empty() and time - trail_history.back().z > WAKE_LIFETIME:
		trail_history.pop_back()
	var moving := chasing and absf(speed) > 2.4
	var stern := boat.position - direction * (1.91 if speed >= 0.0 else -1.6) * BOAT_SCALE
	var current := Vector4(stern.x, stern.z, time, clampf(absf(speed) / 22.0, 0, 1))
	var count := 0
	if moving:
		if not trail_history.is_empty():
			var previous := Vector2(trail_history[0].x, trail_history[0].y)
			if previous.distance_squared_to(Vector2(stern.x, stern.z)) > 100.0:
				trail_history.clear()
		wake_uniform[0] = current
		count = 1
	for point in trail_history:
		if count >= WAKE_POINTS:
			break
		wake_uniform[count] = point
		count += 1
	if moving and time >= wake_sample_at:
		wake_sample_at = time + 0.19
		trail_history.push_front(current)
		if trail_history.size() >= WAKE_POINTS:
			trail_history.pop_back()
	sea_material.set_shader_parameter("wake_count", count)
	if count > 1:
		var low := Vector2(wake_uniform[0].x, wake_uniform[0].y)
		var high := low
		for i in range(1, count):
			var point := Vector2(wake_uniform[i].x, wake_uniform[i].y)
			low = low.min(point)
			high = high.max(point)
		sea_material.set_shader_parameter("wake_bounds", Vector4(low.x-5.8, low.y-5.8, high.x+5.8, high.y+5.8))
		sea_material.set_shader_parameter("wake_trail", wake_uniform)
	sea_material.set_shader_parameter("speed_foam", current.w if moving else 0.0)

func update_weather(delta: float) -> void:
	if test_weather >= 0.0:
		state.weather = test_weather
		state.storm_target = test_weather
		return
	state.weather_timer -= delta
	if state.weather_timer <= 0.0:
		if state.storm_target > 0.0:
			state.storm_target = 0.0
			state.weather_timer = weather_random.randf_range(75.0, 170.0)
			hud.notice("O vento está baixando")
		else:
			state.storm_target = weather_random.randf_range(0.72, 1.0)
			state.weather_timer = weather_random.randf_range(36.0, 66.0)
			hud.notice("Vento forte se aproximando")
	var previous: float = state.weather
	state.weather = lerpf(previous, state.storm_target, 1.0 - exp(-delta * 0.105))
	if state.storm_target <= 0.0 and previous >= 0.085 and state.weather < 0.085:
		state.front_bearing = weather_random.randf_range(-PI,PI)

func approaching_front() -> float:
	if title_open:
		return smoothstep(0.0,18.0,title_elapsed)
	if state.storm_target > 0.0:
		return 1.0
	if state.weather > 0.1:
		return 0.0
	return 1.0 - smoothstep(0.0,24.0,state.weather_timer)

func storm_direction() -> Vector2:
	var bearing: float = -0.95 if title_open else state.front_bearing
	return Vector2(cos(bearing),sin(bearing))

func load_graphics() -> void:
	var settings := ConfigFile.new()
	settings.load(GRAPHICS_PATH)
	graphics_mode = clampi(int(settings.get_value("video", "preset", 0 if mobile_profile else 3)), 0, 3)
	frame_limit = 60 if int(settings.get_value("video", "fps", 30 if mobile_profile else 60)) == 60 else 30
	smooth_edges = bool(settings.get_value("video", "antialiasing", not mobile_profile))
	cast_sun_shadows = bool(settings.get_value("video", "shadows", not mobile_profile))

func change_graphics(option: String, value: int) -> void:
	match option:
		"preset": graphics_mode = value
		"fps": frame_limit = value
		"antialiasing": smooth_edges = bool(value)
		"shadows": cast_sun_shadows = bool(value)
	apply_graphics()
	var settings := ConfigFile.new()
	settings.set_value("video", "preset", graphics_mode)
	settings.set_value("video", "fps", frame_limit)
	settings.set_value("video", "antialiasing", smooth_edges)
	settings.set_value("video", "shadows", cast_sun_shadows)
	if settings.save(GRAPHICS_PATH) != OK:
		hud.notice("Não foi possível salvar as opções gráficas.")

func apply_graphics() -> void:
	Engine.max_fps = frame_limit
	get_viewport().msaa_3d = Viewport.MSAA_2X if smooth_edges else Viewport.MSAA_DISABLED
	lighting.shadow_enabled = cast_sun_shadows
	quality_good_windows = 0
	quality_window = 0.0
	quality_frames = 0
	set_quality(1 if graphics_mode == 0 else graphics_mode - 1)

func _process(delta: float) -> void:
	if graphics_mode != 0 or not is_visible_in_tree() or hud == null:
		return
	if hud.modal_open() or not film.is_empty() or delta >= 0.24:
		quality_window = 0.0
		quality_frames = 0
		return
	quality_frames += 1
	quality_window += delta
	if quality_window < 4.0:
		return
	var average := quality_window / quality_frames
	var budget := 1.0 / frame_limit
	quality_window = 0.0
	quality_frames = 0
	if average > budget * 1.22:
		quality_good_windows = 0
		set_quality(quality_level - 1)
	elif average < budget * 1.06:
		quality_good_windows += 1
		if quality_good_windows >= 4:
			quality_good_windows = 0
			set_quality(quality_level + 1)
	else:
		quality_good_windows = 0

func set_quality(level: int) -> void:
	quality_level = clampi(level, 0, RESOLUTION_SCALES.size() - 1)
	get_viewport().scaling_3d_scale = RESOLUTION_SCALES[quality_level]
	sea_material.set_shader_parameter("high_detail", quality_level > 0)

func begin_new_game() -> void:
	var start := at(ports[DEPARTURE_PORT])
	var defaults := INITIAL_STATE.duplicate(true)
	defaults.guide_started = true
	var result := SAVE_SYSTEM.new_voyage(SAVE_PATH, defaults, start)
	if result != OK:
		hud.message("NOVO JOGO", "Não foi possível reiniciar", "O progresso anterior foi mantido.")
		return
	get_tree().call_deferred("reload_current_scene")

func return_to_title() -> void:
	save_game()
	get_tree().call_deferred("reload_current_scene")

func quit_game() -> void:
	save_game()
	get_tree().quit()

func forward(yaw: float) -> Vector3:
	return Vector3(cos(yaw), 0, sin(yaw))

func sea_dist(point: Dictionary) -> float:
	return at(point).distance_to(boat.position)

func can_sail(point: Vector3, sweep: bool = true) -> bool:
	if not LIMITS.has_point(Vector2(point.x, point.z)):
		return false
	return not harbor_collision.blocks(Vector2(boat.position.x, boat.position.z),
		Vector2(point.x, point.z), sweep)

func sail(steering: Vector2, delta: float) -> void:
	boost_cooldown = maxf(0.0, boost_cooldown - delta)
	boost_remaining = maxf(0.0, boost_remaining - delta)
	impact_lock = maxf(0.0, impact_lock - delta)
	if state.anchored:
		speed = 0.0
		hull_turn_rate = 0.0
		water_drift_velocity = Vector3.ZERO
		chasing = false
		BOILER.power(state, 0.0, current_weather(), false, delta)
		return
	var rudder := steering.x if absf(steering.x) > 0.08 else 0.0
	var throttle := -steering.y
	# A lateral command from rest also supplies minimal forward thrust.
	if throttle >= 0.0:
		throttle = maxf(throttle, absf(rudder) * 0.23)
	if test_infinite_fuel:
		state.boiler_heat = BOILER.CAPACITY
	var demand := throttle
	if state.steam_economy:
		demand *= 0.66
	var forward_limit := (17.5 if state.installed.has("engine") else 12.5) * test_speed
	var facing := forward(heading)
	var powered := absf(throttle) > 0.001
	var resistance := hull_thrust_factor(facing if throttle >= 0.0 else -facing)
	var forcing: bool = boost_remaining > 0.0 and demand > 0.18 and state.boiler_heat > 0.0 and state.hull_condition >= 30.0
	var steam := BOILER.power(state, absf(demand), current_weather(), state.installed.has("engine"), delta, 2.65 if forcing else 1.0)
	var emergency := powered and steam <= 0.0
	if emergency and not on_emergency_sail:
		hud.notice("Sem combustível · Vela auxiliar aberta")
	on_emergency_sail = emergency
	var condition_factor := lerpf(0.62, 1.0, state.hull_condition / 100.0)
	var desired := demand * (forward_limit if throttle >= 0.0 else 4.5) * resistance * steam * condition_factor
	if forcing:
		desired *= 1.48
	if emergency:
		desired = throttle * (3.8 if throttle >= 0.0 else 2.2)
	var response := 2.1 if powered else 1.12 + current_weather() * 0.58
	speed = lerpf(speed, desired, 1.0 - exp(-delta * response))
	var distance := speed * delta
	var radius := 3.15 if state.installed.has("rudder") else 4.45
	var turn := clampf(distance * rudder / radius, -1.8 * delta, 1.8 * delta)
	var half_turn := turn * 0.5
	hull_turn_rate = 0.0
	var chord := sin(half_turn) / half_turn if absf(half_turn) > 0.0001 else 1.0
	var propulsion := forward(heading + half_turn) * distance * chord
	var drift := wave_drift(facing, delta) * delta
	var path := propulsion + drift
	var clear := can_sail(boat.position + path)
	if not clear and propulsion.length_squared() > 0.000001 and can_sail(boat.position + propulsion):
		path = propulsion
		clear = true
	chasing = absf(distance) > 0.012 and clear
	if clear:
		boat.position += path
		heading = wrapf(heading + turn, -PI, PI)
		hull_turn_rate = turn / delta if delta > 0.0 else 0.0
	else:
		if impact_lock <= 0.0 and absf(speed) >= 4.2:
			state.hull_condition = maxf(20.0, state.hull_condition - clampf(absf(speed) * 0.73, 3.0, 16.0))
			impact_lock = 1.75
			hud.notice("Impacto no casco · %d%%" % roundi(state.hull_condition))
		speed = 0.0
		water_drift_velocity = Vector3.ZERO
		if drift.length_squared() > 0.000001 and can_sail(boat.position + drift):
			boat.position += drift

func wave_drift(facing: Vector3, delta: float) -> Vector3:
	var exposure := wave_exposure(boat.position)
	var weather := current_weather()
	var strength := lerpf(0.11, 0.47, exposure)
	var point := Vector2(boat.position.x, boat.position.z)
	var along := Vector2(facing.x, facing.z)
	var side := Vector2(-along.y, along.x)
	var gradient := OCEAN.slope_at(point, time, weather, exposure)
	var wind := storm_direction() * (0.13 + weather * 0.70)
	# The wave slope pushes the hull both along and across the heading.
	var along_force := clampf((-gradient + wind).dot(along), -1.0, 1.0) * 1.35
	var side_force := clampf((-gradient + wind).dot(side), -1.0, 1.0) * 1.85
	var push := (along * along_force + side * side_force) * strength * (1.0 + weather * 1.45)
	var flow := Vector3(push.x, 0, push.y).limit_length(lerpf(0.66, 1.95, weather))
	water_drift_velocity = water_drift_velocity.lerp(flow, 1.0 - exp(-delta * 2.2))
	return water_drift_velocity

func update_hull_waterline() -> void:
	var pose := float_body.global_transform
	sea_material.set_shader_parameter("hull_origin", pose.origin)
	sea_material.set_shader_parameter("hull_forward", pose.basis.x.normalized())
	sea_material.set_shader_parameter("hull_side", pose.basis.z.normalized())

func _physics_process(delta: float) -> void:
	if hud == null:
		return
	if not film.is_empty() and delta > 0.0:
		if film.paused:
			return
		film.elapsed += delta
		if film.elapsed >= CINEMA.caption_duration(film.lines[film.line]):
			advance_film()
			return
		film_frame_debt += delta
		if film_frame_debt + 0.00001 < CINEMA.FRAME_DURATION:
			return
		var frames := floorf((film_frame_debt + 0.00001) / CINEMA.FRAME_DURATION)
		delta = frames * CINEMA.FRAME_DURATION
		film_frame_debt = maxf(0.0, film_frame_debt - delta)
	time += delta
	skull_weather = 0.0 if title_open else 0.96 * (1.0 - smoothstep(93.0, 166.0, boat.position.distance_to(skull_position)))
	var paused: bool = title_open or not state.boarded or not film.is_empty() or hud.modal_open()
	if title_open:
		title_elapsed += delta
	if not paused:
		state.clock = fposmod(state.clock + delta * 0.075, 24.0)
		update_weather(delta)
		var steering: Vector2 = hud.helm
		steering.x += float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
		steering.x -= float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
		steering.y += float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
		steering.y -= float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
		steering = steering.limit_length()
		sail(steering, delta)
		if steering.length() > 0.08 and not hud.looking:
			orbit *= exp(-delta * 3.2)
		handle_pickups()
		save_timer += delta
		if save_timer > 12:
			save_timer = 0
			save_game()
	else:
		chasing = false
		speed = 0.0
		hull_turn_rate = 0.0
		water_drift_velocity = Vector3.ZERO
	emergency_canvas.visible = state.boarded and not title_open and not state.anchored and fuel_seconds() <= 0.0
	chimney_smoke.emitting = state.boarded and not title_open and absf(speed) > 0.7 \
		and state.boiler_heat > 0.0 and not on_emergency_sail
	var direction := forward(heading)
	float_hull(delta,direction)
	float_estaleiro(delta)
	swing_lamp(delta)
	update_skull_storm(delta)
	update_hull_waterline()
	var visual_clock: float = 19.28 if title_open else state.clock
	var sun_angle := (visual_clock - 6.0) * TAU / 24.0
	var sun_direction := Vector3(cos(sun_angle) * 0.90, sin(sun_angle) * 0.83, -0.37).normalized()
	var sun := sin(sun_angle)
	var night := clampf((0.26 - sun) / 0.54, 0, 1)
	var sunset := (1.0 - smoothstep(0.10, 0.48, sun)) * smoothstep(-0.31, -0.035, sun)
	night_bank.tick(self, delta, night)
	var air := Color("#6e9690").lerp(Color("#29384f"), night).lerp(Color("#d88868"), sunset * 0.61)
	var weather := current_weather()
	air = air.lerp(Color("#253447"), weather * 0.87)
	if title_open:
		air = Color("#465b80").lerp(Color("#25334c"),weather*0.56)
		sea_material.set_shader_parameter("title_sea", 1.0)
		sky_material.set_shader_parameter("title_sky", 1.0)
	var front := approaching_front()
	var wind := storm_direction()
	sky_material.set_shader_parameter("lightning", flash)
	sea_material.set_shader_parameter("lightning", flash)
	sky_material.set_shader_parameter("night_mist", night_bank.density)
	for light in harbor_lights:
		light.visible = light.global_position.distance_squared_to(boat.position) < 6500.0 and (night > 0.22 or sunset > 0.42 or weather > 0.50)
	var next_sky := Vector3(night, sunset, weather)
	if time >= sky_update_at or absf(last_front-front)>0.035 or last_sky.distance_squared_to(next_sky)>0.0016 or last_sun.distance_squared_to(sun_direction)>0.0015:
		sky_update_at = time + 0.12
		last_sky = next_sky
		last_sun = sun_direction
		last_front = front
		sky_material.set_shader_parameter("sun_direction", sun_direction)
		var cloud_drift := Vector2(time * 0.00345, time * 0.00215)
		var front_progress := maxf(front, skull_weather)
		sky_material.set_shader_parameter("cloud_drift", cloud_drift)
		sky_material.set_shader_parameter("front_progress", front_progress)
		sky_material.set_shader_parameter("storm_direction", wind)
		sea_material.set_shader_parameter("cloud_drift", cloud_drift)
		sea_material.set_shader_parameter("front_progress", front_progress)
		sea_material.set_shader_parameter("storm_direction", wind)
		sea_material.set_shader_parameter("sun_direction", sun_direction)
		sky_material.set_shader_parameter("night", night)
		sky_material.set_shader_parameter("sunset", sunset)
		sky_material.set_shader_parameter("weather", weather)
	environment.fog_light_color = air.lerp(Color("#4c6070"), night_bank.density * 0.68)
	environment.fog_density = lerpf(0.007, 0.031, night) + weather * 0.021 + night_bank.density * 0.046
	environment.ambient_light_color = Color("#a1b7b9").lerp(Color("#779bb7"), sunset * 0.58).lerp(Color("#778eb3"), night).lerp(Color("#718094"), weather * 0.62)
	environment.ambient_light_energy = lerpf(0.82, 0.52, night) * (1.0 - weather*0.43)
	var daylight := smoothstep(-0.19,0.42,sun)
	lighting.light_energy = (1.18 * daylight + sunset * smoothstep(-0.10, 0.16, sun) * 0.58) * (1.0 - weather * 0.81) + flash * 1.2
	lighting.light_color = Color("#fff2d4").lerp(Color("#ffad70"), sunset * 0.84).lerp(Color("#8aa0bb"),weather*0.7)
	if title_open:
		lighting.light_color = Color("#9bc9ff")
		lighting.light_energy = 0.46 - weather*0.20
		lighting.look_at(Vector3(0.36,-0.48,-0.65))
	else:
		lighting.look_at(-sun_direction)
	update_lighthouse(night, weather)
	water_geometry.position = boat.position
	sea_material.set_shader_parameter("clock", time)
	sea_material.set_shader_parameter("darkness", night)
	sea_material.set_shader_parameter("weather", weather)
	sea_material.set_shader_parameter("sunset", sunset)
	sea_material.set_shader_parameter("night_mist", night_bank.density)
	film_mix = move_toward(film_mix, 0.0 if film.is_empty() else 1.0, delta * 1.7)
	if surf != null:
		var exposure := wave_exposure(boat.position)
		surf.volume_db = -25.0 + exposure * 5.0 + weather * 3.0 - film_mix * 4.5
		beach_audio.volume_db = -71.0 + (1.0 - exposure) * 50.0
		rain_audio.volume_db = -74.0 + smoothstep(0.10, 0.88, weather) * 55.0
	if music != null:
		var dread := 0.0 if title_open else 1.0 - smoothstep(78.0, 200.0, boat.position.distance_to(skull_position))
		music.volume_db = -17.5 - weather * 6.2 + film_mix * 2.2 + linear_to_db(maxf(0.0001, 1.0 - dread))
		skull_music.volume_db = -16.0 + linear_to_db(maxf(0.0001, dread))
		if dread > 0.01 and not skull_music.playing:
			skull_music.play()
		elif dread <= 0.01 and skull_music.playing:
			skull_music.stop()
	if not title_open:
		voyage.animate(delta, time, boat.position, direction, night, weather, speed)
	sea_material.set_shader_parameter("boat_position", Vector2(boat.position.x, boat.position.z))
	sea_material.set_shader_parameter("heading", travel_heading(direction))
	sea_material.set_shader_parameter("bow_wave_strength", bow_wave_strength())
	update_wake(direction)
	update_camera(delta)
	update_beacon_reflection()
	sea_rain.animate(camera.position, wind, time, weather)
	var nearest_shore := Vector2(3000, 3000)
	var shore_distance := 73.0 * 73.0
	for coast in coast_positions:
		var point := Vector3(coast.x, 0, coast.y)
		var camera_distance := camera.position.distance_squared_to(point)
		if camera_distance < shore_distance:
			shore_distance = camera_distance
			nearest_shore = Vector2(point.x,point.z)
	sea_material.set_shader_parameter("shore", nearest_shore)
	if not title_open:
		update_wildlife(delta, paused)
	else:
		swimmer_waves.fill(Vector4.ZERO)
		sea_material.set_shader_parameter("swimmer_waves", swimmer_waves)
	update_dispatch_marker()
	update_drift_letters()
	update_postal_buoy()
	clock_timer += delta
	if clock_timer > 0.09:
		clock_timer = 0
		hud.refresh()

func update_beacon_reflection() -> void:
	if not beam.visible:
		sea_material.set_shader_parameter("beacon_strength",0.0)
		return
	var lamp := beacon.global_position
	var observer := camera.position
	var facing := Vector2(lamp.x-observer.x,lamp.z-observer.z)
	var distance := facing.length()
	var intensity := 1.0-smoothstep(42.0,118.0,distance)
	if title_open:
		intensity *= 0.95
	else:
		var sweep := Vector2(-beam.global_basis.z.x, -beam.global_basis.z.z).normalized()
		var toward_observer := -facing.normalized()
		intensity *= smoothstep(0.77, 0.98, sweep.dot(toward_observer)) * beam.light_energy / 6.0
	sea_material.set_shader_parameter("beacon_strength",intensity)
	if intensity <= 0.001:
		return
	var mirror := Vector2(observer.x,observer.z) + facing * clampf(observer.y/maxf(observer.y+lamp.y,0.01),0.0,1.0)
	var direction := facing.normalized()
	sea_material.set_shader_parameter("beacon_mirror",Vector4(mirror.x,mirror.y,direction.x,direction.y))

func update_camera(delta: float) -> void:
	if title_open:
		var port := at(ports[LIGHTHOUSE_PORT])
		var ease := smoothstep(0.0,24.0,title_elapsed)
		camera.position = port + Vector3(8.5 - ease*2.1,4.2 + sin(title_elapsed*0.6)*0.12,30.0 - ease*2.7) * ISLAND_SCALE
		camera.look_at(port + Vector3(16.3,6.3,-8.0) * ISLAND_SCALE)
		camera.fov = 53.0
		return
	if not film.is_empty():
		var site: int = film.port
		var port := at(ports[DEPARTURE_PORT if site < 0 else site])
		CINEMA.frame(camera, port, boat.position, site, film.line, film.elapsed)
		return
	if dock_view_index >= 0:
		var port := at(ports[dock_view_index])
		var drift := sin(time*.22)*.12
		camera.position = port + Vector3(3.45+drift,2.95,11.65) * ISLAND_SCALE
		camera.look_at(port + Vector3(1.48,2.76,1.50) * ISLAND_SCALE)
		camera.fov = 53.0
		dock_portrait.position.y = 2.42+sin(time*1.1)*.019
		return
	lookout = lerpf(lookout, float(state.panorama), 1.0 - exp(-delta*2.7))
	camera_heading = lerp_angle(camera_heading, heading + orbit, 1.0 - exp(-delta*lerpf(4.6,2.45,lookout)))
	var direction := forward(camera_heading)
	var desired_distance := lerpf(8.85, 15.8, lookout)
	var distance := desired_distance if can_sail(boat.position - direction * desired_distance, false) else 5.3
	var right := Vector3(-direction.z, 0, direction.x)
	var rise := float_body.position.y * 0.23
	var off_center := right * (lookout * 1.85 * distance / desired_distance)
	var desired := boat.position - direction * distance + off_center + Vector3.UP * (lerpf(3.15,4.4,lookout) + rise)
	var target := boat.position + direction * lerpf(3.2,7.9,lookout) + Vector3.UP * lerpf(1.3,2.6,lookout)
	var glide := 1.0-exp(-delta*lerpf(7.0,4.4,lookout))
	camera.position = camera.position.lerp(desired, glide)
	camera_look = camera_look.lerp(target, glide)
	if camera.position.distance_squared_to(camera_look) > 0.001:
		camera.look_at(camera_look)
	camera.fov = lerpf(67.0, 76.0, lookout)

func toggle_panorama() -> void:
	if title_open or not film.is_empty() or hud.modal_open():
		return
	state.panorama = not state.panorama
	hud.refresh()
	save_game()

func awaiting_aurora_bag() -> bool:
	return state.chapter == 4 and state.dispatch == 3 and not state.aurora_bag

func current_dispatch() -> Dictionary:
	if state.chapter < 4 or state.dispatch >= data.dispatches.size():
		return {}
	return data.dispatches[state.dispatch]

func finish_dispatch(index: int) -> void:
	var entry := current_dispatch()
	if entry.is_empty() or entry.port != index or awaiting_aurora_bag() or dock_distance(ports[index]) >= 5.0:
		return
	hud.close_modal()
	state.dispatch += 1
	story_discoveries()
	state.target = "mail"
	save_game()
	start_film(entry.title, entry.lines, index, "ROTA DO AURORA · %d/%d" % [state.dispatch, data.dispatches.size()])

func update_dispatch_marker() -> void:
	var marker: Node3D = inventory_nodes[data.dispatch_marker.id]
	marker.visible = awaiting_aurora_bag()
	if marker.visible:
		marker.position.y = wave(marker.position)

func handle_pickups() -> void:
	for item in data.supplies:
		var holder: Node3D = inventory_nodes[item.id]
		holder.visible = not state.collected.has(item.id)
		if holder.visible and sea_dist(item) < 4.7:
			state.collected.append(item.id)
			var stock := "coal" if item.id.begins_with("coal") else "wood"
			state[stock] += int(item.count)
			holder.hide()
			if state.target == item.id:
				state.target = "mail"
			hud.notice("%s · +%d" % ["Carvão recolhido" if stock == "coal" else "Lenha recolhida", int(item.count)])
			save_game()
		holder.position.y = wave(holder.position)
	for transmission in data.signals:
		var holder: Node3D = inventory_nodes[transmission.id]
		holder.visible = state.legend == 1 and not state.heard.has(transmission.id)
		holder.position.y = wave(holder.position)

	for relic in data.relics:
		var holder: Node3D = inventory_nodes[relic.id]
		holder.visible = state.bells == 1 and not state.found_relics.has(relic.id)
		holder.position.y = wave(holder.position)

func feature_available(key: String) -> bool:
	match key:
		"map":
			return state.boarded
		"journal":
			return state.chapter >= 1 or state.known_errands.size() > 0 or state.known_fauna.size() > 0
		"routes":
			return state.chapter >= 2 or state.known_ports.has("1") and state.known_ports.size() >= 3
		"fauna":
			return not state.known_fauna.is_empty()
		"legends":
			return state.known_errands.has("legend")
		"cargo":
			return state.chapter >= 2 or state.wood > 0 or not state.installed.is_empty() or state.orchard > 0 or state.ceramics > 0
		"errands":
			return state.known_errands.any(func(item): return item != "legend")
	return false

func revealed_port(index: int) -> bool:
	if state.known_ports.has(str(index)) or index == DEPARTURE_PORT:
		return true
	if index < 4:
		return index <= state.chapter
	if index == YARD_PORT:
		return state.chapter >= 1
	if index < 9:
		return state.chapter >= 3
	return state.chapter >= 4 and index <= 8 + state.dispatch

func discover_from(port: int, resident: String = "") -> void:
	var key := str(port)
	var changed := false
	if not state.known_ports.has(key):
		state.known_ports.append(key)
		changed = true
	var clue := ""
	if port == 0 and resident == "rui":
		clue = "phoenix"
	elif (port == 2 and resident == "lidia") or (port == 6 and resident == "celina"):
		clue = "whale"
	elif port in [8, 10] and resident == "sol":
		clue = "manta"
	if not clue.is_empty() and not state.known_fauna.has(clue):
		state.known_fauna.append(clue)
		changed = true
	var errands := {5: ["amalia", "orchard"], 6: ["celina", "legend"],
		7: ["mara", "ceramics"], 8: ["nilo", "bells"]}
	if errands.has(port) and errands[port][0] == resident:
		var errand: String = errands[port][1]
		if not state.known_errands.has(errand):
			state.known_errands.append(errand)
			changed = true
	if changed:
		save_game()

func story_discoveries() -> void:
	var known: Array = state.known_fauna
	if state.chapter >= 2 and not known.has("phoenix"):
		known.append("phoenix")
	if state.chapter >= 3 and not known.has("whale"):
		known.append("whale")
	if state.dispatch >= 1 and not known.has("manta"):
		known.append("manta")

func dismiss_guide(key: String) -> void:
	if not state.guide_seen.has(key):
		state.guide_seen.append(key)
		save_game()

func guide_pending(key: String) -> bool:
	return feature_available(key) and not state.guide_seen.has(key)

func update_wildlife(delta: float, paused: bool) -> void:
	swimmer_waves.fill(Vector4.ZERO)
	for creature in data.wildlife:
		var animal: Node3D = animal_nodes[creature.id]
		var start: float = creature.window[0]
		var end: float = creature.window[1]
		var here: bool = state.clock >= start and state.clock < end if start < end else state.clock >= start or state.clock < end
		animal.visible = here and state.known_fauna.has(creature.id) and sea_dist(creature) < 112
		if not animal.visible:
			wildlife_dwell[creature.id] = 0
			continue
		var pace := 0.46
		var radius := 7.0
		if creature.id == "whale":
			pace = 0.22
			radius = 13.0
		animal.position = at(creature) + forward(time * pace) * radius
		animal.rotation.y = -time * pace - PI / 2.0
		var surface := wave(animal.position)
		MARINE_MODELS.pose(animal, creature.id, time, surface, delta)
		if creature.id in ["whale", "manta"]:
			var slot := 0 if creature.id == "whale" else 1
			var strength := smoothstep(-0.85, 0.36, animal.position.y - surface)
			swimmer_waves[slot] = Vector4(animal.position.x, animal.position.z,
				time * pace + PI / 2.0, strength)
		if paused or sea_dist(creature) > 49 or camera.is_position_behind(animal.position) or not camera.is_position_in_frustum(animal.position):
			wildlife_dwell[creature.id] = 0
			continue
		if state.sighted.has(creature.id):
			continue
		wildlife_dwell[creature.id] = wildlife_dwell.get(creature.id, 0.0) + delta
		if wildlife_dwell[creature.id] >= 0.75:
			state.sighted[creature.id] = state.clock
			state.sighting_places[creature.id] = [animal.position.x,animal.position.z]
			if state.target == creature.id:
				state.target = "mail"
			hud.notice("Avistamento registrado · " + creature.name)
			save_game()

	sea_material.set_shader_parameter("swimmer_waves", swimmer_waves)

func active_postal_route() -> Dictionary:
	for route: Dictionary in postal_routes:
		if route.id == state.postal_route:
			return route
	return {}

func available_postal_routes(index: int) -> Array:
	if state.chapter < 1 or not state.postal_route.is_empty():
		return []
	return postal_routes.filter(func(route): return route.origin == index and revealed_port(int(route.destination)))

func postal_stop(route: Dictionary) -> Dictionary:
	var origin: Dictionary = ports[int(route.origin)]
	var destination: Dictionary = ports[int(route.destination)]
	return {
		"name": "Boia de observação",
		"x": lerpf(origin.x, destination.x, 0.46),
		"y": lerpf(origin.y, destination.y, 0.46)
	}

func update_postal_buoy() -> void:
	var route := active_postal_route()
	postal_buoy.visible = not title_open and not route.is_empty() and not state.postal_observed and not state.postal_notes.has(route.id)
	if postal_buoy.visible:
		postal_buoy.position = at(postal_stop(route))
		postal_buoy.position.y = wave(postal_buoy.position) - 0.29
		postal_buoy.rotation.z = sin(time * 1.3) * 0.12

func accept_postal_route(index: int, route_id: String) -> void:
	if dock_distance(ports[index]) >= 5.0:
		return
	for route: Dictionary in available_postal_routes(index):
		if route.id == route_id:
			state.postal_route = route.id
			state.postal_observed = false
			mark("postal_port")
			hud.notice("Encomenda a bordo · " + ports[int(route.destination)].name)
			return

func abandon_postal_route() -> void:
	if state.postal_route.is_empty():
		return
	state.postal_route = ""
	state.postal_observed = false
	mark("mail")

func finish_postal_route(index: int) -> void:
	var route := active_postal_route()
	if route.is_empty() or index != int(route.destination) or dock_distance(ports[index]) >= 5.0:
		return
	var reward := 1
	if not state.postal_delivered.has(route.id):
		reward += 1
		state.postal_delivered.append(route.id)
	if state.postal_observed and not state.postal_notes.has(route.id):
		reward += 1
		state.postal_notes.append(route.id)
	state.wood += reward
	state.coins += 3
	state.postal_trips += 1
	state.postal_route = ""
	state.postal_observed = false
	if state.target in ["postal_port", "postal_stop"]:
		state.target = "mail"
	save_game()
	hud.postal_receipt(index, route.title, reward)

func waypoint() -> Dictionary:
	var target: String = state.target
	if target in ["postal_port", "postal_stop"]:
		var route := active_postal_route()
		if not route.is_empty():
			return postal_stop(route) if target == "postal_stop" and not state.postal_observed else ports[int(route.destination)]
		target = "mail"
	if target == "mail":
		if state.chapter < 4:
			return ports[state.chapter]
		if awaiting_aurora_bag():
			return data.dispatch_marker
		var entry := current_dispatch()
		return {} if entry.is_empty() else ports[entry.port]
	if target.begins_with("port"):
		return ports[int(target.trim_prefix("port"))]
	for item in data.supplies + data.signals + data.wildlife + data.relics + data.drift_letters:
		if item.id == target:
			return item
	return {}

func dock_distance(port: Dictionary) -> float:
	var relative := (boat.position - at(port)) / ISLAND_SCALE
	var edge := Vector2(1.72 if relative.x >= 0 else -1.72, clampf(relative.z, -1.8, DOCK_TIP))
	return Vector2(relative.x, relative.z).distance_to(edge)

func update_skull_storm(delta: float) -> void:
	flash = move_toward(flash, 0.0, delta * 4.2)
	if skull_weather > 0.26:
		next_strike -= delta
		if next_strike <= 0.0:
			next_strike = weather_random.randf_range(5.8, 11.5)
			var ground := skull_position + Vector3(weather_random.randf_range(-22.0, 22.0),
				weather_random.randf_range(1.0, 7.0), weather_random.randf_range(-26.0, 8.0))
			SKULL_ISLAND.strike(skull_bolt, ground, weather_random)
			flash = 0.77
			if skull_thunder != null:
				skull_thunder.position = ground
				skull_thunder.play()
	else:
		flash = 0.0
	skull_bolt.visible = flash > 0.37

func nearby() -> Dictionary:
	if title_open:
		return {}
	if not state.boarded:
		return {"label":"Embarcar","boarding":true}
	if awaiting_aurora_bag() and sea_dist(data.dispatch_marker) < 6.5:
		return {"label":"Recolher bolsa", "dispatch_bag":true}
	if state.bells == 1:
		for relic in data.relics:
			if not state.found_relics.has(relic.id) and sea_dist(relic) < 6.0:
				return {"label":"Recolher badalo","relic":relic}
	if state.legend == 1:
		for transmission in data.signals:
			if not state.heard.has(transmission.id) and sea_dist(transmission) < 6.0:
				return {"label":"Ouvir boia","transmission":transmission}
	for letter: Dictionary in data.drift_letters:
		if drift_visible(letter) and sea_dist(letter) < 6.0:
			return {"label": "Recolher garrafa", "drift_letter": letter}
	for i in ports.size():
		if dock_distance(ports[i]) < 5.0:
			return {"label":"Atracar","port":i}
	var route := active_postal_route()
	if not route.is_empty() and not state.postal_observed and not state.postal_notes.has(route.id) \
			and sea_dist(postal_stop(route)) < 8.0:
		return {"label": "Registrar observação", "postal_observe": route.observation}
	return {}

func interact() -> void:
	if title_open or hud.modal_open() or not film.is_empty():
		return
	var action := nearby()
	if action.is_empty():
		return
	if action.get("boarding",false):
		state.boarded = true
		courier.hide()
		hud.notice("Carta náutica recebida · Toque no botão destacado")
		hud.refresh()
		save_game()
	elif action.has("drift_letter"):
		var letter: Dictionary = action.drift_letter
		state.collected.append(letter.id)
		if state.target == letter.id:
			state.target = "mail"
		update_drift_letters()
		save_game()
		hud.message("BILHETE À DERIVA", letter.name, letter.note)
	elif action.has("dispatch_bag"):
		state.aurora_bag = true
		state.target = "mail"
		update_dispatch_marker()
		hud.notice("Bolsa do Aurora recolhida · Leve-a a Celina")
		save_game()
	elif action.has("postal_observe"):
		state.postal_observed = true
		state.target = "postal_port"
		save_game()
		hud.message("NOTA DE VIAGEM", "Boia de observação", action.postal_observe)
	elif action.has("relic"):
		var relic: Dictionary = action.relic
		state.found_relics.append(relic.id)
		inventory_nodes[relic.id].hide()
		state.target = bell_destination()
		hud.notice("Badalo de bronze recolhido · %d/2" % state.found_relics.size())
		hud.refresh()
		save_game()
	elif action.has("transmission"):
		var transmission: Dictionary = action.transmission
		state.heard.append(transmission.id)
		state.target = "port6"
		for candidate in data.signals:
			if not state.heard.has(candidate.id):
				state.target = candidate.id
				break
		hud.message("TRANSMISSÃO %d DE 3" % state.heard.size(), transmission.name, transmission.clue)
		save_game()
	else:
		hud.open_port(action.port)

func deliver_letter(index: int) -> void:
	if index != state.chapter or index >= 4 or dock_distance(ports[index]) >= 5.0:
		return
	hud.close_modal()
	state.chapter += 1
	state.coins += 4
	story_discoveries()
	if state.chapter == 4 or state.target == "port%d" % index:
		state.target = "mail"
	save_game()
	start_film(ports[index].title,data.storyScenes[index],index,"CARTA %d DE 4" % state.chapter)

func bell_destination() -> String:
	for relic in data.relics:
		if not state.found_relics.has(relic.id):
			return relic.id
	return "port8"

func start_film(title: String, lines: Array, port: int, label: String) -> void:
	speed = 0.0
	boost_remaining = 0.0
	film_frame_debt = 0.0
	film = {"title":title,"lines":lines,"port":port,"line":0,"label":label,"elapsed":0.0,"paused":false}
	update_lamps()
	update_camera(0.0)
	hud.show_film()

func advance_film(skip: bool = false) -> void:
	if film.is_empty():
		return
	film_frame_debt = 0.0
	if not skip and film.line + 1 < film.lines.size():
		film.line += 1
		film.elapsed = 0.0
		update_lamps()
		update_camera(0.0)
		hud.show_film()
		return
	var first_delivery: bool = film.port == 0 and state.chapter == 1
	if film.port == -1:
		state.intro = true
	film.clear()
	update_lamps()
	hud.close_film()
	if first_delivery:
		hud.notice("O diário tem uma pista de navegação para as Conchas.")
	camera_heading = heading
	camera_look = boat.position + forward(heading) * 3.0 + Vector3.UP * 1.35
	camera.position = boat.position - forward(heading)*8.5 + Vector3.UP*3.2
	save_game()

func mark(id: String) -> void:
	state.target = id
	hud.close_modal()
	hud.refresh()
	save_game()

func rest() -> void:
	state.clock = 6.5
	state.weather = 0.0
	state.storm_target = 0.0
	state.weather_timer = weather_random.randf_range(70.0, 150.0)
	state.front_bearing = weather_random.randf_range(-PI,PI)
	hud.close_modal()
	hud.notice("Amanheceu no Arquipélago do Vidro")
	save_game()

func restore() -> void:
	var saved := SAVE_SYSTEM.read(SAVE_PATH, state, ports.size())
	match saved.status:
		"future", "unreadable":
			save_blocked = true
			save_message = "O progresso existente está protegido. Esta sessão não será salva."
			return
		"invalid":
			if SAVE_SYSTEM.preserve(SAVE_PATH) != OK:
				save_blocked = true
				save_message = "Não foi possível proteger o save danificado. Esta sessão não será salva."
				return
			save_message = "O save danificado foi guardado. Nenhuma cópia válida foi encontrada."
		"missing":
			pass
	if saved.status != "ok":
		for suffix in [".next", ".bak"]:
			saved = SAVE_SYSTEM.read(SAVE_PATH + suffix, state, ports.size())
			if saved.status == "ok":
				save_message = "Progresso recuperado de uma cópia local."
				# Commit a recovered pending write before another save can replace it.
				if suffix == ".next" and DirAccess.rename_absolute(SAVE_PATH + suffix, SAVE_PATH) != OK:
					save_blocked = true
					save_message = "Progresso recuperado. Esta sessão não será salva."
				break
	if saved.status != "ok":
		return
	state = saved.state
	if not state.guide_started:
		# Keep destinations and accomplishments from saves made before guides existed.
		for key in ["map", "journal", "routes", "cargo"]:
			if feature_available(key):
				state.guide_seen.append(key)
		for key in ["orchard", "legend", "ceramics", "bells"]:
			if state[key] > 0:
				state.known_errands.append(key)
		for id in state.sighted:
			state.known_fauna.append(id)
		if state.target.begins_with("port"):
			state.known_ports.append(state.target.trim_prefix("port"))
		story_discoveries()
		state.guide_started = true
	state.dispatch = clampi(state.dispatch, 0, data.dispatches.size())
	state.postal_trips = maxi(0, state.postal_trips)
	state.coal = maxi(0, state.coal)
	state.coins = maxi(0, state.coins)
	state.boiler_heat = clampf(state.boiler_heat, 0.0, BOILER.CAPACITY)
	state.steam_pressure = clampf(state.steam_pressure, 0.0, 1.0)
	if active_postal_route().is_empty():
		state.postal_route = ""
		state.postal_observed = false
	state.hull_condition = clampf(state.hull_condition, 20.0, 100.0)
	if not YARD.PAINTS.has(state.hull_paint):
		state.hull_paint = "original"
	apply_hull_paint()
	var stored: Array = saved.boat
	if stored.size() == 2 and LIMITS.has_point(Vector2(stored[0], stored[1])):
		boat.position = Vector3(stored[0], 0, stored[1])
		if not can_sail(boat.position, false):
			boat.position = recover_berth(boat.position)
			if save_message.is_empty():
				save_message = "O barco foi reposicionado em água navegável."
	heading = saved.heading
	camera_heading = heading

func recover_berth(position: Vector3) -> Vector3:
	if position.distance_to(skull_position) < 60.0 * ISLAND_SCALE:
		var nearest := Vector3.INF
		for step in SKULL_ISLAND.CHANNEL:
			var candidate := skull_position + Vector3(step.x, 0, step.y) * ISLAND_SCALE
			if can_sail(candidate, false) and candidate.distance_squared_to(position) < nearest.distance_squared_to(position):
				nearest = candidate
		if nearest.is_finite():
			return nearest
	for radius in range(2, 81, 2):
		for sector in 24:
			var candidate := position + forward(TAU * sector / 24.0) * radius
			if can_sail(candidate, false):
				return candidate
	return at(ports[DEPARTURE_PORT]) + Vector3(3.7, 0, 5.8) * ISLAND_SCALE

func admin_unlocked() -> bool:
	return valid_admin_code(FileAccess.get_file_as_string(ADMIN_FILE))

func valid_admin_code(value: String) -> bool:
	var code := value.strip_edges().to_lower().replace("-", "")
	return code.length() == 24 and code.sha256_text() == ADMIN_KEY_HASH

func unlock_admin(value: String) -> bool:
	if not valid_admin_code(value):
		return false
	var file := FileAccess.open(ADMIN_FILE, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(value.strip_edges())
	return file.get_error() == OK

func admin_active() -> bool:
	return not admin_snapshot.is_empty()

func begin_admin_test() -> bool:
	if admin_active() or title_open or not film.is_empty() or not admin_unlocked():
		return false
	save_game()
	admin_snapshot = {
		"state": state.duplicate(true), "position": boat.position, "heading": heading,
		"boost_remaining": boost_remaining, "boost_cooldown": boost_cooldown,
		"impact_lock": impact_lock,
	}
	hud.refresh()
	return true

func end_admin_test() -> void:
	if not admin_active():
		return
	hud.close_modal()
	state = admin_snapshot.state
	boat.position = admin_snapshot.position
	heading = admin_snapshot.heading
	boost_remaining = admin_snapshot.boost_remaining
	boost_cooldown = admin_snapshot.boost_cooldown
	impact_lock = admin_snapshot.impact_lock
	admin_snapshot.clear()
	test_speed = 1.0
	test_infinite_fuel = false
	test_weather = -1.0
	speed = 0.0
	water_drift_velocity = Vector3.ZERO
	courier.visible = not state.boarded
	apply_hull_paint()
	update_lamps()
	hud.refresh()

func admin_jump(port: int) -> bool:
	if not admin_active() or port < 0 or port >= ports.size():
		return false
	var destination := at(ports[port])
	for offset in [Vector3(3.7, 0, 7.8), Vector3(-3.7, 0, 7.8), Vector3(0, 0, 12.0)]:
		var candidate: Vector3 = destination + offset
		if can_sail(candidate, false):
			state.boarded = true
			state.anchored = false
			courier.hide()
			boat.position = candidate
			state.target = "port%d" % port
			speed = 0.0
			water_drift_velocity = Vector3.ZERO
			hud.refresh()
			return true
	return false

func save_game() -> void:
	if title_open or save_blocked or admin_active():
		return
	state.guide_started = true
	var result := SAVE_SYSTEM.write(SAVE_PATH, state, boat.position, heading)
	if result != OK and not save_error_reported:
		save_error_reported = true
		push_warning("Falha ao gravar progresso: " + error_string(result))
		if hud != null:
			hud.notice("Não foi possível salvar o progresso.")
	elif result == OK:
		save_error_reported = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and hud != null:
		hud.go_back()
	if (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST) and boat != null:
		save_game()

func _exit_tree() -> void:
	for channel in [surf, beach_audio, rain_audio, music, title_music, skull_music, skull_thunder]:
		if is_instance_valid(channel):
			channel.stop()
			channel.stream = null
