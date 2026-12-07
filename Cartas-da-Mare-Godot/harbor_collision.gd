extends RefCounted

const CLEARANCE := 0.98
var rocks: Array[Vector3] = []
var docks: Array[Rect2] = []
var shores: Array[PackedVector2Array] = []
var shore_bounds: Array[Rect2] = []

func add_coast(boundary: PackedVector2Array) -> void:
	var center := Vector2.ZERO
	for point in boundary:
		center += point
	center /= boundary.size()
	var padded := PackedVector2Array()
	var bounds := Rect2(boundary[0], Vector2.ZERO)
	for point in boundary:
		var margin := point + (point - center).normalized() * CLEARANCE
		padded.append(margin)
		bounds = bounds.expand(margin)
	shores.append(padded)
	shore_bounds.append(bounds)

func coast_blocks(from: Vector2, to: Vector2, sweep: bool) -> bool:
	var travel := Rect2(from, to - from).abs()
	for i in shores.size():
		var bounds := shore_bounds[i]
		if not bounds.intersects(travel, true):
			continue
		var shore := shores[i]
		var arriving := Geometry2D.is_point_in_polygon(to, shore)
		if not sweep:
			if arriving:
				return true
			continue
		var departing := bounds.has_point(from) and Geometry2D.is_point_in_polygon(from, shore)
		if arriving:
			if not departing or coast_depth(to, shore) >= coast_depth(from, shore):
				return true
		elif not departing:
			for j in shore.size():
				if Geometry2D.segment_intersects_segment(from, to, shore[j], shore[(j + 1) % shore.size()]) != null:
					return true
	return false

func coast_depth(point: Vector2, shore: PackedVector2Array) -> float:
	var nearest := INF
	for i in shore.size():
		var edge := Geometry2D.get_closest_point_to_segment(point, shore[i], shore[(i + 1) % shore.size()])
		nearest = minf(nearest, point.distance_squared_to(edge))
	return nearest

func add_rock(position: Vector3, radius: float) -> void:
	rocks.append(Vector3(position.x, position.z, radius + CLEARANCE))

func add_dock(rect: Rect2) -> void:
	docks.append(rect.grow(CLEARANCE))

func blocks(from: Vector2, to: Vector2, sweep: bool) -> bool:
	if coast_blocks(from, to, sweep):
		return true
	for rock in rocks:
		var center := Vector2(rock.x, rock.y)
		var before := from.distance_squared_to(center)
		var after := to.distance_squared_to(center)
		var radius_sq := rock.z * rock.z
		if (not sweep and after < radius_sq) or (sweep and after < radius_sq and after <= before):
			return true
		if sweep and before >= radius_sq and center.distance_squared_to(
				Geometry2D.get_closest_point_to_segment(center, from, to)) < radius_sq:
			return true
	for dock in docks:
		if dock.has_point(to):
			if not sweep or not dock.has_point(from):
				return true
			if depth(dock, to) >= depth(dock, from):
				return true
		elif sweep and not dock.has_point(from) and dock.intersects(Rect2(from, to - from).abs(), true):
			for edge in [Vector2(dock.end.x, dock.position.y), Vector2(dock.position.x, dock.end.y)]:
				if Geometry2D.segment_intersects_segment(from, to, dock.position, edge) != null 						or Geometry2D.segment_intersects_segment(from, to, dock.end, edge) != null:
					return true
	return false

func depth(rect: Rect2, point: Vector2) -> float:
	var near := point - rect.position
	var far := rect.end - point
	return minf(minf(near.x, near.y), minf(far.x, far.y))
