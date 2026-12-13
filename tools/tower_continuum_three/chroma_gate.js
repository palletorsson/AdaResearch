// 1:1 WebGL GLSL port of commons/void/chroma_gate_pass.gd (Pre-F031 Chromatic Gate).
// Reduces the scene to rich ink-black, concrete gray, and warm off-white while letting
// Ada pink (308..360 deg) and signal crimson-red (0..9 deg) pass through intact.
// Smoothly opens from uAmount = 1.0 -> 0.0 when crossing F031 Colour!

export const ChromaGateShader = {
  name: 'ChromaGateShader',
  uniforms: {
    tDiffuse: { value: null },
    uAmount: { value: 1.0 },
  },
  vertexShader: /* glsl */ `
    varying vec2 vUv;
    void main() {
      vUv = uv;
      gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
    }
  `,
  fragmentShader: /* glsl */ `
    uniform sampler2D tDiffuse;
    uniform float uAmount;
    varying vec2 vUv;

    void main() {
      vec4 original = texture2D(tDiffuse, vUv);
      if (uAmount <= 0.0001) {
        gl_FragColor = original;
        return;
      }

      vec3 s = clamp(original.rgb, 0.0, 1.0);
      vec3 lin = pow(s, vec3(2.2));
      float luma = dot(lin, vec3(0.2126, 0.7152, 0.0722));

      float cmax = max(s.r, max(s.g, s.b));
      float cmin = min(s.r, min(s.g, s.b));
      float delta = cmax - cmin;
      float sat = (cmax > 1e-4) ? (delta / cmax) : 0.0;

      float hue = 0.0;
      if (delta > 1e-5) {
        if (cmax == s.r) {
          hue = mod((s.g - s.b) / delta, 6.0);
        } else if (cmax == s.g) {
          hue = (s.b - s.r) / delta + 2.0;
        } else {
          hue = (s.r - s.g) / delta + 4.0;
        }
        hue /= 6.0;
      }

      // Selective passband: Magenta / Ada-Pink (308..360 deg) through Crimson-Red (0..9 deg)
      float pink_side = smoothstep(286.0 / 360.0, 308.0 / 360.0, hue);
      float red_side  = 1.0 - smoothstep(9.0 / 360.0, 20.0 / 360.0, hue);
      float hue_gate  = max(pink_side, red_side);

      float sat_gate = smoothstep(0.14, 0.30, sat);
      float val_gate = smoothstep(0.03, 0.12, cmax);
      float rg_gate  = smoothstep(1.08, 1.24, (s.r + 0.01) / (s.g + 0.01));
      float keep     = hue_gate * sat_gate * val_gate * rg_gate;

      // Architectural monochrome ramp: ink-black -> concrete gray -> warm off-white
      float t = luma / (1.0 + luma);
      float shaped = mix(luma, pow(max(luma, 0.0), 1.08) * 1.06, 0.65);
      vec3 ink_tint = vec3(0.95, 0.96, 0.98);
      vec3 offwhite_tint = vec3(1.02, 1.00, 0.955);
      vec3 mono_lin = shaped * mix(ink_tint, offwhite_tint, smoothstep(0.08, 0.65, t));

      vec3 keep_lin = max(mix(vec3(luma), lin, 1.08), vec3(0.0));
      vec3 filtered_lin = mix(mono_lin, keep_lin, keep);
      vec3 filtered_s = pow(clamp(filtered_lin, 0.0, 1.0), vec3(1.0 / 2.2));

      gl_FragColor = vec4(mix(s, filtered_s, uAmount), original.a);
    }
  `,
};
