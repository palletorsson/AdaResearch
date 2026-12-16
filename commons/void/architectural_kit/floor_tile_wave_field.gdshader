shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Frameless 3D Undulating Pattern-Inside-Pattern Wave Interference Floor Shader (F066)
// Eliminates all bolted-on resonator pillars and square frames:
//   - Subdivided 42x18m shaft-cut deck physically undulates in 3D along psi(x, z, t) with analytic
//     surface normals for real rolling specular wave highlights, smoothly damped to 0.000m around
//     both Calm Concrete Sanctuary Plinths and Shaft A & B rims.
//   - Renders an unbroken, frameless interlocking Sergels-chevron pattern-inside-pattern across
//     each mode's exact natural conformal wave geometry:
//       0 = DOUBLE_SLIT_SHAFTS  : Confocal elliptic-hyperbolic interference fringes from Shafts A & B
//       1 = TRAVELING_ESCALATOR : Seamless 360-deg steerable traveling chevron swells into Wave Escalator
//       2 = STANDING_HARMONIC   : Quantized structural standing-wave lattice with quiet nodal lines
//       3 = CHLADNI_PLATES      : Luminous Chladni acoustic nodal filaments on interlocking stone mosaic

uniform int wave_mode = 0;            // 0=DOUBLE_SLIT, 1=TRAVELING, 2=STANDING, 3=CHLADNI
uniform float wave_time = 0.0;        // Driven by GDScript (inherits F048 force strength speed!)
uniform float wave_freq = 0.58;       // Spatial/temporal wavenumber
uniform float wave_amp = 0.28;        // Amplitude (controls 3D undulation height & energy)
uniform float wave_angle_rad = 0.0;   // 360-deg steerable wave heading for TRAVELING / CHLADNI
uniform float wave_phase_offset = 0.0;// 0.0 or PI (phase invert)
uniform float surf_active = 1.0;      // 1.0 live wave surf, 0.0 paused/quiet stone
uniform float tile_size = 2.0;        // Base pattern wavelength (1.0m / 2.0m / 4.0m)
uniform float nested_mix = 0.65;      // Pattern-inside-pattern depth (0.0 .. 1.0)
uniform float glow_gain = 1.0;        // Luminous intensity (0.0 matte stone .. 1.6 vivid)
uniform float pulse_boost = 0.0;      // Transient surge when switching mode/frequency

// Calm plinth exclusion rects (center_x, center_z, half_x, half_z) where 3D vertex undulation damps to 0!
uniform vec4 plinth_a = vec4(-9.5, 6.2, 2.35, 1.95);
uniform vec4 plinth_b = vec4(-18.2, -1.0, 2.15, 2.35);

// Inherited F042-F048 architectural terrazzo/stone palette uniforms
uniform vec3 col_grout    : source_color = vec3(0.09, 0.095, 0.11);
uniform vec3 col_base     : source_color = vec3(0.14, 0.15, 0.175);
uniform vec3 col_wing_a   : source_color = vec3(0.18, 0.34, 0.48);
uniform vec3 col_wing_b   : source_color = vec3(0.56, 0.24, 0.28);
uniform vec3 col_pointer  : source_color = vec3(0.90, 0.88, 0.84);
uniform vec3 col_chevron2 : source_color = vec3(0.62, 0.60, 0.57);
uniform vec3 col_crest    : source_color = vec3(0.96, 0.24, 0.56); // Ada-pink positive crest
uniform vec3 col_trough   : source_color = vec3(0.24, 0.88, 0.96); // Electric-cyan negative trough
uniform vec3 col_chladni  : source_color = vec3(1.00, 0.92, 0.66); // Warm golden nodal sand filament

varying vec2 v_floor_xz;
varying float v_damp_mask;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Smoothly damps 3D vertical displacement to 0.000m at shaft rims, outer edges, and BOTH calm plinths!
float compute_damp_mask(vec2 p) {
	// Outer slab rim (+-21, +-9)
	float edge_x = smoothstep(0.0, 0.65, 21.0 - abs(p.x));
	float edge_z = smoothstep(0.0, 0.65,  9.0 - abs(p.y));

	// Shaft A (-10, 0) & Shaft B (+10, 0) openings (6x6m -> half 3.0)
	vec2 da = abs(p - vec2(-10.0, 0.0)) - vec2(3.0, 3.0);
	float dist_sa = length(max(da, vec2(0.0))) + min(max(da.x, da.y), 0.0);
	float mask_sa = smoothstep(0.05, 0.75, dist_sa);

	vec2 db = abs(p - vec2(10.0, 0.0)) - vec2(3.0, 3.0);
	float dist_sb = length(max(db, vec2(0.0))) + min(max(db.x, db.y), 0.0);
	float mask_sb = smoothstep(0.05, 0.75, dist_sb);

	// Calm Sanctuary Plinth A (Spawn-side) & Plinth B (West Master Pier)
	vec2 pa = abs(p - plinth_a.xy) - plinth_a.zw;
	float dist_pa = length(max(pa, vec2(0.0))) + min(max(pa.x, pa.y), 0.0);
	float mask_pa = smoothstep(0.0, 0.85, dist_pa);

	vec2 pb = abs(p - plinth_b.xy) - plinth_b.zw;
	float dist_pb = length(max(pb, vec2(0.0))) + min(max(pb.x, pb.y), 0.0);
	float mask_pb = smoothstep(0.0, 0.85, dist_pb);

	return edge_x * edge_z * mask_sa * mask_sb * mask_pa * mask_pb;
}

// Exact wavefunction psi(x, z, t) in [-1, +1] matching GDScript sample_wave()!
float eval_wave_psi(vec2 p) {
	float k = wave_freq * 1.35;
	float w = wave_freq * 3.8;
	if (wave_mode == 0) {
		// DOUBLE_SLIT_SHAFTS: coherent superposition emitted from Shaft A (-10,0) & Shaft B (+10,0)
		float ra = length(p - vec2(-10.0, 0.0));
		float rb = length(p - vec2( 10.0, 0.0));
		return 0.5 * (sin(k * ra - w * wave_time) + sin(k * rb - w * wave_time + wave_phase_offset));
	}
	if (wave_mode == 1) {
		// TRAVELING_ESCALATOR: steerable plane wave streaming along wave_angle_rad
		vec2 dir = vec2(cos(wave_angle_rad), sin(wave_angle_rad));
		float proj = dot(p, dir);
		return sin(k * 0.88 * proj - w * wave_time + wave_phase_offset);
	}
	if (wave_mode == 2) {
		// STANDING_HARMONIC: structural bay standing eigenmode
		return sin(p.x * 3.14159265 / 6.0) * cos(p.y * 3.14159265 / 6.0) * cos(w * wave_time + wave_phase_offset);
	}
	// CHLADNI_PLATES: 2D Chladni nodal plate resonance cos(n*u)cos(m*v) - cos(m*u)cos(n*v)
	float u = p.x / 21.0 * 3.14159265;
	float v = p.y /  9.0 * 3.14159265;
	float pat = cos(3.0 * u) * cos(2.0 * v) - cos(2.0 * u) * cos(3.0 * v);
	return clamp(pat * 0.72 * cos(w * 0.75 * wave_time + wave_phase_offset), -1.0, 1.0);
}

// Time-independent spatial envelope (highlights exact nodal curves in DOUBLE_SLIT, STANDING, & CHLADNI!)
float eval_nodal_envelope(vec2 p) {
	float k = wave_freq * 1.35;
	if (wave_mode == 0) {
		// Exact interference envelope |cos(0.5*(k*(rA - rB) - phase))| -> 0 on dark destructive hyperbolas!
		float ra = length(p - vec2(-10.0, 0.0));
		float rb = length(p - vec2( 10.0, 0.0));
		return abs(cos(0.5 * (k * (ra - rb) - wave_phase_offset)));
	}
	if (wave_mode == 2) {
		return abs(sin(p.x * 3.14159265 / 6.0) * cos(p.y * 3.14159265 / 6.0));
	}
	if (wave_mode == 3) {
		float u = p.x / 21.0 * 3.14159265;
		float v = p.y /  9.0 * 3.14159265;
		return clamp(abs(cos(3.0 * u) * cos(2.0 * v) - cos(2.0 * u) * cos(3.0 * v)) * 0.72, 0.0, 1.0);
	}
	return 1.0;
}

void vertex() {
	vec2 p = VERTEX.xz;
	v_floor_xz = p;
	float damp = compute_damp_mask(p);
	v_damp_mask = damp;

	// Non-negative wave elevation [0, +amp_h] above the y=0.000 structural concrete slab so
	// wave troughs rest cleanly on the slab without ever dipping underneath the raw concrete!
	float amp_h = wave_amp * 0.42 * mix(0.22, 1.0, surf_active);
	float h0 = (0.5 + 0.5 * eval_wave_psi(p)) * amp_h * damp;
	VERTEX.y += h0;

	// Analytic central-difference normal for crisp rolling Vulkan specular highlights across the wave surface
	float eps = 0.22;
	float hx = (0.5 + 0.5 * eval_wave_psi(p + vec2(eps, 0.0))) * amp_h * compute_damp_mask(p + vec2(eps, 0.0));
	float hz = (0.5 + 0.5 * eval_wave_psi(p + vec2(0.0, eps))) * amp_h * compute_damp_mask(p + vec2(0.0, eps));
	vec3 tx = vec3(eps, hx - h0, 0.0);
	vec3 tz = vec3(0.0, hz - h0, eps);
	NORMAL = normalize(cross(tz, tx));
}

// Compute seamless conformal wave coordinates (Phi = wave propagation axis, Psi = transverse wave lane)
vec2 compute_wave_pattern_coords(vec2 p) {
	float period = max(1.0, tile_size * 1.15);
	if (wave_mode == 0) {
		// DOUBLE_SLIT_SHAFTS: Exact confocal elliptic-hyperbolic coordinates of Shaft A (-10,0) & Shaft B (+10,0)!
		//   xi  = (rA + rB) * 0.5 -> confocal ellipses radiating outward from the twin shafts
		//   eta = (rA - rB) * 0.5 -> confocal hyperbolas aligned directly with the interference fringes!
		float ra = length(p - vec2(-10.0, 0.0));
		float rb = length(p - vec2( 10.0, 0.0));
		float xi  = (ra + rb) * 0.5 / period;
		float eta = (ra - rb) * 0.5 / period;
		return vec2(xi, eta);
	}
	if (wave_mode == 1) {
		// TRAVELING_ESCALATOR: unbroken 360-deg steerable chevron swells rolling toward the Wave Escalator
		vec2 fwd = vec2(cos(wave_angle_rad), sin(wave_angle_rad));
		vec2 right = vec2(-fwd.y, fwd.x);
		return vec2(dot(p, fwd) / period, dot(p, right) / period);
	}
	if (wave_mode == 2) {
		// STANDING_HARMONIC: diagonal Sergels lattice locked cleanly to the 6m structural standing eigenmodes
		float u = (p.x + p.y) / (period * 1.4142);
		float v = (p.x - p.y) / (period * 1.4142);
		return vec2(u, v);
	}
	// CHLADNI_PLATES: seamless rotated Sergels harmonic diamond lattice
	vec2 fwd = vec2(cos(wave_angle_rad), sin(wave_angle_rad));
	vec2 right = vec2(-fwd.y, fwd.x);
	return vec2(dot(p, fwd) / (period * 0.92), dot(p, right) / (period * 0.92));
}

void fragment() {
	vec2 uv_w = compute_wave_pattern_coords(v_floor_xz);
	float phi = uv_w.x;
	float psi_lane = uv_w.y;

	// --- CONTINUOUS FRAMELESS INTERLOCKING SERGELS-CHEVRON PATTERN-IN-PATTERN ---
	float lane_id = floor(psi_lane);
	float lane_f  = fract(psi_lane);
	float zig     = abs(lane_f * 2.0 - 1.0);
	float side    = step(0.5, lane_f);

	float macro_coord = phi + zig * 0.58;
	float band_id     = floor(macro_coord);
	float band_f      = fract(macro_coord);

	// Self-similar nested 2x sub-chevron pattern INSIDE every macro chevron triangle!
	float sub_zig   = abs(fract(psi_lane * 2.0) * 2.0 - 1.0);
	float sub_coord = (phi * 2.0) + sub_zig * 0.58;
	float sub_f     = fract(sub_coord);
	float sub_band  = mod(floor(sub_coord), 2.0);
	float sub_side  = step(0.5, fract(psi_lane * 2.0));

	// Delicate anti-aliased architectural stone joints (zero chunky square box frames!)
	float fw_m = max(fwidth(macro_coord), 0.004);
	float fw_s = max(fwidth(sub_coord), 0.006);
	float fw_p = max(fwidth(psi_lane), 0.004);
	float macro_joint = 1.0 - smoothstep(0.012, 0.012 + fw_m * 1.4, min(band_f, 1.0 - band_f));
	float spine_joint = 1.0 - smoothstep(0.008, 0.008 + fw_p * 1.2, min(min(lane_f, 1.0 - lane_f), abs(lane_f - 0.5)));
	float sub_joint   = (1.0 - smoothstep(0.014, 0.014 + fw_s * 1.3, min(sub_f, 1.0 - sub_f))) * (1.0 - macro_joint);

	float macro_phase = mod(band_id, 2.0);
	float lane_parity = mod(lane_id, 2.0);

	vec3 pale_facet   = mix(col_pointer, col_chevron2, side * 0.42);
	vec3 chroma_facet = mix(col_wing_a, col_wing_b, abs(side - lane_parity));
	vec3 base_stone   = mix(pale_facet, chroma_facet, macro_phase);

	vec3 nested_pale   = mix(col_chevron2, col_base * 1.55, sub_side * 0.55);
	vec3 nested_chroma = mix(col_base, mix(col_wing_b, col_wing_a, lane_parity) * 0.72, sub_side);
	float inner_window = smoothstep(0.14, 0.20, band_f) * smoothstep(0.86, 0.80, band_f);
	vec3 stone = mix(base_stone, mix(nested_pale, nested_chroma, macro_phase), inner_window * sub_band * clamp(nested_mix, 0.0, 1.0));

	float micro_grain = (hash21(floor(v_floor_xz * 28.0)) - 0.5) * 0.026;
	float slab_var = (hash21(vec2(band_id, lane_id)) - 0.5) * 0.032;
	stone += vec3(micro_grain + slab_var);

	float all_joints = clamp(macro_joint * 0.85 + spine_joint * 0.55 + sub_joint * 0.42, 0.0, 1.0);
	stone = mix(stone, col_grout, all_joints);

	// --- LIVE WAVE INTERFERENCE ILLUMINATION WOVEN DIRECTLY INTO THE PATTERN ---
	float psi_val = eval_wave_psi(v_floor_xz);
	float env_val = eval_nodal_envelope(v_floor_xz);
	float pos_crest = clamp(psi_val, 0.0, 1.0);
	float neg_trough = clamp(-psi_val, 0.0, 1.0);
	vec3 phase_col = mix(col_trough, col_crest, smoothstep(-0.15, 0.15, psi_val));

	float leading_chevron = smoothstep(0.82, 0.98, band_f) * smoothstep(1.0, 0.97, band_f);
	float nested_tip      = smoothstep(0.82, 0.97, sub_f) * inner_window * 0.55;
	float power = mix(0.28, 1.0, surf_active) * (0.65 + wave_amp * 1.8) * (1.0 + pulse_boost * 0.75);

	vec3 emit = vec3(0.0);
	if (wave_mode == 3) {
		// CHLADNI_PLATES: bright golden acoustic nodal filaments crystallize along |env| == 0,
		// while antinode lobes pulse softly in Ada-pink / cyan inside the stone mosaic!
		float chladni_line = exp(-env_val * env_val * 68.0);
		float lobe_glow = (leading_chevron * 0.65 + nested_tip * 0.45 + 0.16) * (pos_crest + neg_trough);
		emit = col_chladni * chladni_line * (1.35 + pulse_boost * 0.6) + phase_col * lobe_glow * power * 0.85;
		stone = mix(stone, col_chladni * 0.92, chladni_line * 0.55);
	} else if (wave_mode == 0) {
		// DOUBLE_SLIT_SHAFTS: dark silent destructive hyperbolas (env ~ 0) vs glowing constructive crests!
		float fringe_dark = mix(0.42, 1.0, smoothstep(0.08, 0.55, env_val));
		stone *= fringe_dark;
		float wave_band = smoothstep(0.28, 0.92, abs(psi_val));
		float crest_ribbon = (leading_chevron * 0.95 + nested_tip * 0.55 + wave_band * 0.28) * abs(psi_val);
		emit = phase_col * crest_ribbon * power * 1.15;
		// Subtle warm-white interference highlight on constructive peaks
		emit += vec3(0.95, 0.92, 0.98) * smoothstep(0.80, 0.99, abs(psi_val)) * leading_chevron * 0.55 * power;
	} else {
		// TRAVELING_ESCALATOR & STANDING_HARMONIC: glowing chevron wavefronts rolling across the floor!
		float nodal_quiet = (wave_mode == 2) ? mix(0.45, 1.0, smoothstep(0.06, 0.45, env_val)) : 1.0;
		stone *= nodal_quiet;
		float crest_ribbon = (leading_chevron * 1.05 + nested_tip * 0.58 + 0.18 * abs(psi_val)) * (0.25 + 0.95 * abs(psi_val));
		emit = phase_col * crest_ribbon * power * 1.05;
	}

	// Gently quiet emission right inside the calm plinth footprints
	emit *= mix(0.25, 1.0, v_damp_mask);

	ALBEDO = clamp(stone + emit * 0.18 * clamp(glow_gain, 0.0, 1.5), vec3(0.02), vec3(0.98));
	EMISSION = emit * 1.15 * max(0.0, glow_gain);
	ROUGHNESS = mix(0.42, 0.86, all_joints);
	METALLIC = 0.05;
}
