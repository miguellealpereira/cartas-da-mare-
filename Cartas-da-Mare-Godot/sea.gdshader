shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float clock;
uniform float darkness;
uniform float weather;
uniform float sunset;
uniform vec3 sun_direction = vec3(0.5, 0.5, -0.5);
uniform vec2 boat_position;
uniform vec2 heading = vec2(1.0, 0.0);
uniform vec2 shore = vec2(3000.0);
uniform vec2 coast_centers[7];
uniform int wake_count;
uniform float speed_foam;
uniform vec4 wake_trail[10];
uniform vec4 wake_bounds;
uniform sampler2D foam_noise : repeat_enable, filter_linear;

varying vec2 sea_position;
varying float swell;
varying vec2 slope;
varying float exposure;

void vertex() {
	sea_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float distance_sq = 5776.0;
	for (int i = 0; i < 7; i++) {
		vec2 coast = sea_position - coast_centers[i];
		distance_sq = min(distance_sq, dot(coast, coast));
	}
	exposure = smoothstep(13.0, 76.0, sqrt(distance_sq));
	vec2 long_dir = vec2(0.145, 0.102);
	vec2 cross_dir = vec2(0.071, -0.183);
	vec2 short_dir = vec2(-0.34, 0.245);
	float long_phase = dot(sea_position, long_dir) - clock * mix(1.36, 1.76, weather);
	float cross_phase = dot(sea_position, cross_dir) - clock * 1.12;
	float short_phase = dot(sea_position, short_dir) + clock * 1.66;
	float amplitude = mix(0.10, 0.79 + weather * 0.68, exposure);
	float cross_amplitude = exposure * (0.19 + weather * 0.23);
	float short_amplitude = mix(0.07, 0.24 + weather * 0.17, exposure);
	float swell_long = sin(long_phase);
	float shape = swell_long + (swell_long * swell_long - 0.5) * 0.27 * exposure;
	swell = shape * amplitude + sin(cross_phase) * cross_amplitude + sin(short_phase) * short_amplitude;
	float fade = 1.0 - smoothstep(44.0, 122.0, length(VERTEX.xz));
	slope = (cos(long_phase) * (1.0 + swell_long * 0.54 * exposure) * amplitude * long_dir
	      + cos(cross_phase) * cross_amplitude * cross_dir
	      + cos(short_phase) * short_amplitude * short_dir) * fade;
	VERTEX.y += swell * fade;
}

float wake_at(vec2 p) {
	if (wake_count < 2 || any(lessThan(p, wake_bounds.xy)) || any(greaterThan(p, wake_bounds.zw))) {
		return 0.0;
	}
	float foam = 0.0;
	for (int i = 0; i < 9; i++) {
		if (i + 1 >= wake_count) { break; }
		vec4 a = wake_trail[i];
		vec4 b = wake_trail[i + 1];
		vec2 span = b.xy - a.xy;
		float length_sq = dot(span, span);
		if (length_sq < 0.005 || length_sq > 100.0) { continue; }
		float along = clamp(dot(p - a.xy, span) / length_sq, 0.0, 1.0);
		vec4 sample_point = mix(a, b, along);
		float age = max(0.0, clock - sample_point.z);
		float fade = (1.0 - smoothstep(0.82, 1.9, age)) * sample_point.w;
		float distance = length(p - sample_point.xy);
		float flank = 0.33 + age * (1.8 + sample_point.w * 0.9);
		float wing = 1.0 - smoothstep(0.13, 0.40 + age * 0.18, abs(distance - flank));
		float churn = (1.0 - smoothstep(0.12, 0.65 + 0.27 * age, distance)) * (1.0 - smoothstep(0.16, 1.4, age));
		foam = max(foam, (wing * 0.69 + churn * 0.40) * fade);
	}
	return foam;
}

void fragment() {
	vec2 p = sea_position;
	float close_water = 1.0 - smoothstep(30.0, 125.0, length(VERTEX));
	float foam = wake_at(p);
	vec2 from_boat = p - boat_position;
	if (dot(from_boat, from_boat) < 11.0) {
		float along = dot(from_boat, heading);
		float across = dot(from_boat, vec2(-heading.y, heading.x));
		float hull_distance = length(vec2(along * 0.63, across));
		foam += (1.0 - smoothstep(0.05, 0.39, abs(hull_distance - 1.04)))
		      * max(0.3 * speed_foam, smoothstep(0.0, 0.48, swell) * 0.45)
		      * smoothstep(-1.2, 0.65, along);
	}
	float radius = length((p - shore) / vec2(13.0, 7.6));
	if (radius < 1.38) {
		float band = smoothstep(0.66, 0.95, radius) * (1.0 - smoothstep(1.0, 1.37, radius));
		foam += band * smoothstep(0.36, 0.92, sin(radius * 21.0 + clock * 2.4 + p.x * 0.12)) * 0.65;
	}
	foam += smoothstep(0.64, 1.48, swell) * exposure * (0.12 + weather * 0.37);
	if (foam > 0.02) {
		float breakup = textureLod(foam_noise, p * 0.46 + vec2(clock * 0.073, -clock * 0.04), 0.0).r;
		foam *= mix(0.40, 1.0, smoothstep(0.28, 0.65, breakup));
	}
	vec3 shallows = vec3(0.099, 0.307, 0.278);
	vec3 deep = vec3(0.020, 0.148, 0.199);
	vec3 base = mix(mix(shallows, deep, exposure), vec3(0.024, 0.057, 0.089), darkness);
	base = mix(base, vec3(0.066, 0.112, 0.145), weather * 0.45);
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 eye = normalize(CAMERA_POSITION_WORLD - vec3(p.x, swell, p.y));
	float edge = 1.0 - clamp(dot(n, eye), 0.0, 1.0);
	float reflectance = edge * edge * edge;
	vec3 daylight = mix(vec3(0.28, 0.41, 0.43), vec3(0.54, 0.32, 0.19), sunset * 0.45);
	vec3 reflected = mix(daylight, vec3(0.094, 0.14, 0.19), darkness);
	reflected = mix(reflected, vec3(0.20, 0.27, 0.30), weather * 0.65);
	vec3 outgoing = reflect(-eye, n);
	float glint = pow(max(0.0, dot(outgoing, sun_direction)), 22.0)
	            * smoothstep(-0.03, 0.15, sun_direction.y) * (1.0 - weather * 0.86);
	base += swell * vec3(0.014, 0.031, 0.042) * close_water;
	base = mix(base, reflected, reflectance * 0.61);
	base += glint * mix(vec3(0.31, 0.32, 0.25), vec3(0.53, 0.31, 0.12), sunset) * 0.44;
	vec3 spray = mix(vec3(0.65, 0.76, 0.72), vec3(0.31, 0.43, 0.49), darkness);
	ALBEDO = mix(base, spray, clamp(foam, 0.0, 0.79) * close_water);
}
