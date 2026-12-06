extends RefCounted

var surface := SurfaceTool.new()

func _init() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func triangle(a: Vector3, b: Vector3, c: Vector3, tint: Color, outward: Vector3, normals: Array = []) -> void:
	var points := [a,b,c]
	var geometrical := (b-a).cross(c-a).normalized()
	var normal := geometrical if geometrical.dot(outward)>=0 else -geometrical
	var winding := [0,2,1] if geometrical.dot(outward)>=0 else [0,1,2]
	for i in winding:
		surface.set_color(tint)
		surface.set_normal(normal if normals.is_empty() else normals[i])
		surface.add_vertex(points[i])

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, outward: Vector3) -> void:
	triangle(a,b,c,tint,outward)
	triangle(a,c,d,tint,outward)

func box(center: Vector3, size_: Vector3, tint: Color) -> void:
	if size_.x <= 0.0 or size_.y <= 0.0 or size_.z <= 0.0:
		return
	var h := size_*0.5
	for axis in 3:
		for direction in [-1.0,1.0]:
			var n := Vector3.ZERO
			n[axis] = direction
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			u[(axis+1)%3]=h[(axis+1)%3]
			v[(axis+2)%3]=h[(axis+2)%3]
			var p := center+n*h[axis]
			quad(p-u-v,p+u-v,p+u+v,p-u+v,tint.lightened(0.07 if axis==1 and direction>0 else 0.0),n)

func ellipsoid(mid: Vector3, radii: Vector3, tint: Color, sides: int=9, rows: int=5, jagged: float=0.0, stretch: Basis=Basis.IDENTITY) -> void:
	for r in rows:
		for j in sides:
			var points: Array[Vector3] = []
			var normals: Array = []
			for pair in [Vector2(r,j),Vector2(r+1,j),Vector2(r+1,j+1),Vector2(r,j+1)]:
				var lat := lerpf(-PI*.5,PI*.5,pair.x/rows)
				var lng := TAU*fmod(pair.y,float(sides))/sides
				var vector := Vector3(cos(lat)*cos(lng),sin(lat),cos(lat)*sin(lng))
				var irregular := 1.0+jagged*sin(lng*3.0+lat*4.0)*cos(lat)*cos(lng*2.0-lat)
				points.append(mid+stretch*(vector*radii*irregular))
				normals.append((stretch*(vector/radii)).normalized())
			var normal := ((points[0]+points[1]+points[2]+points[3])*0.25-mid).normalized()
			var color := tint.lightened(maxf(0.0,sin(r*0.8+j*2.33))*jagged*.19)
			var smoothness := normals if jagged<0.12 else []
			if r>0:
				triangle(points[0],points[1],points[3],color,normal,[normals[0],normals[1],normals[3]] if not smoothness.is_empty() else [])
			if r<rows-1:
				triangle(points[1],points[2],points[3],color,normal,[normals[1],normals[2],normals[3]] if not smoothness.is_empty() else [])

func taper(points: Array, widths: Array, tint: Color, sides: int=7, flatten: float=1.0) -> void:
	var rings: Array[Array] = []
	for i in points.size():
		var tangent: Vector3 = (points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()
		var first := tangent.cross(Vector3.UP)
		if first.length_squared()<0.02:
			first = tangent.cross(Vector3.FORWARD)
		first = first.normalized()
		var second := tangent.cross(first).normalized()
		var ring: Array[Vector3] = []
		for k in sides:
			var a := k*TAU/sides
			ring.append(points[i]+widths[i]*(first*cos(a)+second*sin(a)*flatten))
		rings.append(ring)
	for i in points.size()-1:
		for k in sides:
			var l := (k+1)%sides
			var outward: Vector3 = rings[i][k]+rings[i][l]-2.0*points[i]
			var color := tint.lightened(0.10*maxf(0.0,sin(k*1.6+i*.43)))
			quad(rings[i][k],rings[i+1][k],rings[i+1][l],rings[i][l],color,outward)

func finish() -> ArrayMesh:
	surface.index()
	return surface.commit()

static func attach(game: Node3D, parent: Node3D, shape: Mesh, label: String, grain: float=0.36, glow: float=0.0) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.name = label
	obj.mesh = shape
	var coating: ShaderMaterial = game.material("#fbfcff",grain,glow)
	if not coating.get_shader_parameter("use_vertex_tint"):
		coating.set_shader_parameter("use_vertex_tint",true)
	obj.material_override = coating
	parent.add_child(obj)
	return obj
