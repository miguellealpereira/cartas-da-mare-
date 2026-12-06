shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float clock;
uniform float darkness;
uniform vec2 boat_position;
uniform vec2 heading = vec2(1.0, 0.0);
uniform float wake;
uniform vec2 shore = vec2(3000.0);
varying vec2 sea_position;
varying float swell;

void vertex() {
	sea_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	swell = sin(dot(sea_position, vec2(0.29, 0.18)) - clock * 1.9) * 0.25
	      + sin(dot(sea_position, vec2(-0.41, 0.31)) + clock * 1.52) * 0.13;
	VERTEX.y += swell * (1.0 - smoothstep(34.0, 108.0, length(VERTEX.xz)));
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
	vec3 base = mix(vec3(0.075, 0.26, 0.28), vec3(0.026, 0.067, 0.109), darkness);
	base += swell * vec3(0.12, 0.17, 0.15) * close_water;
	ALBEDO = mix(base, mix(vec3(0.52, 0.67, 0.61), vec3(0.24, 0.35, 0.42), darkness),
		clamp(foam, 0.0, 0.78) * close_water);
}
