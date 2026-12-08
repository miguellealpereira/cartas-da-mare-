extends RefCounted

const HUMPBACK = preload("res://art/models/humpback.glb")
const MANTA = preload("res://art/models/manta.glb")
const PHOENIX = preload("res://art/models/phoenix.glb")
const MODELS = preload("res://imported_models.gd")
const CRAFT = preload("res://mesh_craft.gd")

static func rig(game: Node3D, animal: Node3D, species: String) -> void:
	match species:
		"whale": whale(game,animal)
		"manta": manta(game,animal)
		"phoenix": phoenix(game,animal)

static func appendage(animal: Node3D, name: String, position: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.name = name
	joint.position = position
	animal.add_child(joint)
	return joint

static func whale(game: Node3D, animal: Node3D) -> void:
	var swimmer := MODELS.place(HUMPBACK, animal, Vector3(0, -1.88, 0), Vector3.ONE, PI / 2.0)
	swimmer.name = "Jubarte"
	var dots := swimmer.find_child("Bioluminescencia", true, false) as MeshInstance3D
	var coat := dots.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	dots.material_override = coat
	animal.set_meta("luminous_coat", coat)
	var player := MODELS.loop(swimmer, "swim")
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animal.set_meta("swim_cycle", player)
	var mist := appendage(animal,"Breath",Vector3(4.52,1.56,0))
	var drops := CRAFT.new()
	for jet in 7:
		var t := jet/7.0
		var jitter := sin(jet*4.2)
		drops.taper([Vector3(jitter*.09,.09,t*.09),Vector3(jitter*.16,1.05+t*.66,t*.24),
			Vector3(jitter*.44,2.10+t*.85,t*.46)],[.032,.042,.008],Color("#b4d9da"),5)
	var spray := CRAFT.attach(game,mist,drops.finish(),"Sopro",.0)
	var spray_mat := StandardMaterial3D.new()
	spray_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spray_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spray_mat.albedo_color = Color("#a8d9d7ae")
	spray.material_override = spray_mat
	mist.hide()

static func manta(_game: Node3D, animal: Node3D) -> void:
	var ray := MODELS.place(MANTA, animal, Vector3.ZERO, Vector3.ONE * 3.45, PI / 2.0)
	var player := MODELS.loop(ray, "swim", 0.82)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animal.set_meta("swim_cycle", player)

static func phoenix(_game: Node3D, animal: Node3D) -> void:
	var bird := MODELS.place(PHOENIX, animal, Vector3.ZERO, Vector3.ONE * 3.0, PI / 2.0)
	bird.rotation.x = 0.95
	var player := MODELS.loop(bird, "wingbeat")
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	animal.set_meta("wing_cycle", player)

static func pose(animal: Node3D, species: String, time: float, surface: float, delta: float) -> void:
	match species:
		"whale":
			var stroke := time * 0.90
			animal.position.y = surface - 0.08 + sin(stroke) * 0.98
			animal.rotation.z = cos(stroke) * 0.135
			var swimmer := animal.get_meta("swim_cycle") as AnimationPlayer
			swimmer.advance(delta * 0.69)
			var breath := animal.get_node("Breath") as Node3D
			var plume := clampf((fposmod(stroke, TAU) - 0.84) / 0.85, 0.0, 1.0)
			breath.visible = plume > 0.0 and plume < 1.0
			breath.scale = Vector3(0.1, 0.1, 0.1).lerp(Vector3(1.42, 1.1, 1.42), sin(plume * PI))
			var coat := animal.get_meta("luminous_coat") as StandardMaterial3D
			coat.albedo_color = Color.WHITE.lerp(Color("#6d9a9d"), 0.42 + sin(stroke * 1.7) * 0.32)
		"manta":
			var sweep := time * 2.18
			animal.position.y = surface + 0.08 + sin(sweep * 0.48) * 0.55
			animal.rotation.z = sin(sweep * 0.48 + 0.4) * 0.10
			var ray := animal.get_meta("swim_cycle") as AnimationPlayer
			ray.advance(delta)
		"phoenix":
			var glide := sin(time * 0.86)
			animal.position.y = 4.1 + glide * 0.83
			animal.rotation.x = -0.17 + sin(time * 0.41) * 0.10
			animal.rotation.z = cos(time * 0.86) * 0.11
			var wings := animal.get_meta("wing_cycle") as AnimationPlayer
			wings.advance(delta * lerpf(0.48, 1.18, smoothstep(-0.67, 0.8, glide)))
