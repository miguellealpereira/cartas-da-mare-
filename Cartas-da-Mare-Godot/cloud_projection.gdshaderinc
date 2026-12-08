// Use the same lower cloud projection for the sky and its reflection.
vec2 lower_cloud_uv(vec3 ray, vec2 drift, vec2 storm, float advance) {
	return ray.xz * (0.118 / (0.19 + max(ray.y, 0.0)))
		+ vec2(0.41, 0.67) + drift + storm * advance * 0.105;
}

// Match the painted horizon in the sky and the water at every angle.
vec3 coastal_horizon(float night, float warm, float sunward) {
	vec3 clear_air = mix(vec3(0.60, 0.75, 0.82), vec3(0.096, 0.15, 0.233), night);
	vec3 late_air = mix(vec3(0.80, 0.35, 0.32), vec3(1.0, 0.62, 0.28), sunward);
	return mix(clear_air, late_air, warm * 0.93);
}

vec3 coastal_zenith(float night, float warm) {
	vec3 clear_air = mix(vec3(0.082, 0.30, 0.60), vec3(0.014, 0.029, 0.071), night);
	return mix(clear_air, vec3(0.21, 0.18, 0.32), warm * 0.78);
}
