shader_type spatial;

uniform sampler2D skin_color : source_color, filter_linear_mipmap;

void fragment() {
	vec3 skin = texture(skin_color, UV).rgb;
	float pearl = smoothstep(0.26, 0.80, dot(skin, vec3(0.299, 0.587, 0.114)));
	ALBEDO = skin * vec3(0.58, 0.79, 0.91) + vec3(0.043, 0.11, 0.15);
	ROUGHNESS = mix(0.65, 0.39, pearl);
	EMISSION = vec3(0.13, 0.44, 0.55) * (0.10 + pearl * 0.32);
}
