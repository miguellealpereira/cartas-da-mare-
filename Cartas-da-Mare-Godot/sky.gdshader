shader_type sky;

uniform float night = 0.0;
uniform float sunset = 0.0;
uniform float weather = 0.0;

float scatter(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

void sky() {
	float altitude = max(EYEDIR.y, 0.0);
	vec3 horizon = mix(vec3(0.46, 0.58, 0.55), vec3(0.16, 0.23, 0.31), night);
	horizon = mix(horizon, vec3(0.75, 0.43, 0.29), sunset * 0.42);
	vec3 canopy = mix(vec3(0.16, 0.34, 0.40), vec3(0.025, 0.05, 0.11), night);
	vec3 shade = mix(horizon, canopy, pow(smoothstep(0.0, 0.72, altitude), 0.65));
	vec2 stars = SKY_COORDS * vec2(462.0, 223.0);
	float star = step(0.988, scatter(floor(stars))) * (1.0 - smoothstep(0.02, 0.23, length(fract(stars) - 0.5)));
	shade += vec3(0.60, 0.64, 0.56) * star * night * smoothstep(0.05, 0.35, altitude);
	vec3 light_direction = normalize(vec3(-0.57, mix(0.5, 0.04, sunset), -0.80));
	float glint = pow(max(0.0, dot(EYEDIR, light_direction)), 14.0);
	shade += vec3(0.43, 0.24, 0.12) * glint * (0.24 + sunset) * (1.0 - night * 0.8);
	vec3 direction = EYEDIR;
	float strata = sin(direction.x * 9.0 + direction.y * 16.0 + direction.z * 5.0);
	strata += sin(direction.z * 13.0 - direction.x * 4.0 + direction.y * 24.0) * 0.48;
	float cloud = smoothstep(0.17 - weather * 0.58, 0.98, strata);
	cloud *= smoothstep(0.015, 0.22, altitude);
	vec3 cloud_color = mix(horizon * 1.22, vec3(0.107, 0.167, 0.20), weather);
	shade = mix(shade, cloud_color, cloud * (0.18 + weather * 0.56));
	COLOR = mix(shade, vec3(0.126, 0.205, 0.24), weather * 0.16);
}
