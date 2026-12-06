extends Control

var intensity := 0.0
var drops := PackedVector2Array()
var lengths := PackedFloat32Array()
var offset := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pattern := RandomNumberGenerator.new()
	pattern.seed = 11819
	for i in 56:
		drops.append(Vector2(pattern.randf(), pattern.randf()))
		lengths.append(pattern.randf_range(8.0, 23.0))
	hide()
	set_process(false)

func set_weather(weather: float) -> void:
	intensity = smoothstep(0.15, 0.94, weather)
	var raining := intensity > 0.025
	if raining != visible:
		visible = raining
		set_process(raining)

func _process(delta: float) -> void:
	offset += delta * 0.80
	queue_redraw()

func _draw() -> void:
	var lines := PackedVector2Array()
	for i in drops.size():
		var phase := offset * (0.75 + lengths[i] * 0.022)
		var x := fposmod(drops[i].x - phase * 0.17, 1.03) * size.x
		var y := fposmod(drops[i].y + phase, 1.09) * size.y - size.y * 0.045
		lines.append(Vector2(x, y))
		lines.append(Vector2(x - lengths[i] * 0.28, y + lengths[i]))
	draw_multiline(lines, Color(0.68, 0.78, 0.82, intensity * 0.35), 1.0)
