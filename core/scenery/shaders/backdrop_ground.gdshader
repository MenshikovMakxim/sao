shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform vec3 field_dark : source_color = vec3(0.055, 0.16, 0.045);
uniform vec3 field_mid : source_color = vec3(0.11, 0.28, 0.075);
uniform vec3 field_light : source_color = vec3(0.21, 0.42, 0.12);
uniform vec3 field_far : source_color = vec3(0.32, 0.38, 0.2);
uniform float patch_scale : hint_range(0.01, 0.3) = 0.045;
uniform float row_scale : hint_range(1.0, 30.0) = 10.0;

varying vec3 v_world_pos;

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
	for (int i = 0; i < 4; i++) {
		value += value_noise(p) * amplitude;
		p = p * 2.03 + vec2(11.7, 5.3);
		amplitude *= 0.5;
	}
	return value;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = v_world_pos.xz;
	float patches = fbm(p * patch_scale + vec2(3.4, 7.8));
	vec3 color = mix(field_dark, field_mid, smoothstep(0.28, 0.72, patches));
	color = mix(color, field_light, smoothstep(0.62, 0.9, patches) * 0.5);

	float rows = sin((p.x * 0.72 + p.y * 0.38) * row_scale + patches * 5.0);
	color = mix(color, color * 1.16, smoothstep(0.58, 0.94, rows) * 0.22);
	color = mix(color, color * 0.84, smoothstep(0.58, 0.94, -rows) * 0.2);

	float grain = value_noise(p * 1.7);
	color *= 0.91 + grain * 0.18;

	float haze = smoothstep(13.0, 58.0, length(p));
	color = mix(color, field_far, haze * 0.72);

	ALBEDO = color;
	ROUGHNESS = 1.0;
}
