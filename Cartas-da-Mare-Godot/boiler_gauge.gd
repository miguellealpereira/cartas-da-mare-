extends Control

var level := 0.0:
	set(value):
		if not is_equal_approx(level, value):
			level = value
			queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(center.x, center.y) - 1.0
	if radius <= 0.0:
		return
	draw_circle(center, radius, Color("#30281e"), true, -1, true)
	draw_circle(center, radius * 0.96, Color("#977449"), true, -1, true)
	draw_circle(center, radius * 0.85, Color("#e5d5af"), true, -1, true)
	var start := deg_to_rad(145)
	var sweep := deg_to_rad(250)
	var bands := [0.0, 0.18, 0.36, 1.0]
	var colors := [Color("#9b392e"), Color("#c38637"), Color("#637750")]
	for i in colors.size():
		draw_arc(center, radius * 0.70, start + sweep * bands[i],
			start + sweep * bands[i + 1], 40, colors[i], radius * 0.17, true)
	for i in 21:
		var ray := Vector2.from_angle(start + sweep * i / 20.0)
		draw_line(center + ray * radius * 0.54, center + ray * radius * 0.77, Color("#4b3b2b"), 1.0, true)
	var needle := Vector2.from_angle(start + sweep * level)
	draw_line(center - needle * radius * 0.19, center + needle * radius * 0.73, Color("#261e1a"), 3.0, true)
	draw_circle(center, radius * 0.10, Color("#261e1a"), true, -1, true)
