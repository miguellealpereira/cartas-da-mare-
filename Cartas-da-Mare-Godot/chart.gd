extends Control

const INK := Color("#553d2a")
const RUST := Color("#9d4c37")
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
	resized.connect(queue_redraw)

func coordinates(point: Vector3) -> Vector2:
	var limits: Rect2 = game.LIMITS
	var relative := (Vector2(point.x,point.z)-limits.position)/limits.size
	return Vector2(40,24)+relative*(size-Vector2(80,53))

func ink(text: String, where: Vector2, points: int, color: Color=INK) -> void:
	draw_string(font,where,text,HORIZONTAL_ALIGNMENT_LEFT,-1,points,color)

func outline(center: Vector2, radius: Vector2, seed: int) -> PackedVector2Array:
	var shore := PackedVector2Array()
	for j in 14:
		var angle := TAU*j/14.0
		var rim := 1.0+sin(angle*3+seed*0.89)*0.17+cos(angle*5-seed*.73)*.12
		shore.append(center+Vector2(cos(angle),sin(angle))*radius*rim)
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

func draw_island(port: Dictionary, index: int) -> void:
	var center := coordinates(game.at(port))
	var points := outline(center-Vector2(0,3),Vector2(11.2,8.0),index)
	for level in [1.25,1.62]:
		contour(outline(center-Vector2(0,3),Vector2(11.2,8.0)*level,index),Color("#79674742"),1.0)
	draw_colored_polygon(points,Color("#b39862"))
	contour(points,INK,1.7)
	for i in 4:
		var peak := center+Vector2(-6.0+i*3.7,-3.0+sin(i*2+index)*2.0)
		draw_polyline(PackedVector2Array([peak+Vector2(-2,1),peak+Vector2(0,-3),peak+Vector2(2,1)]),Color("#604a34"),0.9,true)
	add_caption(port.name,center,14,INK,12.0)
	hits.append({"point":center,"id":"port%d"%index})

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
	var compass_origin := Vector2(size.x-73,78)
	occupied.append(Rect2(compass_origin-Vector2(55,55),Vector2(110,110)))
	draw_rect(Rect2(Vector2.ZERO,size),PAPER)
	var specks := RandomNumberGenerator.new()
	specks.seed = 88623
	for i in 170:
		var p := Vector2(specks.randf()*size.x,specks.randf()*size.y)
		draw_circle(p,specks.randf_range(0.45,2.2),Color("#75492113"))
	for i in 5:
		var delta := Vector2(7+i*2,7+i*2)
		draw_rect(Rect2(delta,size-delta*2),Color("#8d65340c"),false,3.0)
	draw_rect(Rect2(Vector2(7,7),size-Vector2(14,14)),Color("#7a53389b"),false,1.3)
	draw_rect(Rect2(Vector2(12,12),size-Vector2(24,24)),Color("#7a53384f"),false,1.0)
	for y in range(50, int(size.y)-34, 53):
		for x in range(61,int(size.x)-38,74):
			var i := x+y
			draw_wave(Vector2(x+sin(i*4)*11,y+cos(i)*15),i)
	var boat_point := coordinates(game.boat.position)
	var next: Dictionary = game.waypoint()
	if not next.is_empty():
		draw_dashed_line(boat_point,coordinates(game.at(next)),RUST,1.55,7.1)
	for i in game.ports.size():
		draw_island(game.ports[i],i)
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
