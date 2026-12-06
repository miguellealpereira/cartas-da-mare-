extends RefCounted

static func ring_model(game: Node3D, parent: Node3D, lower: Array[Vector3], upper: Array[Vector3], tint: String) -> void:
	var count := lower.size()
	var triangles := PackedInt32Array()
	for i in count:
		var j := (i+1)%count
		triangles.append_array(PackedInt32Array([i,j, j+count, i,j+count,i+count]))
	game.facets(parent,lower+upper,triangles,tint)

static func deck(game: Node3D, parent: Node3D, rim: Array[Vector3], tint: String) -> void:
	var triangles := PackedInt32Array()
	for i in range(1,rim.size()-1):
		triangles.append_array(PackedInt32Array([0,i,i+1]))
	game.facets(parent,rim,triangles,tint)

static func rod(game: Node3D, parent: Node3D, start: Vector3, end: Vector3, radius: float, tint: String) -> void:
	var delta := end-start
	var piece: MeshInstance3D = game.cone(parent,(start+end)*0.5,radius,radius,delta.length(),tint,5)
	piece.basis = Basis(Quaternion(Vector3.UP,delta.normalized()))

static func bevel(x0: float, x1: float, w: float, h: float, chamfer: float) -> Array[Vector3]:
	return [
		Vector3(x0,h,-w+chamfer),Vector3(x0+chamfer,h,-w),Vector3(x1-chamfer,h,-w),
		Vector3(x1,h,-w+chamfer),Vector3(x1,h,w-chamfer),Vector3(x1-chamfer,h,w),
		Vector3(x0+chamfer,h,w),Vector3(x0,h,w-chamfer)
	]

static func build(game: Node3D, hull: Node3D) -> void:
	var ivory := "#dedac8"
	var blue := "#245977"
	var navy := "#193b51"
	var teak := "#93775f"
	var outline: Array[Vector3] = [
		Vector3(-2.17,.11,-.55),Vector3(-2.07,.14,-.81),Vector3(-1.60,.17,-.92),
		Vector3(-.77,.17,-1),Vector3(.24,.18,-1.01),Vector3(1.14,.23,-.92),
		Vector3(1.82,.35,-.70),Vector3(2.33,.49,-.38),Vector3(2.64,.60,0),
		Vector3(2.33,.49,.38),Vector3(1.82,.35,.70),Vector3(1.14,.23,.92),
		Vector3(.24,.18,1.01),Vector3(-.77,.17,1),Vector3(-1.60,.17,.92),Vector3(-2.07,.14,.81),
		Vector3(-2.17,.11,.55)
	]
	var keel: Array[Vector3] = []
	var waterline: Array[Vector3] = []
	var stripe_lower: Array[Vector3] = []
	var stripe_upper: Array[Vector3] = []
	var sheer: Array[Vector3] = []
	var gunwale: Array[Vector3] = []
	for v in outline:
		var curve := smoothstep(1.1, 2.64, v.x)
		keel.append(Vector3(v.x*.76-.20,-.64+curve*.41,v.z*.51))
		waterline.append(Vector3(v.x*.88-.07,-.34+curve*.29,v.z*.81))
		stripe_lower.append(Vector3(v.x*.92,-.21+curve*.30,v.z*.90))
		stripe_upper.append(Vector3(v.x*.95,-.11+curve*.32,v.z*.94))
		sheer.append(v-Vector3(0,.047,0))
		gunwale.append(Vector3(v.x*1.009,v.y+.025,v.z*1.028))
	ring_model(game,hull,keel,waterline,navy)
	ring_model(game,hull,waterline,stripe_lower,ivory)
	ring_model(game,hull,stripe_lower,stripe_upper,"#718a4c")
	ring_model(game,hull,stripe_upper,sheer,ivory)
	ring_model(game,hull,sheer,gunwale,blue)
	var floor_rim: Array[Vector3] = []
	for v in gunwale:
		var h := v.y*.44+.01
		floor_rim.append(Vector3(v.x*.97,h,v.z*.96))
	ring_model(game,hull,gunwale,floor_rim,"#4f4a3c")
	deck(game,hull,floor_rim,teak)
	for i in 9:
		var x := -2.02+i*.45
		game.block(hull,Vector3(x,.092+smoothstep(.9,2.4,x)*.15,0),
			Vector3(.024,.018,1.56-smoothstep(.5,2.4,x)*1.16),"#615040")

	var walls := bevel(-.87,1.19,.76,.15,.18)
	var eaves := bevel(-.96,.90,.68,1.38,.18)
	ring_model(game,hull,walls,eaves,ivory)
	var roof_base := bevel(-1.07,1.00,.79,1.36,.22)
	var roof_tip := bevel(-.99,.95,.70,1.48,.26)
	ring_model(game,hull,roof_base,roof_tip,blue)
	deck(game,hull,roof_tip,"#3d7791")
	for i in 3:
		var side := -.37+i*.37
		var window: MeshInstance3D = game.block(hull,Vector3(1.025,1.03,side),
			Vector3(.064,.38,.30),navy)
		window.rotation.z = .23
		var glass: MeshInstance3D = game.block(hull,Vector3(1.06,1.035,side),
			Vector3(.018,.309,.233),"#89bfc1",.19)
		glass.rotation.z = .23
	for side in [-1.0,1.0]:
		var window: MeshInstance3D = game.block(hull,Vector3(.45,1.03,side*.718),Vector3(.61,.40,.018),navy)
		window.rotation.x = .07*side
		var glass: MeshInstance3D = game.block(hull,Vector3(.45,1.03,side*.730),Vector3(.52,.31,.013),"#80b5ba",.13)
		glass.rotation.x = .07*side
		game.block(hull,Vector3(-.34,.75,side*.735),Vector3(.43,.98,.023),blue)
		game.block(hull,Vector3(-.34,.75,side*.750),Vector3(.34,.87,.017),ivory)
		game.block(hull,Vector3(-.34,1.00,side*.764),Vector3(.24,.31,.012),"#577d87",.15)
		for i in 3:
			var x: float = [-1.8,-1.11,.88][i]
			var tire := TorusMesh.new()
			tire.inner_radius = .107
			tire.outer_radius = .197
			tire.rings = 11
			tire.ring_segments = 6
			var fender: MeshInstance3D = game.model(hull,tire,Vector3(x,.025,side*(.94 if i>0 else .86)),"#242d30")
			fender.rotation.x = PI*.5
	for x in [-1.75,-.81]:
		for z in [-.63,.63]:
			rod(game,hull,Vector3(x,.18,z),Vector3(x,1.18,z),.026,navy)
	var canopy := bevel(-2.02,-.79,.72,1.16,.14)
	var canopy_top := bevel(-1.98,-.83,.69,1.23,.17)
	ring_model(game,hull,canopy,canopy_top,blue)
	deck(game,hull,canopy_top,"#426880")
	game.block(hull,Vector3(-1.53,.30,0),Vector3(.66,.24,.53),"#775143")
	for side in [-1.0,1.0]:
		var rail: Array[Vector3] = [Vector3(1.03,.49,side*.87),Vector3(1.65,.58,side*.71),Vector3(2.17,.74,side*.43),Vector3(2.49,.84,side*.12)]
		for i in rail.size()-1:
			rod(game,hull,rail[i],rail[i+1],.019,"#aebfc1")
			rod(game,hull,rail[i]-Vector3.UP*.28,rail[i],.015,"#aebfc1")
	rod(game,hull,Vector3(-.24,1.45,0),Vector3(-.18,2.12,0),.033,navy)
	rod(game,hull,Vector3(-.18,1.98,-.30),Vector3(-.18,1.98,.30),.018,navy)
	rod(game,hull,Vector3(-.40,1.48,-.26),Vector3(-.18,1.96,0),.012,"#babaa4")
	game.cone(hull,Vector3(-.72,1.57,-.29),.092,.077,.31,"#454b4a",6)
	game.block(hull,Vector3(-.952,1.01,0),Vector3(.023,.30,.53),"#ffc881",.8)
	batch_details(hull)

static func batch_details(hull: Node3D) -> void:
	# The railings and panels share the motion of the hull, so combine them by finish.
	var finishes: Dictionary = {}
	for child in hull.get_children():
		if not child is MeshInstance3D:
			continue
		var part := child as MeshInstance3D
		var coating: Material = part.material_override
		if not finishes.has(coating):
			var builder := SurfaceTool.new()
			builder.begin(Mesh.PRIMITIVE_TRIANGLES)
			finishes[coating] = builder
		var surface: SurfaceTool = finishes[coating]
		var local := part.transform
		var normal_basis := local.basis.inverse().transposed()
		for i in part.mesh.get_surface_count():
			var arrays := part.mesh.surface_get_arrays(i)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var inds: Variant = arrays[Mesh.ARRAY_INDEX]
			for vertex in (inds if inds is PackedInt32Array and not inds.is_empty() else range(vertices.size())):
				surface.set_normal((normal_basis*normals[vertex]).normalized())
				surface.add_vertex(local*vertices[vertex])
		hull.remove_child(part)
		part.queue_free()
	for coating in finishes:
		var surface: SurfaceTool = finishes[coating]
		surface.index()
		var assembled := MeshInstance3D.new()
		assembled.mesh = surface.commit()
		assembled.material_override = coating
		hull.add_child(assembled)
