// Use the same lower cloud projection for the sky and its reflection.
vec2 lower_cloud_uv(vec3 ray, vec2 drift, vec2 storm, float advance) {
	return ray.xz * (0.118 / (0.19 + max(ray.y, 0.0)))
		+ vec2(0.41, 0.67) + drift + storm * advance * 0.105;
}
