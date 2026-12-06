shader_type spatial;
render_mode cull_disabled;

uniform sampler2D plumage : source_color, filter_linear_mipmap;
uniform float wingbeat = 0.0;

void vertex() {
	float span = smoothstep(0.18, 0.95, abs(VERTEX.x));
	VERTEX.y -= span * wingbeat * 0.24;
	VERTEX.z += span * wingbeat * 0.55;
}

void fragment() {
	vec3 color = texture(plumage, UV).rgb;
	ALBEDO = color;
	ROUGHNESS = 0.85;
	EMISSION = color * vec3(0.52, 0.21, 0.055) * 0.54;
}
