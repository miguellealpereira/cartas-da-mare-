extends MultiMeshInstance3D

const STREAKS = preload("res://sea_rain.gdshader")

var shower: ShaderMaterial
var last_strength := 0.0

func configure(mobile: bool) -> void:
	var rows := MultiMesh.new()
	rows.transform_format = MultiMesh.TRANSFORM_3D
	rows.use_custom_data = true
	rows.mesh = QuadMesh.new()
	rows.instance_count = 330 if mobile else 580
	var seeds := RandomNumberGenerator.new()
	seeds.seed = 82171
	for i in rows.instance_count:
		rows.set_instance_transform(i, Transform3D.IDENTITY)
		rows.set_instance_custom_data(i, Color(seeds.randf(),seeds.randf(),seeds.randf(),seeds.randf()))
	multimesh = rows
	custom_aabb = AABB(Vector3(-550,-2,-700),Vector3(1100,66,1110))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shower = ShaderMaterial.new()
	shower.shader = STREAKS
	material_override = shower
	hide()

func animate(camera_origin: Vector3, direction: Vector2, time: float, weather: float) -> void:
	last_strength = smoothstep(0.22,0.86,weather)
	visible = last_strength > 0.008
	if not visible:
		return
	shower.set_shader_parameter("anchor",Vector2(camera_origin.x,camera_origin.z))
	shower.set_shader_parameter("clock",time)
	shower.set_shader_parameter("wind",-direction)
	shower.set_shader_parameter("strength",last_strength)
