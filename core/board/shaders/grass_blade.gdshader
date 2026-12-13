shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform vec3 root_color : source_color = vec3(0.07, 0.18, 0.045);
uniform vec3 mid_color : source_color = vec3(0.17, 0.36, 0.08);
uniform vec3 tip_color : source_color = vec3(0.29, 0.5, 0.13);
uniform vec3 dry_color : source_color = vec3(0.36, 0.38, 0.11);
uniform float wind_strength : hint_range(0.0, 1.0) = 0.18;
uniform float wind_speed : hint_range(0.0, 6.0) = 1.6;
uniform float gust_strength : hint_range(0.0, 1.0) = 0.22;

varying float v_height;
varying float v_tint;
varying float v_phase;

void vertex() {
	v_height = clamp(UV.y, 0.0, 1.0);

	vec3 origin = MODEL_MATRIX[3].xyz;
	v_phase = origin.x * 1.37 + origin.z * 1.91 + INSTANCE_CUSTOM.x * 6.2831853;
	v_tint = INSTANCE_CUSTOM.x;

	float wave = sin(TIME * wind_speed + v_phase);
	float gust = sin(TIME * wind_speed * 0.37 + origin.x * 0.45 + origin.z * 0.31);
	float bend = (wave * 0.65 + gust * gust_strength) * wind_strength * v_height * v_height;

	vec3 wind_world = vec3(0.82, 0.0, 0.57) * bend;
	vec3 wind_local = vec3(
		dot(wind_world, normalize(MODEL_MATRIX[0].xyz)),
		0.0,
		dot(wind_world, normalize(MODEL_MATRIX[2].xyz))
	);
	VERTEX += wind_local;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float tip = smoothstep(0.0, 1.0, v_height);
	vec3 blade = mix(root_color, mid_color, smoothstep(0.0, 0.45, tip));
	blade = mix(blade, tip_color, smoothstep(0.55, 1.0, tip));
	blade = mix(blade, blade * dry_color * 2.2, v_tint * 0.16);

	float edge_light = 0.88 + 0.12 * v_height;
	ALBEDO = blade * edge_light;
	ROUGHNESS = 0.92;
	BACKLIGHT = blade * 0.18;
}
