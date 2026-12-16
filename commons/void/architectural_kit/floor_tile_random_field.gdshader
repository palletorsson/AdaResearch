shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Frameless Stochastic Pattern-Inside-Pattern Floor Shader (F080 Random_Remove — Stage 9/9)
// Preserves continuous unbroken architectural tessellations across the 42x18m deck—ZERO
// rectangular box frames breaking up the pattern!
//   0 = TRUCHET_10PRINT      : Multi-scale continuous 10-PRINT Truchet meandering labyrinths
//                              with a 2x nested micro-Truchet pattern woven inside every band
//   1 = VORONOI_SHARDS       : Seeded polygonal Voronoi stone mosaic with nested concentric
//                              self-similar inner shards & gentle stepped 3D terrace relief
//   2 = PERCOLATION_EROSION  : Unbroken Sergels-chevron carpet modulated by seeded percolation
//                              clusters (echoing F080's Random_Remove phase transition!)
//   3 = STOCHASTIC_CONFORMAL : Seeded divergence-free curl-noise warping of the continuous
//                              Sergels-chevron pattern-inside-pattern into organic streamlines

uniform int random_mode = 0;         // 0=TRUCHET, 1=VORONOI, 2=PERCOLATION, 3=CURL_WARP
uniform float arch_seed = 42.0;      // Synchronized live with arch_random_labyrinth_f080!
uniform float entropy_level = 1.0;   // 0.0=LOW/ORDERED, 1.0=MEDIUM, 2.0=HIGH/TURBULENT
uniform float drift_active = 1.0;    // 1.0 live stochastic current, 0.0 paused/quiet stone
uniform float tile_size = 2.0;       // Base architectural wavelength (1.0m / 2.0m / 4.0m)
uniform float nested_mix = 0.65;     // Pattern-inside-pattern depth (0.0 .. 1.0)
uniform float glow_gain = 1.0;       // Luminous intensity (0.0 matte stone .. 1.6 vivid)
uniform float pulse_boost = 0.0;     // Transient glow surge on seed roll / mode switch

// Calm plinth exclusion rects (center_x, center_z, half_x, half_z) where 3D relief damps to 0!
uniform vec4 plinth_a = vec4(-8.5, 6.2, 2.35, 1.95);
uniform vec4 plinth_b = vec4(-18.2, -1.0, 2.15, 2.35);
// Keep paired-tile-floors study [0, -5.5] flat so we never clip its existing wear floor study
uniform vec4 study_clear = vec4(0.0, -5.5, 3.6, 2.6);

// Inherited F042-F066 architectural terrazzo/stone palette uniforms
uniform vec3 col_grout    : source_color = vec3(0.09, 0.095, 0.11);
uniform vec3 col_base     : source_color = vec3(0.14, 0.15, 0.175);
uniform vec3 col_wing_a   : source_color = vec3(0.18, 0.34, 0.48);
uniform vec3 col_wing_b   : source_color = vec3(0.56, 0.24, 0.28);
uniform vec3 col_pointer  : source_color = vec3(0.90, 0.88, 0.84);
uniform vec3 col_chevron2 : source_color = vec3(0.62, 0.60, 0.57);
uniform vec3 col_glow_a   : source_color = vec3(0.96, 0.24, 0.56); // Ada pink
uniform vec3 col_glow_b   : source_color = vec3(0.24, 0.88, 0.96); // Electric cyan
uniform vec3 col_glow_c   : source_color = vec3(1.00, 0.78, 0.28); // Stochastic amber

varying vec2 v_floor_xz;
varying float v_damp_mask;

float hash21(vec2 p) {
	vec2 q = p + vec2(arch_seed * 0.173, arch_seed * 0.317);
	q = fract(q * vec2(123.34, 456.21));
	q += dot(q, q + 45.32);
	return fract(q.x * q.y);
}

vec2 hash22(vec2 p) {
	float h1 = hash21(p);
	float h2 = hash21(p + vec2(37.1, 17.9));
	return vec2(h1, h2);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 4; i++) {
		s += a * value_noise(p);
		p = rot * p * 2.02 + vec2(7.3, 3.1);
		a *= 0.5;
	}
	return s;
}

// Smoothly damps 3D elevation to 0.000m at shaft rims, outer beams, BOTH calm plinths, & paired-tile-floors!
float compute_damp_mask(vec2 p) {
	float edge_x = smoothstep(0.0, 0.65, 21.0 - abs(p.x));
	float edge_z = smoothstep(0.0, 0.65,  9.0 - abs(p.y));

	vec2 da = abs(p - vec2(-10.0, 0.0)) - vec2(3.0, 3.0);
	float mask_sa = smoothstep(0.05, 0.75, length(max(da, vec2(0.0))) + min(max(da.x, da.y), 0.0));

	vec2 db = abs(p - vec2(10.0, 0.0)) - vec2(3.0, 3.0);
	float mask_sb = smoothstep(0.05, 0.75, length(max(db, vec2(0.0))) + min(max(db.x, db.y), 0.0));

	vec2 pa = abs(p - plinth_a.xy) - plinth_a.zw;
	float mask_pa = smoothstep(0.0, 0.80, length(max(pa, vec2(0.0))) + min(max(pa.x, pa.y), 0.0));

	vec2 pb = abs(p - plinth_b.xy) - plinth_b.zw;
	float mask_pb = smoothstep(0.0, 0.80, length(max(pb, vec2(0.0))) + min(max(pb.x, pb.y), 0.0));

	vec2 sc = abs(p - study_clear.xy) - study_clear.zw;
	float mask_sc = smoothstep(0.0, 0.60, length(max(sc, vec2(0.0))) + min(max(sc.x, sc.y), 0.0));

	return edge_x * edge_z * mask_sa * mask_sb * mask_pa * mask_pb * mask_sc;
}

float eval_relief(vec2 p) {
	float n = fbm(p * 0.24 + vec2(arch_seed * 0.11, -arch_seed * 0.07));
	float breathe = 0.72 + 0.28 * sin(TIME * 1.4 + n * 6.28318);
	return clamp(n * breathe, 0.0, 1.0);
}

void vertex() {
	vec2 p = VERTEX.xz;
	v_floor_xz = p;
	float damp = compute_damp_mask(p);
	v_damp_mask = damp;

	// Strictly non-negative subtle sculptural relief [0, +0.075m] above y=0 structural slab
	float h_scale = 0.068 * clamp(0.35 + entropy_level * 0.45, 0.2, 1.15) * damp;
	float h0 = eval_relief(p) * h_scale;
	VERTEX.y += h0;

	float eps = 0.25;
	float hx = eval_relief(p + vec2(eps, 0.0)) * 0.068 * clamp(0.35 + entropy_level * 0.45, 0.2, 1.15) * compute_damp_mask(p + vec2(eps, 0.0));
	float hz = eval_relief(p + vec2(0.0, eps)) * 0.068 * clamp(0.35 + entropy_level * 0.45, 0.2, 1.15) * compute_damp_mask(p + vec2(0.0, eps));
	NORMAL = normalize(cross(vec3(0.0, hz - h0, eps), vec3(eps, hx - h0, 0.0)));
}

// Continuous Truchet quarter-arc distance (connects seamlessly across every edge -> ZERO square frames!)
vec3 eval_truchet(vec2 p, float scale) {
	vec2 q = p / scale;
	vec2 id = floor(q);
	vec2 f  = fract(q) - 0.5;
	float flip = step(0.5, hash21(id));
	if (flip > 0.5) {
		f.x = -f.x;
	}
	float s = (f.x + f.y > 0.0) ? 1.0 : -1.0;
	vec2 c = f - vec2(0.5) * s;
	float d = abs(length(c) - 0.5);
	float angle = atan(c.y, c.x);
	float parity = mod(id.x + id.y, 2.0);
	// Continuous signed region inside/outside the interlocking Truchet ribbons (checker-flipped for global continuity!)
	float side = (length(c) < 0.5) ? 1.0 : 0.0;
	if (flip > 0.5) side = 1.0 - side;
	if (parity > 0.5) side = 1.0 - side;
	return vec3(d, angle, side);
}

// Continuous Voronoi distance to cell center & exact distance to nearest polygon border (zero square frames!)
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
	float cid = hash21(n + mg);
	return vec4(sqrt(md), edge_d, cid, mod(n.x + mg.x + n.y + mg.y, 2.0));
}

void fragment() {
	float S = max(1.0, tile_size * 1.1);
	float active = clamp(entropy_level, 0.0, 2.0) * drift_active;
	float micro = (hash21(floor(v_floor_xz * 28.0)) - 0.5) * 0.026;
	vec3 stone = col_base;
	vec3 emit = vec3(0.0);
	float joint_mask = 0.0;

	if (random_mode == 0) {
		// === MODE 0: TRUCHET_10PRINT — Continuous Seamless Multi-Scale Labyrinth (Pattern inside Pattern!) ===
		vec3 macro_t = eval_truchet(v_floor_xz, S * 1.15);
		vec3 micro_t = eval_truchet(v_floor_xz, S * 0.575);

		float ribbon_w = 0.18;
		float fw_m = max(fwidth(macro_t.x), 0.005);
		float fw_s = max(fwidth(micro_t.x), 0.006);

		float macro_band  = 1.0 - smoothstep(ribbon_w - fw_m, ribbon_w + fw_m, macro_t.x);
		float macro_edge  = smoothstep(ribbon_w + 0.035, ribbon_w, macro_t.x) * (1.0 - smoothstep(ribbon_w, ribbon_w - 0.025, macro_t.x));
		float micro_band  = 1.0 - smoothstep(0.14 - fw_s, 0.14 + fw_s, micro_t.x);
		float micro_edge  = smoothstep(0.17, 0.14, micro_t.x) * (1.0 - smoothstep(0.14, 0.11, micro_t.x));

		// Unbroken two-color interlocking labyrinth domains (ZERO square cell borders!)
		vec3 dom_col = mix(col_wing_a, col_wing_b, macro_t.z);
		vec3 sub_dom = mix(col_base, col_chevron2 * 0.72, micro_t.z);
		stone = mix(dom_col, sub_dom, micro_band * 0.48);
		stone = mix(stone, mix(col_pointer, col_chevron2, micro_band * 0.45), macro_band);

		joint_mask = clamp(macro_edge * 0.85 + micro_edge * 0.45, 0.0, 1.0);
		stone = mix(stone, col_grout, joint_mask);

		// Traveling Markov luminous pulse gliding along the continuous connected Truchet rivers!
		float pulse = smoothstep(0.55, 0.98, 0.5 + 0.5 * sin(macro_t.y * 4.0 - TIME * (1.4 + entropy_level * 1.1) + macro_t.z * 3.14));
		float center_line = exp(-macro_t.x * macro_t.x * 220.0);
		float micro_line  = exp(-micro_t.x * micro_t.x * 260.0) * (1.0 - macro_band);
		vec3 gc = mix(col_glow_a, col_glow_b, macro_t.z);
		emit = gc * (center_line * (0.65 + 1.15 * pulse) + micro_line * 0.38) * (0.45 + 0.55 * active) * (1.0 + pulse_boost * 0.7);
	} else if (random_mode == 1) {
		// === MODE 1: VORONOI_SHARDS — Polygonal Architectural Stone Mosaic + Nested Self-Similar Shards ===
		vec4 vm = eval_voronoi(v_floor_xz, S * 1.35);
		vec4 vs = eval_voronoi(v_floor_xz + vec2(3.7, -2.1), S * 0.675);

		float fw_e = max(fwidth(vm.y), 0.005);
		float outer_joint = 1.0 - smoothstep(0.014, 0.014 + fw_e * 1.6, vm.y);
		// Concentric nested inner shard polygon strictly INSIDE each Voronoi cell (pattern inside pattern!)
		float inner_ring  = 1.0 - smoothstep(0.012, 0.012 + fw_e * 1.5, abs(vm.y - 0.22));
		float inner_core  = smoothstep(0.20, 0.23, vm.y);

		// Map cell hash cleanly across the inherited architectural palette
		vec3 shard_col = col_pointer;
		if (vm.z < 0.30) shard_col = col_wing_a;
		else if (vm.z < 0.58) shard_col = col_wing_b;
		else if (vm.z < 0.80) shard_col = col_chevron2;

		vec3 core_col = mix(col_base * 1.35, mix(col_pointer, col_wing_a, vs.z), step(0.5, vs.w));
		stone = mix(shard_col, core_col, inner_core * 0.62);
		joint_mask = clamp(outer_joint * 0.90 + inner_ring * 0.55, 0.0, 1.0);
		stone = mix(stone, col_grout, joint_mask);

		// Traveling luminous filament pulsing along stochastic Voronoi boundaries & inner shard rings!
		float wave = smoothstep(0.45, 0.98, 0.5 + 0.5 * sin(vm.z * 18.0 + dot(v_floor_xz, vec2(0.18, 0.14)) - TIME * (1.5 + entropy_level)));
		vec3 gc = mix(col_glow_b, col_glow_c, smoothstep(0.3, 0.7, vm.z));
		if (vm.z > 0.72) gc = col_glow_a;
		float border_glow = exp(-vm.y * vm.y * 520.0) * (0.45 + 0.95 * wave) + inner_ring * 0.35 * wave;
		emit = gc * border_glow * (0.45 + 0.55 * active) * (1.0 + pulse_boost * 0.75);
	} else if (random_mode == 2) {
		// === MODE 2: PERCOLATION_EROSION — Unbroken Sergels-Chevron + Random_Remove Percolation Clusters ===
		float phi = v_floor_xz.x / (S * 1.05);
		float psi = v_floor_xz.y / (S * 1.05);
		float lane_id = floor(psi);
		float lane_f  = fract(psi);
		float zig     = abs(lane_f * 2.0 - 1.0);
		float side    = step(0.5, lane_f);
		float macro_c = phi + zig * 0.58;
		float band_id = floor(macro_c);
		float band_f  = fract(macro_c);

		float sub_zig = abs(fract(psi * 2.0) * 2.0 - 1.0);
		float sub_c   = phi * 2.0 + sub_zig * 0.58;
		float sub_band = mod(floor(sub_c), 2.0);
		float sub_f   = fract(sub_c);

		float fw_m = max(fwidth(macro_c), 0.004);
		float mj = 1.0 - smoothstep(0.012, 0.012 + fw_m * 1.4, min(band_f, 1.0 - band_f));
		float sj = 1.0 - smoothstep(0.014, 0.014 + fw_m * 2.0, min(sub_f, 1.0 - sub_f));

		float mp = mod(band_id, 2.0);
		float lp = mod(lane_id, 2.0);
		vec3 active_stone = mix(mix(col_pointer, col_chevron2, side * 0.4), mix(col_wing_a, col_wing_b, abs(side - lp)), mp);
		active_stone = mix(active_stone, col_base * 1.35, sub_band * 0.30);

		// Percolation field (smooth multi-scale stochastic cluster probability matching F080 Random_Remove!)
		float perc = fbm(v_floor_xz * (0.20 + entropy_level * 0.08) + vec2(arch_seed * 0.37, -arch_seed * 0.29));
		float thresh = 0.44 + 0.07 * sin(TIME * 0.65);
		float kept = smoothstep(thresh - 0.04, thresh + 0.04, perc);
		float crit_edge = exp(-pow((perc - thresh) * 16.0, 2.0)); // Glowing critical percolation frontier!

		// Removed/eroded percolation voids stay recessed dark charcoal ghosting the nested sub-pattern
		vec3 eroded_stone = col_base * (0.58 + 0.25 * sub_band);
		stone = mix(eroded_stone, active_stone, kept);
		joint_mask = clamp(mj * 0.8 + sj * 0.4, 0.0, 1.0);
		stone = mix(stone, col_grout, joint_mask);

		float leading = smoothstep(0.84, 0.98, band_f) * kept;
		vec3 gc = mix(col_glow_a, col_glow_c, crit_edge);
		emit = (col_glow_c * crit_edge * 1.45 + mix(col_glow_a, col_glow_b, lp) * leading * 0.65) * (0.45 + 0.55 * active) * (1.0 + pulse_boost * 0.75);
	} else {
		// === MODE 3: STOCHASTIC_CONFORMAL — Curl-Noise Warped Unbroken Pattern-Inside-Pattern ===
		float warp_amt = 1.65 * clamp(0.45 + entropy_level * 0.55, 0.25, 1.6);
		float n1 = fbm(v_floor_xz * 0.16 + vec2(arch_seed * 0.21, 1.3));
		float n2 = fbm(v_floor_xz * 0.16 + vec2(-2.7, arch_seed * 0.31) + vec2(n1 * 1.4));
		vec2 warped = v_floor_xz + vec2(n1 - 0.5, n2 - 0.5) * (warp_amt * 3.2);

		float phi = warped.x / (S * 1.12);
		float psi = warped.y / (S * 1.12);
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

		float fw_m = max(fwidth(macro_c), 0.005);
		float mj = 1.0 - smoothstep(0.012, 0.012 + fw_m * 1.4, min(band_f, 1.0 - band_f));
		float sj = 1.0 - smoothstep(0.014, 0.014 + fw_m * 2.0, min(sub_f, 1.0 - sub_f));

		float mp = mod(band_id, 2.0);
		float lp = mod(lane_id, 2.0);
		vec3 p_stone = mix(mix(col_pointer, col_chevron2, side * 0.42), mix(col_wing_a, col_wing_b, abs(side - lp)), mp);
		float win = smoothstep(0.14, 0.20, band_f) * smoothstep(0.86, 0.80, band_f);
		stone = mix(p_stone, col_base * 1.45, win * sub_band * 0.58);
		joint_mask = clamp(mj * 0.85 + sj * 0.45, 0.0, 1.0);
		stone = mix(stone, col_grout, joint_mask);

		float flow = smoothstep(0.55, 0.98, fract(macro_c * 0.5 - TIME * (0.65 + entropy_level * 0.65)));
		float lead = smoothstep(0.84, 0.98, band_f);
		vec3 gc = mix(col_glow_a, col_glow_b, mod(lane_id + band_id, 2.0));
		emit = gc * (lead * (0.65 + 0.95 * flow) + smoothstep(0.84, 0.98, sub_f) * win * 0.35) * (0.45 + 0.55 * active) * (1.0 + pulse_boost * 0.75);
	}

	stone += vec3(micro);
	emit *= mix(0.25, 1.0, v_damp_mask) * max(0.0, glow_gain);

	ALBEDO = clamp(stone + emit * 0.16, vec3(0.02), vec3(0.98));
	EMISSION = emit * 1.15;
	ROUGHNESS = mix(0.46, 0.88, joint_mask);
	METALLIC = 0.05;
}
