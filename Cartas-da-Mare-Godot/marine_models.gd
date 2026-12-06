extends RefCounted

const CRAFT = preload("res://mesh_craft.gd")
const LIGHT_SKIN = preload("res://luminous_skin.gdshader")

static func rig(game: Node3D, animal: Node3D, species: String) -> void:
	match species:
		"whale": whale(game,animal)
		"manta": manta(game,animal)
		"phoenix": phoenix(game,animal)

static func color_wash(point: Vector3, upper: Color, lower: Color, seed_: float) -> Color:
	var margin := smoothstep(-.88,.18,point.y + sin(point.x*2.26+point.z*.89)*.11)
	var color := lower.lerp(upper,margin)
	return color.lightened(maxf(0.0,sin(point.x*9.37+point.z*11.92+seed_))*0.065)

# Stations store length, vertical center, depth, and width along the animal's axis.
static func spindle(builder: RefCounted, stations: Array[Vector4], sides: int, top: Color, bottom: Color) -> void:
	var sections: Array[Vector4] = []
	for i in stations.size()-1:
		var a := stations[maxi(i-1,0)]
		var b := stations[i]
		var c := stations[i+1]
		var d := stations[mini(stations.size()-1,i+2)]
		for j in 3:
			var u := j/3.0
			var section := .5*((2.0*b)+(-a+c)*u+(2.0*a-5.0*b+4.0*c-d)*u*u+(-a+3.0*b-3.0*c+d)*u*u*u)
			section.x=lerpf(b.x,c.x,u)
			section.z=maxf(section.z,.006)
			section.w=maxf(section.w,.006)
			sections.append(section)
	sections.append(stations[-1])
	for i in sections.size()-1:
		for j in sides:
			var points: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for key in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]:
				var section := sections[key.x]
				var angle := TAU*posmod(key.y,sides)/sides
				var point := Vector3(section.x,section.y+cos(angle)*section.z,sin(angle)*section.w)
				var before := sections[maxi(0,key.x-1)]
				var after := sections[mini(sections.size()-1,key.x+1)]
				var split := Vector3(after.x-before.x,after.y-before.y+cos(angle)*(after.z-before.z),sin(angle)*(after.w-before.w))
				var across := Vector3(0,-sin(angle)*section.z,cos(angle)*section.w)
				points.append(point)
				normals.append(across.cross(split).normalized())
			var mid := (points[0]+points[1]+points[2]+points[3])*.25
			var color := color_wash(mid,top,bottom,i*.48)
			builder.triangle(points[0],points[1],points[2],color,normals[0],[normals[0],normals[1],normals[2]])
			builder.triangle(points[0],points[2],points[3],color,normals[0],[normals[0],normals[2],normals[3]])

# A fin has thickness and a rounded leading edge, with a much thinner trailing edge.
static func foil(builder: RefCounted, sections: Array[Vector4], thickness: float, side: float, top: Color, underside: Color) -> void:
	var outlines: Array[Array] = []
	for i in sections.size():
		var part := sections[i]
		var ring: Array[Vector3] = []
		for edge in 12:
			var angle := TAU*edge/12.0
			var chord := lerpf(part.z,part.y,0.5+0.5*cos(angle))
			var skin := sin(angle)*thickness*(1.0-float(i)/sections.size()*.82)*(.67+.33*cos(angle))
			ring.append(Vector3(chord,part.w+skin,part.x*side))
		outlines.append(ring)
	for i in outlines.size()-1:
		for edge in 12:
			var next := (edge+1)%12
			var a: Vector3 = outlines[i][edge]
			var b: Vector3 = outlines[i+1][edge]
			var c: Vector3 = outlines[i+1][next]
			var d: Vector3 = outlines[i][next]
			var angle := TAU*(edge+.5)/12.0
			var tint := top if sin(angle) >= 0.0 else underside
			tint = tint.lightened(smoothstep(0.0,1.0,float(i)/sections.size())*.12)
			builder.quad(a,b,c,d,tint,Vector3(cos(angle)*.25,sin(angle),0))

static func appendage(animal: Node3D, name: String, position: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.name = name
	joint.position = position
	animal.add_child(joint)
	return joint

static func whale(game: Node3D, animal: Node3D) -> void:
	var shell := CRAFT.new()
	var profile: Array[Vector4] = [
		Vector4(-6.48,-.32,.079,.14),Vector4(-5.69,-.27,.25,.35),Vector4(-4.76,-.09,.43,.54),
		Vector4(-3.65,.17,.69,.85),Vector4(-2.14,.34,1.16,1.15),Vector4(-.67,.39,1.43,1.51),
		Vector4(1.1,.35,1.59,1.62),Vector4(2.60,.30,1.40,1.48),Vector4(3.75,.21,1.18,1.27),
		Vector4(4.71,.17,.86,.98),Vector4(5.28,.04,.53,.69),Vector4(5.66,-.08,.23,.43),Vector4(5.83,-.13,.022,.033)
	]
	spindle(shell,profile,28,Color("#4f8791"),Color("#9aa5a5"))
	var body := CRAFT.attach(game,animal,shell.finish(),"Corpo da baleia",.16)
	var coat := ShaderMaterial.new()
	coat.shader = LIGHT_SKIN
	body.material_override = coat
	var details := CRAFT.new()
	foil(details,[Vector4(0,.55,-.66,0),Vector4(.17,.38,-.55,-.015),Vector4(.37,.057,-.44,-.018),
		Vector4(.66,-.24,-.56,-.023),Vector4(.85,-.49,-.54,-.027)],.15,-1.0,Color("#386674"),Color("#49717c"))
	# A standalone dorsal fin rises above the spine.
	var dorsal := CRAFT.attach(game,animal,details.finish(),"Barbatana dorsal",.20)
	dorsal.position = Vector3(-2.27,1.36,0)
	dorsal.rotation.x = PI*.5
	var expression := CRAFT.new()
	for side in [-1.0,1.0]:
		expression.taper([Vector3(5.65,-.16,.23*side),Vector3(4.67,-.41,.79*side),Vector3(3.67,-.49,1.09*side),
			Vector3(2.62,-.43,1.34*side),Vector3(1.44,-.25,1.51*side)],[.035,.045,.043,.052,.016],Color("#273d46"),6)
		expression.ellipsoid(Vector3(2.70,.043,1.478*side),Vector3(.22,.137,.081),Color("#374e54"),12,7)
		expression.ellipsoid(Vector3(2.79,.081,1.508*side),Vector3(.14,.10,.071),Color("#162e36"),12,6)
		expression.ellipsoid(Vector3(2.83,.119,1.558*side),Vector3(.040,.032,.018),Color("#a9ced0"),8,5)
		for row in 5:
			var offset := row*.16
			expression.taper([Vector3(4.41-offset*.2,-.629-offset*.47,(.65-offset*.17)*side),
				Vector3(3.0,-.86-offset*.29,(.73-offset*.24)*side),
				Vector3(1.55,-1.00-offset*.30,(.58-offset*.23)*side)],[.018,.023,.007],Color("#587078"),5)
		expression.ellipsoid(Vector3(3.16,1.414,.17*side),Vector3(.30,.065,.086),Color("#365c67"),11,5)
	CRAFT.attach(game,animal,expression.finish(),"Olhos e sulcos da garganta",.18)
	for side in [-1.0,1.0]:
		var joint := appendage(animal,"Left" if side<0 else "Right",Vector3(1.31,-.66,.95*side))
		var paddle := CRAFT.new()
		foil(paddle,[Vector4(0,.80,-.94,0),Vector4(.88,.53,-1.05,-.10),Vector4(1.57,.04,-1.30,-.20),
			Vector4(2.17,-.47,-1.45,-.27),Vector4(2.73,-.93,-1.51,-.26),Vector4(3.08,-1.37,-1.52,-.18),
			Vector4(3.20,-1.58,-1.58,-.17)],.18,side,Color("#416e7c"),Color("#799ea0"))
		CRAFT.attach(game,joint,paddle.finish(),"Barbatana peitoral",.18)
	var tail := appendage(animal,"Tail",Vector3(-5.67,-.28,0))
	var flukes := CRAFT.new()
	for side in [-1.0,1.0]:
		foil(flukes,[Vector4(0,.28,-.84,0),Vector4(.46,.08,-1.52,.02),Vector4(1.13,-.15,-1.93,.085),
			Vector4(1.94,-.55,-2.15,.16),Vector4(2.73,-1.15,-2.28,.27),Vector4(3.43,-1.97,-2.35,.38),
			Vector4(3.73,-2.42,-2.43,.41)],.20,side,Color("#407988"),Color("#597d87"))
	CRAFT.attach(game,tail,flukes.finish(),"Cauda bifurcada",.22)
	var mist := appendage(animal,"Breath",Vector3(3.18,1.44,0))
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

static func manta(game: Node3D, animal: Node3D) -> void:
	var body := CRAFT.new()
	spindle(body,[Vector4(-2.65,-.04,.041,.069),Vector4(-1.93,.023,.265,.41),Vector4(-.65,.12,.42,.88),
		Vector4(.52,.084,.43,.92),Vector4(1.15,.11,.29,.62),Vector4(1.93,.05,.10,.40),Vector4(2.06,.02,.016,.27)],
		20,Color("#426b75"),Color("#98aeaf"))
	for side in [-1.0,1.0]:
		body.taper([Vector3(.94,-.035,.54*side),Vector3(1.64,-.05,.72*side),Vector3(2.19,.10,.69*side),
			Vector3(2.46,.20,.47*side)],[.184,.138,.103,.017],Color("#597e89"),8,.62)
		body.ellipsoid(Vector3(1.03,.25,.574*side),Vector3(.106,.08,.10),Color("#233741"),10,6)
	CRAFT.attach(game,animal,body.finish(),"Corpo da raia",.16)
	for side in [-1.0,1.0]:
		var hinge := appendage(animal,"Left" if side<0 else "Right",Vector3(0,.05,.61*side))
		var membrane := CRAFT.new()
		foil(membrane,[Vector4(0,1.24,-2.12,0),Vector4(.75,1.09,-1.99,.015),Vector4(1.62,.69,-1.94,.049),
			Vector4(2.43,.22,-1.98,.12),Vector4(3.20,-.41,-2.03,.29),Vector4(3.87,-1.34,-2.16,.49),
			Vector4(4.31,-2.03,-2.04,.63)],.30,side,Color("#568c92"),Color("#b5c1be"))
		var fin := CRAFT.attach(game,hinge,membrane.finish(),"Asa de nácar",.10)
		var pearl := ShaderMaterial.new()
		pearl.shader = LIGHT_SKIN
		pearl.set_shader_parameter("brightness",.34)
		fin.material_override = pearl
	var tail := appendage(animal,"Tail",Vector3(-2.10,-.04,0))
	var spine := CRAFT.new()
	spine.taper([Vector3.ZERO,Vector3(-.78,.015,.0),Vector3(-1.72,.19,-.15),Vector3(-2.61,.23,-.04),Vector3(-3.24,.30,.18)],
		[.085,.068,.048,.030,.009],Color("#496d78"),8)
	CRAFT.attach(game,tail,spine.finish(),"Cauda da raia",.18)

static func feather(builder: RefCounted, root: Vector3, tip: Vector3, width_: float, shade: Color, side: float) -> void:
	var bend := root.lerp(tip,.57)+Vector3.UP*.073
	var vane := Vector3(-.10,0,.67*side)*width_
	builder.quad(root-vane*.57,bend-vane,tip,bend+vane,shade,Vector3.UP)
	builder.quad(root-vane*.57,bend-vane,tip,bend+vane,shade.darkened(.22),Vector3.DOWN)
	builder.taper([root,bend+Vector3.UP*.014,tip],[.023,.014,.003],shade.lightened(.17),5)

static func phoenix(game: Node3D, animal: Node3D) -> void:
	var plumage := CRAFT.new()
	spindle(plumage,[Vector4(-1.18,.05,.025,.05),Vector4(-.78,.03,.21,.21),Vector4(-.21,.05,.33,.32),
		Vector4(.43,.16,.39,.28),Vector4(.77,.26,.26,.18),Vector4(1.02,.47,.18,.14),Vector4(1.30,.51,.035,.055)],
		18,Color("#a65b49"),Color("#edbd78"))
	plumage.ellipsoid(Vector3(1.07,.55,0),Vector3(.34,.211,.23),Color("#dc9865"),15,7)
	plumage.taper([Vector3(1.21,.49,0),Vector3(1.51,.49,0),Vector3(1.69,.42,0)],[.12,.105,.011],Color("#f4cc86"),9,.67)
	for side in [-1.0,1.0]:
		plumage.ellipsoid(Vector3(1.16,.59,.217*side),Vector3(.056,.049,.027),Color("#342720"),9,5)
		plumage.ellipsoid(Vector3(1.18,.605,.243*side),Vector3.ONE*.015,Color("#fff1b8"),7,4)
		plumage.taper([Vector3(.18,-.14,.11*side),Vector3(.11,-.49,.14*side),Vector3(-.20,-.46,.16*side)],
			[.073,.041,.021],Color("#b97847"),7)
		for claw in 3:
			plumage.taper([Vector3(-.19,-.46,.16*side),Vector3(-.32,-.51,(.12+claw*.052)*side),Vector3(-.41,-.49,(.12+claw*.05)*side)],
				[.025,.017,.005],Color("#f2bb61"),5)
	for i in 4:
		feather(plumage,Vector3(.91+i*.062,.66,(i-1.5)*.063),Vector3(.26+i*.19,1.01+i*.03,(i-1.5)*.084),.16,Color("#eab36e"),1.0)
	CRAFT.attach(game,animal,plumage.finish(),"Fênix · corpo",.16)
	for side in [-1.0,1.0]:
		var hinge := appendage(animal,"Left" if side<0 else "Right",Vector3(.14,.135,.18*side))
		var wing := CRAFT.new()
		foil(wing,[Vector4(0,.45,-.72,0),Vector4(.56,.33,-.79,.045),Vector4(1.11,.024,-.91,.085),
			Vector4(1.77,-.27,-1.08,.15),Vector4(2.39,-.63,-1.28,.28),Vector4(2.85,-1.05,-1.08,.39)],
			.092,side,Color("#a8543e"),Color("#dc9260"))
		for i in 10:
			var z := .25+i*.244
			var x := -.26-z*.29
			var root := Vector3(x,sin(i*.8)*.028+.10,z*side)
			var tip := Vector3(x-.75-.23*sin(i*.31),.20+maxf(0,i-4)*.086,(z+.33+.18*sin(i*.41))*side)
			feather(wing,root,tip,.22,Color("#a1503e").lerp(Color("#f2b66c"),i/11.0),side)
		CRAFT.attach(game,hinge,wing.finish(),"Penas em camadas",.18,.12)
	var plume := appendage(animal,"Tail",Vector3(-.72,.07,0))
	var ribbons := CRAFT.new()
	for i in 7:
		var d := i-3.0
		feather(ribbons,Vector3(0,.02,d*.04),Vector3(-2.68+absf(d)*.36,.22+absf(d)*.045,d*.18),
			.19,Color("#ac4e46").lerp(Color("#faac5a"),absf(d)/4.0),1.0)
	CRAFT.attach(game,plume,ribbons.finish(),"Leque de penas",.16,.08)

static func pose(animal: Node3D, species: String, time: float, surface: float) -> void:
	var left := animal.get_node("Left") as Node3D
	var right := animal.get_node("Right") as Node3D
	var tail := animal.get_node("Tail") as Node3D
	match species:
		"whale":
			var stroke := time * 0.90
			animal.position.y = surface - 0.08 + sin(stroke) * 0.98
			animal.rotation.z = cos(stroke) * 0.135
			left.rotation.x = -0.15 + sin(stroke - 0.35) * 0.15
			right.rotation.x = 0.15 - sin(stroke - 0.35) * 0.15
			tail.rotation.z = sin(stroke - 1.16) * 0.32
			var breath := animal.get_node("Breath") as Node3D
			var plume := clampf((fposmod(stroke, TAU) - 0.84) / 0.85, 0.0, 1.0)
			breath.visible = plume > 0.0 and plume < 1.0
			breath.scale = Vector3(0.1, 0.1, 0.1).lerp(Vector3(1.42, 1.1, 1.42), sin(plume * PI))
			var body := animal.get_node("Corpo da baleia") as MeshInstance3D
			var coat := body.material_override as ShaderMaterial
			coat.set_shader_parameter("light_pulse", 0.85 + sin(stroke * 1.7) * 0.22)
		"manta":
			var sweep := time * 2.18
			animal.position.y = surface + 0.08 + sin(sweep * 0.48) * 0.55
			animal.rotation.z = sin(sweep * 0.48 + 0.4) * 0.10
			left.rotation.x = sin(sweep) * 0.33
			right.rotation.x = -left.rotation.x
			tail.rotation.y = sin(sweep - 0.84) * 0.24
		"phoenix":
			var glide := sin(time * 0.86)
			var wingbeat := sin(time * 5.6) * lerpf(0.21, 0.68, smoothstep(-0.67, 0.8, glide))
			animal.position.y = 4.1 + glide * 0.83
			animal.rotation.x = -0.17 + sin(time * 0.41) * 0.10
			animal.rotation.z = cos(time * 0.86) * 0.11
			left.rotation.x = wingbeat
			right.rotation.x = -wingbeat
			tail.rotation.y = sin(time * 1.71) * 0.21
			tail.rotation.z = sin(time * 3.1) * 0.13
