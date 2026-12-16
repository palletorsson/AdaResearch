shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// Animated Pleated Cloister Velvet Curtain Shader (GPU Vertex Sway + Crushed-Velvet Fresnel Sheen)
// Anchored strictly at UV.y = 0 (header rod) and billowing organically toward UV.y = 1 (floor hem).

uniform vec3 col_velvet : source_color = vec3(0.36, 0.08, 0.09);
uniform vec3 col_sheen  : source_color = vec3(0.95, 0.26, 0.16);
uniform float glow_gain = 1.0;
uniform float sway_amp = 0.045;
uniform float phase_offset = 0.0;

varying vec2 v_uv;
varying float v_pleat;

void vertex() {
	v_uv = UV;
	float hang = smoothstep(0.04, 1.0, UV.y);
	// Vertical accordion pleats across curtain width
	float pleat = sin(UV.x * 25.1327 + phase_offset * 0.5);
	v_pleat = pleat;
	float t = TIME * 1.15 + phase_offset;
	// Gentle non-equilibrium atmospheric draft billowing toward the floor hem
	float wave = sin(t + UV.y * 2.8 + UV.x * 4.5) * 0.65 + cos(t * 0.72 - UV.y * 4.1) * 0.35;
	VERTEX.x += (pleat * 0.038 + wave * sway_amp) * hang;
	VERTEX.z += cos(t * 0.85 + UV.y * 2.2) * (sway_amp * 0.45) * hang;
}

void fragment() {
	float fres = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
	// Subtle vertical velvet grain + woven damask micro-pattern
	float weave = sin(v_uv.x * 160.0) * sin(v_uv.y * 220.0) * 0.04;
	float fold_shade = 0.72 + 0.28 * (0.5 + 0.5 * v_pleat);
	// Subtle vertical hem weight darkening near floor
	float hem_shade = mix(1.0, 0.68, smoothstep(0.84, 1.0, v_uv.y));
	vec3 base_c = col_velvet * fold_shade * hem_shade + vec3(weave * 0.35);
	// Velvet grazing-angle sheen catching the pointed-arch vault glow
	vec3 sheen_c = mix(col_velvet * 1.55, col_sheen, 0.38);
	ALBEDO = mix(base_c, sheen_c, fres * 0.58);
	ROUGHNESS = 0.88 - fres * 0.22;
	METALLIC = 0.02;
	// Subtle warm backlit velvet edge glow modulated by glow_gain (0.0 when matte stone!)
	float glow_mask = smoothstep(0.05, 0.25, glow_gain);
	EMISSION = col_sheen * (fres * 0.22 * clamp(glow_gain, 0.0, 1.8) * glow_mask);
}
