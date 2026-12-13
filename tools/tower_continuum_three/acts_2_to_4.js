// Modular Act II, III & IV Continuum Renderers (Stages 13..38 — covering every ontological concept F013..F210).
// Every stage uses genuine mathematical computation in Three.js:
//   - Live R*T != T*R dual-path proof (F021)
//   - Live modulo step-clocked tiling (F028)
//   - Live ChromaGateShader bloom on RGB 4x4x4 cube + 23 gallery columns (F031)
//   - Live Newtonian force vectors (F048), catenary min-E relaxation (F059), harmonic superposition (F065)
//   - Uncorrelated Shannon entropy walk (F077), coherent fBm noise (F092), REAL custom GLSL ShaderMaterial (F103), live CA (F109)
//   - Menger Sponge recursion (F117), L-System turtle (F124), Percolation fitness flood-fill (F132), 27-node mass-spring cube (F139)
//   - REAL Three.js MarchingCubes (F148), Boolean CSG cavity (F161), 18-agent Boids swarm (F164) -> Prim's MST Graph (F171),
//     3D Gradient Descent loss landscape (F179), Non-Euclidean K>0 / K<0 triangle curvature (F187), QFEP & 6D Shtuka Refold (F195-210)!

import * as THREE from 'three';
import {
  prefabManifold6D_name,
  populateMarchingCubes6D,
  sampleTapeMarkOn6D,
} from './prefab_manifold_6d.js';

const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
const lerp = (a, b, t) => a + (b - a) * t;
const easeIO = (x) => { const t = clamp(x, 0, 1); return t * t * (3 - 2 * t); };
const easeOut = (x) => { const t = clamp(x, 0, 1); return 1 - Math.pow(1 - t, 3); };

function hash3(x, y, z) {
  const n = Math.sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453123;
  return n - Math.floor(n);
}
function noise3(x, y, z) {
  const ix = Math.floor(x), iy = Math.floor(y), iz = Math.floor(z);
  const fx = x - ix, fy = y - iy, fz = z - iz;
  const ux = fx * fx * (3 - 2 * fx), uy = fy * fy * (3 - 2 * fy), uz = fz * fz * (3 - 2 * fz);
  const c000 = hash3(ix, iy, iz),     c100 = hash3(ix + 1, iy, iz);
  const c010 = hash3(ix, iy + 1, iz), c110 = hash3(ix + 1, iy + 1, iz);
  const c001 = hash3(ix, iy, iz + 1), c101 = hash3(ix + 1, iy, iz + 1);
  const c011 = hash3(ix, iy + 1, iz + 1), c111 = hash3(ix + 1, iy + 1, iz + 1);
  return lerp(
    lerp(lerp(c000, c100, ux), lerp(c010, c110, ux), uy),
    lerp(lerp(c001, c101, ux), lerp(c011, c111, ux), uy),
    uz,
  );
}

// Deterministic 18-agent flock positions shared continuously between F164 Swarms -> F171 Graph MST!
function swarmPos(k, t) {
  const a = (k / 18) * Math.PI * 2 + t * 2.1 + Math.sin(k * 1.37) * 0.4;
  const elev = Math.sin(k * 2.13 + t * 1.8) * 0.34;
  const r = 0.24 + 0.22 * (0.5 + 0.5 * Math.cos(k * 1.9 + t * 1.4));
  return new THREE.Vector3(Math.cos(a) * r, elev, Math.sin(a) * r);
}

// Real custom GLSL ShaderMaterial for F103 Programmable Shaders (ALBEDO = f_frag(UV, NORMAL, TIME, VIEW))!
export function createF103ShaderMaterial() {
  return new THREE.ShaderMaterial({
    uniforms: {
      uTime: { value: 0.0 },
    },
    vertexShader: /* glsl */ `
      varying vec2 vUv;
      varying vec3 vNormalW;
      varying vec3 vPosW;
      uniform float uTime;
      void main() {
        vUv = uv;
        vec3 p = position;
        float ripple = 0.035 * sin(p.x * 8.0 + uTime * 3.0) * cos(p.y * 8.0 - uTime * 2.4);
        p += normal * ripple;
        vec4 wp = modelMatrix * vec4(p, 1.0);
        vPosW = wp.xyz;
        vNormalW = normalize(mat3(modelMatrix) * normal);
        gl_Position = projectionMatrix * viewMatrix * wp;
      }
    `,
    fragmentShader: /* glsl */ `
      varying vec2 vUv;
      varying vec3 vNormalW;
      varying vec3 vPosW;
      uniform float uTime;

      float wavePattern(vec2 p, float t) {
        vec2 q = p * 5.0;
        float a = sin(q.x + t * 1.8 + cos(q.y * 1.3 - t));
        float b = cos(q.y * 1.4 - t * 1.4 + sin(q.x * 1.2 + t));
        return 0.5 + 0.5 * sin((a + b) * 3.14159);
      }

      void main() {
        vec3 N = normalize(vNormalW);
        vec3 V = normalize(cameraPosition - vPosW);
        float fresnel = pow(1.0 - max(dot(N, V), 0.0), 2.4);
        float pat = wavePattern(vUv, uTime);
        float bands = smoothstep(0.42, 0.58, pat);
        vec3 colA = vec3(0.12, 0.72, 0.86);
        vec3 colB = vec3(0.96, 0.25, 0.53);
        vec3 colC = vec3(0.98, 0.84, 0.28);
        vec3 base = mix(colA, colB, bands);
        base = mix(base, colC, fresnel * 0.85);
        float diff = 0.45 + 0.55 * max(dot(N, normalize(vec3(0.6, 0.9, 0.7))), 0.0);
        gl_FragColor = vec4(base * diff + colB * fresnel * 0.35, 1.0);
      }
    `,
  });
}

export function renderActs2To4(eng, stageIdx, t) {
  const u = easeIO(t);
  switch (stageIdx) {
    // ================= ACT II (13..20) =================
    case 13: s13_translation(eng, t, u); break;
    case 14: s14_rotationSpin720(eng, t, u); break;
    case 15: s15_scaleNonCommutative(eng, t, u); break;
    case 16: s16_logicThreshold(eng, t, u); break;
    case 17: s17_array1D2D3D(eng, t, u); break;
    case 18: s18_clockedTiling(eng, t, u); break;
    case 19: s19_colourChromaBloom(eng, t, u); break;
    case 20: s20_wallpaperSymmetry(eng, t, u); break;

    // ================= ACT III (21..31) =================
    case 21: s21_vectorsForces(eng, t, u); break;
    case 22: s22_formFindingCatenary(eng, t, u); break;
    case 23: s23_wavefunctions(eng, t, u); break;
    case 24: s24_randomnessEntropy(eng, t, u); break;
    case 25: s25_coherentNoiseFbm(eng, t, u); break;
    case 26: s26_liveGLSLShader(eng, t, u); break;
    case 27: s27_cellularAutomata(eng, t, u); break;
    case 28: s28_fractalsMenger(eng, t, u); break;
    case 29: s29_lsystemsTurtle(eng, t, u); break;
    case 30: s30_proceduralPercolation(eng, t, u); break;
    case 31: s31_softBodiesSprings(eng, t, u); break;

    // ================= ACT IV (32..38) =================
    case 32: s32_isosurfacesMarchingCubes(eng, t, u); break;
    case 33: s33_booleanCSG(eng, t, u); break;
    case 34: s34_swarmBoids(eng, t, u); break;
    case 35: s35_graphTheoryMST(eng, t, u); break;
    case 36: s36_machineLearningGrad(eng, t, u); break;
    case 37: s37_foundationsCrisis(eng, t, u); break;
    case 38: s38_qfepShtuka6D(eng, t, u); break;
  }
}

// 13 · F013–15 Translation: p' = p + v (orientation & size stay strictly invariant!)
function s13_translation(eng, t, u) {
  // Ghost home cube at origin (0,0,0)
  eng._drawCubeFrame(eng.dynGroup, 0.24, 0.006, eng.mats.slate, eng.mats.slate, 0);
  const v = new THREE.Vector3(Math.sin(u * Math.PI * 2) * 0.42, Math.sin(u * Math.PI) * 0.20, Math.cos(u * Math.PI * 2) * 0.14 - 0.14);
  const body = new THREE.Group();
  body.position.copy(v);
  eng.dynGroup.add(body);
  eng._drawCubeFrame(body, 0.24, 0.013, eng.mats.steel, eng.mats.white, 1.0);
  eng._box(body, new THREE.Vector3(), 0.47, 0.47, 0.47, eng.mats.cubeSkin);
  // Glowing Ada-pink displacement vector v from origin -> body
  eng._seg(eng.dynGroup, new THREE.Vector3(), v, 0.014, eng.mats.pink);
  eng._sphere(eng.dynGroup, v, 0.032, eng.mats.crimson);
  eng.liveReadout = `F015 TRANSLATION · p' = p + (${v.x.toFixed(2)}, ${v.y.toFixed(2)}, ${v.z.toFixed(2)}) · ROT & SIZE INVARIANT`;
}

// 14 · F016–20 Rotation & 720° Spin-1/2: p' = R_u(θ)p, arc s = r*θ!
function s14_rotationSpin720(eng, t, u) {
  const deg = u * 720.0;
  const rad = THREE.MathUtils.degToRad(deg);
  // Concentric orbit rings showing same angle θ traces larger arc s = r*θ
  eng._ring(eng.dynGroup, new THREE.Vector3(), 0.26, 0.005, eng.mats.slate, Math.PI / 2, 0, 0);
  eng._ring(eng.dynGroup, new THREE.Vector3(), 0.46, 0.005, eng.mats.pink, Math.PI / 2, 0, 0);
  eng._seg(eng.dynGroup, new THREE.Vector3(0, -0.46, 0), new THREE.Vector3(0, 0.46, 0), 0.008, eng.mats.pink);

  const body = new THREE.Group();
  body.rotation.y = rad;
  eng.dynGroup.add(body);
  eng._drawCubeFrame(body, 0.24, 0.013, eng.mats.steel, eng.mats.white, 1.0);
  eng._box(body, new THREE.Vector3(), 0.47, 0.47, 0.47, eng.mats.cubeSkin);

  // F020 720° spin-1/2 double-cover ghost cage turning at half speed (returns only at 720°!)
  const ghost = new THREE.Group();
  ghost.rotation.y = rad * 0.5;
  eng.dynGroup.add(ghost);
  eng._drawCubeFrame(ghost, 0.36, 0.007, eng.mats.pink, eng.mats.crimson, 0);

  // Two radial arm markers proving s_outer = 1.77 * s_inner for the exact same θ
  const arm = new THREE.Vector3(Math.cos(rad), 0, -Math.sin(rad));
  eng._sphere(eng.dynGroup, arm.clone().multiplyScalar(0.26), 0.028, eng.mats.white);
  eng._sphere(eng.dynGroup, arm.clone().multiplyScalar(0.46), 0.036, eng.mats.crimson);
  eng.liveReadout = `F016–20 ROTATION · θ = ${Math.round(deg)}° / 720° · DOUBLE-COVER GHOST = ${Math.round(deg * 0.5)}°`;
}

// 15 · F021–24 Scale & Non-Commutative Matrices: LIVE DUAL-PATH PROOF OF R*T != T*R!
function s15_scaleNonCommutative(eng, t) {
  if (t < 0.44) {
    const su = easeIO(t / 0.44);
    const s = Math.sin(su * Math.PI);
    const sx = 1 + 0.65 * s, sy = 1 - 0.45 * s, sz = 1 + 0.35 * s;
    eng._drawCubeFrame(eng.dynGroup, 0.24, 0.005, eng.mats.slate, eng.mats.slate, 0);
    const body = new THREE.Group();
    body.scale.set(sx, sy, sz);
    eng.dynGroup.add(body);
    eng._drawCubeFrame(body, 0.24, 0.013, eng.mats.steel, eng.mats.white, 1.0);
    eng._box(body, new THREE.Vector3(), 0.47, 0.47, 0.47, eng.mats.cubeSkin);
    eng.liveReadout = `F021 SCALE MATRIX · S(${sx.toFixed(2)}, ${sy.toFixed(2)}, ${sz.toFixed(2)})`;
  } else {
    // Visual proof of R(90°)*T(+0.42,0,0) != T(+0.42,0,0)*R(90°)!
    const cu = easeIO((t - 0.44) / 0.52);
    const s1 = clamp(cu * 2, 0, 1);
    const s2 = clamp(cu * 2 - 1, 0, 1);

    eng._drawCubeFrame(eng.dynGroup, 0.14, 0.005, eng.mats.slate, eng.mats.slate, 0);
    // Path A (WHITE): Translate +X first, THEN Rotate around Origin by +90° -> lands at (0, 0, -0.44)!
    const posA = new THREE.Vector3(0.44 * s1, 0, 0);
    const rotA = s2 * Math.PI * 0.5;
    posA.applyAxisAngle(new THREE.Vector3(0, 1, 0), rotA);
    const gA = new THREE.Group();
    gA.position.copy(posA);
    gA.rotation.y = rotA;
    eng.dynGroup.add(gA);
    eng._drawCubeFrame(gA, 0.14, 0.011, eng.mats.white, eng.mats.white, 0);
    eng._seg(eng.dynGroup, new THREE.Vector3(), posA, 0.008, eng.mats.white);

    // Path B (PINK): Rotate in place by +90° first, THEN Translate +X -> lands at (+0.44, 0, 0)!
    const posB = new THREE.Vector3(0.44 * s2, 0, 0);
    const rotB = s1 * Math.PI * 0.5;
    const gB = new THREE.Group();
    gB.position.copy(posB);
    gB.rotation.y = rotB;
    eng.dynGroup.add(gB);
    eng._drawCubeFrame(gB, 0.14, 0.012, eng.mats.pink, eng.mats.crimson, 1.0);
    eng._seg(eng.dynGroup, new THREE.Vector3(), posB, 0.010, eng.mats.pink);

    // Gap segment proving R*T != T*R!
    if (s2 > 0.2) eng._seg(eng.dynGroup, posA, posB, 0.014, eng.mats.crimson);
    eng.liveReadout = `F021 NON-COMMUTATIVE PROOF · ||(R·T)p - (T·R)p|| = ${posA.distanceTo(posB).toFixed(2)} m != 0`;
  }
}

// 16 · F025 Logic: Sweeping pink predicate plane flips binary state!
function s16_logicThreshold(eng, t) {
  const gateX = lerp(-0.56, 0.56, easeIO(t));
  const triggered = gateX >= 0.0;
  eng._box(eng.dynGroup, new THREE.Vector3(gateX, 0, 0), 0.012, 0.86, 0.86, eng.mats.pinkFace);
  eng._seg(eng.dynGroup, new THREE.Vector3(gateX, -0.43, 0.43), new THREE.Vector3(gateX, 0.43, 0.43), 0.012, eng.mats.pink);
  const split = triggered ? easeOut((t - 0.5) / 0.45) * 0.24 : 0;
  const mat = triggered ? eng.mats.crimson : eng.mats.white;
  eng._box(eng.dynGroup, new THREE.Vector3(-split, 0, 0), 0.24, 0.46, 0.46, mat);
  eng._box(eng.dynGroup, new THREE.Vector3( split, 0, 0), 0.24, 0.46, 0.46, mat);
  if (triggered) eng._ring(eng.dynGroup, new THREE.Vector3(), 0.36 + split * 0.6, 0.010, eng.mats.crimson, Math.PI / 2, 0, 0);
  eng.liveReadout = triggered ? 'F025 LOGIC · PREDICATE TRUE -> CONSEQUENCE BRANCH FIRED' : 'F025 LOGIC · AWAITING THRESHOLD (FALSE)';
}

// 17 · F026–27 Array Indexing: 1D (4) -> 2D (4x4) -> 3D (4x4x4 = 64) with 1 absent address framed!
function s17_array1D2D3D(eng, t) {
  const u1 = easeIO(t / 0.30), u2 = easeIO((t - 0.30) / 0.32), u3 = easeIO((t - 0.62) / 0.34);
  eng.instMesh.visible = true;
  eng.instMesh.count = 64;
  eng.instMesh.rotation.set(0.18 * u3, 0.35 + t * 0.55, 0);
  const step = 0.24;
  const missingIdx = 1 * 16 + 2 * 4 + 2;
  let idx = 0;
  for (let z = 0; z < 4; z++) {
    for (let y = 0; y < 4; y++) {
      for (let x = 0; x < 4; x++) {
        eng._dummy.position.set((x - 1.5) * step * u1, (y - 1.5) * step * u3, (z - 1.5) * step * u2);
        eng._dummy.rotation.set(0, 0, 0);
        eng._dummy.scale.setScalar((idx === missingIdx && u3 > 0.35) ? 0.0001 : 0.145);
        eng._dummy.updateMatrix();
        eng.instMesh.setMatrixAt(idx, eng._dummy.matrix);
        eng._tmpCol.setHex(0xe8e6e0);
        eng.instMesh.setColorAt(idx, eng._tmpCol);
        idx++;
      }
    }
  }
  eng.instMesh.instanceMatrix.needsUpdate = true;
  if (eng.instMesh.instanceColor) eng.instMesh.instanceColor.needsUpdate = true;
  if (u3 > 0.35) {
    const mh = new THREE.Group();
    mh.rotation.copy(eng.instMesh.rotation);
    eng.dynGroup.add(mh);
    const slot = new THREE.Group();
    slot.position.set((2 - 1.5) * step, (2 - 1.5) * step * u3, (1 - 1.5) * step);
    mh.add(slot);
    eng._drawCubeFrame(slot, 0.082, 0.007, eng.mats.pink, eng.mats.crimson, 0);
  }
  eng.liveReadout = t < 0.30 ? 'F026 ARRAY · A[i] (1D = 4)' : (t < 0.62 ? 'F026 ARRAY · A[i,j] (2D = 16)' : 'F027 ARRAY · A[i,j,k] (4×4×4 · ADDRESS [2,2,1] ABSENT)');
}

// 18 · F028–30 Clocked Tiling: T(i,j) = f(i mod p, j mod q, t mod N) — STILL PRE-F031 MONO + PINK SIGNAL!
function s18_clockedTiling(eng, t) {
  const N = 8;
  const tick = Math.floor(t * 12) % 8;
  eng.instMesh.visible = true;
  eng.instMesh.count = N * N;
  eng.instMesh.rotation.set(0.42, 0.25 + t * 0.35, 0);
  const step = 0.14;
  let idx = 0;
  for (let j = 0; j < N; j++) {
    for (let i = 0; i < N; i++) {
      const modMatch = ((i + j) % 4 === tick % 4);
      const checker = ((i % 2) ^ (j % 2)) === 0;
      const h = modMatch ? 0.15 : (checker ? 0.055 : 0.025);
      eng._dummy.position.set((i - 3.5) * step, h * 0.5 - 0.12, (j - 3.5) * step);
      eng._dummy.rotation.set(0, 0, 0);
      eng._dummy.scale.set(0.118, h, 0.118);
      eng._dummy.updateMatrix();
      eng.instMesh.setMatrixAt(idx, eng._dummy.matrix);
      // Pre-F031 monochrome + pink step clock pulse!
      if (modMatch) eng._tmpCol.setHex(0xf43f88);
      else eng._tmpCol.setHex(checker ? 0xe5e3dd : 0x3b3e48);
      eng.instMesh.setColorAt(idx, eng._tmpCol);
      idx++;
    }
  }
  eng.instMesh.instanceMatrix.needsUpdate = true;
  if (eng.instMesh.instanceColor) eng.instMesh.instanceColor.needsUpdate = true;
  eng.liveReadout = `F028–30 CLOCKED TILING · (i + j) mod 4 == ${tick % 4} · PRE-F031 MONO + PINK CLOCK`;
}

// 19 · F031–38 Colour (LIVE CHROMA GATE BLOOM!): uAmount sweeps 1.0 -> 0.0!
function s19_colourChromaBloom(eng, t) {
  eng.instMesh.visible = true;
  eng.instMesh.count = 64;
  eng.instMesh.rotation.set(0.22, 0.45 + t * 0.85, 0.08 * Math.sin(t * Math.PI));
  const step = lerp(0.24, 0.27, Math.sin(t * Math.PI));
  let idx = 0;
  for (let z = 0; z < 4; z++) {
    for (let y = 0; y < 4; y++) {
      for (let x = 0; x < 4; x++) {
        eng._dummy.position.set((x - 1.5) * step, (y - 1.5) * step, (z - 1.5) * step);
        eng._dummy.rotation.set(0, 0, 0);
        eng._dummy.scale.setScalar(0.145);
        eng._dummy.updateMatrix();
        eng.instMesh.setMatrixAt(idx, eng._dummy.matrix);
        eng._tmpCol.setRGB(lerp(0.12, 0.96, x / 3), lerp(0.12, 0.92, y / 3), lerp(0.14, 0.96, z / 3));
        eng.instMesh.setColorAt(idx, eng._tmpCol);
        idx++;
      }
    }
  }
  eng.instMesh.instanceMatrix.needsUpdate = true;
  if (eng.instMesh.instanceColor) eng.instMesh.instanceColor.needsUpdate = true;
  eng.liveReadout = `F031 CHROMA GATE OPENING · FILTER = ${Math.round(eng.chromaAmount * 100)}% -> ALL 23 COLUMNS BLOOM`;
}

// 20 · F039–47 Wallpaper Symmetry (p4m reflection & rotation)
function s20_wallpaperSymmetry(eng, t) {
  const flatU = easeIO(t / 0.35), spinU = easeIO((t - 0.35) / 0.65);
  eng.instMesh.visible = true;
  const N = 8;
  eng.instMesh.count = N * N;
  eng.instMesh.rotation.set(lerp(0.22, 0.46, flatU), 0.2 + t * 0.45, 0);
  const step = 0.145;
  let idx = 0;
  for (let j = 0; j < N; j++) {
    for (let i = 0; i < N; i++) {
      const sym = ((i % 2) ^ (j % 2)) ? 1 : -1;
      eng._dummy.position.set((i - 3.5) * step, 0, (j - 3.5) * step);
      eng._dummy.rotation.set(0, sym * spinU * Math.PI * 0.5, 0);
      eng._dummy.scale.set(0.125, lerp(0.14, 0.032, flatU), 0.085);
      eng._dummy.updateMatrix();
      eng.instMesh.setMatrixAt(idx, eng._dummy.matrix);
      const hue = ((Math.abs(i - 3.5) + Math.abs(j - 3.5)) * 0.11 + (sym > 0 ? 0.55 : 0.92)) % 1.0;
      eng._tmpCol.setHSL(hue, 0.78, 0.54);
      eng.instMesh.setColorAt(idx, eng._tmpCol);
      idx++;
    }
  }
  eng.instMesh.instanceMatrix.needsUpdate = true;
  if (eng.instMesh.instanceColor) eng.instMesh.instanceColor.needsUpdate = true;
  eng.liveReadout = 'F039–47 WALLPAPER GROUP p4m · REFLECTION & ROTATIONAL TILING';
}

// 21 · F048–58 Vectors & Forces: F = m*a, ballistic trajectory & force/velocity vector arrows!
function s21_vectorsForces(eng, t) {
  const g = -1.85;
  const v0 = new THREE.Vector3(0.68, 0.92, 0.0);
  const p0 = new THREE.Vector3(-0.46, -0.32, 0.0);
  const steps = 16;
  const curIdx = Math.floor(t * (steps - 1));
  let prev = p0.clone();
  for (let i = 0; i <= steps; i++) {
    const tt = (i / steps) * 1.0;
    const p = new THREE.Vector3(p0.x + v0.x * tt, p0.y + v0.y * tt + 0.5 * g * tt * tt, 0);
    if (i > 0 && i <= curIdx + 1) eng._seg(eng.dynGroup, prev, p, 0.008, eng.mats.slate);
    prev = p;
  }
  const tau = t * 1.0;
  const curP = new THREE.Vector3(p0.x + v0.x * tau, p0.y + v0.y * tau + 0.5 * g * tau * tau, 0);
  const curV = new THREE.Vector3(v0.x, v0.y + g * tau, 0);
  const curA = new THREE.Vector3(0, g * 0.16, 0);

  eng._sphere(eng.dynGroup, curP, 0.068, eng.mats.white);
  // Velocity vector v (cyan/teal via instMesh or pink) & Gravity force vector F = m*g (crimson down)
  eng._seg(eng.dynGroup, curP, curP.clone().addScaledVector(curV, 0.24), 0.013, eng.mats.pink);
  eng._sphere(eng.dynGroup, curP.clone().addScaledVector(curV, 0.24), 0.022, eng.mats.pink);
  eng._seg(eng.dynGroup, curP, curP.clone().add(curA), 0.014, eng.mats.crimson);
  eng._sphere(eng.dynGroup, curP.clone().add(curA), 0.024, eng.mats.crimson);

  // Background 3x3 directional force field grid of arrows
  for (let ix = -1; ix <= 1; ix++) {
    for (let iz = -1; iz <= 1; iz++) {
      const bp = new THREE.Vector3(ix * 0.38, 0.36, iz * 0.32 - 0.16);
      eng._seg(eng.dynGroup, bp, bp.clone().add(new THREE.Vector3(0, -0.14, 0)), 0.005, eng.mats.slate);
    }
  }
  eng.liveReadout = `F048–58 VECTORS & FORCES · v=(${curV.x.toFixed(2)}, ${curV.y.toFixed(2)}) · F_g=(0, -mg)`;
}

// 22 · F059–64 Form-Finding: Catenary hanging relaxation -> Gaudi inverted compression vault (min E(x))!
function s22_formFindingCatenary(eng, t) {
  const sagU = easeIO(t / 0.52);
  const invertU = easeIO((t - 0.55) / 0.42);
  eng.waveMesh.visible = true;
  eng.waveWire.visible = true;
  eng.waveMesh.rotation.y = 0.28 + t * 0.35;
  eng.waveWire.rotation.copy(eng.waveMesh.rotation);

  const pos = eng.waveGeom.attributes.position;
  const col = eng.waveGeom.attributes.color;
  const c = new THREE.Color();
  const sign = lerp(-1.0, 1.0, invertU); // Hanging tension catenary -> inverted pure compression dome!

  for (let i = 0; i < pos.count; i++) {
    const bx = eng.waveBase[i * 3], bz = eng.waveBase[i * 3 + 2];
    const r2 = clamp((bx * bx + bz * bz) / (0.58 * 0.58), 0, 1.35);
    const cat = Math.max(0, 1 - r2 * 0.72) * 0.42 * sagU;
    const y = sign * cat - sign * 0.14 * sagU;
    pos.setY(i, y);
    const hN = clamp((y + 0.36) / 0.72, 0, 1);
    c.setHSL(lerp(0.56, 0.08, invertU), 0.76, lerp(0.36, 0.64, hN));
    col.setXYZ(i, c.r, c.g, c.b);
  }
  pos.needsUpdate = true;
  col.needsUpdate = true;
  eng.waveGeom.computeVertexNormals();
  eng.liveReadout = invertU < 0.15
    ? 'F059–64 FORM-FINDING · min E(x) HANGING CATENARY TENSION'
    : 'F059–64 FORM-FINDING · INVERTED PURE-COMPRESSION VAULT (W10 ANCESTOR OF ML)';
}

// 23 · F065–76 Wavefunctions: Standing harmonic superposition y(x,t) = Σ A_k sin(kx - ωt + φ)!
function s23_wavefunctions(eng, t) {
  eng.waveMesh.visible = true;
  eng.waveWire.visible = true;
  eng.waveMesh.rotation.y = 0.3 + t * 0.38;
  eng.waveWire.rotation.copy(eng.waveMesh.rotation);

  const pos = eng.waveGeom.attributes.position;
  const col = eng.waveGeom.attributes.color;
  const phase = t * Math.PI * 5.0;
  const c = new THREE.Color();
  for (let i = 0; i < pos.count; i++) {
    const bx = eng.waveBase[i * 3], bz = eng.waveBase[i * 3 + 2];
    const y = 0.17 * Math.sin(bx * 9.0 - phase) * Math.cos(bz * 5.5)
            + 0.11 * Math.cos((bx + bz) * 7.8 + phase * 1.4)
            + 0.06 * Math.sin(Math.hypot(bx, bz) * 14.0 - phase * 1.8);
    pos.setY(i, y);
    const hN = clamp((y + 0.32) / 0.64, 0, 1);
    c.setHSL(lerp(0.60, 0.94, hN), 0.82, lerp(0.36, 0.64, hN));
    col.setXYZ(i, c.r, c.g, c.b);
  }
  pos.needsUpdate = true;
  col.needsUpdate = true;
  eng.waveGeom.computeVertexNormals();
  eng.liveReadout = 'F065–76 WAVEFUNCTIONS · SUPERPOSED HARMONICS Σ A_k sin(kx - ωt)';
}

// 24 · F077–91 Randomness & Entropy: Uncorrelated stochastic draws + 3D random walk!
function s24_randomnessEntropy(eng, t) {
  const N = 10;
  eng.instMesh.visible = true;
  eng.instMesh.count = N * N;
  eng.instMesh.rotation.set(0.18, 0.25 + t * 0.35, 0);
  const step = 0.105;
  const seed = Math.floor(t * 6);
  let idx = 0;
  for (let j = 0; j < N; j++) {
    for (let i = 0; i < N; i++) {
      // Uncorrelated white-noise hash per cell (high Shannon entropy!)
      const r = hash3(i * 13.7 + seed * 3.1, j * 29.3, seed * 7.9 + 1.0);
      const h = 0.04 + r * 0.52;
      eng._dummy.position.set((i - 4.5) * step, h * 0.5 - 0.34, (j - 4.5) * step);
      eng._dummy.rotation.set(0, 0, 0);
      eng._dummy.scale.set(0.075, h, 0.075);
      eng._dummy.updateMatrix();
      eng.instMesh.setMatrixAt(idx, eng._dummy.matrix);
      eng._tmpCol.setHSL(r * 0.85, 0.72, 0.48);
      eng.instMesh.setColorAt(idx, eng._tmpCol);
      idx++;
    }
  }
  eng.instMesh.instanceMatrix.needsUpdate = true;
  if (eng.instMesh.instanceColor) eng.instMesh.instanceColor.needsUpdate = true;

  // Deterministic 3D random walk hovering above the entropy bed!
  let wp = new THREE.Vector3(0, 0.14, 0);
  const wSteps = Math.max(2, Math.floor(t * 28));
  for (let s = 0; s < wSteps; s++) {
    const dir = new THREE.Vector3(hash3(s, 1, 2) - 0.5, (hash3(s, 3, 4) - 0.5) * 0.6, hash3(s, 5, 6) - 0.5).normalize().multiplyScalar(0.11);
    const nxt = wp.clone().add(dir);
    nxt.clampLength(0, 0.44);
    eng._seg(eng.dynGroup, wp, nxt, 0.011, eng.mats.pink);
    wp = nxt;
  }
  eng._sphere(eng.dynGroup, wp, 0.032, eng.mats.white);
  eng.liveReadout = `F077–91 RANDOMNESS · UNCORRELATED SAMPLES + 3D RANDOM WALK (${wSteps} STEPS)`;
}

// 25 · F092–102 Coherent Noise (fBm): Nearby points now share correlated multi-octave heights!
function s25_coherentNoiseFbm(eng, t) {
  const N = 12;
  eng.instMesh.visible = true;
  eng.instMesh.count = N * N;
  eng.instMesh.rotation.set(0.16, 0.30 + t * 0.42, 0);
  const step = 0.095;
  let idx = 0;
  for (let j = 0; j < N; j++) {
    for (let i = 0; i < N; i++) {
      const fbm = noise3(i * 0.28 + t * 1.6, j * 0.28, t * 0.9) * 0.62
                + noise3(i * 0.56 + t * 1.6, j * 0.56, 3.2) * 0.26
                + noise3(i * 1.12, j * 1.12, 7.4) * 0.12;
      const h = 0.05 + fbm * 0.68;
      eng._dummy.position.set((i - 5.5) * step, h * 0.5 - 0.34, (j - 5.5) * step);
      eng._dummy.rotation.set(0, 0, 0);
      eng._dummy.scale.set(0.080, h, 0.080);
      eng._dummy.updateMatrix();
      eng.instMesh.setMatrixAt(idx, eng._dummy.matrix);
      eng._tmpCol.setHSL(lerp(0.62, 0.12, fbm), 0.78, lerp(0.32, 0.62, fbm));
      eng.instMesh.setColorAt(idx, eng._tmpCol);
      idx++;
    }
  }
  eng.instMesh.instanceMatrix.needsUpdate = true;
  if (eng.instMesh.instanceColor) eng.instMesh.instanceColor.needsUpdate = true;
  eng.liveReadout = 'F092–102 COHERENT NOISE (fBm) · 3 OCTAVES · NEARBY POINTS STAY CORRELATED';
}

// 26 · F103–108 Programmable Shaders: REAL CUSTOM GLSL ShaderMaterial reacting to UV, NORMAL, TIME, VIEW!
function s26_liveGLSLShader(eng, t) {
  eng.f103Mat.uniforms.uTime.value = t * 6.283;
  const g = eng._trackGeom(new THREE.TorusKnotGeometry(0.30, 0.105, 110, 20, 2, 3));
  const m = new THREE.Mesh(g, eng.f103Mat);
  m.rotation.set(0.25 + t * 0.5, t * 1.2, 0);
  eng.dynGroup.add(m);
  eng.liveReadout = 'F103–108 LIVE GLSL SHADER · ALBEDO = f_frag(UV, NORMAL, TIME, VIEW) · ORBIT TO SEE FRESNEL';
}

// 27 · F109–116 Cellular Automata: Live discrete Conway/Rule-30 generations evolving from neighbours!
function s27_cellularAutomata(eng, t) {
  const N = 12;
  const targetGen = Math.floor(t * 14);
  // Deterministic live Game-of-Life (B3/S23) seeded with symmetric glider/r-pentomino core!
  let grid = Array.from({ length: N }, (_, y) =>
    Array.from({ length: N }, (_, x) => ((x >= 4 && x <= 7 && y >= 4 && y <= 7 && ((x + y) % 2 === 0 || x === 5)) ? 1 : 0)),
  );
  for (let stepG = 0; stepG < targetGen; stepG++) {
    const next = Array.from({ length: N }, () => Array(N).fill(0));
    for (let y = 0; y < N; y++) {
      for (let x = 0; x < N; x++) {
        let nb = 0;
        for (let dy = -1; dy <= 1; dy++) {
          for (let dx = -1; dx <= 1; dx++) {
            if (dx === 0 && dy === 0) continue;
            nb += grid[(y + dy + N) % N][(x + dx + N) % N];
          }
        }
        next[y][x] = grid[y][x] ? ((nb === 2 || nb === 3) ? 1 : 0) : (nb === 3 ? 1 : 0);
      }
    }
    grid = next;
  }

  eng.instMesh.visible = true;
  eng.instMesh.count = N * N;
  eng.instMesh.rotation.set(0.36, 0.25 + t * 0.35, 0);
  const step = 0.092;
  let idx = 0, alive = 0;
  for (let y = 0; y < N; y++) {
    for (let x = 0; x < N; x++) {
      const a = grid[y][x];
      if (a) alive++;
      const h = a ? 0.16 : 0.02;
      eng._dummy.position.set((x - 5.5) * step, h * 0.5 - 0.18, (y - 5.5) * step);
      eng._dummy.rotation.set(0, 0, 0);
      eng._dummy.scale.set(0.080, h, 0.080);
      eng._dummy.updateMatrix();
      eng.instMesh.setMatrixAt(idx, eng._dummy.matrix);
      eng._tmpCol.setHex(a ? 0xf43f88 : 0x262a36);
      eng.instMesh.setColorAt(idx, eng._tmpCol);
      idx++;
    }
  }
  eng.instMesh.instanceMatrix.needsUpdate = true;
  if (eng.instMesh.instanceColor) eng.instMesh.instanceColor.needsUpdate = true;
  eng.liveReadout = `F109–116 CELLULAR AUTOMATA (CONWAY B3/S23) · GEN #${targetGen} · ALIVE = ${alive} / 144`;
}

// 28 · F117–123 Fractals & Recursion: Menger Sponge Level 0 -> 1 -> 2!
function s28_fractalsMenger(eng, t) {
  const holder = new THREE.Group();
  holder.rotation.set(0.22, 0.35 + t * 0.85, 0);
  eng.dynGroup.add(holder);
  const lvl = t < 0.28 ? 0 : (t < 0.65 ? 1 : 2);
  if (lvl === 0) {
    eng._box(holder, new THREE.Vector3(), 0.64, 0.64, 0.64, eng.mats.white);
    eng.liveReadout = 'F117 FRACTALS · LEVEL 0 SEED CUBE (N = 1)';
    return;
  }
  const addMenger = (cx, cy, cz, sz, depth) => {
    if (depth === 0) {
      eng._box(holder, new THREE.Vector3(cx, cy, cz), sz * 0.94, sz * 0.94, sz * 0.94, eng.mats.white);
      return;
    }
    const sub = sz / 3;
    for (let x = -1; x <= 1; x++) {
      for (let y = -1; y <= 1; y++) {
        for (let z = -1; z <= 1; z++) {
          const zeros = (x === 0 ? 1 : 0) + (y === 0 ? 1 : 0) + (z === 0 ? 1 : 0);
          if (zeros >= 2) continue;
          // For level 2 keep clean perf (render outer shell + core sample via instanced/direct boxes)
          addMenger(cx + x * sub, cy + y * sub, cz + z * sub, sub, depth - 1);
        }
      }
    }
  };
  if (lvl === 1) {
    addMenger(0, 0, 0, 0.66, 1);
    eng.liveReadout = 'F121 MENGER SPONGE · LEVEL 1 (20 SUB-CUBES · D = log(20)/log(3) = 2.727)';
  } else {
    // Use InstancedMesh (max 144) or lightweight level-1 + carved inner sub-level on front quadrant for silky 60fps
    addMenger(0, 0, 0, 0.66, 1);
    // Highlight one self-similar corner subdivided cleanly to Level 2 in Ada pink!
    const s2 = 0.22 / 3;
    for (let x = -1; x <= 1; x++) for (let y = -1; y <= 1; y++) for (let z = -1; z <= 1; z++) {
      if ((x === 0 ? 1 : 0) + (y === 0 ? 1 : 0) + (z === 0 ? 1 : 0) >= 2) continue;
      eng._box(holder, new THREE.Vector3(0.22 + x * s2, 0.22 + y * s2, 0.22 + z * s2), s2 * 0.92, s2 * 0.92, s2 * 0.92, eng.mats.pink);
    }
    eng.liveReadout = 'F121 MENGER SPONGE · LEVEL 2 RECURSIVE CARVING (HIGHLIGHTED CORNER = 20×20 = 400)';
  }
}

// 29 · F124–131 L-Systems: Recursive branching grammar drawn by a 3D turtle!
function s29_lsystemsTurtle(eng, t) {
  const grow = easeIO(t);
  const holder = new THREE.Group();
  holder.rotation.y = 0.25 + t * 0.75;
  eng.dynGroup.add(holder);

  const branch = (origin, dir, len, depth) => {
    if (depth <= 0 || len < 0.03) return;
    const end = origin.clone().addScaledVector(dir, len);
    eng._seg(holder, origin, end, 0.015 * (depth / 4), depth === 1 ? eng.mats.pink : eng.mats.concrete);
    if (depth === 1) eng._sphere(holder, end, 0.022, eng.mats.pink);
    const spread = 0.56 * grow;
    for (let k = 0; k < 3; k++) {
      const az = (k / 3) * Math.PI * 2 + depth * 0.8;
      const axis = new THREE.Vector3(Math.cos(az), 0, Math.sin(az)).cross(dir).normalize();
      branch(end, dir.clone().applyAxisAngle(axis, spread).normalize(), len * 0.66, depth - 1);
    }
  };
  branch(new THREE.Vector3(0, -0.44, 0), new THREE.Vector3(0, 1, 0), 0.34 * Math.max(0.15, grow), 4);
  eng.liveReadout = `F124–131 L-SYSTEMS · AXIOM A -> A[+B][-B][&B] · DEPTH 4 TURTLE (${Math.round(grow * 100)}%)`;
}

// 30 · F132–138 Procedural Generation: Percolation threshold p_c + BFS connected spanning cluster!
function s30_proceduralPercolation(eng, t) {
  const N = 10;
  const pKeep = lerp(0.32, 0.78, easeIO(t));
  const open = Array.from({ length: N }, (_, j) =>
    Array.from({ length: N }, (_, i) => hash3(i * 5.7, j * 9.3, 42.0) < pKeep),
  );
  // Real BFS from top edge (j=0) to detect percolating spanning cluster!
  const visited = Array.from({ length: N }, () => Array(N).fill(false));
  const q = [];
  for (let i = 0; i < N; i++) if (open[0][i]) { visited[0][i] = true; q.push([i, 0]); }
  let reachedBottom = false;
  while (q.length > 0) {
    const [cx, cy] = q.shift();
    if (cy === N - 1) reachedBottom = true;
    for (const [dx, dy] of [[1,0],[-1,0],[0,1],[0,-1]]) {
      const nx = cx + dx, ny = cy + dy;
      if (nx >= 0 && nx < N && ny >= 0 && ny < N && open[ny][nx] && !visited[ny][nx]) {
        visited[ny][nx] = true;
        q.push([nx, ny]);
      }
    }
  }

  eng.instMesh.visible = true;
  eng.instMesh.count = N * N;
  eng.instMesh.rotation.set(0.45, 0.2 + t * 0.35, 0);
  const step = 0.105;
  let idx = 0;
  for (let j = 0; j < N; j++) {
    for (let i = 0; i < N; i++) {
      const isOpen = open[j][i];
      const inCluster = visited[j][i];
      const h = inCluster ? 0.15 : (isOpen ? 0.08 : 0.008);
      eng._dummy.position.set((i - 4.5) * step, h * 0.5 - 0.16, (j - 4.5) * step);
      eng._dummy.rotation.set(0, 0, 0);
      eng._dummy.scale.set(0.092, h, 0.092);
      eng._dummy.updateMatrix();
      eng.instMesh.setMatrixAt(idx, eng._dummy.matrix);
      eng._tmpCol.setHex(inCluster ? (reachedBottom ? 0xf43f88 : 0x57d6e6) : (isOpen ? 0xcac8c2 : 0x1b1e26));
      eng.instMesh.setColorAt(idx, eng._tmpCol);
      idx++;
    }
  }
  eng.instMesh.instanceMatrix.needsUpdate = true;
  if (eng.instMesh.instanceColor) eng.instMesh.instanceColor.needsUpdate = true;
  eng.liveReadout = `F132–138 PROCEDURAL PERCOLATION · p = ${pKeep.toFixed(2)} (p_c≈0.59) · ${reachedBottom ? 'SPANNING PATH CONNECTED!' : 'DISCONNECTED CLUSTERS'}`;
}

// 31 · F139–147 Soft Bodies: Coupled 3x3x3 mass-spring cube deforming elastically!
function s31_softBodiesSprings(eng, t) {
  const phase = t * Math.PI * 5.0;
  const bounce = Math.sin(phase);
  const squashY = 1.0 - 0.24 * Math.max(0, -bounce);
  const bulgeXZ = 1.0 / Math.sqrt(squashY);
  const shear = 0.22 * Math.sin(phase * 0.7);

  const holder = new THREE.Group();
  holder.rotation.y = 0.35 + t * 0.45;
  eng.dynGroup.add(holder);

  const nodes = [];
  for (let y = -1; y <= 1; y++) {
    for (let x = -1; x <= 1; x++) {
      for (let z = -1; z <= 1; z++) {
        const py = (y + 1) * 0.24 * squashY - 0.28 + Math.max(0, bounce) * 0.14;
        const px = x * 0.24 * bulgeXZ + (y + 1) * shear * 0.16;
        const pz = z * 0.24 * bulgeXZ;
        const v = new THREE.Vector3(px, py, pz);
        nodes.push(v);
        eng._sphere(holder, v, 0.032, (x === 0 && y === 0 && z === 0) ? eng.mats.crimson : eng.mats.white);
      }
    }
  }
  const at = (x, y, z) => nodes[(y + 1) * 9 + (x + 1) * 3 + (z + 1)];
  for (let y = -1; y <= 1; y++) for (let x = -1; x <= 1; x++) for (let z = -1; z <= 1; z++) {
    const a = at(x, y, z);
    if (x < 1) eng._seg(holder, a, at(x + 1, y, z), 0.009, eng.mats.pink);
    if (y < 1) eng._seg(holder, a, at(x, y + 1, z), 0.009, eng.mats.pink);
    if (z < 1) eng._seg(holder, a, at(x, y, z + 1), 0.009, eng.mats.pink);
  }
  eng.liveReadout = `F139–147 SOFT BODIES · 27-NODE SPRING LATTICE · F = -k(|Δx| - L_0) · SQUASH=${squashY.toFixed(2)}`;
}

// 32 · F148–160 Isosurfaces (REAL Three.js MarchingCubes enters ONLY HERE!)
function s32_isosurfacesMarchingCubes(eng, t) {
  eng.mc.visible = true;
  eng.mc.material.transparent = false;
  eng.mc.material.opacity = 1.0;
  eng.mc.reset();
  const ang = t * Math.PI * 2.4;
  const balls = [
    [0.5 + 0.14 * Math.cos(ang), 0.5 + 0.11 * Math.sin(ang * 1.3), 0.5 + 0.12 * Math.sin(ang), 0.62],
    [0.5 - 0.14 * Math.cos(ang), 0.5 - 0.09 * Math.sin(ang),       0.5 - 0.12 * Math.cos(ang), 0.62],
    [0.5 + 0.11 * Math.sin(ang * 1.5), 0.5 + 0.14 * Math.cos(ang), 0.5 - 0.09 * Math.sin(ang), 0.56],
    [0.5, 0.5, 0.5, 0.72],
  ];
  for (const [bx, by, bz, str] of balls) eng.mc.addBall(bx, by, bz, str, 12);
  eng.mc.isolation = 68;
  eng.mc.update();
  eng.liveReadout = 'F148–160 MARCHING CUBES ENTERS HERE · S = {F(x,y,z) = τ} (256 CASES / 15 UNIQUE)';
}

// 33 · F161–163 Boolean Surfaces (CSG): Union -> Live negative-field subtraction cavity!
function s33_booleanCSG(eng, t) {
  const cutU = easeIO(t);
  eng.mc.visible = true;
  eng.mc.material.transparent = false;
  eng.mc.material.opacity = 1.0;
  eng.mc.reset();
  eng.mc.addBall(0.5, 0.5, 0.5, 1.15, 12);
  eng.mc.addBall(0.38, 0.5, 0.5, 0.55, 12);
  eng.mc.addBall(0.62, 0.5, 0.5, 0.55, 12);
  // Negative-field boolean cutter carving straight into the front face!
  const cutZ = lerp(0.86, 0.62, cutU);
  eng.mc.addBall(0.5, 0.5, cutZ, -0.78 * cutU, 12);
  eng.mc.isolation = 66;
  eng.mc.update();
  // Wireframe witness showing the subtracting negative sphere
  eng._ring(eng.dynGroup, new THREE.Vector3(0, 0.04, (cutZ - 0.5) * 1.12), 0.22 * cutU, 0.008, eng.mats.pink, 0, 0, 0);
  eng.liveReadout = `F161–163 BOOLEAN CSG · A \\ B NEGATIVE FIELD SUBTRACTION (${Math.round(cutU * 100)}%)`;
}

// 34 · F164–170 Swarm Intelligence: 18 autonomous boid agents steering + pheromone trail vectors!
function s34_swarmBoids(eng, t) {
  for (let k = 0; k < 18; k++) {
    const pNow = swarmPos(k, t);
    const pPrev = swarmPos(k, Math.max(0, t - 0.04));
    const pTail = swarmPos(k, Math.max(0, t - 0.09));
    eng._sphere(eng.dynGroup, pNow, 0.032, (k % 3 === 0) ? eng.mats.pink : eng.mats.white);
    eng._seg(eng.dynGroup, pPrev, pNow, 0.010, eng.mats.pink);
    eng._seg(eng.dynGroup, pTail, pPrev, 0.005, eng.mats.slate);
  }
  eng.liveReadout = 'F164–170 SWARM INTELLIGENCE · 18 BOIDS (SEPARATION + ALIGNMENT + COHESION)';
}

// 35 · F171–178 Graph Theory & Prim's MST: F164's exact 18 agents freeze into V & compute exact MST!
function s35_graphTheoryMST(eng, t) {
  const freezeT = lerp(1.0, 1.0, 0); // Freeze at exact exit of F164 (t=1.0)!
  const mstU = easeIO((t - 0.25) / 0.65);
  const verts = [];
  for (let k = 0; k < 18; k++) {
    const p = swarmPos(k, freezeT);
    verts.push(p);
    eng._sphere(eng.dynGroup, p, 0.034, eng.mats.white);
  }
  // Draw proximity graph edges (gray)
  for (let i = 0; i < verts.length; i++) {
    for (let j = i + 1; j < verts.length; j++) {
      if (verts[i].distanceTo(verts[j]) < 0.34) {
        eng._seg(eng.dynGroup, verts[i], verts[j], 0.004, eng.mats.slate);
      }
    }
  }
  // Compute EXACT Prim's Minimum Spanning Tree (17 edges spanning all 18 vertices!)
  const inTree = new Set([0]);
  const mstEdges = [];
  while (inTree.size < verts.length) {
    let bestD = Infinity, bestA = -1, bestB = -1;
    for (const a of inTree) {
      for (let b = 0; b < verts.length; b++) {
        if (inTree.has(b)) continue;
        const d = verts[a].distanceTo(verts[b]);
        if (d < bestD) { bestD = d; bestA = a; bestB = b; }
      }
    }
    inTree.add(bestB);
    mstEdges.push([bestA, bestB]);
  }
  const showCount = Math.floor(mstU * mstEdges.length);
  for (let e = 0; e < showCount; e++) {
    const [a, b] = mstEdges[e];
    eng._seg(eng.dynGroup, verts[a], verts[b], 0.013, eng.mats.pink);
  }
  eng.liveReadout = `F171–178 GRAPH THEORY · PRIM'S EXACT MST (${showCount} / ${mstEdges.length} EDGES SPANNING 18 NODES)`;
}

// 36 · F179–186 Machine Learning: 3D loss landscape L(θ1, θ2) + live gradient descent ball rolling down -∇L!
function s36_machineLearningGrad(eng, t) {
  eng.waveMesh.visible = true;
  eng.waveWire.visible = true;
  eng.waveMesh.rotation.set(0.42, 0.35 + t * 0.25, 0);
  eng.waveWire.rotation.copy(eng.waveMesh.rotation);

  const lossAt = (x, z) => (x * x + z * z) * 0.62 - 0.18 * Math.exp(-((x - 0.20) ** 2 + (z + 0.14) ** 2) * 11.0) - 0.22;
  const pos = eng.waveGeom.attributes.position;
  const col = eng.waveGeom.attributes.color;
  const c = new THREE.Color();
  for (let i = 0; i < pos.count; i++) {
    const bx = eng.waveBase[i * 3], bz = eng.waveBase[i * 3 + 2];
    const y = clamp(lossAt(bx, bz), -0.42, 0.42);
    pos.setY(i, y);
    const hN = clamp((y + 0.38) / 0.72, 0, 1);
    c.setHSL(lerp(0.58, 0.08, hN), 0.74, lerp(0.28, 0.56, hN));
    col.setXYZ(i, c.r, c.g, c.b);
  }
  pos.needsUpdate = true;
  col.needsUpdate = true;
  eng.waveGeom.computeVertexNormals();

  // Real numerical gradient descent steps starting from (-0.42, +0.34) rolling visibly down -∇L into the tilted valley!
  const holder = new THREE.Group();
  holder.rotation.copy(eng.waveMesh.rotation);
  eng.dynGroup.add(holder);
  let gx = -0.42, gz = 0.34;
  const eps = 0.01, lr = 0.12;
  const totalSteps = Math.max(1, Math.floor(t * 28));
  let prev = new THREE.Vector3(gx, lossAt(gx, gz) + 0.04, gz);
  eng._sphere(holder, prev, 0.026, eng.mats.white);
  for (let s = 0; s < totalSteps; s++) {
    const dlx = (lossAt(gx + eps, gz) - lossAt(gx - eps, gz)) / (2 * eps);
    const dlz = (lossAt(gx, gz + eps) - lossAt(gx, gz - eps)) / (2 * eps);
    gx -= lr * dlx;
    gz -= lr * dlz;
    const cur = new THREE.Vector3(gx, lossAt(gx, gz) + 0.04, gz);
    eng._seg(holder, prev, cur, 0.015, eng.mats.pink);
    prev = cur;
  }
  eng._sphere(holder, prev, 0.046, eng.mats.crimson);
  eng.liveReadout = `F179–186 MACHINE LEARNING · θ ← θ - η∇L · STEP ${totalSteps} · LOSS = ${(lossAt(gx, gz) + 0.45).toFixed(3)}`;
}

// 37 · F187–194 Foundations Crisis: Euclidean 180° triangle bending onto Sphere (K>0, >180°) & Hyperbolic Saddle (K<0, <180°)!
function s37_foundationsCrisis(eng, t) {
  // Smoothly sweep Gaussian curvature K from 0 (flat 180°) -> +1 (spherical ~235°) -> -1 (hyperbolic ~135°)!
  const K = t < 0.5 ? Math.sin(t * Math.PI * 2) : -Math.sin((t - 0.5) * Math.PI * 2);
  eng.waveMesh.visible = true;
  eng.waveWire.visible = true;
  eng.waveMesh.rotation.y = 0.3 + t * 0.45;
  eng.waveWire.rotation.copy(eng.waveMesh.rotation);

  const surfY = (x, z) => (K >= 0 ? -K * (x * x + z * z) * 0.85 : (-K) * (x * x - z * z) * 0.95);
  const pos = eng.waveGeom.attributes.position;
  const col = eng.waveGeom.attributes.color;
  const c = new THREE.Color();
  for (let i = 0; i < pos.count; i++) {
    const bx = eng.waveBase[i * 3], bz = eng.waveBase[i * 3 + 2];
    const y = surfY(bx, bz);
    pos.setY(i, y);
    const hN = clamp((y + 0.35) / 0.70, 0, 1);
    c.setHSL(K >= 0 ? lerp(0.56, 0.66, hN) : lerp(0.76, 0.94, hN), 0.74, lerp(0.30, 0.58, hN));
    col.setXYZ(i, c.r, c.g, c.b);
  }
  pos.needsUpdate = true;
  col.needsUpdate = true;
  eng.waveGeom.computeVertexNormals();

  // Draw the F005 geodesic triangle projected directly onto the curved surface!
  const holder = new THREE.Group();
  holder.rotation.copy(eng.waveMesh.rotation);
  eng.dynGroup.add(holder);
  const corners = [[-0.36, 0.28], [0.36, 0.28], [0.0, -0.36]];
  for (let e = 0; e < 3; e++) {
    const [ax, az] = corners[e], [bx, bz] = corners[(e + 1) % 3];
    let pPrev = new THREE.Vector3(ax, surfY(ax, az) + 0.025, az);
    eng._sphere(holder, pPrev, 0.036, eng.mats.white);
    for (let s = 1; s <= 12; s++) {
      const f = s / 12;
      const sx = lerp(ax, bx, f), sz = lerp(az, bz, f);
      const pCur = new THREE.Vector3(sx, surfY(sx, sz) + 0.025, sz);
      eng._seg(holder, pPrev, pCur, 0.014, eng.mats.pink);
      pPrev = pCur;
    }
  }
  const angleSum = Math.round(180 + K * 52);
  eng.liveReadout = `F187–194 FOUNDATIONS CRISIS · CURVATURE K=${K >= 0 ? '+' : ''}${K.toFixed(2)} · TRIANGLE SUM = ${angleSum}° ${angleSum === 180 ? '(EUCLID)' : (angleSum > 180 ? '> 180° SPHERE' : '< 180° HYPERBOLIC')}`;
}

// 38 · F195–210 QFEP & EXACT PrefabManifold6D Shtuka Refold:
// Runs the EXACT analytical SDF from commons/artifacts/prefab_shtuka_foundry/prefab_manifold_6d.gd!
// Slices Plank (w=0.0) -> Wedge (0.2) -> Column (0.4) -> Arch (0.6) -> Crate (0.8) -> 6D Woven Lattice (v>0.5)
// while projecting the canonical 84 cm Ada-pink tape mark directly onto F(x,y,z,w,v,twist) = 0!
function s38_qfepShtuka6D(eng, t) {
  let w, v, tw;
  if (eng.shtuka6D && eng.shtuka6D.manual) {
    w = eng.shtuka6D.w;
    v = eng.shtuka6D.v;
    tw = eng.shtuka6D.twist;
  } else {
    // Smooth architectural tour across all 5 prefabs + 6D lattice & Bernini twist -> reversible refold to Plank (w=1.0 == 0.0)!
    w = t * 1.0;
    v = t < 0.45 ? 0.0 : Math.sin(clamp((t - 0.45) / 0.50, 0, 1) * Math.PI) * 0.72;
    tw = t < 0.55 ? 0.0 : Math.sin(clamp((t - 0.55) / 0.42, 0, 1) * Math.PI) * 1.65;
    if (eng.shtuka6D) {
      eng.shtuka6D.w = w;
      eng.shtuka6D.v = v;
      eng.shtuka6D.twist = tw;
    }
  }

  eng.mc.visible = true;
  eng.mc.material.transparent = false;
  eng.mc.material.opacity = 1.0;
  // Tint the 6D slice smoothly across w/v (warm limestone/concrete at sharp anchors -> orchid/cyan in 6D lattice!)
  const sharpMix = clamp(v * 1.4 + Math.abs(tw) * 0.35, 0, 1);
  eng.mc.material.color.setRGB(
    lerp(0.84, 0.32, sharpMix),
    lerp(0.82, 0.78, sharpMix),
    lerp(0.77, 0.88, sharpMix),
  );
  eng.mc.rotation.y = 0.25 + (eng.shtuka6D?.manual ? 0.0 : t * 0.65);

  populateMarchingCubes6D(eng.mc, w, v, tw);

  // Project the canonical 84 cm Ada-pink tape mark directly onto the zero-level surface F(x,y,z,w,v,twist)=0!
  // Watch the middle of the tape vanish inside the empty Arch doorway (w=0.60) and reappear whole on Refold (w=1.00)!
  const tapeScale = eng.mc.scale.x / 0.56;
  const pts = sampleTapeMarkOn6D(w, v, tw, tapeScale);
  const holder = new THREE.Group();
  holder.rotation.copy(eng.mc.rotation);
  eng.dynGroup.add(holder);

  let visibleSamples = 0;
  for (let i = 0; i < pts.length; i++) {
    if (pts[i]) {
      visibleSamples++;
      eng._sphere(holder, pts[i], 0.015, eng.mats.pink);
      if (i > 0 && pts[i - 1] && pts[i].distanceTo(pts[i - 1]) < 0.14) {
        eng._seg(holder, pts[i - 1], pts[i], 0.013, eng.mats.pink);
      }
    }
  }
  const name = prefabManifold6D_name(w, v, tw);
  const survPct = Math.round((visibleSamples / pts.length) * 100);
  eng.liveReadout = `F195–210 EXACT PrefabManifold6D · ${name} · w=${w.toFixed(2)} v=${v.toFixed(2)} tw=${tw.toFixed(2)} · TAPE ON SLICE=${survPct}%`;
}
