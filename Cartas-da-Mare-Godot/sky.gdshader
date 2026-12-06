shader_type sky;

uniform float night = 0.0;
uniform float title_sky;
uniform float sunset = 0.0;
uniform float weather = 0.0;
uniform float wind_shift = 0.0;
uniform vec3 sun_direction = vec3(0.55, 0.42, -0.74);
uniform sampler2D cloud_noise : repeat_enable, filter_linear;

float scatter(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

void sky() {
	vec3 ray = EYEDIR;
	float altitude = max(ray.y, 0.0);
	float horizon_fade = 1.0 - smoothstep(0.01, 0.36, altitude);
	vec3 horizon = mix(vec3(0.55, 0.72, 0.79), vec3(0.13, 0.19, 0.275), night);
	vec3 zenith = mix(vec3(0.10, 0.34, 0.61), vec3(0.021, 0.04, 0.091), night);
	float alignment = max(0.0, dot(ray, sun_direction));
	float glow = pow(alignment, 8.0) * (1.0 - night * 0.75);
	horizon = mix(horizon, vec3(0.75, 0.39, 0.22), sunset * (0.29 + glow * 0.42));
	vec3 sky_color = mix(zenith, horizon, horizon_fade);
	vec2 projection = ray.xz / (0.37 + altitude);
	vec2 upper_uv = projection * 0.20 + vec2(wind_shift * 0.32, 0.19);
	vec2 lower_uv = projection * 0.34 + vec2(0.41 + wind_shift, 0.62 - wind_shift * 0.26);
	float wisps = texture(cloud_noise, upper_uv).r;
	float clouds = texture(cloud_noise, lower_uv).r;
	float lit_edges = texture(cloud_noise, lower_uv + sun_direction.xz * 0.015).r;
	float height_mask = smoothstep(0.014, 0.19, altitude);
	float cover = smoothstep(0.52 - weather * 0.15, 0.73 - weather * 0.11, clouds) * height_mask;
	float rim = max(0.0, clouds - lit_edges) * 3.8;
	vec3 diffuse_cloud = mix(vec3(0.42, 0.49, 0.55), vec3(0.11, 0.16, 0.20), weather);
	vec3 highlight = mix(vec3(0.81, 0.88, 0.95), vec3(0.86, 0.57, 0.41), sunset);
	vec3 cloud_color = mix(diffuse_cloud, highlight, clamp(0.15 + rim + glow * 0.36, 0.0, 1.0));
	cloud_color = mix(cloud_color, vec3(0.09, 0.13, 0.20), night * 0.75);
	sky_color = mix(sky_color, cloud_color,
		clamp(cover * (0.72 + weather * 0.22) + smoothstep(0.55, 0.74, wisps) * height_mask * 0.14, 0.0, 1.0));
	float clear_sky = 1.0 - cover * 0.88;
	float sun_disk = smoothstep(0.99946, 0.99972, alignment) * smoothstep(-0.03, 0.07, sun_direction.y);
	sky_color += (vec3(0.99, 0.53, 0.24) * glow * (0.08 + sunset * 0.21) + vec3(1.0, 0.83, 0.55) * sun_disk * 0.60)
	          * clear_sky * (1.0 - weather * 0.93);
	vec2 stars = SKY_COORDS * vec2(390.0, 180.0);
	float star = step(0.991, scatter(floor(stars))) * (1.0 - smoothstep(0.035, 0.30, length(fract(stars) - 0.5)));
	float moon = smoothstep(0.9997, 0.99986, dot(ray, -sun_direction));
	sky_color += vec3(0.49, 0.56, 0.64) * (star * 0.75 * height_mask + moon * 0.58) * night * clear_sky * (1.0 - weather);
	vec3 ion_blue = mix(vec3(0.03,0.063,0.15), vec3(0.24,0.38,0.61), horizon_fade);
	float cloud_glow = smoothstep(0.38,0.71,clouds) * height_mask;
	float gap = smoothstep(0.30,0.78,wisps) * height_mask;
	ion_blue += vec3(0.08,0.14,0.26) * gap;
	ion_blue *= (1.0-cloud_glow*0.70);
	COLOR = mix(sky_color,ion_blue,title_sky*0.90);
}
