shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 grass_dark : source_color = vec3(0.045, 0.15, 0.035);
uniform vec3 grass_mid : source_color = vec3(0.10, 0.31, 0.07);
uniform vec3 grass_light : source_color = vec3(0.22, 0.48, 0.11);
uniform vec3 soil_dark : source_color = vec3(0.075, 0.04, 0.02);
uniform vec3 soil_light : source_color = vec3(0.16, 0.09, 0.04);
uniform float grass_scale : hint_range(1.0, 60.0) = 11.0;
uniform float blade_density : hint_range(0.0, 1.0) = 0.78;
uniform float wind_strength : hint_range(0.0, 0.5) = 0.08;
uniform float wind_speed : hint_range(0.0, 4.0) = 0.7;

varying vec3 v_world_pos;
varying float v_is_top;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);

	float a = hash12(i);
	float b = hash12(i + vec2(1.0, 0.0));
	float c = hash12(i + vec2(0.0, 1.0));
	float d = hash12(i + vec2(1.0, 1.0));

	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.5;

	for (int i = 0; i < 3; i++) {
		value += value_noise(p) * amplitude;
		p = p * 2.03 + vec2(13.7, 7.1);
		amplitude *= 0.5;
	}

	return value;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_is_top = step(0.6, NORMAL.y);
}

void fragment() {
	if (v_is_top > 0.5) {
		vec2 p = v_world_pos.xz;

		float macro = fbm(p * 2.4 + vec2(0.3, 0.7));
		vec3 grass = mix(grass_dark, grass_mid, macro);
		grass = mix(grass, grass_light, smoothstep(0.68, 0.95, macro) * 0.35);

		float grain = hash12(floor(p * 70.0));
		grass *= 0.92 + grain * 0.16;

		vec2 wind = vec2(
			sin(p.y * 3.2 + TIME * wind_speed) + 0.4 * sin(p.y * 7.0 - TIME * wind_speed * 1.7),
			cos(p.x * 2.7 + TIME * wind_speed * 0.8) + 0.3 * cos(p.x * 6.0 + TIME * wind_speed)
		) * wind_strength;

		vec2 bp = (p + wind) * grass_scale;
		vec2 cell = floor(bp);
		vec2 local = fract(bp) - 0.5;

		float h = hash12(cell);
		float angle = h * 6.2831853;
		float ca = cos(angle);
		float sa = sin(angle);
		vec2 q = vec2(ca * local.x - sa * local.y, sa * local.x + ca * local.y);

		float half_width = 0.17 * (0.9 - q.y);
		float blade = 1.0 - smoothstep(half_width, half_width + 0.035, abs(q.x));
		blade *= smoothstep(-0.48, -0.25, q.y) * (1.0 - smoothstep(0.26, 0.48, q.y));
		blade *= step(1.0 - blade_density, h);

		float blade_light = 0.55 + 0.45 * smoothstep(-0.4, 0.4, q.y);
		vec3 blade_color = mix(grass_light, grass_mid, h * 0.4);
		grass = mix(grass, blade_color * blade_light, blade * 0.48);
		grass *= 1.0 - blade * 0.14;

		float gust = 0.5 + 0.5 * sin(p.x * 2.2 - p.y * 1.8 + TIME * 1.1);
		grass *= 0.94 + gust * 0.12;

		ALBEDO = grass;
		ROUGHNESS = 0.94;
		SPECULAR = 0.12;
	} else {
		float side_noise = value_noise(vec2(v_world_pos.x * 12.0 + v_world_pos.z * 12.0, v_world_pos.y * 50.0));
		vec3 soil = mix(soil_dark, soil_light, side_noise);
		soil *= 0.82;

		ALBEDO = soil;
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	}
}
