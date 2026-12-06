extends RefCounted

const CRAFT = preload("res://mesh_craft.gd")

static func weighted(seed_: int, a: Color, b: Color) -> Color:
	return a.lerp(b,0.5+0.5*sin(seed_*1.5912+0.73))

static func tree(game: Node3D, parent: Node3D, position: Vector3, seed_: int, orchard: bool, size_: float) -> void:
	var trees: Dictionary = game.tree_meshes
	var variant := posmod(seed_,4)
	var key := "orchard-%d"%variant if orchard else "coastal-%d"%variant
	if not trees.has(key):
		trees[key] = orchard_tree(variant) if orchard else pine(variant)
	var canopy := CRAFT.attach(game,parent,trees[key],"Laranjeira" if orchard else "Pinheiro")
	canopy.position = position
	canopy.rotation.y = seed_*1.38
	canopy.scale = Vector3(size_*(0.92+sin(seed_*.7)*.10),size_,size_)

static func rock(game: Node3D, parent: Node3D, position: Vector3, bearing: float, color: String) -> void:
	var builder := CRAFT.new()
	var tilt := Basis.from_euler(Vector3(0.22, bearing, -0.31))
	builder.ellipsoid(Vector3.ZERO, Vector3(2.12, 1.79, 1.52), Color(color), 8, 5, 0.32, tilt)
	builder.ellipsoid(Vector3(-0.84, -0.42, 0.55), Vector3(1.18, 0.88, 1.05), Color(color).darkened(0.16), 7, 4, 0.28, tilt)
	var boulder := CRAFT.attach(game, parent, builder.finish(), "Rocha costeira", 0.73)
	boulder.position = position

static func pine(seed_: int) -> ArrayMesh:
	var tree := CRAFT.new()
	var bark := Color("#5c4536")
	var needles := Color("#283e36")
	var tips := Color("#687d55")
	var lean := Vector3(.38+seed_*.053,0,-.31+seed_*.10)
	var trunk: Array[Vector3] = [Vector3(0,-.24,0),lean*.1+Vector3.UP*1.42,lean*.48+Vector3.UP*3.6,lean+Vector3.UP*5.45]
	tree.taper(trunk,[.27,.21,.111,.021],bark,9)
	for root in 4:
		var a := root*TAU/4.0+seed_
		var dir := Vector3(cos(a),0,sin(a))
		tree.taper([Vector3(0,.37,0),dir*.42+Vector3.UP*.04,dir*.72-Vector3.UP*.16],[.15,.10,.012],bark,6)
	for i in 18:
		var level := i/18.0
		var a := i*2.399963+seed_*0.83
		var dir := Vector3(cos(a),0,sin(a))
		var side := Vector3(-dir.z,0,dir.x)
		var start := Vector3.UP*(1.20+level*4.02)+lean*level
		var reach := lerpf(2.18,.39,pow(level,.92))*(.84+.16*sin(i*2.7+seed_))
		var elbow := start+dir*reach*.57-Vector3.UP*reach*.16
		var end := start+dir*reach+Vector3.UP*reach*.07
		tree.taper([start,elbow,end],[lerpf(.115,.031,level),.058*(1.0-level*.75),.012],bark,6)
		for j in 4:
			var ratio := .37+j*.18
			var branch := start.lerp(end,ratio)-Vector3.UP*(sin(PI*ratio)*reach*.14)
			var fork := side*reach*(.16 if j%2==0 else -.17)
			if j<3:
				tree.taper([branch-dir*.14,branch+fork-Vector3.UP*.10,branch+fork*1.68+dir*.15],[.046,.025,.008],bark,5)
			var color := weighted(i*11+j+seed_,needles,tips)
			var clump := lerpf(.66,.23,level)*(1.0-.19*ratio)
			var turn := Basis(Vector3.UP,-a)
			tree.ellipsoid(branch+fork*1.27+Vector3.UP*.06,Vector3(clump*1.3,clump*.64,clump*.80),color,7,4,.28,turn)
			if j<2:
				tree.ellipsoid(branch-fork*.85+Vector3.UP*clump*.32,Vector3(clump,.45*clump,.75*clump),color.darkened(.12),6,3,.28,turn)
			if j>=1:
				tree.ellipsoid(branch+dir*.17+Vector3.UP*clump*.58,Vector3(clump*.70,clump*.51,clump*.57),color.lightened(.08),7,3,.22,turn)
	tree.ellipsoid(trunk[-1]-Vector3.UP*.27,Vector3(.32,.60,.32),tips.darkened(.17),8,5,.20)
	return tree.finish()

static func orchard_tree(seed_: int) -> ArrayMesh:
	var tree := CRAFT.new()
	var bark := Color("#72503a")
	tree.taper([Vector3(0,-.20,0),Vector3(.18,1.32,-.09),Vector3(.06,2.81,.1)],[.27,.20,.045],bark,10)
	for i in 8:
		var a := i*2.39996+seed_*.76
		var dir := Vector3(cos(a),0,sin(a))
		var top := dir*(1.02+sin(i*1.95)*.33)+Vector3.UP*(2.39+i*.157)
		tree.taper([Vector3(.13,1.18+i*.07,0),top-dir*.48-Vector3.UP*.58,top],[.11,.074,.019],bark,7)
		for j in 3:
			var center := top+dir*(j*.35-.24)+Vector3.UP*(.24*j)
			tree.ellipsoid(center,Vector3(.83,.60,.79)*(1.0-j*.15),weighted(i*7+j+seed_,Color("#455c34"),Color("#829352")),10,6,.21)
		for j in 2:
			var fruit := top+dir*(.43+j*.17)-Vector3.UP*(.34+j*.14)
			tree.ellipsoid(fruit,Vector3(.13,.124,.134),weighted(i+j,Color("#b96732"),Color("#e7a24c")),9,5,.03)
	return tree.finish()

static func weatherboard(game: Node3D, parent: Node3D, base: Vector3, scale_: float, roof_color: String) -> void:
	var home := Node3D.new()
	home.position = base
	home.scale = Vector3.ONE*scale_
	parent.add_child(home)
	var seed_ := int(base.x*7.0-base.z*4.0)
	var builder := CRAFT.new()
	var glazing := CRAFT.new()
	var stone := Color("#786c5b")
	var siding := Color("#cebc99")
	var casings := Color("#675444")
	var roof := Color(roof_color)
	var w := 2.31
	var d := 1.75
	var e := 2.42 + .12*sin(seed_*2.7)
	var height := 3.99 + .20*sin(seed_)
	builder.box(Vector3(0,.10,0),Vector3(w*2+.12,.24,d*2+.10),stone)
	for i in 11:
		var x := -2.15+i*.43
		builder.box(Vector3(x,.14,d+.061),Vector3(.38,.24+.045*sin(i+seed_),.16),weighted(i+seed_,stone.darkened(.18),stone.lightened(.15)))
	for row in 14:
		var bottom := .24+row*(e-.24)/14.0
		var y := bottom+(e-.24)/28.0
		var full_row := (e-.24)/14.0
		var tint := weighted(row+seed_,siding.darkened(.17),siding.lightened(.115))
		var planks: Array = [[-w,-1.80],[-1.80,-.91],[-.91,-.40],[-.40,.40],[.40,.91],[.91,1.80],[1.80,w]]
		for i in planks.size():
			if i==3 and y<1.92:
				continue
			if i in [1,5] and y>.86 and y<1.90:
				continue
			var board: Array = planks[i]
			builder.box(Vector3((board[0]+board[1])*.5,y,d),Vector3(board[1]-board[0]-.012,full_row-.010,.10),tint)
		builder.box(Vector3(0,y,-d),Vector3(w*2,full_row-.010,.10),tint.darkened(.055))
		for side in [-1.0,1.0]:
			if y>.96 and y<1.83:
				builder.box(Vector3(side*w,y,-1.08),Vector3(.10,full_row-.008,1.32),tint)
				builder.box(Vector3(side*w,y,1.08),Vector3(.10,full_row-.008,1.32),tint)
			else:
				builder.box(Vector3(side*w,y,0),Vector3(.10,full_row-.008,d*2),tint)
	for side in [-1.0,1.0]:
		for far in [-1.0,1.0]:
			builder.box(Vector3(side*w,1.31,far*d),Vector3(.153,e-.19,.16),casings)
		builder.box(Vector3(side*w,e-.05,0),Vector3(.14,.19,d*2+.10),casings)
		builder.triangle(Vector3(-w,e,side*d),Vector3(0,height,side*d),Vector3(w,e,side*d),siding.darkened(.09),Vector3(0,0,side))
		builder.taper([Vector3(-w-.12,e,side*(d+.25)),Vector3(.0,height+.12,side*(d+.25)),Vector3(w+.12,e,side*(d+.25))],[.071,.071,.071],casings,6)
		window(builder,glazing,Vector3(side*(w+.046),1.38,0),side*PI*.5,casings,.83,1.09)
	for x in [-1.355,1.355]:
		window(builder,glazing,Vector3(x,1.37,d+.054),0,casings,.85,1.05)
	window(builder,glazing,Vector3(0,2.98,d+.047),0,casings,.49,.62)
	builder.box(Vector3(0,1.05,d-.015),Vector3(.79,1.63,.068),Color("#354d48"))
	for i in 5:
		builder.box(Vector3(-.30+i*.15,1.05,d+.028),Vector3(.138,1.63,.05),weighted(i+seed_,Color("#3b5248"),Color("#6f7560")))
	for x in [-.45,.45]:
		builder.box(Vector3(x,1.07,d+.067),Vector3(.12,1.78,.11),casings)
	builder.box(Vector3(0,1.96,d+.076),Vector3(.99,.145,.13),casings)
	for y in [.52,1.35]:
		builder.box(Vector3(0,y,d+.067),Vector3(.73,.094,.055),Color("#273c39"))
	builder.ellipsoid(Vector3(.26,.97,d+.099),Vector3.ONE*.050,Color("#c6a273"),8,5)
	for step in 3:
		builder.box(Vector3(0,.12-step*.051,d+.23+step*.17),Vector3(1.04+step*.10,.20-step*.05,.46),stone.lightened(step*.06))
	for side in [-1.0,1.0]:
		var ridge := Vector3(0, height + 0.085, -2.15)
		var eave := Vector3(side * 2.72, e - 0.035, -2.15)
		builder.quad(ridge, ridge + Vector3.BACK * 4.51, eave + Vector3.BACK * 4.51,
			eave, roof.darkened(0.36), Vector3(side * 0.5, 1, 0))
		for row in 9:
			var f0 := row/9.0
			var f1 := (row+1.0)/9.0
			for tile in 13:
				var z := -2.10+tile*.328+(row%2)*.15
				var width_ := .306
				var shade := weighted(seed_+row*47+tile*3,roof.darkened(.26),roof.lightened(.11))
				var a := Vector3(side*2.72*f0,height+.14-(height-e+.12)*f0,z)
				var b := a+Vector3(0,0,width_)
				var c := Vector3(side*2.72*f1,height+.14-(height-e+.12)*f1,z+width_)
				var d0 := c-Vector3(0,0,width_)
				builder.quad(a,b,c,d0,shade,Vector3(side*.5,1,0))
				builder.quad(d0,c,c-Vector3.UP*.052,d0-Vector3.UP*.052,shade.darkened(.22),Vector3(side,0,0))
		builder.box(Vector3(side*2.67,e-.013,0),Vector3(.16,.16,4.25),casings)
	builder.taper([Vector3(0,height+.105,-2.17),Vector3(0,height+.15,0),Vector3(0,height+.107,2.20)],[.132,.126,.132],roof.lightened(.09),8)
	var chimney := Vector3(.92,e+.85,-.74)
	builder.box(chimney+Vector3.UP*.43,Vector3(.53,1.31,.48),Color("#77594a"))
	for i in 5:
		builder.box(chimney+Vector3.UP*(-.05+i*.237),Vector3(.546,.025,.496),Color("#b2957b"))
	builder.box(chimney+Vector3.UP*1.12,Vector3(.66,.162,.61),Color("#62534a"))
	builder.box(chimney+Vector3.UP*1.205,Vector3(.258,.019,.236),Color("#34342e"))
	for x in [-1.36,1.36]:
		builder.box(Vector3(x,.82,d+.14),Vector3(.99,.135,.28),Color("#765e46"))
		for i in 6:
			builder.ellipsoid(Vector3(x-.42+i*.16,.92+.035*sin(i*2),d+.14),Vector3(.126,.097,.11),weighted(seed_+i,Color("#4d5f42"),Color("#85926b")),7,3,.19)
	CRAFT.attach(game,home,builder.finish(),"Casa de tábuas",.74)
	CRAFT.attach(game,home,glazing.finish(),"Vidros das janelas",0.12,0.66)

static func window(builder: RefCounted, glazing: RefCounted, center: Vector3, yaw: float, shadow: Color, width_: float, height_: float) -> void:
	var outward := Vector3(sin(yaw),0,cos(yaw))
	var across := Vector3(cos(yaw),0,-sin(yaw))
	var plane := center-outward*.089
	var a := plane-across*width_*.5-Vector3.UP*height_*.5
	var b := plane+across*width_*.5-Vector3.UP*height_*.5
	var c := plane+across*width_*.5+Vector3.UP*height_*.5
	var d := plane-across*width_*.5+Vector3.UP*height_*.5
	glazing.triangle(a,b,c,Color("#ecca84"),outward)
	glazing.triangle(a,c,d,Color("#d9b673"),outward)
	for side in [-1.0,1.0]:
		var x: Vector3 = center+across*width_*.50*side
		builder.taper([x-Vector3.UP*(height_*.5+.048),x+Vector3.UP*(height_*.5+.048)],[.052,.052],shadow,5)
	for y in [-height_*.5,0.0,height_*.5]:
		builder.taper([center+Vector3.UP*y-across*width_*.54,center+Vector3.UP*y+across*width_*.54],[.047,.047],shadow,5)
	builder.taper([center-Vector3.UP*height_*.50,center+Vector3.UP*height_*.5],[.031,.031],shadow,5)
