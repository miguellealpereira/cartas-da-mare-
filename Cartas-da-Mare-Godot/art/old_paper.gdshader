shader_type canvas_item;

uniform sampler2D grain : source_color, filter_linear;
uniform bool chart = false;

float fleck(vec2 p) {
	return fract(sin(dot(p, vec2(41.73, 119.48))) * 43758.5453);
}

float noise_value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(fleck(i), fleck(i + vec2(1.0, 0.0)), f.x),
		mix(fleck(i + vec2(0.0, 1.0)), fleck(i + 1.0), f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float fibers = texture(grain, uv).r;
	float mottling = noise_value(uv * vec2(21.0, 15.0));
	float stains = smoothstep(0.50, 0.73, noise_value(uv * vec2(9.0, 6.0)) * 0.75 + mottling * 0.25);
	float left = uv.x - 0.015 * noise_value(vec2(uv.y * 77.0, 8.3));
	float right = 1.0 - uv.x - 0.024 * noise_value(vec2(uv.y * 52.0, 2.3));
	float top = uv.y - 0.026 * noise_value(vec2(uv.x * 83.0, 5.1));
	float bottom = 1.0 - uv.y - 0.034 * noise_value(vec2(uv.x * 67.0, 19.0));
	float edge = min(min(left, right), min(top, bottom));
	if (chart) {
		edge -= 0.055 * pow(abs(uv.x - 0.5) * abs(uv.y - 0.5) * 4.0, 5.0);
	}
	float wear = 1.0 - smoothstep(0.0, chart ? 0.065 : 0.038, edge);
	float crease = 1.0 - smoothstep(0.0, 0.025, abs(uv.x - (chart ? 0.51 : 0.257)));
	vec3 page = mix(vec3(0.97, 0.86, 0.64), vec3(0.76, 0.54, 0.34), min(0.90,
		stains * (chart ? 0.30 : 0.13) + wear * 0.52 + crease * (chart ? 0.12 : 0.23)));
	float line = 1.0 - smoothstep(0.025, 0.060, abs(fract(uv.y * 24.0) - 0.5));
	float margin = smoothstep(0.30, 0.305, uv.x) * smoothstep(0.067, 0.17, uv.y);
	if (!chart) {
		page = mix(page, vec3(0.48, 0.44, 0.35), line * margin * 0.20);
	}
	page *= 0.89 + fibers * 0.11 + mottling * 0.03;
	COLOR = vec4(page, smoothstep(0.0, 0.003, edge));
}
