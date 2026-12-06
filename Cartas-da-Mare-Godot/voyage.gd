extends Node3D

const BIRDS := 7
const FISH := 5

var flock: MultiMeshInstance3D
var program: ShaderMaterial
var random := RandomNumberGenerator.new()
var flock_origin := Vector3.ZERO
var flock_course := Vector3.ZERO
var flock_timer := -1.0
var school_origin := Vector2.ZERO
var school_velocity := Vector2.ZERO
var school_members := PackedVector4Array()
var school_elapsed := -2.4
var school_timer := 0.6
var shore_call: AudioStreamPlayer3D
var call_timer := 5.0

func _ready() -> void:
	random.randomize()
	school_members.resize(FISH)
	build_flock()
	if DisplayServer.get_name() != "headless":
		shore_call = AudioStreamPlayer3D.new()
		shore_call.stream = preload("res://gulls.ogg")
		shore_call.unit_size = 21
		shore_call.max_distance = 60
		shore_call.volume_db = -18
		add_child(shore_call)

func build_flock() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var triangles: Array[Vector3] = [
		Vector3(0.27,0.02,0), Vector3(-0.24,0.0,0), Vector3(-0.19,0.03,0.13),
		Vector3(0.19,0.02,0),Vector3(0.03,0.05,0.39),Vector3(-0.14,0,0.14),
		Vector3(0.03,0.05,0.39),Vector3(-0.18,0.02,0.76),Vector3(-0.14,0,0.14),
		Vector3(0.19,0.02,0),Vector3(-0.14,0,0.14),Vector3(-0.24,-0.02,0.02)
	]
	for i in triangles.size():
		surface.set_color(Color("#4e5863") if i in [6,7,8] else Color("#e7e4d5"))
		surface.add_vertex(triangles[i])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	flock = MultiMeshInstance3D.new()
	flock.multimesh = MultiMesh.new()
	flock.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	flock.multimesh.mesh = surface.commit()
	flock.multimesh.instance_count = BIRDS * 2
	flock.material_override = mat
	flock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flock.custom_aabb = AABB(Vector3(-510, 0, -660), Vector3(1050, 59, 1050))
	add_child(flock)

func animate(delta: float, clock: float, boat: Vector3, course: Vector3, dusk: float, storm: float, boat_speed: float) -> void:
	var side := Vector3(-course.z, 0, course.x)
	animate_flock(delta, clock, boat, course, side, dusk, storm)
	animate_school(delta, clock, boat, course, side, dusk, storm, boat_speed)

func animate_flock(delta: float, clock: float, boat: Vector3, course: Vector3, side: Vector3, dusk: float, storm: float) -> void:
	flock.visible = dusk < 0.83 and storm < 0.72
	if not flock.visible:
		return
	if flock_timer < 0.0 or flock_origin.distance_squared_to(boat) > 4900.0:
		flock_origin = boat + course * random.randf_range(19.0, 31.0) + side * random.randf_range(-13.0, 13.0)
		flock_course = course
		flock_timer = 14.0 + random.randf_range(0.0, 7.0)
	flock_timer -= delta
	var tangent := Vector3(-flock_course.z, 0, flock_course.x)
	var angle := clock * 0.45
	var formation := flock_origin + flock_course * (sin(angle)*9.0) + tangent * (cos(angle)*13.0)
	var motion := flock_course * (cos(angle)*9.0) - tangent * (sin(angle)*13.0)
	var facing := atan2(-motion.z,motion.x)
	for i in BIRDS:
		var order := float(i + 1)
		var offset := tangent * (sin(i * 2.4) * order * 0.39) - motion.normalized() * (order * 0.69)
		var mark := formation + offset + Vector3.UP * (7.2 + cos(angle + i * 0.21)*2.40 + order * 0.22)
		var yaw := Basis(Vector3.UP, facing)
		var flap := sin(clock * 5.9 + order * 1.43) * (0.37 + sin(angle + i) * 0.12)
		for wing in 2:
			var basis := yaw * Basis(Vector3.RIGHT, flap if wing == 0 else -flap)
			if wing == 1:
				basis.z *= -1.0
			flock.multimesh.set_instance_transform(i*2+wing, Transform3D(basis.scaled(Vector3.ONE*1.28),mark))
	call_timer -= delta
	if call_timer <= 0.0:
		call_timer = random.randf_range(15.0, 26.0)
		if shore_call != null and formation.distance_squared_to(boat) < 2209:
			shore_call.position = formation + Vector3.UP * 9
			shore_call.pitch_scale = random.randf_range(0.91, 1.09)
			shore_call.play()

func animate_school(delta: float, clock: float, boat: Vector3, course: Vector3, side: Vector3, dusk: float, storm: float, boat_speed: float) -> void:
	if program == null:
		return
	school_timer -= delta
	if school_timer <= 0.0:
		var side_sign := 1.0 if random.randf() > 0.5 else -1.0
		var incoming := boat + course * (random.randf_range(11.0, 16.0) + maxf(boat_speed, 0.0) * 0.49) + side * side_sign * 5.0
		var travel := course * 0.65 - side * side_sign * random.randf_range(1.85, 2.2)
		school_origin = Vector2(incoming.x, incoming.z)
		school_velocity = Vector2(travel.x, travel.z)
		school_elapsed = 0.0
		school_timer = random.randf_range(10.0, 18.0)
	school_elapsed += delta
	var reveal := smoothstep(0.0, 0.8, school_elapsed) * (1.0 - smoothstep(4.4, 6.2, school_elapsed))
	reveal *= (1.0 - dusk * 0.74) * (1.0 - storm * 0.79)
	program.set_shader_parameter("school_visibility", reveal)
	if reveal <= 0.002:
		return
	var center := school_origin + school_velocity * school_elapsed
	var axis := school_velocity.normalized()
	var crosswise := Vector2(-axis.y, axis.x)
	program.set_shader_parameter("school_center", center)
	for i in FISH:
		var phase := clock * 2.6 + i * 1.6
		var location := center - axis * (i * 0.57) + crosswise * (sin(phase * 0.61) * 0.18 + (i % 3 - 1) * 0.73)
		school_members[i] = Vector4(location.x, location.y, axis.x, axis.y)
	program.set_shader_parameter("school_fish", school_members)
