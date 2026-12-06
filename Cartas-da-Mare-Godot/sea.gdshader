shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float clock;
uniform float darkness;
uniform float weather;
uniform float sunset;
uniform vec2 boat_position;
uniform vec2 heading = vec2(1.0, 0.0);
uniform float wake;
uniform vec2 shore = vec2(3000.0);
uniform vec2 coast_centers[7];
varying vec2 sea_position;
varying float swell;
varying float sky_reflection;
varying float exposure;

void vertex() {
	sea_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float distance_sq = 5776.0;
	for (int i = 0; i < 7; i++) {
		vec2 coast = sea_position - coast_centers[i];
		distance_sq = min(distance_sq, dot(coast, coast));
	}
	exposure = smoothstep(13.0, 76.0, sqrt(distance_sq));
	float long_phase = dot(sea_position, vec2(0.145, 0.102)) - clock * mix(1.36, 1.76, weather);
	float short_phase = dot(sea_position, vec2(-0.34, 0.245)) + clock * 1.66;
	float amplitude = mix(0.10, 0.79 + weather * 0.68, exposure);
	swell = sin(long_phase) * amplitude + sin(short_phase) * mix(0.07, 0.24 + weather * 0.17, exposure);
	sky_reflection = cos(long_phase) * amplitude * 0.18 + cos(short_phase) * 0.04;
	VERTEX.y += swell * (1.0 - smoothstep(44.0, 122.0, length(VERTEX.xz)));
}

void fragment() {
	vec2 p = sea_position;
	vec2 delta = p - boat_position;
	float foam = 0.0;
	if (dot(delta, delta) < 440.0) {
		float aft = -dot(delta, heading);
		float across = abs(dot(delta, vec2(-heading.y, heading.x)));
		float crests = smoothstep(0.32, 0.85, sin(aft * 1.55 - clock * 3.0));
		float tail = 1.0 - smoothstep(0.05, 0.9 + aft * 0.032, abs(across - 0.33 * aft - 0.52));
		float wake_foam = tail * crests * step(0.45, aft) * (1.0 - smoothstep(4.0, 19.0, aft)) * wake;
		float bow_foam = (1.0 - smoothstep(0.06, 0.55, abs(length(vec2(aft * 0.75, across)) - 1.25)))
		               * smoothstep(0.0, 0.35, swell);
		foam = wake_foam + bow_foam;
	}
	vec2 coast_delta = (p - shore) / vec2(13.0, 7.6);
	float radius = length(coast_delta);
	if (radius < 1.38) {
		float band = smoothstep(0.66, 0.95, radius) * (1.0 - smoothstep(1.0, 1.37, radius));
		foam += band * smoothstep(0.36, 0.92, sin(radius * 21.0 + clock * 2.4 + p.x * 0.12)) * 0.64;
	}
	float close_water = 1.0 - smoothstep(22.0, 114.0, length(VERTEX));
	vec3 shallows = vec3(0.112, 0.347, 0.322);
	vec3 deep = vec3(0.048, 0.23, 0.275);
	vec3 base = mix(mix(shallows, deep, exposure), vec3(0.026, 0.067, 0.109), darkness);
	base = mix(base, vec3(0.074, 0.155, 0.192), weather * 0.52);
	float grazing = 1.0 - abs(VIEW.y);
	float sheen = grazing * grazing * (0.08 + sky_reflection * close_water) * (1.0 - weather * 0.5);
	base += max(sheen, 0.0) * mix(vec3(0.48, 0.69, 0.70), vec3(0.90, 0.52, 0.29), sunset * 0.65) * (1.0 - darkness * 0.75);
	foam += smoothstep(0.72, 1.42, swell) * exposure * (0.20 + weather * 0.29);
	base += swell * vec3(0.035, 0.057, 0.057) * close_water;
	ALBEDO = mix(base, mix(vec3(0.52, 0.67, 0.61), vec3(0.24, 0.35, 0.42), darkness),
		clamp(foam, 0.0, 0.78) * close_water);
}
