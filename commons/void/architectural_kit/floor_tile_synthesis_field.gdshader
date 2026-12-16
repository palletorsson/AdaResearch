shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Stage 10/10 Master Frameless Pattern Synthesis Floor Shader (F213 Primitives_Prefab_Test)
// Unites every architectural pattern grammar developed across F042-F213 into one easily
// configurable, zero-box-frame continuous tessellation driven by `pattern_presets.json`
// and live Ledger knobs (`tile_size`, `nested_mix`, `glow_gain`, `col_*` palette & accents):
//   0 = UNIFIED_SHTUKA : Holomorphic bipolar streamlines around Shafts A & B + gentle wave crests
//                        + self-similar nested Sergels chevrons (the whole tower in one surface!)
//   1 = SERGELS_FLOW   : Unbroken continuous Sergels-chevron pattern-inside-pattern carpet
//   2 = MORESQUE_STAR  : Continuous 8-point Alhambra / Girih interlocking star-and-cross tessellation
//                        with nested inner star-rosettes inside every octagon (zero box frames!)
//   3 = VORONOI_WAVE   : Polygonal Voronoi stone shards with concentric inner shards + golden
//                        harmonic Chladni interference filaments

uniform int synthesis_mode = 0;       // 0=UNIFIED_SHTUKA, 1=SERGELS_FLOW, 2=MORESQUE_STAR, 3=VORONOI_WAVE
uniform float arch_seed = 42.0;
uniform float pattern_angle_rad = 0.0;
uniform float tile_size = 2.0;        // 1.0m / 2.0m / 4.0m live configurable scale!
uniform float nested_mix = 0.65;      // 0.0 pure macro .. 1.0 deep nested pattern-in-pattern!
uniform float glow_gain = 1.0;        // 0.0 pure matte stone .. 1.6 vivid luminous!
uniform float pulse_boost = 0.0;

// Palette & Accent uniforms populated automatically by Ledger.apply_pattern_config_to_shader()
uniform vec3 col_grout    : source_color = vec3(0.09, 0.095, 0.11);
uniform vec3 col_base     : source_color = vec3(0.14, 0.15, 0.175);
uniform vec3 col_wing_a   : source_color = vec3(0.18, 0.34, 0.48);
uniform vec3 col_wing_b   : source_color = vec3(0.56, 0.24, 0.28);
uniform vec3 col_pointer  : source_color = vec3(0.90, 0.88, 0.84);
uniform vec3 col_chevron2 : source_color = vec3(0.62, 0.60, 0.57);
uniform vec3 col_glow_a   : source_color = vec3(0.96, 0.24, 0.56);
uniform vec3 col_glow_b   : source_color = vec3(0.24, 0.88, 0.96);
uniform vec3 col_glow_c   : source_color = vec3(1.00, 0.78, 0.28);

varying vec2 v_floor_xz;

const float TWO_PI = 6.28318530718;

float hash21(vec2 p) {
	vec2 q = p + vec2(arch_seed * 0.173, arch_seed * 0.317);
	q = fract(q * vec2(123.34, 456.21));
	q += dot(q, q + 45.32);
	return fract(q.x * q.y);
}

vec2 hash22(vec2 p) {
	return vec2(hash21(p), hash21(p + vec2(37.1, 17.9)));
}

vec4 eval_voronoi(vec2 p, float scale) {
	vec2 q = p / scale;
	vec2 n = floor(q);
	vec2 f = fract(q);
	float md = 8.0;
	vec2 mr = vec2(0.0);
	vec2 mg = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = 0.14 + 0.72 * hash22(n + g);
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < md) {
				md = d;
				mr = r;
				mg = g;
			}
		}
	}
	float edge_d = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = mg + vec2(float(i), float(j));
			vec2 o = 0.14 + 0.72 * hash22(n + g);
			vec2 r = g + o - f;
			if (dot(mr - r, mr - r) > 0.0001) {
				edge_d = min(edge_d, dot(0.5 * (mr + r), normalize(r - mr)));
			}
		}
	}
	return vec4(sqrt(md), edge_d, hash21(n + mg), mod(n.x + mg.x + n.y + mg.y, 2.0));
}

void vertex() {
	v_floor_xz = VERTEX.xz;
}

void fragment() {
	float S = max(0.75, tile_size);
	float nmix = clamp(nested_mix, 0.0, 1.0);
	float gg = max(0.0, glow_gain);
	float micro = (hash21(floor(v_floor_xz * 28.0)) - 0.5) * 0.025;

	float ca = cos(pattern_angle_rad);
	float sa = sin(pattern_angle_rad);
	vec2 rot_p = vec2(v_floor_xz.x * ca + v_floor_xz.y * sa, -v_floor_xz.x * sa + v_floor_xz.y * ca);

	vec3 stone = col_base;
	vec3 emit = vec3(0.0);
	float joint_mask = 0.0;

	if (synthesis_mode == 0 || synthesis_mode == 1) {
		// === MODE 0 (UNIFIED_SHTUKA) & MODE 1 (SERGELS_FLOW) ===
		vec2 uv_flow = rot_p / (S * 1.12);
		float wave_mod = 1.0;
		if (synthesis_mode == 0) {
			// Holomorphic bipolar swirl around Shafts A & B + gentle twin-shaft wave interference!
			vec2 da = v_floor_xz - vec2(-10.0, 0.0);
			vec2 db = v_floor_xz - vec2( 10.0, 0.0);
			float ra = max(1.6, length(da));
			float rb = max(1.6, length(db));
			float th = atan(da.y, da.x) - atan(db.y, db.x);
			float lr = log(ra) - log(rb);
			float winding = floor(clamp(24.0 / S, 6.0, 24.0));
			float k = winding / TWO_PI;
			uv_flow = vec2(k * th, k * lr);
			wave_mod = 0.55 + 0.45 * abs(0.5 * (sin(0.85 * ra - TIME * 1.8) + sin(0.85 * rb - TIME * 1.8)));
		}

		float phi = uv_flow.x;
		float psi = uv_flow.y;
		float lane_id = floor(psi);
		float lane_f  = fract(psi);
		float zig     = abs(lane_f * 2.0 - 1.0);
		float side    = step(0.5, lane_f);

		float macro_c = phi + zig * 0.58;
		float band_id = floor(macro_c);
		float band_f  = fract(macro_c);

		float sub_zig  = abs(fract(psi * 2.0) * 2.0 - 1.0);
		float sub_c    = phi * 2.0 + sub_zig * 0.58;
		float sub_f    = fract(sub_c);
		float sub_band = mod(floor(sub_c), 2.0);
		float sub_side = step(0.5, fract(psi * 2.0));

		float fw_m = max(fwidth(macro_c), 0.004);
		float fw_s = max(fwidth(sub_c), 0.006);
		float fw_p = max(fwidth(psi), 0.004);
		float mj = 1.0 - smoothstep(0.012, 0.012 + fw_m * 1.4, min(band_f, 1.0 - band_f));
		float pj = 1.0 - smoothstep(0.008, 0.008 + fw_p * 1.2, min(min(lane_f, 1.0 - lane_f), abs(lane_f - 0.5)));
		float sj = (1.0 - smoothstep(0.014, 0.014 + fw_s * 1.3, min(sub_f, 1.0 - sub_f))) * (1.0 - mj) * nmix;

		float mp = mod(band_id, 2.0);
		float lp = mod(lane_id, 2.0);
		vec3 base_s = mix(mix(col_pointer, col_chevron2, side * 0.42), mix(col_wing_a, col_wing_b, abs(side - lp)), mp);
		vec3 sub_s  = mix(mix(col_chevron2, col_base * 1.55, sub_side * 0.55), mix(col_base, mix(col_wing_b, col_wing_a, lp) * 0.72, sub_side), mp);
		float win = smoothstep(0.14, 0.20, band_f) * smoothstep(0.86, 0.80, band_f);
		stone = mix(base_s, sub_s, win * sub_band * nmix);

		joint_mask = clamp(mj * 0.85 + pj * 0.55 + sj * 0.48, 0.0, 1.0);
		stone = mix(stone, col_grout, joint_mask);

		float travel = smoothstep(0.55, 0.98, fract(macro_c * 0.5 - TIME * 0.75));
		float lead = smoothstep(0.84, 0.98, band_f) * smoothstep(1.0, 0.97, band_f);
		float ntip = smoothstep(0.82, 0.97, sub_f) * win * 0.55 * nmix;
		vec3 gc = mix(col_glow_a, col_glow_b, mod(lane_id + band_id, 2.0));
		emit = gc * (lead * (0.60 + 0.95 * travel) + ntip * (0.28 + 0.65 * travel)) * wave_mod * gg * (1.0 + pulse_boost * 0.7);
	} else if (synthesis_mode == 2) {
		// === MODE 2: MORESQUE_STAR — Continuous Frameless 8-Point Alhambra Girih Star-and-Cross ===
		vec2 q = rot_p / (S * 1.05);
		vec2 id = floor(q);
		vec2 f  = fract(q) * 2.0 - 1.0; // [-1, +1]
		vec2 af = abs(f);

		// Primary 8-point Moorish star (intersection/union of square & 45-deg rotated diamond!)
		float d_sq  = max(af.x, af.y);
		float d_dia = (af.x + af.y) * 0.70710678;
		float d_star = min(d_sq, d_dia);        // 8-pointed star centered at cell origin
		float d_oct  = max(d_sq, d_dia);        // Inscribed octagon

		// Corner interlocking 8-point cross linking seamlessly across cell boundaries (ZERO box frames!)
		vec2 fc = abs(abs(f) - vec2(1.0));
		float d_corner_star = min(max(fc.x, fc.y), (fc.x + fc.y) * 0.70710678);

		float fw = max(fwidth(d_star), 0.005);
		float star_outer  = 1.0 - smoothstep(0.56 - fw, 0.56 + fw, d_star);
		float star_inner  = 1.0 - smoothstep(0.28 - fw, 0.28 + fw, d_star);
		float corner_fill = 1.0 - smoothstep(0.44 - fw, 0.44 + fw, d_corner_star);

		// Nested rosette pattern-inside-the-pattern inside the central star!
		float ang = atan(f.y, f.x);
		float rosette = 0.5 + 0.5 * cos(ang * 8.0);
		float inner_rosette = smoothstep(0.40, 0.55, rosette) * (1.0 - smoothstep(0.48, 0.52, d_oct));

		// Hairline inlaid Moorish tile straps (zero outer square box!)
		float strap_a = 1.0 - smoothstep(0.018, 0.018 + fw * 1.5, abs(d_star - 0.56));
		float strap_b = (1.0 - smoothstep(0.015, 0.015 + fw * 1.5, abs(d_star - 0.28))) * nmix;
		float strap_c = 1.0 - smoothstep(0.018, 0.018 + fw * 1.5, abs(d_corner_star - 0.44));

		float parity = mod(id.x + id.y, 2.0);
		vec3 field_col = mix(col_wing_a, col_wing_b, parity);
		stone = field_col;
		stone = mix(stone, mix(col_chevron2, col_wing_b, 1.0 - parity), corner_fill);
		stone = mix(stone, col_pointer, star_outer);
		stone = mix(stone, mix(col_chevron2, col_wing_a, 0.45), inner_rosette * 0.55 * nmix);
		stone = mix(stone, mix(col_wing_b, col_base, 0.35), star_inner * nmix);

		joint_mask = clamp(strap_a * 0.90 + strap_b * 0.65 + strap_c * 0.85, 0.0, 1.0);
		stone = mix(stone, col_grout, joint_mask);

		float wave = smoothstep(0.42, 0.98, 0.5 + 0.5 * sin(length(v_floor_xz) * 0.45 - TIME * 1.6));
		vec3 gc = mix(col_glow_a, col_glow_c, parity);
		emit = (gc * strap_a * (0.55 + 0.85 * wave) + col_glow_b * strap_c * (0.45 + 0.70 * wave) + col_glow_c * strap_b * 0.55) * gg * (1.0 + pulse_boost * 0.75);
	} else {
		// === MODE 3: VORONOI_WAVE — Polygonal Voronoi Stone Mosaic + Concentric Shards + Chladni Harmonics ===
		vec4 vm = eval_voronoi(rot_p, S * 1.35);
		float fw_e = max(fwidth(vm.y), 0.005);
		float outer_j = 1.0 - smoothstep(0.014, 0.014 + fw_e * 1.6, vm.y);
		float inner_r = (1.0 - smoothstep(0.012, 0.012 + fw_e * 1.5, abs(vm.y - 0.22))) * nmix;
		float inner_c = smoothstep(0.20, 0.23, vm.y) * nmix;

		vec3 sc = col_pointer;
		if (vm.z < 0.32) sc = col_wing_a;
		else if (vm.z < 0.60) sc = col_wing_b;
		else if (vm.z < 0.80) sc = col_chevron2;

		stone = mix(sc, mix(col_base * 1.35, col_chevron2, vm.w), inner_c * 0.60);
		joint_mask = clamp(outer_j * 0.90 + inner_r * 0.55, 0.0, 1.0);
		stone = mix(stone, col_grout, joint_mask);

		// Golden Chladni acoustic nodal contour overlaid cleanly across the polygonal shards
		float u = v_floor_xz.x / 21.0 * 3.14159265;
		float v = v_floor_xz.y /  9.0 * 3.14159265;
		float ch = abs(cos(3.0 * u) * cos(2.0 * v) - cos(2.0 * u) * cos(3.0 * v)) * 0.72;
		float ch_line = exp(-ch * ch * 60.0);
		float border_g = exp(-vm.y * vm.y * 480.0);
		emit = (col_glow_c * ch_line * 1.25 + mix(col_glow_a, col_glow_b, vm.w) * (border_g * 0.85 + inner_r * 0.45)) * gg * (1.0 + pulse_boost * 0.75);
	}

	stone += vec3(micro);
	ALBEDO = clamp(stone + emit * 0.16, vec3(0.02), vec3(0.98));
	EMISSION = emit * 1.15;
	ROUGHNESS = mix(0.46, 0.88, joint_mask);
	METALLIC = 0.05;
}
