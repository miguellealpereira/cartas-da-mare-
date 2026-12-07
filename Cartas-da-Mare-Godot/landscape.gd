extends RefCounted

const SEGMENTS := 35

static func perimeter(index: int, level: float, radius: Vector2) -> Array[Vector3]:
	var ring: Array[Vector3] = []
	for i in SEGMENTS:
		var angle := TAU*i/SEGMENTS
		var kink := 0.94 + 0.086 * sin(angle * 3.0 + index * 1.42) + 0.048 * cos(angle * 6.0 - index * 0.71)
		kink += 0.034 * sin(angle * 13.0 + level * 0.8 + index)
		ring.append(Vector3(cos(angle)*radius.x*kink,
			level+(sin(angle*5+index)*0.23+cos(angle*3-index)*0.19)*smoothstep(-1.0,1.5,level),
			-10.0+sin(angle)*radius.y*kink))
	return ring

static func coast(game: Node3D, island: Node3D, index: int, kind: String) -> void:
	var base := perimeter(index,-1.0,Vector2(13.8,8.5))
	var shore := perimeter(index,0.42,Vector2(13.25,8.25))
	var shelf := perimeter(index,1.78,Vector2(12.4,7.4))
	var turf := perimeter(index,3.47,Vector2(11.75,6.85))
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	mesh.set_smooth_group(-1)
	band(mesh,base,shore,["#3c4a45","#4b5147","#53554a"])
	band(mesh,shore,shelf,["#666052","#796c58","#554f48"])
	band(mesh,shelf,turf,["#746754","#585247","#827361"])
	var tint: Array = ["#657452","#59684e"]
	if kind == "ceramics":
		tint = ["#806e50","#71634d"]
	elif kind == "bells":
		tint = ["#657268","#566d62"]
	for i in SEGMENTS:
		var next := (i + 1) % SEGMENTS
		triangle(mesh, Vector3(0, 3.54, -10), turf[i], turf[next], Color(tint[i % 2]))
		triangle(mesh, Vector3(0, -1.0, -10), base[next], base[i], Color("#3c4a45"))
	mesh.generate_normals()
	mesh.index()
	var land := MeshInstance3D.new()
	land.mesh = mesh.commit()
	var material: ShaderMaterial = game.material("#ffffff",0.88)
	if not material.get_shader_parameter("use_vertex_tint"):
		material.set_shader_parameter("use_vertex_tint",true)
	land.material_override = material
	island.add_child(land)

static func triangle(mesh: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: Color) -> void:
	for point in [a,b,c]:
		mesh.set_color(tint)
		mesh.add_vertex(point)

static func band(mesh: SurfaceTool,lower: Array[Vector3],upper: Array[Vector3],tones: Array) -> void:
	for i in SEGMENTS:
		var j := (i+1)%SEGMENTS
		var tint := Color(tones[i%tones.size()])
		triangle(mesh,lower[i],lower[j],upper[j],tint)
		triangle(mesh,lower[i],upper[j],upper[i],tint)
