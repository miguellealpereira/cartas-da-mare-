shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float clock;
uniform float darkness;
uniform float weather;
uniform float title_sea;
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
uniform float school_visibility;
uniform vec2 school_center;
uniform vec4 school_fish[5];
uniform sampler2D foam_noise : repeat_enable, filter_linear;

varying vec2 sea_position;
varying float swell;
varying vec2 slope;
varying float exposure;
varying float crest;

void vertex() {
	sea_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float distance_sq = 5776.0;
	for (int i = 0; i < 7; i++) {
		vec2 coast = sea_position - coast_centers[i];
		distance_sq = min(distance_sq, dot(coast, coast));
	}
	exposure = smoothstep(13.0, 76.0, sqrt(distance_sq));
	exposure = pow(exposure, mix(1.0, 0.56, title_sea));
	vec2 long_dir = vec2(0.112, 0.083);
	vec2 cross_dir = vec2(0.071, -0.183);
	vec2 short_dir = vec2(-0.34, 0.245);
	float long_phase = dot(sea_position, long_dir) - clock * mix(1.25, 1.69, weather);
	float cross_phase = dot(sea_position, cross_dir) - clock * 1.12;
	float short_phase = dot(sea_position, short_dir) + clock * 1.66;
	float amplitude = mix(0.10, 1.22 + weather * 1.05 + title_sea * 0.92, exposure);
	float cross_amplitude = exposure * (0.29 + weather * 0.31);
	float short_amplitude = mix(0.07, 0.24 + weather * 0.17, exposure);
	float swell_long = sin(long_phase);
	float shape = swell_long + (swell_long * swell_long - 0.5) * 0.38 * exposure;
	crest = swell_long * 0.76 + sin(cross_phase) * 0.24;
	swell = shape * amplitude + sin(cross_phase) * cross_amplitude + sin(short_phase) * short_amplitude;
	float fade = 1.0 - smoothstep(44.0, 122.0, length(VERTEX.xz));
	slope = (cos(long_phase) * (1.0 + swell_long * 0.76 * exposure) * amplitude * long_dir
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

float silhouettes(vec2 p) {
	vec2 offset = p - school_center;
	if (school_visibility < 0.01 || dot(offset, offset) > 18.0) {
		return 0.0;
	}
	float fish = 0.0;
	for (int i = 0; i < 5; i++) {
		vec4 member = school_fish[i];
		vec2 from_fish = p - member.xy;
		vec2 side = vec2(-member.w, member.z);
		float along = dot(from_fish, member.zw);
		float across = dot(from_fish, side);
		float sway = sin(clock * 11.0 + float(i)*2.06 - along * 4.4) * 0.09;
		float body = 1.0 - smoothstep(0.79, 1.18, length(vec2(along/0.43, (across-sway*0.43)/0.115)));
		float tail = (1.0 - smoothstep(0.07, 0.20, abs(along+0.46))) *
		             (1.0 - smoothstep(0.035, 0.14, abs(across-sway)));
		fish = max(fish, max(body, tail*0.84));
	}
	return fish * school_visibility;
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
	if (radius < 1.64) {
		float band = smoothstep(0.7, 0.98, radius) * (1.0 - smoothstep(1.14, 1.64, radius));
		float breakers = smoothstep(0.18, 0.89, sin(radius * 24.0 + clock * 2.6 + p.x * 0.13));
		foam += band * breakers * 0.86;
	}
	float whitecap = smoothstep(0.71 - weather * 0.17, 0.92, crest) * exposure;
	foam += whitecap * (0.29 + 0.38 * weather + 0.39 * title_sea);
	if (foam > 0.02) {
		float breakup = textureLod(foam_noise, p * 0.41 + vec2(clock * 0.052, -clock * 0.031), 0.0).r;
		foam *= mix(0.19, 1.0, smoothstep(0.31, 0.67, breakup));
	}
	vec3 shallows = vec3(0.032, 0.45, 0.39);
	vec3 deep = vec3(0.021, 0.185, 0.28);
	float shelf = 1.0 - smoothstep(0.04, 0.55, exposure);
	vec3 base = mix(deep, shallows, shelf);
	base = mix(base, vec3(0.014, 0.052, 0.082), darkness * 0.93);
	base = mix(base, vec3(0.025, 0.048, 0.078), weather * 0.74);
	if (shelf > 0.12) {
		float current = sin(p.x * 1.15 + p.y * 0.69 + clock * 0.39 + crest);
		float ribbons = sin(p.x * -0.56 + p.y * 1.37 - clock * 0.42 + current);
		float shoal = smoothstep(0.78, 1.13, ribbons + current * 0.37);
		base += vec3(0.028, 0.106, 0.086) * shoal * shelf * close_water * (1.0 - darkness) * (1.0 - weather);
	}
	vec3 n = normalize(vec3(-slope.x * 1.15, 1.0, -slope.y * 1.20));
	vec3 eye = normalize(CAMERA_POSITION_WORLD - vec3(p.x, swell, p.y));
	float edge = 1.0 - clamp(dot(n, eye), 0.0, 1.0);
	float reflectance = edge * edge * edge;
	float face = smoothstep(-0.22, 0.24, dot(slope, vec2(0.8, 0.6)));
	vec3 light_side = mix(vec3(0.05, 0.08, 0.081), vec3(0.034, 0.055, 0.06), weather);
	base += (face - 0.34) * light_side * close_water * (1.0 - darkness * 0.64);
	vec3 daylight = mix(vec3(0.29, 0.54, 0.62), vec3(0.47, 0.33, 0.23), sunset * 0.60);
	vec3 reflected = mix(daylight, vec3(0.069, 0.113, 0.165), darkness);
	reflected = mix(reflected, vec3(0.115, 0.155, 0.222), weather * 0.76);
	vec3 outgoing = reflect(-eye, n);
	float alignment = max(0.0, dot(outgoing, sun_direction));
	float sun = smoothstep(-0.04, 0.15, sun_direction.y) * (1.0 - weather * 0.91);
	float glow = pow(alignment, 8.0) * sun;
	float glint = pow(alignment, 27.0) * sun;
	reflected = mix(reflected, vec3(0.17,0.30,0.51), title_sea * 0.82);
	base = mix(base, reflected, reflectance * 0.71);
	base = mix(base, base * vec3(0.78,1.14,1.43), title_sea);
	base += vec3(0.035,0.068,0.13) * face * title_sea * close_water;
	base += glow * vec3(0.13, 0.114, 0.061)
	      + glint * mix(vec3(0.38, 0.44, 0.35), vec3(0.62, 0.36, 0.13), sunset) * 0.63;
	float fish = silhouettes(p);
	if (fish > 0.0) {
		vec3 under_water = mix(base * vec3(0.29, 0.52, 0.62), vec3(0.055, 0.20, 0.22), face * 0.36);
		base = mix(base, under_water, fish * (1.0 - reflectance * 0.64) * 0.80);
	}
	vec3 spray = mix(vec3(0.78, 0.89, 0.83), vec3(0.29, 0.45, 0.54), darkness);
	spray = mix(spray, vec3(0.58, 0.69, 0.72), weather * (1.0 - darkness) * 0.45);
	spray = mix(spray, vec3(0.57,0.73,0.91), title_sea * 0.83);
	ALBEDO = mix(base, spray, clamp(foam, 0.0, 0.84) * close_water);
}
