// Exact 1:1 JS port of commons/artifacts/prefab_shtuka_foundry/prefab_manifold_6d.gd!
// Unified 6D Architectural Prefab Manifold F(x, y, z, w, v, twist) = 0:
//   w = 0.00 Timber Plank | 0.20 Walkable Wedge | 0.40 Fluted Column | 0.60 Portal Arch | 0.80 Open Crate
//   v = 0.00 Solid -> 0.45 Hollow Architectural Shell -> 0.85 Woven Schwarz-P Lattice
//   twist = Bernini helical / wv oblique shear (0 .. 2*PI)

import * as THREE from 'three';

const clamp = (x, lo, hi) => Math.max(lo, Math.min(hi, x));
const lerp = (a, b, t) => a + (b - a) * t;
const fposmod = (x, m) => ((x % m) + m) % m;

function sdBox(px, py, pz, bx, by, bz) {
  const qx = Math.abs(px) - bx;
  const qy = Math.abs(py) - by;
  const qz = Math.abs(pz) - bz;
  const ox = Math.max(qx, 0), oy = Math.max(qy, 0), oz = Math.max(qz, 0);
  return Math.hypot(ox, oy, oz) + Math.min(Math.max(qx, qy, qz), 0);
}

function sdCylY(px, py, pz, r, hh) {
  const dx = Math.hypot(px, pz) - r;
  const dy = Math.abs(py) - hh;
  return Math.min(Math.max(dx, dy), 0) + Math.hypot(Math.max(dx, 0), Math.max(dy, 0));
}

function sdPlank(px, py, pz) {
  return sdBox(px, py, pz, 0.46, 0.085, 0.16) - 0.012;
}

function sdWedge(px, py, pz) {
  const b = sdBox(px, py, pz, 0.42, 0.22, 0.26);
  const slope = (py * 0.84 + px * 0.44) / Math.hypot(0.84, 0.44);
  return Math.max(b, slope);
}

function sdColumn(px, py, pz) {
  const ang = Math.atan2(pz, px);
  const flute = Math.sin(ang * 8.0) * 0.016;
  const shaft = sdCylY(px, py, pz, 0.165 + flute, 0.44);
  const capTop = sdBox(px, py - 0.44, pz, 0.21, 0.055, 0.21);
  const capBot = sdBox(px, py + 0.44, pz, 0.21, 0.055, 0.21);
  return Math.min(shaft, capTop, capBot);
}

function sdArch(px, py, pz) {
  const outer = sdBox(px, py, pz, 0.44, 0.45, 0.16);
  const legCut = sdBox(px, py + 0.14, pz, 0.22, 0.34, 0.26);
  const archCut = Math.hypot(px, py - 0.10) - 0.22;
  const cutout = Math.min(legCut, Math.max(archCut, Math.abs(pz) - 0.26));
  return Math.max(outer, -cutout);
}

function sdCrate(px, py, pz) {
  const outer = sdBox(px, py, pz, 0.36, 0.28, 0.28);
  const inner = sdBox(px, py - 0.06, pz, 0.26, 0.24, 0.19);
  return Math.max(outer, -inner);
}

function archFieldW(px, py, pz, wCoord) {
  const wm = fposmod(wCoord, 1.0);
  const segF = wm * 5.0;
  const seg = Math.min(4, Math.max(0, Math.floor(segF)));
  const t = clamp(segF - seg, 0, 1);
  const u = t * t * (3 - 2 * t);
  if (seg === 0) return lerp(sdPlank(px, py, pz), sdWedge(px, py, pz), u);
  if (seg === 1) return lerp(sdWedge(px, py, pz), sdColumn(px, py, pz), u);
  if (seg === 2) return lerp(sdColumn(px, py, pz), sdArch(px, py, pz), u);
  if (seg === 3) return lerp(sdArch(px, py, pz), sdCrate(px, py, pz), u);
  return lerp(sdCrate(px, py, pz), sdPlank(px, py, pz), u);
}

export function prefabManifold6D_sd(px, py, pz, sliceW, sliceV, twist) {
  let qx = px, qy = py, qz = pz;
  if (Math.abs(twist) > 0.01) {
    const ang = py * twist * 1.45;
    const c = Math.cos(ang), s = Math.sin(ang);
    qx = px * c - pz * s;
    qz = px * s + pz * c;
  }

  const wEff = sliceW + (qx * Math.sin(twist * 0.5) * 0.12);
  const dBase = archFieldW(qx, qy, qz, wEff);
  const vc = clamp(sliceV, 0, 1);
  if (vc < 0.01) return dBase;

  // Axis 5 (v): Hollow architectural shell -> Woven Schwarz-P architectural lattice
  const dShell = Math.abs(dBase + 0.045) - 0.065;
  const pore = (Math.sin(qx * 11.5) * Math.sin(qy * 11.5) + Math.sin(qy * 11.5) * Math.sin(qz * 11.5)) * 0.055;
  const dHollow = Math.max(dShell, pore - 0.012);

  const lf = 16.5;
  const lat = (Math.cos(qx * lf) + Math.cos(qy * lf) + Math.cos(qz * lf)) / lf;
  const dLattice = Math.max(dBase - 0.025, Math.abs(lat) - 0.046);

  if (vc < 0.48) {
    const u1 = vc / 0.48;
    const s1 = u1 * u1 * (3 - 2 * u1);
    return lerp(dBase, dHollow, s1);
  }
  const u2 = (vc - 0.48) / 0.52;
  const s2 = u2 * u2 * (3 - 2 * u2);
  return lerp(dHollow, dLattice, s2);
}

export function prefabManifold6D_name(sliceW, sliceV, twist) {
  const wMod = fposmod(sliceW, 1.0);
  const anchors = [0.0, 0.20, 0.40, 0.60, 0.80];
  let best = -1, bestD = 0.055;
  for (let i = 0; i < anchors.length; i++) {
    const d = Math.min(Math.abs(wMod - anchors[i]), 1 - Math.abs(wMod - anchors[i]));
    if (d < bestD) { bestD = d; best = i; }
  }
  const sharp = best >= 0 && sliceV < 0.08 && Math.abs(twist) < 0.12;
  const baseNames = ['TIMBER PLANK', 'WALKABLE WEDGE', 'FLUTED COLUMN', 'PORTAL ARCH', 'OPEN CRATE'];
  if (sharp) return baseNames[best];
  const reg = sliceV >= 0.55 ? '6D SCHWARZ-P LATTICE ' : (sliceV >= 0.14 ? '6D HOLLOW ' : '6D TWISTED ');
  return best >= 0 ? reg + baseNames[best] : reg + 'HYBRID SLICE';
}

// Fill THREE.MarchingCubes scalar grid with exact -prefabManifold6D_sd(p) so isolation = 0 extracts F(x,y,z,w,v,twist) = 0!
export function populateMarchingCubes6D(mc, sliceW, sliceV, twist) {
  const N = mc.size;
  const field = mc.field;
  const bound = 0.56; // Matches PrefabManifold6D.get_aabb() = [-0.56, +0.56]^3!
  mc.reset();

  for (let z = 0; z < N; z++) {
    const zOff = z * N * N;
    const pz = ((z / (N - 1)) * 2 - 1) * bound;
    const zBorder = (z === 0 || z === N - 1);
    for (let y = 0; y < N; y++) {
      const yOff = zOff + y * N;
      const py = ((y / (N - 1)) * 2 - 1) * bound;
      const yBorder = zBorder || (y === 0 || y === N - 1);
      for (let x = 0; x < N; x++) {
        if (yBorder || x === 0 || x === N - 1) {
          field[yOff + x] = -1.0; // Closed exterior boundary
          continue;
        }
        const px = ((x / (N - 1)) * 2 - 1) * bound;
        // Negate SDF: inside solid (sd < 0) => positive field > isolation (0.0)
        field[yOff + x] = -prefabManifold6D_sd(px, py, pz, sliceW, sliceV, twist);
      }
    }
  }
  mc.isolation = 0.0;
  mc.update();
}

// Project the canonical 84 cm Ada-pink tape mark (y=0, z=+0.16, x in [-0.42, +0.42]) directly onto
// the zero-level surface F(x,y,z,w,v,twist)=0; returns segments where the tape survives on the cut!
export function sampleTapeMarkOn6D(sliceW, sliceV, twist, scaleFactor = 1.0) {
  const eps = 0.008;
  const samples = [];
  const count = 25;
  for (let i = 0; i < count; i++) {
    let px = lerp(-0.42, 0.42, i / (count - 1));
    let py = 0.0;
    let pz = 0.16;
    // Check raw SDF at canonical tape locus first — if deep inside empty bay (e.g. Arch doorway!), mark missing!
    const d0 = prefabManifold6D_sd(px, py, pz, sliceW, sliceV, twist);
    if (d0 > 0.14) {
      samples.push(null); // Gap — the tape fell into the hollow arch/crate opening!
      continue;
    }
    // 5 Newton-gradient projection steps onto F(p) = 0 + tiny outward offset so the tape sits cleanly on the skin
    for (let it = 0; it < 5; it++) {
      const d = prefabManifold6D_sd(px, py, pz, sliceW, sliceV, twist);
      const gx = (prefabManifold6D_sd(px + eps, py, pz, sliceW, sliceV, twist) - prefabManifold6D_sd(px - eps, py, pz, sliceW, sliceV, twist)) / (2 * eps);
      const gy = (prefabManifold6D_sd(px, py + eps, pz, sliceW, sliceV, twist) - prefabManifold6D_sd(px, py - eps, pz, sliceW, sliceV, twist)) / (2 * eps);
      const gz = (prefabManifold6D_sd(px, py, pz + eps, sliceW, sliceV, twist) - prefabManifold6D_sd(px, py, pz - eps, sliceW, sliceV, twist)) / (2 * eps);
      const gl = Math.hypot(gx, gy, gz) + 1e-6;
      px -= (d / gl) * (gx / gl) * 0.85;
      py -= (d / gl) * (gy / gl) * 0.85;
      pz -= (d / gl) * (gz / gl) * 0.85;
    }
    const dFinal = Math.abs(prefabManifold6D_sd(px, py, pz, sliceW, sliceV, twist));
    if (dFinal > 0.045) {
      samples.push(null);
    } else {
      samples.push(new THREE.Vector3(px * scaleFactor, py * scaleFactor + 0.04, pz * scaleFactor + 0.012));
    }
  }
  return samples;
}
