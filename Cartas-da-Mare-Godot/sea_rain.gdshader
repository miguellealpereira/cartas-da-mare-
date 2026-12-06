shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled, world_vertex_coords;

uniform vec2 anchor;
uniform vec2 wind = vec2(-0.7,0.45);
uniform float clock;
uniform float strength;
varying float rain_alpha;

void vertex() {
	vec4 drop = INSTANCE_CUSTOM;
	vec2 extent = vec2(82.0);
	vec2 blowing = wind * mix(4.8, 7.3, strength);
	vec2 field = mod(drop.xz * extent + blowing * clock - anchor + extent * 0.5, extent) - extent * 0.5;
	float height = mod(drop.y * 28.0 - clock * mix(13.0, 23.0, drop.w), 28.0);
	vec3 point = vec3(field.x + anchor.x, height, field.y + anchor.y);
	float distance = length(point - CAMERA_POSITION_WORLD);
	float edge = 1.0 - smoothstep(31.0, 40.0, max(abs(field.x), abs(field.y)));
	rain_alpha = strength * edge * smoothstep(5.5, 9.5, distance)
	             * (1.0 - smoothstep(38.0, 58.0, distance))
	             * smoothstep(0.35, 2.0, height) * (1.0 - smoothstep(25.0, 28.0, height));
	vec3 fall = vec3(blowing.x * 0.085,-1.0,blowing.y * 0.085);
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	float length_of_drop = mix(0.45, 1.68, drop.w);
	float width = max(mix(0.025, 0.069, drop.w), distance * 0.0027);
	VERTEX = point + fall * (UV.y - 0.5) * length_of_drop
	               + right * (UV.x - 0.5) * width;
}

void fragment() {
	float taper = smoothstep(0.0,0.11,UV.y) * (1.0-smoothstep(0.73,1.0,UV.y));
	float center = 1.0-smoothstep(0.10,0.50,abs(UV.x-0.5));
	ALBEDO = vec3(0.57,0.73,0.86);
	ALPHA = rain_alpha * taper * center * 0.51;
}
