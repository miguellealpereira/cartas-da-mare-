shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform float intensity = 1.0;

void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	float ray = 1.0 - smoothstep(0.07, 0.96, across);
	float spread = (1.0 - smoothstep(0.03, 0.99, UV.y));
	float core = ray * ray;
	vec3 warm = vec3(1.0, 0.72, 0.44);
	vec3 distant = vec3(0.40, 0.67, 0.94);
	ALBEDO = mix(warm, distant, smoothstep(0.00, 0.33, UV.y));
	ALPHA = (0.16 * ray + 0.12 * core) * spread * intensity;
}
