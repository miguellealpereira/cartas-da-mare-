shader_type spatial;
render_mode diffuse_burley;

uniform vec4 finish : source_color;
uniform float grain = 0.0;
uniform float glow = 0.0;
uniform bool use_vertex_tint = false;
varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
}

void fragment() {
	float flecks = fract(sin(dot(floor(local_point * 30.0), vec3(12.9898, 47.23, 78.233))) * 43758.54);
	float seams = smoothstep(0.91, 0.98, fract(local_point.y * 3.8 + flecks * 0.03));
	float pixel_span = length(fwidth(local_point));
	float fleck_gain = 1.0 - smoothstep(0.012, 0.052, pixel_span);
	float seam_gain = 1.0 - smoothstep(0.021, 0.12, pixel_span);
	vec3 tint = use_vertex_tint ? COLOR.rgb : finish.rgb;
	ALBEDO = tint * (1.0 + grain * ((flecks - 0.5) * 0.28 * fleck_gain - seams * 0.2 * seam_gain));
	ROUGHNESS = 0.87;
	EMISSION = finish.rgb * glow;
}
