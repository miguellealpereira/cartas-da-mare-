shader_type sky;

#include "res://cloud_projection.gdshaderinc"

uniform float night;
uniform float night_mist;
uniform float lightning;
uniform float title_sky;
uniform float sunset;
uniform float weather;
uniform vec2 cloud_drift;
uniform float front_progress;
uniform vec2 storm_direction = vec2(0.6,-0.8);
uniform vec3 sun_direction = vec3(0.55,0.42,-0.74);
uniform sampler2D cloud_noise : repeat_enable, filter_linear;

float scatter(vec2 point) {
	return fract(sin(dot(point,vec2(127.1,311.7))) * 43758.5453);
}

void sky() {
	vec3 ray = EYEDIR;
	float altitude = max(ray.y,0.0);
	float horizon_fade = 1.0-smoothstep(0.004,0.37,altitude);
	float sun_angle = max(0.0,dot(ray,sun_direction));
	float glow = pow(sun_angle,8.0)*(1.0-night*0.76);
	float warm = sunset * (1.0 - weather * 0.88) * (1.0 - title_sky);
	float sunward = smoothstep(0.05, 0.92, sun_angle);
	vec3 haze = coastal_horizon(night, warm, sunward);
	vec3 zenith = coastal_zenith(night, warm);
	vec3 sky_color = mix(zenith,haze,horizon_fade);

	// The cloud bank expands from its bearing before rain arrives over the boat.
	vec2 horizontal = ray.xz / max(length(ray.xz),0.001);
	float towards_front = dot(horizontal,storm_direction);
	float advance = max(front_progress,weather*0.94);
	float front_edge = mix(0.96,-0.58,advance);
	float sector = smoothstep(front_edge-0.21,front_edge+0.20,towards_front);
	float ceiling = (1.0-smoothstep(mix(0.06,0.62,advance),mix(0.25,0.83,advance),altitude));
	float front = sector * ceiling * smoothstep(0.015,0.35,advance);
	float shadow = max(front*0.69,weather*0.92);
	sky_color = mix(sky_color, mix(vec3(0.045,0.077,0.124),vec3(0.132,0.181,0.236),horizon_fade), shadow);

	// Perspective on two different cloud layers makes the lower clouds move faster.
	vec2 high_plane = ray.xz / (0.59 + altitude);
	vec2 high_uv = high_plane*0.195 + vec2(0.19,0.32) + cloud_drift*0.39;
	vec2 low_uv = lower_cloud_uv(ray, cloud_drift, storm_direction, advance);
	float upper = texture(cloud_noise,high_uv).r;
	float lower = texture(cloud_noise,low_uv).r;
	float detail = texture(cloud_noise,low_uv*2.73 + vec2(0.25,0.18) + cloud_drift*0.77).r;
	float lit_sample = texture(cloud_noise,low_uv+sun_direction.xz*0.021).r;
	float shape = lower*0.82+detail*0.18;
	float mantle = smoothstep(0.45-shadow*0.16,0.68-shadow*0.11,shape);
	mantle *= smoothstep(0.006,0.17,altitude);
	float edge_light = clamp((lower-lit_sample)*7.0+glow*0.32,0.0,1.0);
	vec3 upper_color = mix(vec3(0.70,0.82,0.94),vec3(0.115,0.16,0.26),night);
	vec3 cloud_base = mix(vec3(0.44,0.52,0.63),vec3(0.039,0.064,0.105),shadow);
	upper_color = mix(upper_color, vec3(0.83, 0.46, 0.41), warm * 0.78);
	cloud_base = mix(cloud_base, mix(vec3(0.36, 0.23, 0.40), vec3(0.84, 0.42, 0.35), sunward * 0.52), warm * (1.0 - shadow));
	vec3 cloud_rim = mix(vec3(0.78,0.88,0.97),vec3(1.0, 0.70, 0.41),warm);
	vec3 cloud_color = mix(cloud_base,cloud_rim,edge_light*(1.0-shadow*0.72));
	cloud_color = mix(cloud_color,vec3(0.064,0.088,0.14),night*(1.0-shadow*0.64)*0.74*(1.0-warm*0.9));
	sky_color = mix(sky_color,upper_color,smoothstep(0.47,0.73,upper)*smoothstep(0.055,0.39,altitude)*(1.0-shadow*0.66)*0.40);
	sky_color = mix(sky_color,cloud_color,mantle*(0.75+shadow*0.21));
	float rain_curtain = front*(1.0-smoothstep(0.01,0.23,altitude))*smoothstep(0.34,0.72,lower*0.76+detail*0.24);
	sky_color = mix(sky_color,vec3(0.10,0.15,0.21),rain_curtain*0.66);

	float clear_sky = (1.0-mantle*0.92)*(1.0-shadow);
	float disk = smoothstep(mix(0.99944, 0.9988, warm), mix(0.99971, 0.9991, warm), sun_angle) * smoothstep(-0.024,0.045,sun_direction.y);
	sky_color += (vec3(0.99,0.55,0.26)*glow*(0.06+sunset*0.24)+vec3(1.0,0.86,0.59)*disk*(0.66 + warm * 0.62))*clear_sky;
	vec2 stars = SKY_COORDS*vec2(390.0,180.0);
	float star = step(0.991,scatter(floor(stars)))*(1.0-smoothstep(0.035,0.32,length(fract(stars)-0.5)));
	float moon = smoothstep(0.99968,0.99986,dot(ray,-sun_direction));
	sky_color += vec3(0.49,0.57,0.69)*(star*0.72*smoothstep(0.06,0.30,altitude)+moon*0.56)*night*clear_sky;
	vec3 title_blue = mix(vec3(0.016,0.039,0.094),vec3(0.142,0.242,0.417),horizon_fade);
	title_blue += vec3(0.08,0.14,0.27)*smoothstep(0.37,0.72,upper)*smoothstep(0.025,0.23,altitude);
	title_blue *= 1.0-mantle*0.78;
	float fog_bank = (1.0 - smoothstep(0.0, 0.25, altitude)) * night_mist;
	sky_color = mix(sky_color, vec3(0.19, 0.25, 0.31), fog_bank * 0.95);
	COLOR = mix(sky_color,title_blue,title_sky*0.70) + vec3(0.21, 0.27, 0.39) * lightning;
}
