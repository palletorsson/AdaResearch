shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Frameless Conformal Pattern-Inside-Pattern Floor Force Shader (F048)
// Preserves an UNBROKEN, FRAMELESS interlocking Sergels-chevron geometric mosaic across
// the entire 42x18m Void Tower deck—zero square grid boxes chopping up the pattern!
// Each of the 4 force laws maps the deck via an exact seamless conformal potential (Phi, Psi)
// whose gradient points directly along F(x, z):
//   0 = LAMINAR       : seamless rotated continuous Sergels-chevron weave across 360 deg
//   1 = VORTEX_SHAFTS : exact holomorphic bipolar map log((z - A)/(z - B)) swirling around Shafts A & B
//   2 = RADIAL_PULSE  : exact log-polar conformal star / 16-arm logarithmic spiral around (0, 0)
//   3 = JUMP_CONVERGE : exact conformal funnel streaming continuously into East Force Jump Pad (+17, +0.95)
// Every macro interlocking chevron-triangle nests a self-similar micro pattern inside itself,
// carrying a delicate luminous current forward along the force direction.

uniform int field_mode = 0;            // 0=LAMINAR, 1=VORTEX_SHAFTS, 2=RADIAL_PULSE, 3=JUMP_CONVERGE
uniform float field_angle_rad = 0.0;   // Effective heading angle (includes 180-deg invert)
uniform float field_invert_sign = 1.0; // +1.0 normal, -1.0 inverted
uniform float field_strength = 1.0;    // 0.0=OFF, 1.0=REAL (2.25 m/s), 2.0=SURGE (3.85 m/s)
uniform float drift_active = 1.0;      // 1.0 active, 0.0 paused
uniform float tile_size = 2.0;         // Base chevron wavelength in meters (1.0m / 2.0m / 4.0m)
uniform float nested_mix = 0.65;       // Pattern-inside-pattern depth (0.0 pure macro .. 1.0 deep nested)
uniform float glow_gain = 1.0;         // Luminous filament intensity (0.0 pure matte stone .. 1.6 vivid)
uniform float pulse_boost = 0.0;       // Transient glow surge on steer/mode switch

// Palette uniforms mapped from inherited F042-F047 architectural floor style
uniform vec3 col_grout    : source_color = vec3(0.09, 0.095, 0.11);
uniform vec3 col_base     : source_color = vec3(0.14, 0.15, 0.175);
uniform vec3 col_wing_a   : source_color = vec3(0.18, 0.34, 0.48);
uniform vec3 col_wing_b   : source_color = vec3(0.56, 0.24, 0.28);
uniform vec3 col_pointer  : source_color = vec3(0.90, 0.88, 0.84);
uniform vec3 col_chevron2 : source_color = vec3(0.62, 0.60, 0.57);
uniform vec3 col_glow_a   : source_color = vec3(0.96, 0.24, 0.56); // Ada pink
uniform vec3 col_glow_b   : source_color = vec3(0.24, 0.88, 0.96); // Electric cyan

varying vec2 v_floor_xz;

const float TWO_PI = 6.28318530718;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Quantize any heading angle to its nearest exact Gaussian-integer direction (a, b) in {-1, 0, +1}^2
// so holomorphic log/atan potentials jump by exact integers across 2*PI -> 0.000mm branch-cut seams!
vec2 gaussian_dir(float rad) {
	float deg = mod(degrees(rad), 360.0);
	int oct = int(floor((deg + 22.5) / 45.0)) % 8;
	if (oct == 0) return vec2( 1.0,  0.0); // E  0
	if (oct == 1) return vec2( 1.0,  1.0); // SE 45
	if (oct == 2) return vec2( 0.0,  1.0); // S  90
	if (oct == 3) return vec2(-1.0,  1.0); // SW 135
	if (oct == 4) return vec2(-1.0,  0.0); // W  180
	if (oct == 5) return vec2(-1.0, -1.0); // NW 225
	if (oct == 6) return vec2( 0.0, -1.0); // N  270
	return vec2( 1.0, -1.0);               // NE 315
}

// Compute seamless conformal streamline coordinates (Phi = along force, Psi = across force)
vec2 compute_stream_coords(vec2 p) {
	float period = max(1.0, tile_size * 1.15);

	if (field_mode == 0) {
		// LAMINAR: exact 360-deg continuous rotated coordinate frame (smoothly animates every degree!)
		float ca = cos(field_angle_rad);
		float sa = sin(field_angle_rad);
		vec2 fwd = vec2(ca, sa);
		vec2 right = vec2(-sa, ca);
		float phi = dot(p, fwd) / period;
		float psi = dot(p, right) / period;
		return vec2(phi, psi);
	}

	if (field_mode == 1) {
		// VORTEX_SHAFTS: exact holomorphic bipolar potential around Shaft A (-10, 0) & Shaft B (+10, 0)
		// Integer winding N=12 guarantees zero branch cuts everywhere on the 42x18m deck!
		vec2 da = p - vec2(-10.0, 0.0);
		vec2 db = p - vec2( 10.0, 0.0);
		float ra = max(1.6, length(da));
		float rb = max(1.6, length(db));
		float th = atan(da.y, da.x) - atan(db.y, db.x);
		float lr = log(ra) - log(rb);
		float k = 12.0 / TWO_PI;
		vec2 g = gaussian_dir(field_angle_rad);
		float phi = k * (g.x * th + g.y * lr);
		float psi = k * (g.x * lr - g.y * th);
		return vec2(phi, psi);
	}

	if (field_mode == 2) {
		// RADIAL_PULSE: exact log-polar conformal star / 16-arm logarithmic spiral from (0, 0)
		float r = max(0.75, length(p));
		float th = atan(p.y, p.x);
		float k = 16.0 / TWO_PI;
		float ur = k * log(r);
		float ut = k * th;
		vec2 g = gaussian_dir(field_angle_rad);
		float phi = g.x * ur + g.y * ut;
		float psi = g.x * ut - g.y * ur;
		return vec2(phi, psi);
	}

	// JUMP_CONVERGE: exact conformal funnel converging continuously into East Force Jump Pad (+17, +0.95)
	vec2 d = p - vec2(17.0, 0.95);
	float r = max(1.1, length(d));
	float th = atan(d.y, d.x);
	float k = 20.0 / TWO_PI;
	float phi = -k * log(r) * field_invert_sign;
	float psi =  k * th;
	return vec2(phi, psi);
}

void vertex() {
	v_floor_xz = VERTEX.xz;
}

void fragment() {
	vec2 uv_flow = compute_stream_coords(v_floor_xz);
	float phi = uv_flow.x; // Strictly increases in the exact direction of the physical floor force!
	float psi = uv_flow.y; // Orthogonal cross-flow lane coordinate

	// --- CONTINUOUS FRAMELESS INTERLOCKING SERGELS-CHEVRON TESSELLATION ---
	// Zero square boxes or outer frames! Continuous zigzag wave along Psi locks every band edge-to-edge:
	//   zig(psi) in [0, 1] peaks at lane centers -> subtracting zig from phi makes every stripe a
	//   sharp continuous chevron pointing straight along +Phi (the live force vector!).
	float lane_id = floor(psi);
	float lane_f  = fract(psi);                 // [0, 1] across one chevron lane
	float zig     = abs(lane_f * 2.0 - 1.0);    // 0 at apex crest, 1 at trough valley
	float side    = step(0.5, lane_f);          // 0 = left wing facet, 1 = right wing facet (Sergels light/shadow!)

	// Macro chevron coordinate (continuous across the entire 42x18m deck!)
	float macro_coord = phi + zig * 0.58;
	float band_id     = floor(macro_coord);
	float band_f      = fract(macro_coord);     // 0 = trailing edge, 1 = sharp forward apex pointing along +F!

	// --- PATTERN INSIDE THE PATTERN (Self-Similar Nested Sub-Chevron Tessellation!) ---
	// Inside EVERY macro Sergels-chevron triangle, a 2x-frequency nested interlocking chevron &
	// counter-triangle repeats cleanly inside the parent geometry without breaking the flow!
	float sub_zig   = abs(fract(psi * 2.0) * 2.0 - 1.0);
	float sub_coord = (phi * 2.0) + sub_zig * 0.58;
	float sub_f     = fract(sub_coord);
	float sub_band  = mod(floor(sub_coord), 2.0);
	float sub_side  = step(0.5, fract(psi * 2.0));

	// Razor-thin architectural stone inlay seams (anti-aliased via fwidth — delicate marble joints, NEVER chunky frames!)
	float fw_m = max(fwidth(macro_coord), 0.004);
	float fw_s = max(fwidth(sub_coord), 0.006);
	float fw_p = max(fwidth(psi), 0.004);

	float dist_macro_edge = min(band_f, 1.0 - band_f);
	float macro_joint = 1.0 - smoothstep(0.012, 0.012 + fw_m * 1.4, dist_macro_edge);

	// Spine ridge where left & right Sergels facets meet (points strictly along +F!)
	float dist_spine = min(min(lane_f, 1.0 - lane_f), abs(lane_f - 0.5));
	float spine_joint = 1.0 - smoothstep(0.008, 0.008 + fw_p * 1.2, dist_spine);

	// Delicate nested sub-pattern joint strictly inside each macro chevron
	float dist_sub_edge = min(sub_f, 1.0 - sub_f);
	float sub_joint = (1.0 - smoothstep(0.014, 0.014 + fw_s * 1.3, dist_sub_edge)) * (1.0 - macro_joint);

	// 4-phase continuous Sergels-chromatic architectural interlocking stone palette:
	// Macro bands alternate between bright stone chevron pointers (alabaster/pale stone) and rich
	// chromatic counter-chevron facets (cobalt / terracotta / dark basalt), while nested sub-chevrons
	// carve crisp tonal relief INSIDE every single triangle!
	float macro_phase = mod(band_id, 2.0);
	float lane_parity = mod(lane_id, 2.0);

	// Primary macro stone color:
	//   macro_phase == 0 -> Luminous pale Sergels pointer chevron (warm alabaster / honed grey split by spine!)
	//   macro_phase == 1 -> Chromatic counter-chevron (cobalt blue left wing, terracotta crimson right wing!)
	vec3 pale_facet = mix(col_pointer, col_chevron2, side * 0.42);
	vec3 chroma_facet = mix(col_wing_a, col_wing_b, abs(side - lane_parity));
	vec3 base_stone = mix(pale_facet, chroma_facet, macro_phase);

	// Nested pattern-inside-the-pattern tonal modulation:
	// Inside each macro triangle, a nested smaller chevron shifts tone & reveals a recessed inlay facet!
	vec3 nested_pale   = mix(col_chevron2, col_base * 1.55, sub_side * 0.55);
	vec3 nested_chroma = mix(col_base, mix(col_wing_b, col_wing_a, lane_parity) * 0.72, sub_side);
	float inner_window = smoothstep(0.14, 0.20, band_f) * smoothstep(0.86, 0.80, band_f);
	vec3 sub_stone = mix(nested_pale, nested_chroma, macro_phase);
	vec3 stone = mix(base_stone, sub_stone, inner_window * sub_band * clamp(nested_mix, 0.0, 1.0));

	// Subtle procedural architectural stone & terrazzo micro-grain
	float micro_grain = (hash21(floor(v_floor_xz * 28.0)) - 0.5) * 0.028;
	float slab_var = (hash21(vec2(band_id, lane_id)) - 0.5) * 0.035;
	stone += vec3(micro_grain + slab_var);

	// Apply delicate hairline stone inlay joints (NO box frames!)
	float all_joints = clamp(macro_joint * 0.85 + spine_joint * 0.55 + sub_joint * 0.42, 0.0, 1.0);
	stone = mix(stone, col_grout, all_joints);

	// --- LIVE DIRECTIONAL PHASE CURRENT GLIDING THROUGH THE CONTINUOUS PATTERN ---
	// Forward traveling harmonic ripple moves strictly along +Phi (forward toward the sharp chevron tips!)
	float active_power = clamp(field_strength, 0.0, 2.0) * drift_active;
	float flow_speed = mix(0.55, 1.85, clamp(field_strength * 0.5, 0.0, 1.0));
	float travel = fract(macro_coord * 0.5 - TIME * flow_speed);
	float crest_wave = smoothstep(0.62, 0.98, travel) * smoothstep(1.0, 0.94, travel);

	// Leading razor tip of every macro chevron + subtle nested inner chevron highlight
	float leading_chevron = smoothstep(0.84, 0.98, band_f) * smoothstep(1.0, 0.97, band_f);
	float nested_chevron_tip = smoothstep(0.82, 0.97, sub_f) * inner_window * 0.55;

	// Alternating Ada-pink & cyan filaments woven along the continuous chevron ridges
	vec3 glow_col = mix(col_glow_a, col_glow_b, mod(lane_id + band_id, 2.0));
	float glow_mask = leading_chevron * (0.65 + 1.05 * crest_wave) + nested_chevron_tip * (0.28 + 0.72 * crest_wave);
	float glow_energy = glow_mask * clamp(active_power * 0.78, 0.0, 1.45) * (1.0 + pulse_boost * 0.75);

	ALBEDO = clamp(stone + glow_col * (leading_chevron * 0.24 * clamp(active_power, 0.0, 1.0) * clamp(glow_gain, 0.0, 1.5)), vec3(0.02), vec3(0.98));
	EMISSION = glow_col * glow_energy * 1.25 * max(0.0, glow_gain);
	ROUGHNESS = mix(0.48, 0.86, all_joints);
	METALLIC = 0.04;
}
