shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 sky_top : source_color = vec3(0.018, 0.045, 0.06);
uniform vec3 sky_mid : source_color = vec3(0.06, 0.16, 0.16);
uniform vec3 sky_horizon : source_color = vec3(0.36, 0.42, 0.2);
uniform vec3 sun_color : source_color = vec3(1.0, 0.68, 0.28);
uniform vec3 field_dark : source_color = vec3(0.025, 0.09, 0.03);
uniform vec3 field_mid : source_color = vec3(0.08, 0.24, 0.055);
uniform vec3 field_light : source_color = vec3(0.2, 0.42, 0.1);
uniform vec3 haze_color : source_color = vec3(0.55, 0.55, 0.34);
uniform float horizon_y : hint_range(0.2, 0.8) = 0.54;
uniform float sun_x : hint_range(0.0, 1.0) = 0.74;
uniform float sun_y : hint_range(0.0, 1.0) = 0.68;
uniform float night_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 night_sky_top : source_color = vec3(0.008, 0.018, 0.07);
uniform vec3 night_sky_mid : source_color = vec3(0.025, 0.06, 0.14);
uniform vec3 night_sky_horizon : source_color = vec3(0.08, 0.14, 0.26);
uniform vec3 night_field_dark : source_color = vec3(0.006, 0.012, 0.03);
uniform vec3 night_field_mid : source_color = vec3(0.012, 0.035, 0.045);
uniform vec3 night_field_light : source_color = vec3(0.04, 0.11, 0.08);
uniform vec3 night_haze : source_color = vec3(0.035, 0.07, 0.12);
uniform vec3 moon_color : source_color = vec3(0.7, 0.82, 1.0);
uniform vec2 moon_pos = vec2(0.18, 0.76);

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

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	float horizon = horizon_y
		+ sin(uv.x * 8.0 + 0.7) * 0.018
		+ sin(uv.x * 21.0 + 2.4) * 0.007;

	vec3 color = mix(sky_mid, sky_top, smoothstep(horizon, 1.0, uv.y));
	float warm_band = smoothstep(horizon - 0.08, horizon + 0.05, uv.y);
	color = mix(color, sky_horizon, warm_band * 0.45);

	vec2 sun_uv = vec2(sun_x, sun_y);
	float sun_distance = length((uv - sun_uv) * vec2(2.0, 1.0));
	color += sun_color * exp(-sun_distance * 7.0) * 0.2;
	color += sun_color * smoothstep(0.036, 0.0, sun_distance) * 0.62;

	float cloud = value_noise(vec2(uv.x * 5.0 + TIME * 0.015, uv.y * 14.0));
	cloud *= smoothstep(horizon + 0.04, horizon + 0.34, uv.y);
	color = mix(color, haze_color, cloud * 0.1);

	float hills = horizon
		+ sin(uv.x * 11.0 + 1.4) * 0.014
		+ sin(uv.x * 29.0 + 0.2) * 0.006;
	float field = smoothstep(hills, hills - 0.006, uv.y);
	float depth = clamp((hills - uv.y) / max(hills, 0.001), 0.0, 1.0);

	vec3 ground = mix(field_mid, field_dark, depth * 0.55);
	float row_phase = (uv.x - 0.5) * mix(52.0, 9.0, depth) + depth * 3.0;
	float rows = sin(row_phase) * 0.5 + 0.5;
	ground = mix(ground, field_light, smoothstep(0.62, 0.92, rows) * 0.22);
	ground = mix(ground, field_dark, smoothstep(0.06, 0.55, depth) * 0.18);

	float crop = value_noise(vec2(uv.x * 140.0, uv.y * 38.0 + TIME * 0.03));
	ground *= 0.9 + crop * 0.2;

	ground = mix(ground, haze_color, smoothstep(0.12, 0.0, uv.y - hills) * 0.22);
	color = mix(color, ground, field);

	float vignette = 1.0 - smoothstep(0.34, 0.82, length((uv - vec2(0.5, 0.52)) * vec2(1.05, 1.25)));
	color *= mix(0.72, 1.0, vignette);

	vec3 night_sky = mix(night_sky_mid, night_sky_top, smoothstep(horizon, 1.0, uv.y));
	night_sky = mix(night_sky, night_sky_horizon, warm_band * 0.55);

	float moon_distance = length((uv - moon_pos) * vec2(2.0, 1.0));
	night_sky += moon_color * exp(-moon_distance * 12.0) * 0.16;
	night_sky += moon_color * smoothstep(0.048, 0.0, moon_distance) * 0.72;

	float star_cell = hash12(floor(uv * vec2(420.0, 240.0)));
	float stars = step(0.9962, star_cell)
		* smoothstep(horizon + 0.015, horizon + 0.2, uv.y);
	float twinkle = 0.7 + 0.3 * sin(TIME * 1.7 + star_cell * 70.0);
	night_sky += vec3(0.78, 0.86, 1.0) * stars * twinkle * 1.6;

	float night_field = smoothstep(hills, hills - 0.006, uv.y);
	vec3 night_ground = mix(night_field_mid, night_field_dark, depth * 0.6);
	night_ground = mix(
		night_ground,
		night_field_light,
		smoothstep(0.62, 0.92, rows) * 0.2
	);
	night_ground = mix(
		night_ground,
		night_haze,
		smoothstep(0.12, 0.0, uv.y - hills) * 0.24
	);
	vec3 night_color = mix(night_sky, night_ground, night_field);
	night_color *= mix(0.55, 1.0, vignette);
	color = mix(color, night_color, night_amount);

	ALBEDO = color;
}
