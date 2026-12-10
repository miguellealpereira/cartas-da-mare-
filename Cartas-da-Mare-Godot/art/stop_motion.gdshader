shader_type canvas_item;

uniform sampler2D paper : source_color, filter_linear, repeat_enable;

void fragment() {
	vec2 frame = UV * 2.0 - 1.0;
	float fiber = texture(paper, UV * vec2(2.0, 1.0)).r;
	float edge = smoothstep(0.43, 1.22, length(frame * vec2(0.78, 0.95)));
	float ink = smoothstep(0.0, 0.34, fiber) * 0.065;
	vec3 tint = mix(vec3(0.61, 0.40, 0.20), vec3(0.09, 0.065, 0.047), edge);
	COLOR = vec4(tint, ink + edge * 0.27);
}
