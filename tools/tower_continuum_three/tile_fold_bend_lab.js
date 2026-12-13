import * as THREE from 'three';

/**
 * Interactive 3D TILE · FOLD · BEND Curvature & Integer Quantization Lab
 *
 * Directly visualizes the Core Lean 4 theorems proved in `formal/TileFoldBendLaws.lean`:
 *   1. Three-Phase Regular Curvature (`k = 3..9` equilateral triangles around a vertex):
 *      - k = 3, 4, 5  (d = +3, +2, +1; K > 0): FOLD into Tetrahedron, Octahedron, Icosahedron (∑d = +12)
 *      - k = 6        (d = 0;          K = 0): TILE flat Euclidean 2D plane (zero defect)
 *      - k = 7, 8, 9  (d = -1, -2, -3; K < 0): HYPERBOLIC BEND (exact isometric {3,k} crochet coral saddles!)
 *   2. Torus Portal Balance (`torus_balances_fold_and_bend`, χ = 0):
 *      - Outer positive folds (+K, Ada pink) cancel inner hyperbolic saddles (-K, cyan) to exact 0.
 *   3. Signed Integer Machine (`every_integer_is_a_fold_tile_bend_mesh`):
 *      - Every integer z ∈ ℤ is built physically from {5 (+1 fold), 6 (0 tile), 7 (-1 bend)} quanta.
 */

const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
const lerp = (a, b, t) => a + (b - a) * t;
const easeIO = (x) => {
  const t = clamp(x, 0, 1);
  return t * t * (3 - 2 * t);
};

// Shared visual palette aligned with Ada Research's exhibition grammar
const COL_FOLD = new THREE.Color(0xf43f88);     // Ada pink (+d, K > 0)
const COL_FOLD_DEEP = new THREE.Color(0xe61e34);// Crimson accent
const COL_TILE = new THREE.Color(0xf2f0eb);     // Off-white bone (0, K = 0)
const COL_BEND = new THREE.Color(0x45c8d8);     // Hyperbolic cyan (-d, K < 0)
const COL_BEND_DEEP = new THREE.Color(0x2a88c8);// Deep saddle blue

export const TFB_PRESETS = [
  {
    id: 'k3', submode: 'vertex', k: 3, label: 'k=3 · FOLD (+3)',
    floor: 'F006 · TETRAHEDRON {3,3}',
    regime: 'FOLD · K > 0',
    defect: '+3 per vertex (180° gap)',
    formula: 'Δ(3,3) = 4 - (3-2)(3-2) = +3 > 0   |   4 × (+3) = +12 = 6·χ(S²)',
    note: '3 equilateral triangles sum to 180° (180° deficit). Closing the gap lifts the flat net into a rigid 3D Tetrahedron (Cauchy-locked).',
  },
  {
    id: 'k4', submode: 'vertex', k: 4, label: 'k=4 · FOLD (+2)',
    floor: 'F008 · OCTAHEDRON {3,4}',
    regime: 'FOLD · K > 0',
    defect: '+2 per vertex (120° gap)',
    formula: 'Δ(3,4) = 4 - (3-2)(4-2) = +2 > 0   |   6 × (+2) = +12 = 6·χ(S²)',
    note: '4 triangles sum to 240° (120° deficit). Folding the 2-ring net closes an exact regular Octahedron — total defect still locked at +12.',
  },
  {
    id: 'k5', submode: 'vertex', k: 5, label: 'k=5 · FOLD (+1)',
    floor: 'F008 · ICOSAHEDRON {3,5}',
    regime: 'FOLD · K > 0',
    defect: '+1 per vertex (60° gap)',
    formula: 'Δ(3,5) = 4 - (3-2)(5-2) = +1 > 0   |   12 × (+1) = +12 = 6·χ(S²)',
    note: '5 triangles sum to 300° — the smallest positive quantum (+1). Twelve +1 fold vertices close the Icosahedron (sphere_requires_fold).',
  },
  {
    id: 'k6', submode: 'vertex', k: 6, label: 'k=6 · TILE (0)',
    floor: 'F028 / F044 · FLAT EUCLIDEAN {3,6}',
    regime: 'TILE · K = 0',
    defect: '0 per vertex (360° flat)',
    formula: 'Δ(3,6) = 4 - (3-2)(6-2) = 0   |   defect6(6) = 0 (additive identity)',
    note: '6 triangles sum to 360° exactly — zero defect, zero lift, zero buckle. The fragile K = 0 plane where the 17 wallpaper groups live.',
  },
  {
    id: 'k7', submode: 'vertex', k: 7, label: 'k=7 · BEND (−1)',
    floor: 'F188 · HYPERBOLIC CROCHET {3,7}',
    regime: 'HYPERBOLIC BEND · K < 0',
    defect: '−1 per vertex (60° excess)',
    formula: 'Δ(3,7) = 4 - (3-2)(7-2) = -1 < 0   |   defect6(7) = -1 (additive inverse of k=5!)',
    note: '7 triangles sum to 420° — 60° TOO MUCH material to lie flat! Exact edge-length relaxation forces the sheet to buckle into a hyperbolic saddle.',
  },
  {
    id: 'k8', submode: 'vertex', k: 8, label: 'k=8 · BEND (−2)',
    floor: 'F188 · CROCHET CORAL REEF {3,8}',
    regime: 'HYPERBOLIC BEND · K < 0',
    defect: '−2 per vertex (120° excess)',
    formula: 'Δ(3,8) = 4 - (3-2)(8-2) = -2 < 0   |   exponential perimeter growth',
    note: '8 equilateral triangles around every interior vertex: perimeter grows exponentially, ruffling into a true isometric Crochet Coral Reef.',
  },
  {
    id: 'k9', submode: 'vertex', k: 9, label: 'k=9 · BEND (−3)',
    floor: 'F188 · DEEP RUFFLE {3,9}',
    regime: 'HYPERBOLIC BEND · K < 0',
    defect: '−3 per vertex (180° excess)',
    formula: 'Δ(3,9) = 4 - (3-2)(9-2) = -3 < 0   |   infinitely_many_hyperbolic_bends',
    note: '9 triangles per vertex (540°!). Unlike the 5 finite Platonic folds and 3 flat tilings, hyperbolic bending continues forever (k = 7, 8, 9, ...).',
  },
  {
    id: 'torus', submode: 'torus', k: 6, label: '5 + 7 = 0 · TORUS PORTAL',
    floor: 'F011 / F188 · TORUS BALANCE (χ = 0)',
    regime: 'FOLD (+) + BEND (−) = 0',
    defect: '∑ d_v = (+K outer) + (−K inner) = 0',
    formula: 'discrete_gauss_bonnet: ∑(6 - deg v) = 6·χ(T²) = 0   (torus_balances_fold_and_bend)',
    note: 'A Portal Loop (genus g = 1, χ = 0): every positive pink fold on the outer rim is forced by topology to cancel an inner cyan hyperbolic saddle.',
  },
  {
    id: 'integers', submode: 'integers', k: 6, label: 'ℤ MACHINE (+1 / 0 / −1)',
    floor: 'LEAN 4 · SIGNED INTEGERS FROM GEOMETRY',
    regime: 'ℤ = FOLD (+) · TILE (0) · BEND (−)',
    defect: 'totalDefect(degs) = z ∈ ℤ',
    formula: 'every_integer_is_a_fold_tile_bend_mesh: ∀ z : ℤ, ∃ mesh ⊆ {5,6,7}, ∑(6 - k) = z',
    note: 'Add +1 fold cones (k=5), 0 flat tiles (k=6), and -1 hyperbolic saddles (k=7). Gluing meshes is integer addition; +1 and -1 annihilate to 0.',
  },
];

// ============================================================================
// EXACT COMBINATORIAL & ISOMETRIC EQUILATERAL MESH SOLVER FOR {3, k} (k = 3..9)
// ============================================================================
const MESH_CACHE = new Map();

function buildCombinatorialMesh(k, edgeLen = 0.34) {
  const key = `${k}_${edgeLen.toFixed(3)}`;
  if (MESH_CACHE.has(key)) return MESH_CACHE.get(key);

  const L = edgeLen;
  const verts = [];    // THREE.Vector3[] (isometric 3D embedded positions)
  const flatVerts = [];// THREE.Vector3[] (flat 2D star / opened pre-fold reference)
  const faces = [];    // [a, b, c][]
  const faceRing = []; // 0 = inner star around center, 1 = outer ring / closing body
  const edgeSet = new Map();
  const addEdge = (a, b) => {
    const i = Math.min(a, b), j = Math.max(a, b);
    const ek = `${i}_${j}`;
    if (!edgeSet.has(ek)) edgeSet.set(ek, [i, j]);
  };
  const addFace = (a, b, c, ring) => {
    faces.push([a, b, c]);
    faceRing.push(ring);
    addEdge(a, b); addEdge(b, c); addEdge(c, a);
  };

  if (k === 3) {
    // EXACT REGULAR TETRAHEDRON {3,3}: V=4, E=6, F=4
    const R = L / Math.sqrt(3);
    const H = L * Math.sqrt(2 / 3);
    verts.push(new THREE.Vector3(0, H * 0.62, 0)); // 0: apex
    for (let i = 0; i < 3; i++) {
      const ang = (i * 2 * Math.PI) / 3;
      verts.push(new THREE.Vector3(R * Math.cos(ang), -H * 0.38, R * Math.sin(ang)));
    }
    // Flat projection reference (smoothly lifts into exact 3D Tetrahedron with zero self-intersection)
    for (const v of verts) flatVerts.push(new THREE.Vector3(v.x * 1.25, 0, v.z * 1.25));
    addFace(0, 1, 2, 0);
    addFace(0, 2, 3, 0);
    addFace(0, 3, 1, 0);
    addFace(1, 3, 2, 1); // closing base face
  } else if (k === 4) {
    // EXACT REGULAR OCTAHEDRON {3,4}: V=6, E=12, F=8
    const R = L / Math.SQRT2;
    const H = R;
    verts.push(new THREE.Vector3(0, H, 0)); // 0: top apex
    for (let i = 0; i < 4; i++) {
      const ang = (i * Math.PI) / 2 + Math.PI / 4;
      verts.push(new THREE.Vector3(R * Math.cos(ang), 0, R * Math.sin(ang)));
    }
    verts.push(new THREE.Vector3(0, -H, 0)); // 5: bottom apex
    for (const v of verts) flatVerts.push(new THREE.Vector3(v.x * 1.2, 0, v.z * 1.2));
    for (let i = 0; i < 4; i++) {
      const a = 1 + i, b = 1 + ((i + 1) % 4);
      addFace(0, a, b, 0);
      addFace(5, b, a, 1);
    }
  } else if (k === 5) {
    // EXACT REGULAR ICOSAHEDRON {3,5}: V=12, E=30, F=20 (oriented with vertex 0 at top apex!)
    const R = L / (2 * Math.sin(Math.PI / 5)); // circumradius of pentagon ring
    const dCap = Math.sqrt(Math.max(0, L * L - R * R));
    // Distance between top & bottom pentagonal rings of an icosahedron of edge L
    const rCirc = L * Math.sqrt(10 + 2 * Math.sqrt(5)) / 4;
    const yTop = rCirc;
    const yR1 = yTop - dCap;
    const yR2 = -yR1;
    const yBot = -yTop;

    verts.push(new THREE.Vector3(0, yTop, 0)); // 0: top apex
    for (let i = 0; i < 5; i++) {
      const ang = (i * 2 * Math.PI) / 5;
      verts.push(new THREE.Vector3(R * Math.cos(ang), yR1, R * Math.sin(ang)));
    }
    for (let i = 0; i < 5; i++) {
      const ang = ((i + 0.5) * 2 * Math.PI) / 5;
      verts.push(new THREE.Vector3(R * Math.cos(ang), yR2, R * Math.sin(ang)));
    }
    verts.push(new THREE.Vector3(0, yBot, 0)); // 11: bottom apex
    for (const v of verts) flatVerts.push(new THREE.Vector3(v.x * 1.12, 0, v.z * 1.12));

    for (let i = 0; i < 5; i++) {
      const a = 1 + i, b = 1 + ((i + 1) % 5);
      const c = 6 + i, d = 6 + ((i + 1) % 5);
      addFace(0, a, b, 0);
      addFace(a, c, b, 1);
      addFace(b, c, d, 1);
      addFace(11, d, c, 1);
    }
  } else if (k === 6) {
    // EXACT 2-RING FLAT EUCLIDEAN TRIANGULAR TILING {3,6}: V=19, F=24
    const s3 = Math.sqrt(3);
    verts.push(new THREE.Vector3(0, 0, 0)); // 0
    for (let i = 0; i < 6; i++) {
      const ang = (i * Math.PI) / 3;
      verts.push(new THREE.Vector3(L * Math.cos(ang), 0, L * Math.sin(ang)));
    }
    // Ring 2: 12 vertices (6 corners at 2L, 6 edge midpoints at sqrt(3)*L)
    for (let i = 0; i < 12; i++) {
      const ang = (i * Math.PI) / 6;
      const rad = (i % 2 === 0) ? (2 * L) : (s3 * L);
      verts.push(new THREE.Vector3(rad * Math.cos(ang), 0, rad * Math.sin(ang)));
    }
    for (const v of verts) flatVerts.push(v.clone());

    for (let i = 0; i < 6; i++) {
      const r1a = 1 + i;
      const r1b = 1 + ((i + 1) % 6);
      const cA = 7 + 2 * i;
      const mid = 7 + 2 * i + 1;
      const cB = 7 + ((2 * (i + 1)) % 12);
      addFace(0, r1a, r1b, 0);
      addFace(r1a, cA, mid, 1);
      addFace(r1a, mid, r1b, 1);
      addFace(r1b, mid, cB, 1);
    }
  } else {
    // EXACT HYPERBOLIC CROCHET COMPLEX {3, k} for k = 7, 8, 9!
    // Center has degree k; EVERY Ring-1 vertex ALSO has exact combinatorial degree k!
    const extraPerV = k - 5; // k=7 -> 2 extra crochet verts, k=8 -> 3, k=9 -> 4
    const Lh = L * (k >= 9 ? 0.78 : (k === 8 ? 0.86 : 0.94));
    const waveModes = k === 7 ? 2 : (k === 8 ? 3 : 3);
    const amp1 = Lh * (k === 7 ? 0.42 : (k === 8 ? 0.56 : 0.66));
    const amp2 = Lh * (k === 7 ? 0.82 : (k === 8 ? 1.05 : 1.24));

    verts.push(new THREE.Vector3(0, 0, 0)); // 0: center
    flatVerts.push(new THREE.Vector3(0, 0, 0));

    // Ring 1: k vertices
    for (let i = 0; i < k; i++) {
      const phi = (i * 2 * Math.PI) / k;
      const y = amp1 * Math.sin(waveModes * phi);
      const r = Math.sqrt(Math.max(0.04, Lh * Lh - y * y));
      verts.push(new THREE.Vector3(r * Math.cos(phi), y, r * Math.sin(phi)));
      flatVerts.push(new THREE.Vector3(Lh * Math.cos(phi), 0, Lh * Math.sin(phi)));
    }

    // Ring 2: for each i in [0..k-1]:
    //   bridge vertex b_i sits outside edge (r1_i, r1_{i+1})
    //   extraPerV crochet wedge vertices c_{i,0..extraPerV-1} sit outside r1_i between b_{i-1} and b_i
    const bridgeIdx = [];
    for (let i = 0; i < k; i++) {
      const phi = ((i + 0.5) * 2 * Math.PI) / k;
      const y = amp2 * Math.sin(waveModes * phi);
      const r = Lh * 1.62;
      bridgeIdx.push(verts.length);
      verts.push(new THREE.Vector3(r * Math.cos(phi), y, r * Math.sin(phi)));
      flatVerts.push(new THREE.Vector3(Lh * 1.65 * Math.cos(phi), 0, Lh * 1.65 * Math.sin(phi)));
    }
    const wedgeIdx = [];
    for (let i = 0; i < k; i++) {
      const row = [];
      const basePhi = (i * 2 * Math.PI) / k;
      const span = (2 * Math.PI) / k;
      for (let j = 0; j < extraPerV; j++) {
        const frac = (j + 1) / (extraPerV + 1) - 0.5; // (-0.5 .. +0.5)
        const phi = basePhi + frac * span * 0.92;
        // High-frequency coral ruffle harmonic on outer crochet stitches
        const y = amp2 * Math.sin(waveModes * phi) + Lh * 0.28 * Math.cos((waveModes + 2) * phi + j * 1.1);
        const r = Lh * 1.88;
        row.push(verts.length);
        verts.push(new THREE.Vector3(r * Math.cos(phi), y, r * Math.sin(phi)));
        flatVerts.push(new THREE.Vector3(Lh * 1.88 * Math.cos(phi), 0, Lh * 1.88 * Math.sin(phi)));
      }
      wedgeIdx.push(row);
    }

    // Faces: inner star + outer hyperbolic crochet triangles
    for (let i = 0; i < k; i++) {
      const r1a = 1 + i;
      const r1b = 1 + ((i + 1) % k);
      const bPrev = bridgeIdx[(i - 1 + k) % k];
      const bCur = bridgeIdx[i];
      const ws = wedgeIdx[i];

      addFace(0, r1a, r1b, 0);
      addFace(r1a, bCur, r1b, 1);

      // Fan from bPrev -> ws[0] -> ... -> ws[last] -> bCur around r1a
      let prev = bPrev;
      for (let j = 0; j < ws.length; j++) {
        addFace(r1a, prev, ws[j], 1);
        prev = ws[j];
      }
      addFace(r1a, prev, bCur, 1);
    }

    // EXACT ISOMETRIC EDGE-LENGTH RELAXATION (drives every single triangle edge to exact length Lh!)
    const edges = Array.from(edgeSet.values());
    const iters = 140;
    for (let it = 0; it < iters; it++) {
      for (const [a, b] of edges) {
        const pa = verts[a], pb = verts[b];
        const dx = pb.x - pa.x, dy = pb.y - pa.y, dz = pb.z - pa.z;
        const d = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1e-6;
        const diff = (d - Lh) / d;
        const stiff = 0.42;
        if (a === 0) {
          pb.x -= dx * diff * stiff;
          pb.y -= dy * diff * stiff;
          pb.z -= dz * diff * stiff;
        } else {
          const half = 0.5 * stiff;
          pa.x += dx * diff * half; pa.y += dy * diff * half; pa.z += dz * diff * half;
          pb.x -= dx * diff * half; pb.y -= dy * diff * half; pb.z -= dz * diff * half;
        }
      }
      // Mild angular repulsion among non-adjacent outer vertices so ruffles open gracefully without self-folding
      if (it < 70) {
        const ring2Start = 1 + k;
        for (let a = ring2Start; a < verts.length; a++) {
          const va = verts[a];
          for (let b = a + 1; b < verts.length; b++) {
            const vb = verts[b];
            const dx = vb.x - va.x, dy = vb.y - va.y, dz = vb.z - va.z;
            const d2 = dx * dx + dy * dy + dz * dz;
            const minD = Lh * 0.62;
            if (d2 < minD * minD && d2 > 1e-6) {
              const d = Math.sqrt(d2);
              const push = ((minD - d) / d) * 0.08;
              va.x -= dx * push; va.y -= dy * push; va.z -= dz * push;
              vb.x += dx * push; vb.y += dy * push; vb.z += dz * push;
            }
          }
        }
      }
    }
  }

  // Measure actual achieved isometric edge-length accuracy!
  const edges = Array.from(edgeSet.values());
  const targetL = k >= 7 ? (L * (k >= 9 ? 0.78 : (k === 8 ? 0.86 : 0.94))) : L;
  let maxErr = 0;
  for (const [a, b] of edges) {
    const d = verts[a].distanceTo(verts[b]);
    maxErr = Math.max(maxErr, Math.abs(d - targetL) / targetL);
  }

  // Center vertically
  const box = new THREE.Box3().setFromPoints(verts);
  const cy = (box.min.y + box.max.y) * 0.5;
  for (const v of verts) v.y -= cy;

  const result = { k, verts, flatVerts, faces, faceRing, edges, targetL, maxErr };
  MESH_CACHE.set(key, result);
  return result;
}

// ============================================================================
// MAIN LAB CONTROLLER
// ============================================================================
export class TileFoldBendLab {
  constructor(group, shared) {
    this.group = group;
    this.shared = shared; // { gSphere, gCyl, mats }
    this.submode = 'vertex'; // 'vertex' | 'torus' | 'integers'
    this.k = 6;              // integer 3..9
    this.foldAmount = 1.0;   // 0 = flat pre-fold/excess view, 1 = full 3D isometric embedding
    this.showGhost = true;
    this.autoBreathe = true;
    this.intChain = [5, 5, 6, 7]; // default chain: (+1)+(+1)+(0)+(-1) = +1
    this.liveReadout = '';
    this._tempGeoms = [];
    this._tempMats = [];
    this._time = 0;
  }

  _clear() {
    while (this.group.children.length > 0) this.group.remove(this.group.children[0]);
    for (const g of this._tempGeoms) g.dispose();
    for (const m of this._tempMats) m.dispose();
    this._tempGeoms.length = 0;
    this._tempMats.length = 0;
  }

  _trackG(g) { this._tempGeoms.push(g); return g; }
  _trackM(m) { this._tempMats.push(m); return m; }

  _seg(parent, a, b, r, mat) {
    const dir = new THREE.Vector3().subVectors(b, a);
    const len = dir.length();
    if (len < 1e-5) return;
    const m = new THREE.Mesh(this.shared.gCyl, mat);
    m.position.copy(a).addScaledVector(dir, 0.5);
    m.scale.set(r, len, r);
    m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), dir.normalize());
    parent.add(m);
  }

  _sphere(parent, pos, r, mat) {
    const m = new THREE.Mesh(this.shared.gSphere, mat);
    m.position.copy(pos);
    m.scale.setScalar(r);
    parent.add(m);
  }

  setPreset(presetId) {
    const p = TFB_PRESETS.find((x) => x.id === presetId) || TFB_PRESETS[3];
    this.submode = p.submode;
    if (p.submode === 'vertex') this.k = p.k;
    this.rebuild(this._time);
    return p;
  }

  pushQuantum(kVal) {
    if (this.intChain.length >= 16) this.intChain.shift();
    this.intChain.push(kVal);
    this.submode = 'integers';
    this.rebuild(this._time);
  }

  cancelPair() {
    const i5 = this.intChain.indexOf(5);
    const i7 = this.intChain.indexOf(7);
    if (i5 >= 0 && i7 >= 0) {
      // Remove both and replace with a flat 6 (0 tile!) proving fold_and_bend_cancel_to_tile!
      const hi = Math.max(i5, i7), lo = Math.min(i5, i7);
      this.intChain.splice(hi, 1);
      this.intChain.splice(lo, 1);
      this.intChain.push(6);
      this.rebuild(this._time);
      return true;
    }
    return false;
  }

  resetChain(vals = [5, 5, 6, 7]) {
    this.intChain = vals.slice();
    this.submode = 'integers';
    this.rebuild(this._time);
  }

  totalIntDefect() {
    return this.intChain.reduce((acc, k) => acc + (6 - k), 0);
  }

  update(dt) {
    this._time += dt;
    if (this.autoBreathe) {
      if (this.submode === 'vertex') {
        // Gentle oscillation between flat reference (0.12) and full isometric 3D fold/buckle (1.0)
        const s = 0.5 - 0.5 * Math.cos(this._time * 0.95);
        this.foldAmount = clamp(0.15 + 0.85 * easeIO(s * 1.15), 0, 1);
      }
    }
    this.rebuild(this._time);
  }

  rebuild(time = 0) {
    this._clear();
    if (this.submode === 'vertex') this._buildVertexMesh(time);
    else if (this.submode === 'torus') this._buildTorusBalance(time);
    else this._buildIntegerMachine(time);
  }

  // --------------------------------------------------------------------------
  // SUBMODE A: EXACT {3, k} ISOMETRIC VERTEX COMPLEX (FOLD / TILE / BEND)
  // --------------------------------------------------------------------------
  _buildVertexMesh(time) {
    const k = clamp(Math.round(this.k), 3, 9);
    const data = buildCombinatorialMesh(k, 0.36);
    const f = easeIO(this.foldAmount);
    const d = 6 - k; // exact signed integer quantum!

    const root = new THREE.Group();
    root.position.y = 0.04;
    root.rotation.y = time * 0.16;
    this.group.add(root);

    // Interpolate vertices smoothly from flat pre-fold/excess configuration -> exact 3D isometric embedding
    const pts = data.verts.map((v, idx) => new THREE.Vector3().lerpVectors(data.flatVerts[idx], v, f));

    // Colour by curvature sign: +d Ada pink, 0 off-white tile, -d hyperbolic cyan
    const mainCol = d > 0 ? COL_FOLD : (d === 0 ? COL_TILE : COL_BEND);
    const outerCol = d > 0 ? new THREE.Color(0xf2e9ee) : (d === 0 ? new THREE.Color(0xc8c6c0) : COL_BEND_DEEP);

    const innerMat = this._trackM(new THREE.MeshStandardMaterial({
      color: mainCol,
      roughness: 0.34,
      metalness: 0.10,
      emissive: d === 0 ? new THREE.Color(0x181818) : mainCol,
      emissiveIntensity: d === 0 ? 0.04 : 0.18,
      side: THREE.DoubleSide,
    }));

    const outerMat = this._trackM(new THREE.MeshStandardMaterial({
      color: outerCol,
      roughness: 0.42,
      metalness: 0.08,
      transparent: k < 6,
      opacity: k < 6 ? (0.28 + 0.56 * f) : 0.92,
      side: THREE.DoubleSide,
    }));

    const edgeMat = this._trackM(new THREE.MeshStandardMaterial({
      color: d > 0 ? 0x26121b : (d === 0 ? 0x222530 : 0x0e2430),
      roughness: 0.5,
      metalness: 0.25,
    }));

    // Build inner star & outer ring BufferGeometries
    const innerPos = [];
    const outerPos = [];
    for (let i = 0; i < data.faces.length; i++) {
      const [a, b, c] = data.faces[i];
      const pa = pts[a], pb = pts[b], pc = pts[c];
      const arr = data.faceRing[i] === 0 ? innerPos : outerPos;
      if (data.faceRing[i] === 1 && !this.showGhost) continue;
      arr.push(pa.x, pa.y, pa.z, pb.x, pb.y, pb.z, pc.x, pc.y, pc.z);
    }

    if (innerPos.length > 0) {
      const gIn = this._trackG(new THREE.BufferGeometry());
      gIn.setAttribute('position', new THREE.Float32BufferAttribute(innerPos, 3));
      gIn.computeVertexNormals();
      root.add(new THREE.Mesh(gIn, innerMat));
    }
    if (outerPos.length > 0) {
      const gOut = this._trackG(new THREE.BufferGeometry());
      gOut.setAttribute('position', new THREE.Float32BufferAttribute(outerPos, 3));
      gOut.computeVertexNormals();
      root.add(new THREE.Mesh(gOut, outerMat));
    }

    // Crisp crease edges (hinges!) — draw inner edges thicker
    for (const [a, b] of data.edges) {
      const isInner = (a === 0 || b === 0) || (a <= k && b <= k);
      if (!isInner && !this.showGhost) continue;
      this._seg(root, pts[a], pts[b], isInner ? 0.0085 : 0.0055, isInner && d !== 0 ? this.shared.mats.steel : edgeMat);
    }

    // Highlight central vertex v0 with sign-coded sphere (pink +d / white 0 / cyan -d)
    const centerMat = this._trackM(new THREE.MeshStandardMaterial({
      color: mainCol,
      emissive: mainCol,
      emissiveIntensity: 0.65,
      roughness: 0.25,
    }));
    this._sphere(root, pts[0], 0.028, centerMat);
    for (let i = 1; i <= k; i++) {
      this._sphere(root, pts[i], 0.015, this.shared.mats.white);
    }

    // Reference flat Euclidean horizon ring (y = -0.34) showing the K = 0 plane that FOLD escapes upward & BEND ripples across
    const ringG = this._trackG(new THREE.TorusGeometry(0.62, 0.004, 8, 64));
    ringG.rotateX(Math.PI / 2);
    const ringM = this._trackM(new THREE.MeshBasicMaterial({ color: 0x4a5062, transparent: true, opacity: 0.45 }));
    const ringMesh = new THREE.Mesh(ringG, ringM);
    ringMesh.position.y = -0.36;
    root.add(ringMesh);

    const signStr = d > 0 ? `+${d}` : `${d}`;
    const regStr = d > 0 ? 'FOLD (K > 0)' : (d === 0 ? 'TILE (K = 0)' : 'HYPERBOLIC BEND (K < 0)');
    const degSum = k * 60;
    const errPct = (data.maxErr * 100).toFixed(2);
    this.liveReadout = `{3,${k}} · ${regStr} · ∑θ = ${degSum}° · defect6(${k}) = ${signStr} ∈ ℤ · edge isometric err ${errPct}%`;
  }

  // --------------------------------------------------------------------------
  // SUBMODE B: TORUS PORTAL BALANCE (+K OUTER FOLDS + -K INNER SADDLES = 0)
  // --------------------------------------------------------------------------
  _buildTorusBalance(time) {
    const root = new THREE.Group();
    root.position.y = 0.04;
    root.rotation.x = 0.42;
    root.rotation.y = time * 0.22;
    this.group.add(root);

    const R = 0.44;
    const r = 0.175;
    const segU = 24;
    const segV = 14;

    // Build custom vertex-colored Torus mesh encoding exact Gaussian curvature K(v) = cos(v) / (r * (R + r cos(v)))
    const geom = this._trackG(new THREE.BufferGeometry());
    const positions = [];
    const colors = [];
    const indices = [];
    const c = new THREE.Color();

    for (let iu = 0; iu <= segU; iu++) {
      const u = (iu / segU) * Math.PI * 2;
      for (let iv = 0; iv <= segV; iv++) {
        const v = (iv / segV) * Math.PI * 2;
        const cv = Math.cos(v), sv = Math.sin(v);
        const cu = Math.cos(u), su = Math.sin(u);
        const rad = R + r * cv;
        positions.push(rad * cu, r * sv, rad * su);

        // Exact sign of Gaussian curvature on a torus: cos(v) > 0 outer (+), cos(v) = 0 crown (0), cos(v) < 0 inner hole (-)
        if (cv >= 0) {
          c.copy(COL_TILE).lerp(COL_FOLD, Math.pow(cv, 0.7));
        } else {
          c.copy(COL_TILE).lerp(COL_BEND, Math.pow(-cv, 0.7));
        }
        colors.push(c.r, c.g, c.b);
      }
    }
    const stride = segV + 1;
    for (let iu = 0; iu < segU; iu++) {
      for (let iv = 0; iv < segV; iv++) {
        const a = iu * stride + iv;
        const b = (iu + 1) * stride + iv;
        const d = (iu + 1) * stride + (iv + 1);
        const e = iu * stride + (iv + 1);
        indices.push(a, b, e, b, d, e);
      }
    }
    geom.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3));
    geom.setAttribute('color', new THREE.Float32BufferAttribute(colors, 3));
    geom.setIndex(indices);
    geom.computeVertexNormals();

    const mat = this._trackM(new THREE.MeshStandardMaterial({
      vertexColors: true,
      roughness: 0.34,
      metalness: 0.12,
      transparent: true,
      opacity: 0.88,
      side: THREE.DoubleSide,
    }));
    root.add(new THREE.Mesh(geom, mat));

    const wireMat = this._trackM(new THREE.MeshBasicMaterial({
      color: 0x10131a, wireframe: true, transparent: true, opacity: 0.34,
    }));
    root.add(new THREE.Mesh(geom, wireMat));

    // Place 8 discrete +1 outer Ada-pink fold beads & 8 discrete -1 inner cyan saddle beads
    const pinkMat = this._trackM(new THREE.MeshStandardMaterial({
      color: COL_FOLD, emissive: COL_FOLD, emissiveIntensity: 0.75, roughness: 0.25,
    }));
    const cyanMat = this._trackM(new THREE.MeshStandardMaterial({
      color: COL_BEND, emissive: COL_BEND, emissiveIntensity: 0.75, roughness: 0.25,
    }));
    const count = 8;
    for (let i = 0; i < count; i++) {
      const u = (i / count) * Math.PI * 2;
      this._sphere(root, new THREE.Vector3((R + r + 0.02) * Math.cos(u), 0, (R + r + 0.02) * Math.sin(u)), 0.024, pinkMat);
      this._sphere(root, new THREE.Vector3((R - r - 0.02) * Math.cos(u), 0, (R - r - 0.02) * Math.sin(u)), 0.024, cyanMat);
    }

    // Two parabolic K = 0 white crown circles (top & bottom) separating FOLD (+) from BEND (-)
    const crownM = this._trackM(new THREE.MeshBasicMaterial({ color: 0xf2f0eb }));
    for (const sy of [-1, 1]) {
      const cg = this._trackG(new THREE.TorusGeometry(R, 0.007, 8, 64));
      cg.rotateX(Math.PI / 2);
      const cm = new THREE.Mesh(cg, crownM);
      cm.position.y = sy * r;
      root.add(cm);
    }

    this.liveReadout = 'TORUS PORTAL (χ = 0, g = 1) · OUTER +K FOLDS (PINK) + INNER −K SADDLES (CYAN) = 0 EXACTLY';
  }

  // --------------------------------------------------------------------------
  // SUBMODE C: SIGNED INTEGER MACHINE (ℤ BUILT FROM 5=+1, 6=0, 7=-1 QUANTA)
  // --------------------------------------------------------------------------
  _buildIntegerMachine(time) {
    const root = new THREE.Group();
    root.position.y = 0.02;
    this.group.add(root);

    const chain = this.intChain;
    const total = this.totalIntDefect();
    const n = chain.length;
    const useRing = n >= 7;
    const ringR = useRing ? 0.46 : Math.max(0.42, n * 0.12);

    // Reference baseline ring (y = -0.24) showing the zero-curvature datum
    const baseG = this._trackG(new THREE.TorusGeometry(ringR, 0.005, 8, 64));
    baseG.rotateX(Math.PI / 2);
    const baseMesh = new THREE.Mesh(baseG, this.shared.mats.slate);
    baseMesh.position.y = -0.24;
    root.add(baseMesh);

    // Draw each curvature quantum miniature (k=5 pink cone, k=6 flat white hex, k=7 cyan saddle)
    for (let i = 0; i < n; i++) {
      const k = chain[i];
      const d = 6 - k;
      const ang = useRing
        ? (i / n) * Math.PI * 2 + time * 0.14
        : lerp(-Math.PI * 0.42, Math.PI * 0.42, n <= 1 ? 0.5 : i / (n - 1));
      const x = Math.sin(ang) * ringR;
      const z = Math.cos(ang) * ringR;
      const y = d * 0.14; // +1 lifts up, 0 sits level, -1 dips down!

      const holder = new THREE.Group();
      holder.position.set(x, y, z);
      holder.rotation.y = time * 0.55 + i * 0.45;
      holder.scale.setScalar(useRing ? 0.25 : 0.30);
      root.add(holder);

      const data = buildCombinatorialMesh(k, 0.36);
      const col = d > 0 ? COL_FOLD : (d === 0 ? COL_TILE : COL_BEND);
      const mat = this._trackM(new THREE.MeshStandardMaterial({
        color: col,
        emissive: d === 0 ? new THREE.Color(0x101010) : col,
        emissiveIntensity: d === 0 ? 0.05 : 0.26,
        roughness: 0.32,
        side: THREE.DoubleSide,
      }));
      const posArr = [];
      for (let fi = 0; fi < data.faces.length; fi++) {
        if (data.faceRing[fi] !== 0) continue; // show crisp 1-ring quantum star
        const [a, b, c] = data.faces[fi];
        const pa = data.verts[a], pb = data.verts[b], pc = data.verts[c];
        posArr.push(pa.x, pa.y, pa.z, pb.x, pb.y, pb.z, pc.x, pc.y, pc.z);
      }
      const g = this._trackG(new THREE.BufferGeometry());
      g.setAttribute('position', new THREE.Float32BufferAttribute(posArr, 3));
      g.computeVertexNormals();
      holder.add(new THREE.Mesh(g, mat));
      holder.add(new THREE.Mesh(g, this.shared.mats.wireDark));

      // Vertical plumb stem connecting each quantum to the zero-curvature datum ring
      this._seg(root, new THREE.Vector3(x, -0.24, z), new THREE.Vector3(x, y - 0.04, z), 0.0035, this.shared.mats.slate);
    }

    // Resulting topological sum column standing at the center of the ring
    const sumCol = total > 0 ? COL_FOLD : (total === 0 ? COL_TILE : COL_BEND);
    const sumMat = this._trackM(new THREE.MeshStandardMaterial({
      color: sumCol, emissive: sumCol, emissiveIntensity: 0.5, roughness: 0.28,
    }));
    const barH = Math.max(0.03, Math.min(0.46, Math.abs(total) * 0.038));
    const bar = new THREE.Mesh(this.shared.gBox || new THREE.BoxGeometry(1, 1, 1), sumMat);
    bar.scale.set(0.075, barH, 0.075);
    bar.position.set(0, -0.24 + (total >= 0 ? barH * 0.5 : -barH * 0.5), 0);
    root.add(bar);

    let topoTag = '';
    if (total === 12) topoTag = ' · EXACTLY 6·χ(S²) = CLOSED GENUS-0 SOLID!';
    else if (total === 0) topoTag = ' · EXACTLY 6·χ(T²) = FLAT TILING OR TORUS PORTAL!';
    else if (total === -12) topoTag = ' · EXACTLY 6·χ(Σ₂) = DOUBLE PORTAL (GENUS 2)!';

    const sumStr = total > 0 ? `+${total}` : `${total}`;
    const termsStr = chain.map((k) => (6 - k > 0 ? '+1' : (6 - k === 0 ? '0' : '−1'))).join(' ');
    this.liveReadout = `ℤ MACHINE · [${termsStr}] ⇒ ∑(6−k) = ${sumStr} ∈ ℤ${topoTag}`;
  }
}
