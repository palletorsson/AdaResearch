shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

// Translucent luminous frosted pink-to-cyan isosurface foam (Half-Life 2: Episode 3 inspired).
uniform vec4 core_color : source_color = vec4(0.98, 0.34, 0.72, 1.0);
uniform vec4 rim_color : source_color = vec4(0.32, 0.96, 0.92, 1.0);
uniform float emission_strength : hint_range(0.0, 2.5) = 0.72;
uniform float frost_roughness : hint_range(0.05, 0.8) = 0.22;
uniform float shimmer_speed : hint_range(0.0, 4.0) = 1.1;

varying vec3 v_world_pos;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float vnoise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i + vec3(0, 0, 0));
	float n100 = hash31(i + vec3(1, 0, 0));
	float n010 = hash31(i + vec3(0, 1, 0));
	float n110 = hash31(i + vec3(1, 1, 0));
	float n001 = hash31(i + vec3(0, 0, 1));
	float n101 = hash31(i + vec3(1, 0, 1));
	float n011 = hash31(i + vec3(0, 1, 1));
	float n111 = hash31(i + vec3(1, 1, 1));
	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	float nxy0 = mix(nx00, nx10, f.y);
	float nxy1 = mix(nx01, nx11, f.y);
	return mix(nxy0, nxy1, f.z);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.85);
	float cell = vnoise(v_world_pos * 2.1 + vec3(0.0, TIME * shimmer_speed * 0.14, 0.0));
	float vein = smoothstep(0.56, 0.90, vnoise(v_world_pos * 4.4 - vec3(TIME * shimmer_speed * 0.18, 0.0, 0.0)));
	vec3 tinted = mix(core_color.rgb, rim_color.rgb, clamp(fresnel * 0.92 + cell * 0.24, 0.0, 1.0));
	ALBEDO = tinted;
	ROUGHNESS = mix(frost_roughness, frost_roughness + 0.14, cell);
	METALLIC = 0.04;
	SPECULAR = 0.72;
	EMISSION = mix(core_color.rgb * 0.38, rim_color.rgb * 1.12, clamp(fresnel * 0.85 + vein * 0.28, 0.0, 1.0)) * emission_strength;
	ALPHA = clamp(0.86 + fresnel * 0.12, 0.80, 0.98);
}
