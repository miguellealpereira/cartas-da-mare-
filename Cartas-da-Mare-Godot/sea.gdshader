shader_type spatial;
render_mode unshaded, cull_disabled;

#include "res://cloud_projection.gdshaderinc"

uniform float clock;
uniform float darkness;
uniform float weather;
uniform float hull_size = 1.0;
uniform float island_size = 1.0;
uniform float night_mist = 0.0;
uniform float title_sea;
uniform float sunset;
uniform vec2 cloud_drift;
uniform vec2 storm_direction;
uniform float front_progress;
uniform float lightning;
uniform vec3 sun_direction = vec3(0.5, 0.5, -0.5);
uniform vec2 boat_position;
uniform vec2 heading = vec2(1.0, 0.0);
uniform vec2 shore = vec2(3000.0);
uniform vec2 coast_centers[12];
uniform vec4 coast_shapes[12];
uniform vec4 swimmer_waves[2];
uniform int wake_count;
uniform float speed_foam;
uniform float bow_wave_strength;
uniform vec4 wake_trail[10];
uniform vec4 wake_bounds;
uniform float school_visibility;
uniform vec2 school_center;
uniform vec4 school_fish[5];
uniform sampler2D foam_noise : repeat_enable, filter_linear;
uniform sampler2D water_grain : repeat_enable, filter_linear_mipmap;
uniform bool high_detail = true;
uniform vec4 beacon_mirror;
uniform float beacon_strength;
uniform vec4 swell_components[5];
uniform float swell_offsets[5];
uniform vec3 hull_origin;
uniform vec3 hull_forward = vec3(1.0, 0.0, 0.0);
uniform vec3 hull_side = vec3(0.0, 0.0, 1.0);
varying vec3 water_world;

varying vec2 sea_position;
varying float swell;
varying vec2 slope;
varying float exposure;
varying float crest;

// Profile carries height and the derivative in its direction of travel.
vec2 wavelet(float distance, float phase, float width, float amplitude, float steepness) {
	float u = distance / width;
	float falloff = max(0.0, 1.0 - u * u);
	float rise = sin(phase);
	float turn = cos(phase);
	float profile = rise * (1.0 + steepness * turn);
	float profile_slope = turn + steepness * (turn * turn - rise * rise);
	return amplitude * vec2(falloff * falloff * profile,
		falloff * (falloff * profile_slope - 4.0 * u / width * profile));
}

vec3 coastal_wave(vec2 delta, int island) {
	float radius = length(delta);
	if (radius < 1.0 || radius > 38.0 * island_size) {
		return vec3(0.0);
	}
	vec2 extent = vec2(13.25, 8.25) * island_size;
	vec2 bearing = normalize(delta / extent);
	float angle = atan(bearing.y, bearing.x);
	vec4 shape = coast_shapes[island];
	float sides = smoothstep(0.20, 0.92, abs(bearing.x));
	float erosion = 1.0 + shape.w * sides * cos(angle * 3.0 + float(island) * 1.62)
		+ 0.026 * sin(angle * 11.0 + float(island));
	vec2 scale = vec2(mix(1.0, bearing.x < 0.0 ? shape.x : shape.y, sides),
		mix(1.0, shape.z, max(-bearing.y, 0.0)));
	float distance = radius - length(bearing * extent * scale) * erosion;
	float from_break = distance - 2.7;
	float phase = from_break + clock * 2.3 + dot(bearing, vec2(1.9, -2.6));
	vec2 surge = wavelet(from_break, phase, 6.8, mix(0.27, 0.66, weather), -0.55);
	// The steep face runs into shallow water and collapses against the shore.
	float runup = clamp((distance + 0.65) / 2.85, 0.0, 1.0);
	float remaining = 0.22 + 0.78 * runup * runup * (3.0 - 2.0 * runup);
	float collapse_slope = 0.78 * 6.0 * runup * (1.0 - runup) / 2.85;
	return vec3(surge.x * remaining, delta / radius * (surge.y * remaining + surge.x * collapse_slope));
}

vec3 stern_wave(vec2 point) {
	if (wake_count < 2 || any(lessThan(point, wake_bounds.xy)) || any(greaterThan(point, wake_bounds.zw))) {
		return vec3(0.0);
	}
	vec4 trail = vec4(0.0);
	vec2 lateral = vec2(0.0);
	float best = 36.0;
	for (int i = 0; i < 9; i++) {
		if (i + 1 >= wake_count) { break; }
		vec4 a = wake_trail[i];
		vec4 b = wake_trail[i + 1];
		vec2 span = b.xy - a.xy;
		float span_sq = dot(span, span);
		if (span_sq < 0.005 || span_sq > 100.0) { continue; }
		float t = clamp(dot(point - a.xy, span) / span_sq, 0.0, 1.0);
		vec2 offset = point - mix(a.xy, b.xy, t);
		float distance_sq = dot(offset, offset);
		if (distance_sq < best) {
			best = distance_sq;
			lateral = offset;
			trail = mix(a, b, t);
		}
	}
	float age = max(0.0, clock - trail.z);
	float fade = smoothstep(0.08, 0.34, age) * (1.0 - smoothstep(1.04, 1.9, age));
	float distance = sqrt(best);
	float ridge = distance - (0.52 + 2.3 * age);
	// The wake first steepens, then flattens and sends a smaller ripple outward.
	float breaking = smoothstep(0.46, 0.95, age);
	float spread = 1.28 + age * 0.48 + breaking * 0.82;
	vec2 wash = wavelet(ridge, ridge + 1.38, spread,
		trail.w * fade * mix(1.12, 0.47, breaking), mix(0.58, 0.06, breaking));
	float spilled = ridge - mix(0.36, 1.18, breaking);
	wash += wavelet(spilled, spilled + 1.48, 0.85 + breaking,
		trail.w * fade * breaking * 0.33, 0.12);
	// The center of the wake sinks as the two shoulders spread away.
	float channel = clamp(distance / (1.52 + age * 0.32), 0.0, 1.0);
	float depth = trail.w * fade * 0.82;
	float trough = depth * (1.0 - channel * channel * (3.0 - 2.0 * channel));
	float slope_trough = depth * 6.0 * channel * (1.0 - channel) / (1.52 + age * 0.32);
	return vec3(wash.x - trough, lateral / max(distance, 0.001) * (wash.y + slope_trough));
}

vec3 wildlife_wave(vec2 point) {
	vec3 displacement = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		vec4 animal = swimmer_waves[i];
		vec2 offset = point - animal.xy;
		if (animal.w <= 0.0 || dot(offset, offset) > 144.0) { continue; }
		vec2 direction = vec2(cos(animal.z), sin(animal.z));
		vec2 side = vec2(-direction.y, direction.x);
		float length_scale = i == 0 ? 5.2 : 2.7;
		float width_scale = i == 0 ? 2.5 : 1.5;
		float along = dot(offset, direction) / length_scale + 0.63;
		float across = dot(offset, side) / width_scale;
		float range_ = length(vec2(along, across));
		float ring = range_ - (0.78 + 0.16 * sin(clock * 1.7));
		float phase = ring + (clock * 3.2) + float(i) * 1.3;
		vec2 ripple = wavelet(ring, phase, 0.62, animal.w * (i == 0 ? 0.52 : 0.20), 0.24);
		vec2 gradient = (along * direction / length_scale + across * side / width_scale) / max(range_, 0.001);
		displacement += vec3(ripple.x, ripple.y * gradient);
	}
	return displacement;
}

void vertex() {
	sea_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float distance_sq = 5776.0;
	int nearest = 0;
	for (int i = 0; i < 12; i++) {
		vec2 coast = sea_position - coast_centers[i];
		float candidate = dot(coast, coast);
		if (candidate < distance_sq) {
			distance_sq = candidate;
			nearest = i;
		}
	}
	exposure = smoothstep(13.0 * island_size, 76.0, sqrt(distance_sq));
	exposure = pow(exposure, mix(1.0, 0.56, title_sea));
	float crossed_swell = 0.0;
	vec2 swell_slope = vec2(0.0);
	for (int i = 0; i < 5; i++) {
		vec4 component = swell_components[i];
		float phase = dot(sea_position, component.xy) - clock * component.z + swell_offsets[i];
		float wave_sine = sin(phase);
		float wave_cosine = cos(phase);
		// A phase-shifted second harmonic gives one face a steeper profile.
		float lean = exposure * mix(0.12, 0.22, weather);
		crossed_swell += (wave_sine + 2.0 * lean * wave_sine * wave_cosine) * component.w;
		swell_slope += (wave_cosine + 2.0 * lean * (wave_cosine * wave_cosine - wave_sine * wave_sine))
			* component.xy * component.w;
	}
	vec2 packet_direction = vec2(0.026, -0.018);
	float packet_phase = dot(sea_position, packet_direction) - clock * 0.28;
	float packet = mix(1.0, 0.78 + 0.22 * sin(packet_phase), exposure);
	vec2 packet_slope = 0.22 * exposure * cos(packet_phase) * packet_direction;
	float swell_height = mix(0.10, 1.65 + weather * 1.42 + title_sea * 0.92, exposure);
	float shaped = crossed_swell + 0.24 * exposure * (crossed_swell * crossed_swell - 0.28);
	vec2 ripple_direction = vec2(-0.34, 0.245);
	float ripple_phase = dot(sea_position, ripple_direction) + clock * 1.66;
	float ripple_height = mix(0.07, 0.20 + weather * 0.15, exposure);
	crest = crossed_swell;
	swell = shaped * packet * swell_height + sin(ripple_phase) * ripple_height;
	float fade = 1.0 - smoothstep(44.0, 122.0, length(VERTEX.xz));
	slope = ((swell_slope * (1.0 + 0.48 * exposure * crossed_swell) * packet + shaped * packet_slope) * swell_height
		+ cos(ripple_phase) * ripple_direction * ripple_height) * fade;
	float displacement = swell * fade;
	vec2 offset = (sea_position - boat_position) / hull_size;
	if (bow_wave_strength > 0.0 && dot(offset, offset) < 25.0) {
		vec2 side = vec2(-heading.y, heading.x);
		float along = dot(offset, heading);
		float across = dot(offset, side);
		// Curve the raised waterline back along both sides of the moving hull.
		float surge_phase = clock * 4.25;
		float crest_center = 1.94 + 0.46 * sin(surge_phase);
		float crest_lift = 0.78 + 0.22 * cos(surge_phase - 0.65);
		float arch = (along - crest_center + 0.42 * across * across) * 0.56;
		float width = across * 0.43;
		float profile = arch * arch + width * width;
		float crest_body = max(0.0, 1.0 - profile);
		float shoulder = max(0.0, 1.0 - profile * 0.64);
		// The bow crest steepens at the center, sheds height along the flanks,
		// and sends a lower ridge outward after it folds.
		float side_distance = abs(across);
		vec2 side_gradient = sign(across) * side;
		float flank_u = clamp((side_distance - 0.62) / 1.30, 0.0, 1.0);
		float flank = flank_u * flank_u * (3.0 - 2.0 * flank_u);
		float phase = clock * 4.8 - 2.2 * side_distance + 0.45 * along;
		float pulse = 0.82 + 0.18 * sin(phase);
		float collapse = flank * pulse;
		vec2 collapse_slope = pulse * (6.0 * flank_u * (1.0 - flank_u) / 1.30) * side_gradient
			+ flank * 0.18 * cos(phase) * (0.45 * heading - 2.2 * side_gradient);
		float sweep_phase = surge_phase - 1.8 - 1.35 * side_distance;
		float spill_arch = (along - 1.56 + 0.24 * across * across) * 0.64;
		float spill_span = (side_distance - 1.98 - 0.28 * sin(sweep_phase)) * 0.95;
		float spill = max(0.0, 1.0 - spill_arch * spill_arch - spill_span * spill_span);
		float top = 1.28 * crest_body * crest_body * crest_lift;
		float wash = 0.46 * spill * spill;
		float retained = 1.0 - 0.84 * collapse;
		displacement += bow_wave_strength * (top * retained - 0.28 * shoulder * shoulder + wash * collapse);

		vec2 arch_slope = 0.56 * (heading + 0.84 * across * side);
		vec2 width_slope = 0.43 * side;
		vec2 spill_slope = spill_arch * 0.64 * (heading + 0.48 * across * side)
			+ spill_span * 0.95 * (1.0 + 0.378 * cos(sweep_phase)) * side_gradient;
		slope += (bow_wave_strength / hull_size)
			* (-4.0 * (1.28 * crest_body * crest_lift * retained - 0.1792 * shoulder) * (arch * arch_slope + width * width_slope)
			- 1.84 * collapse * spill * spill_slope + (wash - 0.84 * top) * collapse_slope);
	}
	vec3 interactions = stern_wave(sea_position) + wildlife_wave(sea_position);
	if (distance_sq < 2200.0) {
		interactions += coastal_wave(sea_position - coast_centers[nearest], nearest);
	}
	slope += interactions.yz;
	VERTEX.y += displacement + interactions.x;
	water_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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

float impact_rings(vec2 p, float distance, float intensity) {
	if (intensity < 0.24 || distance > 27.0) {
		return 0.0;
	}
	vec2 grid = p * 1.73;
	vec2 cell = floor(grid);
	float phase = fract(clock * 1.42 + fract(dot(cell,vec2(0.55457,0.78231))));
	vec2 drift = vec2(fract(dot(cell,vec2(0.6241,0.337))),fract(dot(cell,vec2(0.327,0.942))));
	vec2 offset = fract(grid) - (0.28 + drift * 0.44);
	float ring = 1.0 - smoothstep(0.010,0.040,abs(length(offset)-phase*0.23));
	return ring * smoothstep(0.0,0.10,phase) * (1.0-smoothstep(0.33,0.95,phase))
	       * (1.0-smoothstep(11.0,27.0,distance)) * smoothstep(0.24,0.93,intensity);
}

void fragment() {
	vec3 from_hull = (water_world - hull_origin) / hull_size;
	if (dot(from_hull.xz, from_hull.xz) < 6.3) {
		float longitudinal = dot(from_hull, hull_forward);
		float across = dot(from_hull, hull_side);
		float local_height = dot(from_hull, cross(hull_side, hull_forward));
		// Only cut inside the hull. Keep the surface intact below the bilge.
		float interior = 0.60 * smoothstep(-1.85, -1.50, longitudinal)
			* (1.0 - smoothstep(0.87, 1.91, longitudinal))
			* smoothstep(-0.15, 0.04, local_height);
		if (local_height > -0.15 && abs(across) < interior) {
			discard;
		}
	}
	vec2 p = sea_position;
	float depth = length(VERTEX);
	float close_water = 1.0 - smoothstep(30.0,125.0,depth);
	float micro_visibility = 1.0 - smoothstep(21.0,79.0,depth);
	vec2 dx = dFdx(p);
	vec2 dy = dFdy(p);
	vec2 surface_slope = slope;
	float grain = 0.5;
	if (micro_visibility > 0.0) {
		vec3 small_waves = textureGrad(water_grain,p*0.073+vec2(clock*0.017,-clock*0.012),dx*0.073,dy*0.073).rgb;
		surface_slope += (small_waves.rg-0.5) * micro_visibility * mix(0.18,0.37,weather);
		grain = small_waves.b;
		if (high_detail) {
			vec3 cross_current = textureGrad(water_grain,p.yx*0.139+vec2(-clock*0.021,clock*0.022),dx.yx*0.139,dy.yx*0.139).rgb;
			surface_slope += (cross_current.gr-0.5) * micro_visibility * 0.14;
			grain = mix(grain,cross_current.b,0.36);
		}
	}
	float foam = wake_at(p);
	float hull_shadow = 0.0;
	vec2 from_boat = p - boat_position;
	if (dot(from_boat, from_boat) < 11.0) {
		float along = dot(from_boat, heading);
		float across = dot(from_boat, vec2(-heading.y, heading.x));
		float hull_distance = length(vec2(along * 0.63, across));
		hull_shadow = 1.0-smoothstep(0.59,1.52,hull_distance);
		foam += (1.0 - smoothstep(0.05, 0.39, abs(hull_distance - 1.04)))
		      * max(0.3 * speed_foam, smoothstep(0.0, 0.48, swell) * 0.45)
		      * smoothstep(-1.2, 0.65, along);
	}
	float radius = length((p - shore) / (vec2(13.0, 7.6) * island_size));
	if (radius < 1.64) {
		float band = smoothstep(0.7, 0.98, radius) * (1.0 - smoothstep(1.14, 1.64, radius));
		float beach_phase = radius * 24.0 + clock * 2.6 + p.x * 0.13 + grain*2.3;
		float breakers = smoothstep(0.08,0.89,sin(beach_phase));
		breakers += 0.19*smoothstep(0.65,0.96,sin(beach_phase*0.48-1.8));
		foam += band * breakers * 0.86;
	}
	float whitecap = smoothstep(0.71 - weather * 0.17, 0.92, crest) * exposure;
	foam += whitecap * (0.29 + 0.38 * weather + 0.39 * title_sea);
	if (foam > 0.02) {
		float breakup = textureLod(foam_noise, p * 0.41 + vec2(clock * 0.052, -clock * 0.031), 0.0).r;
		foam *= mix(0.19, 1.0, smoothstep(0.31, 0.67, breakup));
	}
	float warm = sunset * (1.0 - weather * 0.88) * (1.0 - title_sea);
	vec3 shallows = mix(vec3(0.031, 0.452, 0.389), vec3(0.034, 0.32, 0.29), warm);
	vec3 deep = mix(vec3(0.021, 0.185, 0.28), vec3(0.022, 0.15, 0.19), warm);
	float shelf = 1.0 - smoothstep(0.04, 0.55, exposure);
	vec3 base = mix(deep, shallows, shelf);
	base = mix(base, vec3(0.014, 0.052, 0.082), darkness * 0.93);
	base = mix(base, vec3(0.025, 0.048, 0.078), weather * 0.74);
	if (shelf > 0.12) {
		float current = sin(p.x * 1.15 + p.y * 0.69 + clock * 0.39 + crest);
		float ribbons = sin(p.x * -0.56 + p.y * 1.37 - clock * 0.42 + current);
		float shoal = smoothstep(0.78, 1.13, ribbons + current * 0.37);
		float near_rock = smoothstep(0.80,1.08,radius)*(1.0-smoothstep(1.12,2.1,radius));
		float ground_tone = mix(0.40,1.0,smoothstep(0.19,0.77,grain));
		vec3 bottom = mix(vec3(0.09,0.24,0.19),vec3(0.28,0.37,0.23),ground_tone);
		base = mix(base,bottom,near_rock*shelf*0.40*(1.0-darkness)*(1.0-weather*0.89));
		base += vec3(0.046,0.115,0.091) * shoal * shelf * close_water * (1.0-darkness)*(1.0-weather);
	}
	vec3 n = normalize(vec3(-surface_slope.x * 1.15, 1.0, -surface_slope.y * 1.20));
	vec3 eye = normalize(CAMERA_POSITION_WORLD - water_world);
	float edge = 1.0 - clamp(dot(n, eye), 0.0, 1.0);
	float edge_sq = edge * edge;
	float reflectance = 0.02 + 0.98 * edge_sq * edge_sq * edge;
	float face = smoothstep(-0.22, 0.24, dot(slope, vec2(0.8, 0.6)));
	vec3 light_side = mix(vec3(0.05, 0.08, 0.081), vec3(0.034, 0.055, 0.06), weather);
	base += (face - 0.34) * light_side * close_water * (1.0 - darkness * 0.64);

	vec3 outgoing = reflect(-eye, n);
	float altitude = max(outgoing.y, 0.0);
	float horizon = 1.0 - smoothstep(0.004, 0.37, altitude);
	float sunward = smoothstep(0.05, 0.92, max(0.0, dot(outgoing, sun_direction)));
	vec3 sky_haze = coastal_horizon(darkness, warm, sunward);
	vec3 sky_blue = coastal_zenith(darkness, warm);
	vec3 reflected = mix(sky_blue, sky_haze, horizon);
	float advance = max(front_progress, weather * 0.94);
	vec2 bearing = outgoing.xz / max(length(outgoing.xz), 0.001);
	float front_edge = mix(0.96, -0.58, advance);
	float front = smoothstep(front_edge - 0.21, front_edge + 0.20, dot(bearing, storm_direction))
		* smoothstep(0.015, 0.35, advance);
	float storm_cover = max(weather * 0.92, front * horizon * 0.69);
	reflected = mix(reflected, mix(vec3(0.045, 0.077, 0.124), vec3(0.132, 0.181, 0.236), horizon), storm_cover);
	if (high_detail && close_water > 0.10) {
		vec2 cloud_uv = lower_cloud_uv(outgoing, cloud_drift, storm_direction, advance);
		float cloud = textureLod(foam_noise, cloud_uv, 0.0).r;
		float cover = smoothstep(0.45 - storm_cover * 0.16, 0.68 - storm_cover * 0.11, cloud);
		cover *= smoothstep(0.006, 0.17, altitude) * close_water;
		vec3 cloud_color = mix(vec3(0.47, 0.56, 0.67), vec3(0.08, 0.11, 0.16), max(darkness, storm_cover));
		cloud_color = mix(cloud_color, mix(vec3(0.38, 0.22, 0.37), vec3(0.83, 0.43, 0.29), sunward), warm);
		reflected = mix(reflected, cloud_color, cover * 0.82);
	}
	float alignment = max(0.0, dot(outgoing, sun_direction));
	float sun = smoothstep(-0.025, 0.12, sun_direction.y) * (1.0 - storm_cover);
	float glow = pow(alignment, 8.0) * sun;
	// Broaden the glint at distance so small ripples don't produce flickering points.
	float glint = pow(alignment, mix(23.0, 52.0, close_water)) * sun;
	float moon = pow(max(0.0, dot(outgoing, -sun_direction)), 31.0) * darkness * (1.0 - storm_cover);
	reflected = mix(reflected, reflected * vec3(0.58, 0.82, 1.20), title_sea);
	reflected += vec3(0.21, 0.27, 0.39) * lightning * 0.42;
	base = mix(base, reflected, 0.12 + reflectance * 0.65);
	base = mix(base, base * vec3(0.78, 1.14, 1.43), title_sea);
	base += vec3(0.035, 0.068, 0.13) * face * title_sea * close_water;
	base += glow * vec3(0.13, 0.114, 0.061)
		+ glint * mix(vec3(0.38, 0.44, 0.35), vec3(1.0, 0.49, 0.16), warm) * (0.63 + 0.60 * warm);
	float sunset_path = pow(alignment, 13.0) * warm * sun;
	base += vec3(0.52, 0.22, 0.045) * sunset_path * (0.50 + 0.50 * face);
	base += moon * vec3(0.105, 0.18, 0.26);
	base *= 1.0 - hull_shadow*0.29;
	if (beacon_strength > 0.001) {
		vec2 offset = p - beacon_mirror.xy;
		float along = dot(offset,beacon_mirror.zw);
		float across = dot(offset,vec2(-beacon_mirror.w,beacon_mirror.z));
		float length_mask = 1.0 - smoothstep(4.5,13.5,abs(along));
		float width_mask = 1.0 - smoothstep(0.28,1.10+abs(along)*0.055,abs(across+surface_slope.x*1.8));
		float fragments = 0.20 + 0.80*smoothstep(0.38,0.70,grain);
		base += vec3(0.86,0.41,0.14) * beacon_strength * length_mask * width_mask * fragments * 0.56;
	}
	float drops = impact_rings(p,depth,weather);
	base += drops * vec3(0.125,0.17,0.20);
	float fish = silhouettes(p);
	if (fish > 0.0) {
		vec3 under_water = mix(base * vec3(0.29, 0.52, 0.62), vec3(0.055, 0.20, 0.22), face * 0.36);
		base = mix(base, under_water, fish * (1.0 - reflectance * 0.64) * 0.80);
	}
	vec3 spray = mix(vec3(0.78, 0.89, 0.83), vec3(0.29, 0.45, 0.54), darkness);
	spray = mix(spray, vec3(0.58, 0.69, 0.72), weather * (1.0 - darkness) * 0.45);
	spray = mix(spray, vec3(0.57,0.73,0.91), title_sea * 0.83);
	float froth = clamp(foam,0.0,0.84)*close_water;
	vec3 bubbles = mix(spray*vec3(0.62,0.76,0.83),spray,smoothstep(0.16,0.56,foam+grain*0.14));
	vec3 water_color = mix(base, bubbles, froth);
	float sea_fog = smoothstep(9.0, 76.0, depth) * night_mist * 0.69;
	ALBEDO = mix(water_color, vec3(0.11, 0.17, 0.22), sea_fog);
}
