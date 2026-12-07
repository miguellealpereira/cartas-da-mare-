shader_type canvas_item;

uniform float amount = 0.0;
uniform bool backward = false;

void fragment() {
	vec2 uv = UV;
	if (backward) {
		uv.x = 1.0 - uv.x;
	}
	float spread = sin(amount * 3.14159265);
	float curve = sin(uv.y * 3.14159265) * 0.11 * spread * (1.0 - spread);
	float edge = 1.02 - 1.06 * spread + (uv.y - 0.5) * spread * 0.10 - curve;
	float distance = uv.x - edge;
	float ink = smoothstep(-0.10, -0.005, distance) * spread * 0.43;
	vec3 underside = mix(vec3(0.62, 0.39, 0.21), vec3(0.98, 0.85, 0.64), smoothstep(0.0, 0.15, distance));
	float sheet = smoothstep(0.0, 0.008, distance) * smoothstep(0.0, 0.025, spread);
	float fiber = sin(uv.y * 590.0 + sin(uv.x * 100.0)) * 0.012;
	float fold = exp(-pow((distance - 0.047) * 32.0, 2.0)) * spread * 0.14;
	COLOR = vec4(mix(vec3(0.20, 0.10, 0.05), underside + fiber + fold, sheet), max(ink, sheet));
}
