extends Control

const LANDSCAPE = preload("res://landscape.gd")

const INK := Color("#553d2a")
const RUST := Color("#9d4c37")
const PAPER_SHADER = preload("res://art/old_paper.gdshader")
const PARCHMENT = preload("res://art/atlas-paper.png")
const COAST_WASH := Color("#5a959087")
const COAST_INK := Color("#496c60")
const BLUE := Color("#446262")
const PAPER := Color("#e4cc9b")

var game: Node3D
var hits: Array[Dictionary] = []
var captions: Array[Dictionary] = []
var occupied: Array[Rect2] = []
var font := SystemFont.new()

func _ready() -> void:
	font.font_names = PackedStringArray(["Noto Serif","Liberation Serif","DejaVu Serif","serif"])
	mouse_filter = Control.MOUSE_FILTER_STOP
	var paper := ColorRect.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.show_behind_parent = true
	var finish := ShaderMaterial.new()
	finish.shader = PAPER_SHADER
	finish.set_shader_parameter("chart", true)
	finish.set_shader_parameter("grain", PARCHMENT)
	paper.material = finish
	add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)

func coordinates(point: Vector3) -> Vector2:
	var limits: Rect2 = game.LIMITS
	var relative := (Vector2(point.x,point.z)-limits.position)/limits.size
	return project(relative)

func project(relative: Vector2) -> Vector2:
	var bow := 1.0 - 0.08*pow(abs(relative.y*2.0-1.0),1.6)
	return Vector2(size.x*.5 + (relative.x-.5)*(size.x-84.0)*bow,30.0+relative.y*(size.y-65.0))

func ink(text: String, where: Vector2, points: int, color: Color=INK) -> void:
	draw_string(font,where,text,HORIZONTAL_ALIGNMENT_LEFT,-1,points,color)

func outline(center: Vector2, radius: Vector2, seed: int) -> PackedVector2Array:
	var shore := PackedVector2Array()
	for j in LANDSCAPE.SEGMENTS:
		var angle := TAU * j / LANDSCAPE.SEGMENTS
		shore.append(center + LANDSCAPE.outline(seed, angle) * radius)
	return shore

func contour(points: PackedVector2Array, tint: Color, stroke: float) -> void:
	var line := points.duplicate()
	line.append(line[0])
	draw_polyline(line,tint,stroke,true)

func compass(center: Vector2) -> void:
	draw_arc(center,34,0,TAU,40,Color("#77583b85"),1.1,true)
	draw_arc(center,28,0,TAU,40,Color("#77583b6e"),1.0,true)
	for i in 8:
		var direction := Vector2.UP.rotated(i*TAU/8)
		var cross := direction.orthogonal()
		var tip := center+direction*(39.0 if i%2==0 else 24.0)
		var base := center+cross*4.6
		draw_colored_polygon(PackedVector2Array([tip,base,center-cross*4.6]),INK if i%2==0 else Color("#94714d"))
		draw_colored_polygon(PackedVector2Array([tip,base,center]),PAPER)
	ink("N",center+Vector2(-5,-45),16)
	ink("S",center+Vector2(-4,54),14)
	ink("O",center+Vector2(-55,5),14)
	ink("L",center+Vector2(43,5),14)

func add_caption(text: String, center: Vector2, points: int, color: Color, avoid: float=11.0) -> void:
	captions.append({"text":text,"center":center,"points":points,"color":color})
	occupied.append(Rect2(center-Vector2(avoid,avoid),Vector2(avoid,avoid)*2.0))

func place_captions() -> void:
	var margin := Rect2(Vector2(15,15),size-Vector2(30,30))
	for caption in captions:
		var point: Vector2 = caption.center
		var letters := font.get_string_size(caption.text,HORIZONTAL_ALIGNMENT_LEFT,-1,caption.points)
		var w := letters.x
		var offsets := [
			Vector2(15,5),Vector2(-15-w,5),Vector2(-w*.50,-15),Vector2(-w*.50,26),
			Vector2(16,-14),Vector2(-16-w,-14),Vector2(17,25),Vector2(-17-w,25),
			Vector2(-w*.5,43),Vector2(-w*.5,-30),Vector2(23,-31),Vector2(-23-w,-31),
			Vector2(25,41),Vector2(-25-w,41)
		]
		for offset in offsets:
			var origin: Vector2 = point+offset
			var area := Rect2(origin-Vector2(3,caption.points+2),Vector2(w+6,caption.points+6))
			if not margin.encloses(area):
				continue
			var free := true
			for used in occupied:
				if used.intersects(area):
					free = false
					break
			if not free:
				continue
			occupied.append(area)
			var anchor := point.clamp(area.position,area.end)
			var connection := anchor-point
			if connection.length()>22.0:
				draw_line(point+connection.normalized()*11.0,anchor,Color("#71533580"),1.0,true)
			ink(caption.text,origin,caption.points,caption.color)
			break

func chart_grid() -> void:
	var grid := Color("#82674845")
	for meridian in 13:
		var curve := PackedVector2Array()
		for step in 22:
			curve.append(project(Vector2(meridian/12.0,step/21.0)))
		draw_polyline(curve,grid,1.0,true)
		if meridian%2 == 0 and meridian>0 and meridian<12:
			var point := curve[0]
			ink("%02d°"%(meridian*5),point+Vector2(-11,-5),11,Color("#815736"))
	for parallel in 9:
		var start := project(Vector2(0,parallel/8.0))
		var end := project(Vector2(1,parallel/8.0))
		draw_line(start,end,grid,1.0,true)
		if parallel%2==0 and parallel>0 and parallel<8:
			ink("%d°"%(parallel*5),start-Vector2(27,-3),10,Color("#815736"))
	var midline := project(Vector2(0,.5))
	draw_dashed_line(midline,project(Vector2(1,.5)),Color("#9b674f54"),.75,3.0)

func hills(center: Vector2, size_: float, tint: Color) -> void:
	var peak := center+Vector2(-.4,-4.5)*size_
	var base1 := center+Vector2(-4.7,2.8)*size_
	var base2 := center+Vector2(5.0,2.2)*size_
	draw_colored_polygon(PackedVector2Array([base1,peak,base2]),tint)
	draw_colored_polygon(PackedVector2Array([peak,center+Vector2(0.0,2.6)*size_,base2]),Color("#6d4d37b0"))
	draw_polyline(PackedVector2Array([base1,peak,base2]),Color("#493529"),.75,true)
	draw_line(center+Vector2(2,1)*size_,center+Vector2(3,2.5)*size_,Color("#543729b0"),.75,true)

func draw_island(port: Dictionary, index: int) -> void:
	var center := coordinates(game.at(port))
	if port.kind == "floating_yard":
		var deck := Rect2(center + Vector2(-12, -6), Vector2(24, 12))
		draw_rect(deck, Color("#a98055"))
		draw_rect(deck, INK, false, 1.4)
		draw_polyline(PackedVector2Array([center + Vector2(5, 4), center + Vector2(5, -11),
			center + Vector2(-7, -11), center + Vector2(-7, -4)]), INK, 1.3, true)
		draw_line(center + Vector2(0, 6), center + Vector2(0, 12), INK, 2.0, true)
		add_caption(port.name, center, 14, INK, 16.3)
		hits.append({"point": center, "id": "port%d" % index})
		return
	var land_center := center-Vector2(0,4)
	var radius := Vector2(13.5, 9.0)
	var points := outline(land_center,radius,index)
	draw_colored_polygon(outline(land_center+Vector2(1.7,2),radius*1.39,index),COAST_WASH)
	contour(outline(land_center,radius*1.54,index),Color("#416f6439"),1.2)
	contour(outline(land_center,radius*1.29,index),Color("#48796988"),1.4)
	draw_colored_polygon(points,Color("#bf9c66"))
	draw_colored_polygon(outline(land_center-Vector2(.45,.10),radius*.81,index),Color("#d2b480"))
	contour(points,RUST if port.kind == "skull" else COAST_INK,1.5)
	contour(outline(land_center,radius*.94,index),Color("#845939a8"),.80)
	for i in 10:
		var local := Vector2(sin(i*2.41+index)*radius.x*.66,cos(i*1.49-index)*radius.y*.66)
		var hatch := land_center+local
		if Geometry2D.is_point_in_polygon(hatch,points):
			draw_line(hatch,hatch+Vector2(2.4,-3.3),Color("#7a533a85"),.75,true)
	var ridges: Vector2 = LANDSCAPE.RIDGES[index]
	for side in [-1.0, 1.0]:
		var height := ridges.x if side < 0.0 else ridges.y
		if height >= 1.0:
			hills(land_center + Vector2(side * 4.8, -2.0), 0.40 + height * 0.11, Color("#b2875d"))
	draw_circle(center+Vector2(0,5.5),2.4,Color("#775041"))
	add_caption(port.name,center,14,INK,16.3)
	hits.append({"point":center,"id":"port%d"%index})

func engrave_ship(origin: Vector2, zoom: float, mercantile: bool) -> void:
	var bow := PackedVector2Array([Vector2(-19,8),Vector2(17,7),Vector2(11,14),Vector2(-12,15),Vector2(-17,12)])
	var hull := PackedVector2Array()
	for point in bow:
		hull.append(origin+point*zoom)
	draw_colored_polygon(hull,Color("#7d4c32"))
	contour(hull,Color("#513628"),1.0)
	for y in [9,12]:
		draw_line(origin+Vector2(-14,y)*zoom,origin+Vector2(12,y-1)*zoom,Color("#b69163"),.67,true)
	for i in (3 if mercantile else 2):
		var x := -10.0+i*9.7
		var height := 21.0+(5.0 if i==1 else 0.0)
		draw_line(origin+Vector2(x,10)*zoom,origin+Vector2(x,-height)*zoom,INK,1.1,true)
		draw_line(origin+Vector2(x,-height+6)*zoom,origin+Vector2(14,9)*zoom,Color("#6243349e"),.66,true)
		var sail := PackedVector2Array([origin+Vector2(x-5,-height+5)*zoom,origin+Vector2(x+4,-height+6)*zoom,
			origin+Vector2(x+7,-height+16)*zoom,origin+Vector2(x-4,-height+15)*zoom])
		draw_colored_polygon(sail,Color("#ecdaaa"))
		contour(sail,Color("#5a4b36"),.85)
		if i==1:
			draw_colored_polygon(PackedVector2Array([origin+Vector2(x,-height)*zoom,origin+Vector2(x+10,-height+2)*zoom,origin+Vector2(x,-height+5)*zoom]),RUST)
	draw_arc(origin+Vector2(0,11)*zoom,17.0*zoom,.16,2.98,19,Color("#557d70a6"),.9,true)

func engrave_whale(origin: Vector2) -> void:
	var outline_ink := PackedVector2Array([origin+Vector2(-26,4),origin+Vector2(-17,-5),origin+Vector2(-6,-8),
		origin+Vector2(9,-5),origin+Vector2(19,-3),origin+Vector2(21,-11),origin+Vector2(28,-13),
		origin+Vector2(27,-5),origin+Vector2(15,3),origin+Vector2(3,7),origin+Vector2(-13,8)])
	draw_colored_polygon(outline_ink,Color("#69817a96"))
	contour(outline_ink,Color("#48685eab"),1.05)
	draw_polyline(PackedVector2Array([origin+Vector2(-14,-8),origin+Vector2(-16,-15),origin+Vector2(-19,-17)]),BLUE,.7,true)
	draw_polyline(PackedVector2Array([origin+Vector2(-14,-9),origin+Vector2(-11,-16),origin+Vector2(-8,-17)]),BLUE,.7,true)
	draw_circle(origin+Vector2(-18,0),1.05,BLUE)
	for i in 4:
		var x := -15+i*6.5
		draw_line(origin+Vector2(x,3),origin+Vector2(x+4,6),Color("#3c605b85"),.65,true)

func corner_line(corner: Vector2, flip: Vector2) -> void:
	var curl := PackedVector2Array()
	for j in 17:
		var a := j/16.0*TAU*1.18
		var tail := Vector2(cos(a),sin(a))*(12.3-j*.53)
		curl.append(corner+(Vector2(19,19)+tail)*flip)
	draw_polyline(curl,Color("#87523e9b"),1.35,true)
	draw_line(corner+Vector2(1,44)*flip,corner+Vector2(1,1)*flip,INK,1.05,true)
	draw_line(corner+Vector2(1,1)*flip,corner+Vector2(47,1)*flip,INK,1.05,true)

func draw_wave(crest: Vector2, index: int) -> void:
	var line := PackedVector2Array([crest+Vector2(-11,2),crest+Vector2(-6,-1),crest+Vector2(0,1),crest+Vector2(6,-1),crest+Vector2(12,1)])
	draw_polyline(line,Color("#586d643e"),1.0,true)
	if index%3==0:
		draw_line(crest+Vector2(-6,5),crest+Vector2(7,5),Color("#586d642d"),1,true)

func _draw() -> void:
	if game==null or size.x<100.0 or size.y<100.0:
		return
	hits.clear()
	captions.clear()
	occupied.clear()
	var compass_origin := Vector2(size.x-73,size.y*.37)
	occupied.append(Rect2(compass_origin-Vector2(55,55),Vector2(110,110)))
	chart_grid()
	engrave_ship(project(Vector2(.21,.57)),.83,true)
	engrave_ship(project(Vector2(.74,.76)),.76,false)
	engrave_whale(project(Vector2(.24,.89)))
	corner_line(Vector2(21,19),Vector2.ONE)
	corner_line(Vector2(size.x-21,19),Vector2(-1,1))
	corner_line(Vector2(21,size.y-19),Vector2(1,-1))
	corner_line(size-Vector2(21,19),Vector2(-1,-1))
	var specks := RandomNumberGenerator.new()
	specks.seed = 88623
	for i in 170:
		var p := Vector2(specks.randf()*size.x,specks.randf()*size.y)
		draw_circle(p,specks.randf_range(0.45,2.2),Color("#75492113"))
	draw_rect(Rect2(Vector2(20,18), size - Vector2(40,36)), Color("#7a53384f"), false, 1.0)
	for y in range(50, int(size.y)-34, 53):
		for x in range(61,int(size.x)-38,74):
			var i := x+y
			draw_wave(Vector2(x+sin(i*4)*11,y+cos(i)*15),i)
	var boat_point := coordinates(game.boat.position)
	var next: Dictionary = game.waypoint()
	if not next.is_empty():
		draw_dashed_line(boat_point,coordinates(game.at(next)),RUST,1.55,7.1)
	for i in game.ports.size():
		if game.revealed_port(i):
			draw_island(game.ports[i], i)
	for creature in game.data.wildlife:
		if not game.state.sighted.has(creature.id):
			continue
		var saved: Array = game.state.sighting_places.get(creature.id,[])
		var location: Vector3 = game.at(creature) if saved.size()!=2 else Vector3(saved[0],0,saved[1])
		var dot := coordinates(location)
		draw_arc(dot,7,0,TAU,22,BLUE,1.2,true)
		for ray in 4:
			var direction := Vector2.UP.rotated(PI*0.25+ray*PI*0.5)
			draw_line(dot+direction*3.0,dot+direction*10.0,BLUE,1.4,true)
		add_caption(creature.name,dot,13,BLUE)
	for letter: Dictionary in game.data.drift_letters:
		if game.drift_visible(letter):
			var point := coordinates(game.at(letter))
			draw_circle(point, 5.0, PAPER)
			draw_circle(point, 3.6, RUST)
			add_caption(letter.name, point, 13, RUST)
			hits.append({"point": point, "id": letter.id})
	var heading: float = game.heading
	var bow := Vector2(cos(heading),sin(heading))
	var stern := boat_point-bow*5.6
	var sides := bow.orthogonal()*5.8
	draw_circle(boat_point,10.2,Color("#faf0d0"))
	draw_colored_polygon(PackedVector2Array([boat_point+bow*9.2,stern+sides,boat_point-bow*2.5,stern-sides]),RUST)
	add_caption("Seu barco",boat_point,14,RUST)
	compass(compass_origin)
	place_captions()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		var closest: Dictionary = {}
		var distance := 25.0
		for hit in hits:
			var current: float = event.position.distance_to(hit.point)
			if current<distance:
				distance = current
				closest = hit
		if not closest.is_empty():
			accept_event()
			game.mark(closest.id)
