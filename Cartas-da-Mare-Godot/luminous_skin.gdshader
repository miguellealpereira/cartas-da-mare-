shader_type spatial;
render_mode diffuse_burley;

varying vec3 skin;
uniform float light_pulse = 0.8;
uniform float brightness = 1.0;
uniform bool whale_model = false;

void vertex() {
	skin = whale_model ? vec3(VERTEX.z, VERTEX.y - 2.0, -VERTEX.x) : VERTEX;
}

void fragment() {
	float belly = smoothstep(-0.73,0.83,skin.y);
	float cross_wave = sin(skin.x*2.3+skin.z*3.7)*0.27;
	float fine = sin(skin.x*7.1+skin.z*8.5+cross_wave+sin(skin.y*15.2))*0.5+0.5;
	float broad = sin(skin.x*2.82+skin.z*5.46+sin(skin.x*.65)*1.2)*0.5+0.5;
	float line = smoothstep(0.76,0.91,broad)*smoothstep(0.34,0.79,fine)*smoothstep(0.07,0.84,skin.y);
	float spot = smoothstep(0.63,0.91,fine*broad)*smoothstep(-0.17,0.60,skin.y);
	vec3 dark = mix(vec3(.07,.19,.24),vec3(.12,.29,.34),belly);
	ALBEDO = mix(COLOR.rgb,dark,.52) + vec3(.045,.11,.13)*line;
	ROUGHNESS = .52;
	EMISSION = vec3(.12,.71,.74)*(line*.46+spot*.28)*light_pulse*brightness;
}
