extends RefCounted

# X and Y are the wave vector on the chart, Z is angular speed, W is relative height.
const WAVES := [
	Vector4(0.112, 0.083, 1.25, 0.60),
	Vector4(0.146, 0.024, 1.43, 0.34),
	Vector4(0.043, -0.171, 1.16, 0.28),
	Vector4(-0.205, 0.147, 1.60, 0.22),
	Vector4(0.286, 0.097, 1.82, 0.15)
]
const OFFSETS := [0.0, 1.74, 4.25, 3.1, 5.66]

static func height(point: Vector2, clock: float, weather: float, exposure: float, title: float) -> float:
	var swell := 0.0
	var lean := exposure * lerpf(0.12, 0.22, weather)
	for i in WAVES.size():
		var wave: Vector4 = WAVES[i]
		var phase: float = point.dot(Vector2(wave.x, wave.y)) - clock * wave.z + OFFSETS[i]
		var wave_sine := sin(phase)
		swell += (wave_sine + 2.0 * lean * wave_sine * cos(phase)) * wave.w
	var packet_phase := point.dot(Vector2(0.026, -0.018)) - clock * 0.28
	var packet := 0.78 + 0.22 * sin(packet_phase)
	var swell_height := lerpf(0.10, 1.65 + weather * 1.42 + title * 0.92, exposure)
	var shaped := swell + 0.24 * exposure * (swell * swell - 0.28)
	var ripple := sin(point.dot(Vector2(-0.34, 0.245)) + clock * 1.66)
	return shaped * lerpf(1.0, packet, exposure) * swell_height + ripple * lerpf(0.07, 0.20 + weather * 0.15, exposure)

# World-space gradient of the incoming swell, excluding the boat's own wake.
static func slope_at(point: Vector2, clock: float, weather: float, exposure: float) -> Vector2:
	var gradient := Vector2.ZERO
	var swell := 0.0
	var lean := exposure * lerpf(0.12, 0.22, weather)
	for i in WAVES.size():
		var wave: Vector4 = WAVES[i]
		var direction := Vector2(wave.x, wave.y)
		var phase: float = point.dot(direction) - clock * wave.z + OFFSETS[i]
		var rise := sin(phase)
		var turn := cos(phase)
		swell += (rise + 2.0 * lean * rise * turn) * wave.w
		gradient += direction * (turn + 2.0 * lean * (turn * turn - rise * rise)) * wave.w
	var packet_direction := Vector2(0.026, -0.018)
	var packet_phase := point.dot(packet_direction) - clock * 0.28
	var packet := lerpf(1.0, 0.78 + 0.22 * sin(packet_phase), exposure)
	var packet_gradient := packet_direction * (0.22 * exposure * cos(packet_phase))
	var profile := swell + 0.24 * exposure * (swell * swell - 0.28)
	var ripple := Vector2(-0.34, 0.245)
	return (gradient * (1.0 + 0.48 * exposure * swell) * packet + profile * packet_gradient) \
		* lerpf(0.10, 1.65 + weather * 1.42, exposure) \
		+ ripple * cos(point.dot(ripple) + clock * 1.66) * lerpf(0.07, 0.20 + weather * 0.15, exposure)

# Keep the visual bow wave and the water sampled by the hull in the same place.
static func bow_height(offset: Vector2, direction: Vector2, strength: float, clock: float) -> float:
	if strength <= 0.0 or offset.length_squared() >= 25.0:
		return 0.0
	var along := offset.dot(direction)
	var across := offset.dot(Vector2(-direction.y, direction.x))
	var surge_phase := clock * 4.25
	var crest_center := 1.94 + 0.46 * sin(surge_phase)
	var crest_lift := 0.78 + 0.22 * cos(surge_phase - 0.65)
	var arch := (along - crest_center + 0.42 * across * across) * 0.56
	var width := across * 0.43
	var profile := arch * arch + width * width
	var crest_body := maxf(0.0, 1.0 - profile)
	var shoulder := maxf(0.0, 1.0 - profile * 0.64)
	var side_distance := absf(across)
	var flank := smoothstep(0.62, 1.92, side_distance)
	var phase := clock * 4.8 - 2.2 * side_distance + 0.45 * along
	var collapse := flank * (0.82 + 0.18 * sin(phase))
	var spill_arch := (along - 1.56 + 0.24 * across * across) * 0.64
	var sweep_phase := surge_phase - 1.8 - 1.35 * side_distance
	var spill_span := (side_distance - 1.98 - 0.28 * sin(sweep_phase)) * 0.95
	var spill := maxf(0.0, 1.0 - spill_arch * spill_arch - spill_span * spill_span)
	return strength * (1.28 * crest_body * crest_body * crest_lift * (1.0 - 0.84 * collapse)
		- 0.28 * shoulder * shoulder + 0.46 * collapse * spill * spill)
