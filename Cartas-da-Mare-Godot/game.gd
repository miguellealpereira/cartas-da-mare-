extends Node3D

const SAVE_PATH = "user://cartas.json"
const PAINT = preload("res://paint.gdshader")
const SEA = preload("res://sea.gdshader")
const SKY = preload("res://sky.gdshader")
const BEAM_SHADER = preload("res://lighthouse_beam.gdshader")
const HUD = preload("res://hud.gd")
const VOYAGE = preload("res://voyage.gd")
const LANDSCAPE = preload("res://landscape.gd")
const SHIPWRIGHT = preload("res://shipwright.gd")
const SEA_RAIN = preload("res://sea_rain.gd")
const WORLD = Vector2(410, 485)
const DEPARTURE_PORT := 4
const LIGHTHOUSE_PORT := 3
const WAKE_POINTS := 10
const WAKE_LIFETIME := 1.9
const MOBILE_SCALES := [0.60, 0.70, 0.80]
const LIMITS = Rect2(-465, -625, 935, 950)

var data: Dictionary
var ports: Array
var state := {
	"chapter": 0, "clock": 15.7, "wood": 0, "collected": [], "installed": [],
	"orchard": 0, "legend": 0, "heard": [], "sighted": {}, "target": "mail", "intro": false,
	"weather": 0.0, "storm_target": 0.0, "weather_timer": 0.0, "front_bearing": null, "panorama": false, "boarded": false,
	"sighting_places": {}, "ceramics": 0, "bells": 0, "found_relics": []
}
var inventory_nodes: Dictionary
var animal_nodes: Dictionary
var wildlife_dwell: Dictionary
var finishes: Dictionary
var boat: Node3D
var float_body: Node3D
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
var wake_sample_at := 0.0
var coast_positions := PackedVector2Array()
var weather_random := RandomNumberGenerator.new()
var quality_level := 1
var quality_window := 0.0
var quality_frames := 0
var quality_good_windows := 0
var surf: AudioStreamPlayer
var music: AudioStreamPlayer
var title_music: AudioStreamPlayer
var title_beam: MeshInstance3D
var dock_stage: Node3D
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
var beam: SpotLight3D
var bow_lamp: SpotLight3D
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
var chasing := false

func _ready() -> void:
	if mobile_profile:
		Engine.max_fps = 30
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().scaling_3d_scale = MOBILE_SCALES[quality_level]
	data = JSON.parse_string(FileAccess.get_file_as_string("res://world.json"))
	ports = data.ports
	for site in ports:
		var center := at(site) - Vector3(0, 0, 10)
		coast_positions.append(Vector2(center.x, center.z))
	weather_random.randomize()
	build_sky()
	build_sea()
	for i in ports.size():
		build_port(ports[i], i)
	build_pickups()
	build_wildlife()
	build_boat()
	build_courier()
	build_mooring()
	build_title_beam()
	build_dock_stage()
	restore()
	if state.front_bearing == null:
		state.front_bearing = weather_random.randf_range(-PI,PI)
	if not state.boarded:
		boat.position = at(ports[DEPARTURE_PORT]) + Vector3(-1.82,0.0,3.05)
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
	camera.near = 0.30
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
		surf = AudioStreamPlayer.new()
		surf.stream = preload("res://surf.wav")
		surf.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		surf.stream.loop_end = 128000
		surf.volume_db = -21.0
		add_child(surf)
		surf.play()
		music = AudioStreamPlayer.new()
		var melody: AudioStreamOggVorbis = preload("res://voyage.ogg")
		melody.loop = true
		music.stream = melody
		music.volume_db = -17.5
		add_child(music)
		title_music = AudioStreamPlayer.new()
		var theme: AudioStreamOggVorbis = preload("res://arrival.ogg")
		theme.loop = true
		title_music.stream = theme
		title_music.volume_db = -14.0
		add_child(title_music)
		title_music.play()

func place_title_boat() -> void:
	var port := at(ports[LIGHTHOUSE_PORT])
	boat.position = port + Vector3(2.1,0,3.45)
	heading = -2.01
	camera_heading = heading
	courier.hide()

func build_courier() -> void:
	courier = Node3D.new()
	courier.position = at(ports[DEPARTURE_PORT]) + Vector3(0,0.88,-1.10)
	courier.rotation.y = 0.73
	add_child(courier)
	for x in [-0.16,0.16]:
		block(courier, Vector3(x,0.30,0), Vector3(0.22,0.60,0.22), "#504039")
		block(courier, Vector3(x,0.087,0.06), Vector3(0.25,0.17,0.36), "#423731")
	block(courier, Vector3(0,.86,0), Vector3(.52,.69,.35), "#9d6948")
	block(courier, Vector3(-.31,.84,0), Vector3(.14,.58,.16), "#b17b56")
	block(courier, Vector3(.31,.84,0), Vector3(.14,.58,.16), "#a67150")
	cone(courier, Vector3(0,1.35,0), .20,.17,.26,"#d4a482",6)
	cone(courier, Vector3(0,1.51,0), .28,.18,.13,"#615449",7)
	block(courier, Vector3(-.20,.71,.22), Vector3(.25,.29,.12), "#664738")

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
	var cleat := port + Vector3(1.25 if title_open else -1.25,1.15,0.18)
	var tie := float_body.to_global(Vector3(2.19,0.43,0))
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
	title_beam.position = at(ports[LIGHTHOUSE_PORT]) + Vector3(1,16.35,-11)
	title_beam.mesh = geometry.commit()
	var light_material := ShaderMaterial.new()
	light_material.shader = BEAM_SHADER
	title_beam.material_override = light_material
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
	var awning: MeshInstance3D = block(dock_stage,Vector3(0,4.48,-0.15),Vector3(3.8,0.12,0.93),"#4e6664")
	awning.rotation_degrees.x = 6
	for n in 7:
		block(dock_stage,Vector3(0,.71,-0.30+n*.20),Vector3(3.53,.17,.19),"#9a7853")
	dock_art = StandardMaterial3D.new()
	dock_art.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dock_art.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	dock_art.alpha_scissor_threshold = .35
	dock_art.cull_mode = BaseMaterial3D.CULL_DISABLED
	var canvas := QuadMesh.new()
	canvas.size = Vector2(3.00,3.63)
	dock_portrait = MeshInstance3D.new()
	dock_portrait.mesh = canvas
	dock_portrait.position = Vector3(0,2.59,0.08)
	dock_portrait.material_override = dock_art
	dock_portrait.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dock_stage.add_child(dock_portrait)
	dock_stage.hide()

func view_dock(index: int, resident: String = "") -> void:
	var changed := dock_view_index != index
	dock_view_index = index
	speed = 0.0
	chasing = false
	dock_stage.position = at(ports[index])+Vector3(-1.87,0,0.68)
	dock_stage.rotation.y = 0.34
	dock_stage.visible = not resident.is_empty()
	if dock_stage.visible:
		dock_art.albedo_texture = load("res://art/%s-scene.svg"%resident)
		dock_art.albedo_color = Color("#fff0db").lerp(Color("#9daec6"),current_weather()*0.55)
	if changed:
		update_camera(0.0)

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
	title_beam.hide()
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
	lighting.shadow_enabled = not mobile_profile
	lighting.directional_shadow_max_distance = 95
	add_child(lighting)

func build_sea() -> void:
	# One continuous mesh, with smaller cells near the boat and larger cells further out.
	var steps: PackedFloat32Array = [0.0]
	var distance := 0.0
	for i in (30 if mobile_profile else 39):
		distance += (2.45 if mobile_profile else 1.78) * pow(1.17, maxi(0, i - 13))
		steps.append(distance)
		steps.insert(0, -distance)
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
	sea_material.set_shader_parameter("high_detail", not mobile_profile or quality_level > 0)
	sea_material.set_shader_parameter("foam_noise", preload("res://clouds.png"))
	wake_uniform.resize(WAKE_POINTS)
	sea_material.set_shader_parameter("coast_centers", coast_positions)
	water_geometry.material_override = sea_material
	add_child(water_geometry)

func build_port(port: Dictionary, index: int) -> void:
	var island := Node3D.new()
	island.position = at(port)
	add_child(island)
	LANDSCAPE.coast(self,island,index,port.kind)
	for i in 4:
		var bearing := i * 1.39 + index * 0.74
		var boulder := cone(island, Vector3(cos(bearing)*11.4, 0.6, -10 + sin(bearing)*6.6),
			2.18, 1.06, 3.4, ["#514b43", "#675c4f", "#776856", "#574e42"][i], 5)
		boulder.rotation = Vector3(0.09 + i * 0.08, bearing, -0.13)
	for i in 5:
		var x := sin((i + index) * 1.71) * (8.4 - i * 0.22)
		var z := -10.6 - cos(i * 0.81 + index) * 4.8
		if port.kind == "orchard":
			block(island, Vector3(x, 4.55, z), Vector3(0.25, 2.5, 0.27), "#5d3c31")
			cone(island, Vector3(x, 6.18, z), 1.16, 0.46, 2.0, "#8e994d", 6)
			block(island, Vector3(x + 0.56, 6.24, z + 0.91), Vector3.ONE * 0.22, "#ffaa58", 0.21)
		else:
			var size := 0.72 + fmod(float(i + index) * 0.38, 0.55)
			block(island, Vector3(x, 4.2, z), Vector3(0.29, 1.6, 0.28), "#524a38")
			for j in 3:
				cone(island, Vector3(x, 4.7 + j * 0.92 * size, z), (1.38 - j * 0.31) * size, 0.0,
					2.7 * size, ["#324c3c", "#3b5645", "#44604b"][j], 5)
	if port.kind == "lighthouse":
		cone(island, Vector3(1, 9.2, -11), 1.9, 1.26, 11.8, "#ded0a4", 8)
		cone(island, Vector3(1, 15.28, -11), 1.85, 1.72, 0.65, "#ab5e49", 8)
		beacon = cone(island, Vector3(1, 16.35, -11), 1.35, 1.26, 1.7, "#46534c", 8)
		cone(island, Vector3(1, 17.65, -11), 1.84, 0.0, 1.25, "#984a3e", 8)
		beam = SpotLight3D.new()
		beam.position = Vector3(1, 16.3, -11)
		beam.light_color = Color("#ffd997")
		beam.light_energy = 6
		beam.spot_range = 122
		beam.spot_angle = 15
		island.add_child(beam)
		house(island, Vector3(-4, 3.5, -8), 0.83, port.roof)
	elif port.kind == "ceramics":
		house(island,Vector3(-3,3.5,-8),1.05,port.roof)
		cone(island,Vector3(4,4.45,-8),1.35,0.96,2.2,"#8c5040",10)
		cone(island,Vector3(4,5.7,-8),0.42,0.35,1.26,"#574034",8)
		block(island,Vector3(4,4.1,-6.92),Vector3(.65,.49,.12),"#dc8c55",1.0)
	elif port.kind == "bells":
		house(island,Vector3(-4,3.5,-10),0.83,port.roof)
		for x in [2.9,6.1]:
			block(island,Vector3(x,6,-9),Vector3(.35,5.0,.35),"#6c5343")
		block(island,Vector3(4.5,8.37,-9),Vector3(3.67,.28,.44),"#6c5343")
		cone(island,Vector3(4.5,7.15,-9),1.0,.39,1.43,"#ac8c5a",12)
		cone(island,Vector3(4.5,6.30,-9),1.07,1.0,.29,"#805238",12)
	elif port.kind == "radio":
		house(island, Vector3(-2, 3.5, -8), 1.0, port.roof)
		block(island, Vector3(4.7, 8.5, -11), Vector3(0.26, 10.5, 0.26), "#836a5b")
		block(island, Vector3(4.7, 12.5, -11), Vector3(5.4, 0.14, 0.14), "#c8b294")
		block(island, Vector3(4.7, 13.83, -11), Vector3.ONE * 0.40, "#ef7958", 1.4)
	else:
		house(island, Vector3(-3, 3.5, -8), 1.02, port.roof)
		if port.kind != "orchard":
			house(island, Vector3(4, 3.5, -11), 0.84, "#8f5d47")
	if port.kind == "workshop":
		block(island, Vector3(3.1, 2.1, -4.3), Vector3(3.6, 0.31, 4.3), "#927658")
		for j in 4:
			block(island, Vector3(3.1, 2.3, -5.6 + j * 0.86), Vector3(3.4, 0.20, 0.14), "#5c5443")
	for j in 11:
		block(island, Vector3(0, 0.75, -4.9 + j * 0.54), Vector3(2.75, 0.2, 0.51), "#a5845c")
	for x in [-1.25, 1.25]:
		for z in [-0.5, -3.0]:
			block(island, Vector3(x, 0.35, z), Vector3(0.20, 1.8, 0.23), "#563f32")
		block(island, Vector3(x, 1.5, 0.20), Vector3(0.18, 1.6, 0.18), "#684d38")
		block(island, Vector3(x, 2.48, 0.20), Vector3.ONE * 0.37, "#ffd189", 1.1)

func house(parent: Node3D, base: Vector3, scale_factor: float, roof: String) -> void:
	var building := Node3D.new()
	building.position = base
	building.scale = Vector3.ONE * scale_factor
	parent.add_child(building)
	block(building, Vector3(0, 1.23, 0), Vector3(4.6, 2.46, 3.5), "#d9b986")
	var points: Array[Vector3] = [
		Vector3(-2.6, 2.32, -2), Vector3(2.6, 2.32, -2), Vector3(0, 4.02, -2),
		Vector3(-2.6, 2.32, 2), Vector3(2.6, 2.32, 2), Vector3(0, 4.02, 2)]
	facets(building, points, PackedInt32Array([0,1,2,3,5,4,0,2,5,0,5,3,1,4,5,1,5,2]), roof)
	for x in [-1.35, 1.35]:
		block(building, Vector3(x, 1.40, 1.78), Vector3(0.54, 0.68, 0.10), "#ffcf88", 0.82)
	block(building, Vector3(0, 0.88, 1.77), Vector3(0.71, 1.75, 0.08), "#7b543f")
	block(building, Vector3(0, 0.09, 1.83), Vector3(4.48, 0.18, 0.11), "#7b6752")
	for x in [-2.19, 2.19]:
		block(building, Vector3(x, 1.1, 1.76), Vector3(0.12, 2.20, 0.09), "#8d7157")

func build_boat() -> void:
	boat = Node3D.new()
	boat.position = at({"x":0.49,"y":0.83})
	add_child(boat)
	float_body = Node3D.new()
	boat.add_child(float_body)
	SHIPWRIGHT.build(self,float_body)
	bow_lamp = SpotLight3D.new()
	bow_lamp.position = Vector3(1.53, 0.71, 0)
	bow_lamp.rotation_degrees.y = -90
	bow_lamp.light_color = Color("#ffce82")
	bow_lamp.light_energy = 2.0
	bow_lamp.spot_range = 34
	bow_lamp.spot_angle = 27
	float_body.add_child(bow_lamp)

func build_pickups() -> void:
	for item in data.supplies + data.signals + data.relics:
		var holder := Node3D.new()
		holder.position = at(item)
		add_child(holder)
		inventory_nodes[item.id] = holder
		if item.id.begins_with("wood"):
			block(holder, Vector3(0, 0.1, 0), Vector3(1.32, 0.75, 0.82), "#a98257")
			for x in [-0.45,0.45]:
				block(holder, Vector3(x, 0.47, 0), Vector3(0.14, 0.13, 0.85), "#594b3e")
		elif item.id.begins_with("badalo"):
			block(holder,Vector3(0,.26,0),Vector3(.91,.41,.64),"#92765b")
			cone(holder,Vector3(0,.71,0),.24,.12,.57,"#dfaa62",8,.41)
			block(holder,Vector3(0,1.08,0),Vector3(.12,.16,.11),"#e3b874",.51)
			holder.hide()
		else:
			cone(holder, Vector3(0, 0.34, 0), 0.62, 0.29, 0.96, "#bd6a54", 6)
			block(holder, Vector3(0, 1.02, 0), Vector3(0.09, 0.54, 0.09), "#756b57")
			block(holder, Vector3(0, 1.43, 0), Vector3.ONE * 0.32, "#ffc476", 1.4)

func build_wildlife() -> void:
	for creature in data.wildlife:
		var animal := Node3D.new()
		add_child(animal)
		animal_nodes[creature.id] = animal
		var tint := "#e59059" if creature.id == "phoenix" else "#80c6c8"
		var body := SphereMesh.new()
		body.radius = 0.6
		body.height = 1.2
		body.radial_segments = 8
		body.rings = 4
		var hull := model(animal, body, Vector3.ZERO, tint, 0.22, 0.36)
		hull.scale = Vector3(4.8, 0.56, 1.0) if creature.id == "whale" else Vector3(1.45, 0.37, 0.65)
		for side in [-1.0, 1.0]:
			var wing := Node3D.new()
			wing.name = "Left" if side < 0 else "Right"
			animal.add_child(wing)
			var wing_color := "#f6b768" if creature.id == "phoenix" else "#9ccfcb"
			var start := -2.0 if creature.id == "whale" else 0.0
			var points: Array[Vector3] = [Vector3(start+0.35, 0.04, 0), Vector3(start-0.62,0,side*2.2),
				Vector3(start-1.05,-0.05,side*1.17), Vector3(start-0.75,0,0)]
			facets(wing,points,PackedInt32Array([0,1,2,0,2,3,2,1,0,3,2,0]),wing_color)
		if creature.id == "whale":
			for i in 6:
				block(animal,Vector3(-1.51+i*0.61,0.26,sin(i*1.8)*0.32),Vector3.ONE*0.14,"#b9ffeb",2.0)

func update_lamps() -> void:
	var lit: bool = title_open or state.chapter >= 4 and not (film.get("port", -1) == 3 and film.get("line", 0) == 0)
	beacon.material_override = material("#ffd079", 0.2, 2.0) if lit else material("#46534c")
	beam.visible = lit
	bow_lamp.visible = state.installed.has("lamp")

func wave_exposure(point: Vector3) -> float:
	var distance_sq := INF
	var location := Vector2(point.x, point.z)
	for coast in coast_positions:
		distance_sq = minf(distance_sq, location.distance_squared_to(coast))
	return smoothstep(13.0, 76.0, sqrt(distance_sq))

func wave(point: Vector3) -> float:
	var exposure := wave_exposure(point)
	if title_open:
		exposure = pow(exposure, 0.56)
	var weather := current_weather()
	var long_wave := sin(point.x * 0.112 + point.z * 0.083 - time * lerpf(1.25, 1.69, weather))
	var short_wave := sin(-point.x * 0.34 + point.z * 0.245 + time * 1.66)
	var amplitude := lerpf(0.10, 1.22 + weather * 1.05 + (0.92 if title_open else 0.0), exposure)
	var shape := long_wave + (long_wave * long_wave - 0.5) * 0.38 * exposure
	var cross_wave := sin(point.x * 0.071 - point.z * 0.183 - time * 1.12)
	return shape * amplitude + cross_wave * exposure * (0.29 + weather * 0.31) + short_wave * lerpf(0.07, 0.24 + weather * 0.17, exposure)

func current_weather() -> float:
	return lerpf(0.37,0.98,smoothstep(0.3,20.0,title_elapsed)) if title_open else float(state.weather)

func hull_thrust_factor(forward_direction: Vector3) -> float:
	var weather := current_weather()
	var exposure := wave_exposure(boat.position)
	var climb := maxf(0.0, wave(boat.position + forward_direction * 2.5) - wave(boat.position - forward_direction * 1.7))
	return clampf(1.0 - weather*(0.18 + exposure*0.19) - minf(climb*0.43,0.47), 0.32, 1.0)

func float_hull(delta: float, direction: Vector3) -> void:
	var side := Vector3(-direction.z,0,direction.x)
	var fore := wave(boat.position + direction*2.4)
	var aft := wave(boat.position - direction*1.9)
	var port := wave(boat.position + side*1.05)
	var starboard := wave(boat.position - side*1.05)
	var energy := current_weather() * wave_exposure(boat.position)
	var trim := clampf((fore-aft)*0.24+sin(time*2.8)*energy*0.072,-0.42,0.42)
	var heel := clampf((port-starboard)*0.38+sin(time*2.0+0.7)*energy*0.14,-0.49,0.49)
	var height := (fore+aft+port+starboard)*0.25 + 0.10
	var response := 1.0-exp(-delta*7.0) if delta>0.0 else 1.0
	boat.rotation.y = -heading
	float_body.position.y = lerpf(float_body.position.y,height,response)
	float_body.rotation.z = lerpf(float_body.rotation.z,trim,response)
	float_body.rotation.x = lerpf(float_body.rotation.x,heel,response)
	update_mooring()

func update_wake(direction: Vector3) -> void:
	while not trail_history.is_empty() and time - trail_history.back().z > WAKE_LIFETIME:
		trail_history.pop_back()
	var moving := chasing and absf(speed) > 2.4
	var stern := boat.position - direction * (1.46 if speed >= 0.0 else -1.2)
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
	state.weather = lerpf(previous, state.storm_target, 1.0 - exp(-delta * 0.19))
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

func _process(delta: float) -> void:
	if not mobile_profile or not is_visible_in_tree() or hud == null:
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
	quality_window = 0.0
	quality_frames = 0
	if average > 0.041:
		quality_good_windows = 0
		set_quality(quality_level - 1)
	elif average < 0.035:
		quality_good_windows += 1
		if quality_good_windows >= 4:
			quality_good_windows = 0
			set_quality(quality_level + 1)
	else:
		quality_good_windows = 0

func set_quality(level: int) -> void:
	var next := clampi(level, 0, MOBILE_SCALES.size()-1)
	if next != quality_level:
		quality_level = next
		get_viewport().scaling_3d_scale = MOBILE_SCALES[next]
		if sea_material != null:
			sea_material.set_shader_parameter("high_detail", next > 0)

func forward(yaw: float) -> Vector3:
	return Vector3(cos(yaw), 0, sin(yaw))

func sea_dist(point: Dictionary) -> float:
	return at(point).distance_to(boat.position)

func can_sail(point: Vector3) -> bool:
	if not LIMITS.has_point(Vector2(point.x, point.z)):
		return false
	for port in ports:
		var center := at(port) - Vector3(0,0,10)
		var offset := point - center
		var old_offset := boat.position - center
		var depth := Vector2(offset.x / 14.2, offset.z / 8.1).length_squared()
		if depth < 1.0 and depth <= Vector2(old_offset.x / 14.2, old_offset.z / 8.1).length_squared():
			return false
	return true

func _physics_process(delta: float) -> void:
	if hud == null:
		return
	time += delta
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
		var turn_rate := 2.27 if state.installed.has("rudder") else 1.62
		heading = wrapf(heading + steering.x * delta * turn_rate, -PI, PI)
		var top_speed := 12.5 if not state.installed.has("engine") else 17.5
		var facing := forward(heading)
		var thrust := hull_thrust_factor(facing)
		var desired := -steering.y * (top_speed if steering.y < 0.0 else 4.5) * thrust
		speed = lerpf(speed, desired, 1.0 - exp(-delta * 2.45))
		var path := forward(heading) * speed * delta
		chasing = path.length() > 0.012 and can_sail(boat.position + path)
		if chasing:
			boat.position += path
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
	var direction := forward(heading)
	float_hull(delta,direction)
	var visual_clock: float = 19.28 if title_open else state.clock
	var sun_angle := (visual_clock - 6.0) * TAU / 24.0
	var sun_direction := Vector3(cos(sun_angle) * 0.90, sin(sun_angle) * 0.83, -0.37).normalized()
	var sun := sin(sun_angle)
	var night := clampf((0.26 - sun) / 0.54, 0, 1)
	var sunset := maxf(0, 1.0 - absf(sun) * 3.0)
	var air := Color("#6e9690").lerp(Color("#29384f"), night).lerp(Color("#ba8063"), sunset * 0.43)
	var weather := current_weather()
	air = air.lerp(Color("#253447"), weather * 0.87)
	if title_open:
		air = Color("#465b80").lerp(Color("#25334c"),weather*0.56)
		sea_material.set_shader_parameter("title_sea", 1.0)
		sky_material.set_shader_parameter("title_sky", 1.0)
		title_beam.rotation.y = -0.18 + sin(title_elapsed*0.19)*0.29
	var front := approaching_front()
	var wind := storm_direction()
	var next_sky := Vector3(night, sunset, weather)
	if time >= sky_update_at or absf(last_front-front)>0.035 or last_sky.distance_squared_to(next_sky)>0.0016 or last_sun.distance_squared_to(sun_direction)>0.0015:
		sky_update_at = time + 0.12
		last_sky = next_sky
		last_sun = sun_direction
		last_front = front
		sky_material.set_shader_parameter("sun_direction", sun_direction)
		sky_material.set_shader_parameter("cloud_drift", Vector2(time*0.00345,time*0.00215))
		sky_material.set_shader_parameter("front_progress", front)
		sky_material.set_shader_parameter("storm_direction", wind)
		sea_material.set_shader_parameter("sun_direction", sun_direction)
		sky_material.set_shader_parameter("night", night)
		sky_material.set_shader_parameter("sunset", sunset)
		sky_material.set_shader_parameter("weather", weather)
	environment.fog_light_color = air
	environment.fog_density = lerpf(0.007, 0.022, night) + weather * 0.020
	environment.ambient_light_color = Color("#a1b7b9").lerp(Color("#778eb3"),night).lerp(Color("#718094"),weather*0.62)
	environment.ambient_light_energy = lerpf(0.82, 0.52, night) * (1.0 - weather*0.43)
	var daylight := smoothstep(-0.19,0.42,sun)
	lighting.light_energy = 1.18 * daylight * (1.0 - weather * 0.81)
	lighting.light_color = Color("#fff2d4").lerp(Color("#eca277"), sunset * 0.63).lerp(Color("#8aa0bb"),weather*0.7)
	if title_open:
		lighting.light_color = Color("#9bc9ff")
		lighting.light_energy = 0.46 - weather*0.20
		lighting.look_at(Vector3(0.36,-0.48,-0.65))
	else:
		lighting.look_at(-sun_direction)
	beam.rotation = Vector3(-0.18, time * 0.52, 0)
	water_geometry.position = boat.position
	sea_material.set_shader_parameter("clock", time)
	sea_material.set_shader_parameter("darkness", night)
	sea_material.set_shader_parameter("weather", weather)
	sea_material.set_shader_parameter("sunset", sunset)
	if surf != null:
		surf.volume_db = -22.0 + weather * 6.0
		surf.pitch_scale = 1.0 + weather * 0.17
	if music != null:
		music.volume_db = -17.5 - weather * 6.2
	if not title_open:
		voyage.animate(delta, time, boat.position, direction, night, weather, speed)
	sea_material.set_shader_parameter("boat_position", Vector2(boat.position.x, boat.position.z))
	sea_material.set_shader_parameter("heading", Vector2(direction.x, direction.z) * (-1.0 if speed < 0 else 1.0))
	update_wake(direction)
	update_camera(delta)
	update_beacon_reflection(night)
	sea_rain.animate(camera.position, wind, time, weather)
	var nearest_shore := Vector2(3000, 3000)
	var shore_distance := 73.0 * 73.0
	for site in ports:
		var point := at(site) - Vector3(0, 0, 10)
		var camera_distance := camera.position.distance_squared_to(point)
		if camera_distance < shore_distance:
			shore_distance = camera_distance
			nearest_shore = Vector2(point.x,point.z)
	sea_material.set_shader_parameter("shore", nearest_shore)
	if not title_open:
		update_wildlife(delta, paused)
	clock_timer += delta
	if clock_timer > 0.09:
		clock_timer = 0
		hud.refresh()

func update_beacon_reflection(night: float) -> void:
	if not beam.visible:
		sea_material.set_shader_parameter("beacon_strength",0.0)
		return
	var lamp := beacon.global_position
	var observer := camera.position
	var facing := Vector2(lamp.x-observer.x,lamp.z-observer.z)
	var distance := facing.length()
	var intensity := 1.0-smoothstep(42.0,118.0,distance)
	intensity *= 0.95 if title_open else night*0.75+0.20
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
		camera.position = port + Vector3(8.5 - ease*2.1,4.2 + sin(title_elapsed*0.6)*0.12,30.0 - ease*2.7)
		camera.look_at(port + Vector3(16.3,6.3,-8.0))
		camera.fov = 53.0
		return
	if not film.is_empty():
		film.elapsed += delta
		var line: int = film.line
		var site: int = film.port
		var target := at(ports[DEPARTURE_PORT]) + Vector3(0,1.4,-1.3) if site < 0 else at(ports[site]) - Vector3(0,-2.8,7)
		var distance := 12.5 if site < 0 else (47.0 if site == 3 else 33.0)
		var yaw := 0.43 + line * 0.44 if site < 0 else 1.27 + line * 0.51
		yaw += float(film.elapsed) * 0.047
		camera.position = target + forward(yaw) * distance + Vector3(0,5.7 + line * 1.45,0)
		camera.look_at(target + Vector3.UP * (4.1 if site == 3 else 0.85))
		return
	if dock_view_index >= 0:
		var port := at(ports[dock_view_index])
		var drift := sin(time*.22)*.12
		camera.position = port + Vector3(3.45+drift,2.95,7.35)
		camera.look_at(port + Vector3(1.48,2.76,-2.8))
		camera.fov = 53.0
		dock_portrait.position.y = 2.59+sin(time*1.1)*.019
		return
	lookout = lerpf(lookout, float(state.panorama), 1.0 - exp(-delta*2.7))
	camera_heading = lerp_angle(camera_heading, heading + orbit, 1.0 - exp(-delta*lerpf(4.6,2.45,lookout)))
	var direction := forward(camera_heading)
	var desired_distance := lerpf(9.25, 15.8, lookout)
	var distance := desired_distance if can_sail(boat.position - direction * desired_distance) else 5.3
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

func handle_pickups() -> void:
	for item in data.supplies:
		var holder: Node3D = inventory_nodes[item.id]
		holder.visible = not state.collected.has(item.id)
		if holder.visible and sea_dist(item) < 4.7:
			state.collected.append(item.id)
			state.wood += int(item.count)
			holder.hide()
			if state.target == item.id:
				state.target = "mail"
			hud.notice("Madeira recolhida · +%d" % int(item.count))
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

func update_wildlife(delta: float, paused: bool) -> void:
	for creature in data.wildlife:
		var animal: Node3D = animal_nodes[creature.id]
		var start: float = creature.window[0]
		var end: float = creature.window[1]
		var here: bool = state.clock >= start and state.clock < end if start < end else state.clock >= start or state.clock < end
		animal.visible = here and sea_dist(creature) < 112
		if not animal.visible:
			wildlife_dwell[creature.id] = 0
			continue
		var offset := forward(time * 0.46) * 7.0
		var loft := (4.1 + sin(time * 1.9)) if creature.id == "phoenix" else sin(time * 1.15) * 0.4
		animal.position = at(creature) + offset + Vector3.UP * loft
		animal.rotation.y = -time * 0.46 - PI/2.0
		var strength := 0.65 if creature.id == "phoenix" else 0.24
		animal.get_node("Left").rotation.x = sin(time * 6.4) * strength
		animal.get_node("Right").rotation.x = -sin(time * 6.4) * strength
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

func waypoint() -> Dictionary:
	var target: String = state.target
	if target == "mail":
		return ports[state.chapter] if state.chapter < 4 else {}
	if target.begins_with("port"):
		return ports[int(target.trim_prefix("port"))]
	for item in data.supplies + data.signals + data.wildlife + data.relics:
		if item.id == target:
			return item
	return {}

func nearby() -> Dictionary:
	if title_open:
		return {}
	if not state.boarded:
		return {"label":"Embarcar","boarding":true}
	if state.bells == 1:
		for relic in data.relics:
			if not state.found_relics.has(relic.id) and sea_dist(relic) < 6.0:
				return {"label":"Recolher badalo","relic":relic}
	if state.legend == 1:
		for transmission in data.signals:
			if not state.heard.has(transmission.id) and sea_dist(transmission) < 6.0:
				return {"label":"Ouvir boia","transmission":transmission}
	for i in ports.size():
		if sea_dist(ports[i]) < 6.1:
			return {"label":"Atracar","port":i}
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
		hud.notice("Carta para Iara · Porto da Linha")
		hud.refresh()
		save_game()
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
	if index != state.chapter or index >= 4 or sea_dist(ports[index]) >= 6.1:
		return
	hud.close_modal()
	state.chapter += 1
	save_game()
	start_film(ports[index].title,data.storyScenes[index],index,"CARTA %d DE 4" % state.chapter)

func bell_destination() -> String:
	for relic in data.relics:
		if not state.found_relics.has(relic.id):
			return relic.id
	return "port8"

func start_film(title: String, lines: Array, port: int, label: String) -> void:
	speed = 0.0
	film = {"title":title,"lines":lines,"port":port,"line":0,"label":label,"elapsed":0.0}
	update_lamps()
	hud.show_film()

func advance_film(skip: bool = false) -> void:
	if film.is_empty():
		return
	if not skip and film.line + 1 < film.lines.size():
		film.line += 1
		film.elapsed = 0.0
		update_lamps()
		hud.show_film()
		return
	if film.port == -1:
		state.intro = true
	film.clear()
	update_lamps()
	hud.close_film()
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
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not saved is Dictionary:
		return
	var memory: Dictionary = saved.get("state", {})
	for key in state:
		if memory.has(key):
			state[key] = memory[key]
	state.chapter = clampi(int(state.chapter), 0, 4)
	if not memory.has("boarded"):
		state.boarded = state.intro or state.chapter > 0
	var stored: Array = saved.get("boat", [])
	if stored.size() == 2 and LIMITS.has_point(Vector2(float(stored[0]), float(stored[1]))):
		boat.position = Vector3(stored[0], 0, stored[1])
	heading = float(saved.get("heading", heading))
	camera_heading = heading

func save_game() -> void:
	if title_open:
		return
	var file := FileAccess.open(SAVE_PATH + ".next", FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"state":state,"boat":[boat.position.x,boat.position.z],"heading":heading}))
	file.close()
	DirAccess.rename_absolute(SAVE_PATH + ".next", SAVE_PATH)

func _notification(what: int) -> void:
	if (what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST) and boat != null:
		save_game()
