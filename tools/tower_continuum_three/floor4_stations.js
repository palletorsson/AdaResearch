// Floor 04 / Point Trace — AAA Brutalist Architectural Shell & 6 Gallery-Grade Interactive Trace Stations
// Domain Vocabulary applied:
//   - Performant: InstancedMesh batching, castShadow=false on trim/inlays/skylights/volumetrics, <= 4 lights
//   - Look Good: Stereotomic baffles, 3cm shadow reveals, Mondrian skylight mullions, undercut plinth toe-kick glow,
//                volumetric sunbeams, multi-storey shaft depths, shakkei skyline silhouettes, 3D specular tube traces
//   - Feel Good: Diegetic waist-high plinths (0.88m, angled 28deg), inner reach envelope, clear 2.0m promenades

import * as THREE from 'three';
import {
  FLOOR,
  STATIONS,
  DESCENT_BAY,
  createFloorGridMaterial,
} from './floor4_grid_contract.js?v=5';

// ---------- Crisp Diegetic Canvas Plaque Helper (Auto-Fitted, Angularly Legible in VR) ----------

export function makePlaqueTexture(title, lines = [], opts = {}) {
  const w = opts.width || 512;
  const h = opts.height || 256;
  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  const ctx = canvas.getContext('2d');

  const dark = opts.dark !== false;
  ctx.fillStyle = dark ? '#14161a' : '#ebe7df';
  ctx.fillRect(0, 0, w, h);

  // Subtle top architectural brushed-datum stripe
  ctx.fillStyle = opts.accent || (dark ? '#dfd9ce' : '#1b1d22');
  ctx.fillRect(0, 0, w, 9);

  // Precision hairline framing
  ctx.strokeStyle = dark ? 'rgba(225,220,210,0.28)' : 'rgba(28,30,34,0.25)';
  ctx.lineWidth = 3;
  ctx.strokeRect(10, 18, w - 20, h - 28);

  // Title (auto-clamped to maxWidth so text never clips!)
  ctx.fillStyle = dark ? '#f5f2ec' : '#141619';
  ctx.font = `700 ${opts.titleSize || 29}px "Segoe UI", Inter, sans-serif`;
  ctx.textBaseline = 'top';
  ctx.fillText(title, 28, 34, w - 56);

  // Hairline rule
  ctx.fillStyle = dark ? 'rgba(225,220,210,0.22)' : 'rgba(28,30,34,0.2)';
  ctx.fillRect(28, 76, w - 56, 2);

  // Body lines
  ctx.fillStyle = dark ? '#c4c7cf' : '#3a3d44';
  ctx.font = `500 ${opts.bodySize || 21}px "Segoe UI", Inter, sans-serif`;
  let y = 94;
  for (const line of lines) {
    ctx.fillText(line, 28, y, w - 56);
    y += (opts.bodySize || 21) + 13;
  }

  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = 4;
  tex.needsUpdate = true;
  return { tex, canvas, ctx };
}

function makeButtonLabelTexture(text, active = false) {
  const canvas = document.createElement('canvas');
  canvas.width = 256;
  canvas.height = 96;
  const ctx = canvas.getContext('2d');
  ctx.fillStyle = active ? '#f2efe8' : '#1d2026';
  ctx.fillRect(0, 0, 256, 96);
  ctx.strokeStyle = active ? '#15171b' : 'rgba(230,226,216,0.42)';
  ctx.lineWidth = 5;
  ctx.strokeRect(5, 5, 246, 86);
  ctx.fillStyle = active ? '#121418' : '#f0ede7';
  ctx.font = '700 30px "Segoe UI", Inter, sans-serif';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.fillText(text, 128, 50, 224);
  const tex = new THREE.CanvasTexture(canvas);
  tex.colorSpace = THREE.SRGBColorSpace;
  tex.anisotropy = 4;
  tex.needsUpdate = true;
  return tex;
}

function addDiegeticButton(parent, interactables, opts) {
  const {
    id,
    label,
    pos,
    rot = [0, 0, 0],
    size = [0.24, 0.045, 0.11],
    active = false,
    onPress,
  } = opts;

  const group = new THREE.Group();
  group.position.set(pos[0], pos[1], pos[2]);
  group.rotation.set(rot[0], rot[1], rot[2]);

  const bezel = new THREE.Mesh(
    new THREE.BoxGeometry(size[0] + 0.026, size[1] * 0.65, size[2] + 0.026),
    new THREE.MeshStandardMaterial({ color: 0x15171c, roughness: 0.45, metalness: 0.7 })
  );
  bezel.position.y = -size[1] * 0.25;
  bezel.castShadow = false;
  group.add(bezel);

  const capMat = new THREE.MeshStandardMaterial({
    map: makeButtonLabelTexture(label, active),
    roughness: 0.36,
    metalness: 0.18,
    emissive: active ? 0x2a2f38 : 0x000000,
    emissiveIntensity: active ? 0.55 : 0.0,
  });
  const cap = new THREE.Mesh(new THREE.BoxGeometry(size[0], size[1], size[2]), capMat);
  cap.castShadow = false;
  cap.userData.interactable = {
    id,
    label,
    kind: 'button',
    cap,
    baseY: 0,
    pressTimer: 0,
    setActive(flag) {
      capMat.map.dispose();
      capMat.map = makeButtonLabelTexture(this.label, flag);
      capMat.emissive.setHex(flag ? 0x2f3540 : 0x000000);
      capMat.emissiveIntensity = flag ? 0.6 : 0.0;
      capMat.needsUpdate = true;
    },
    onPress(ctx) {
      this.pressTimer = 0.14;
      if (onPress) onPress(ctx, this);
    },
  };
  interactables.push(cap);
  group.add(cap);
  parent.add(group);
  return cap.userData.interactable;
}

function buildPlinth(parent, palette, opts) {
  const { x, z, w = 1.2, d = 0.65, h = 0.88, rotY = 0, title = '', lines = [] } = opts;
  const g = new THREE.Group();
  g.position.set(x, 0, z);
  g.rotation.y = rotY;

  // 1. Recessed shadow reveal skirting + subtle undercut architectural warm toe-kick strip!
  const skirt = new THREE.Mesh(new THREE.BoxGeometry(w - 0.08, 0.07, d - 0.08), palette.revealShadow);
  skirt.position.y = 0.035;
  skirt.castShadow = false;
  g.add(skirt);

  const toeGlow = new THREE.Mesh(new THREE.BoxGeometry(w - 0.04, 0.014, d - 0.04), palette.coveGlow);
  toeGlow.position.y = 0.058;
  toeGlow.castShadow = false;
  g.add(toeGlow);

  // 2. Main honed architectural stone monolith body
  const body = new THREE.Mesh(new THREE.BoxGeometry(w, h - 0.11, d), palette.plinthStone);
  body.position.y = 0.07 + (h - 0.11) * 0.5;
  body.castShadow = true;
  body.receiveShadow = true;
  g.add(body);

  // 3. Upper 2cm kerf shadow reveal + machined brushed-steel cap deck + crisp aluminum datum lip
  const kerf = new THREE.Mesh(new THREE.BoxGeometry(w - 0.05, 0.022, d - 0.05), palette.revealShadow);
  kerf.position.y = h - 0.032;
  g.add(kerf);

  const cap = new THREE.Mesh(new THREE.BoxGeometry(w + 0.024, 0.032, d + 0.024), palette.steel);
  cap.position.y = h - 0.004;
  cap.receiveShadow = true;
  g.add(cap);

  const rimLine = new THREE.Mesh(new THREE.BoxGeometry(w + 0.028, 0.008, d + 0.028), palette.aluminum);
  rimLine.position.y = h + 0.013;
  g.add(rimLine);

  // 4. Optional angled reading plaque (28deg in inner reach envelope)
  let plaqueRef = null;
  if (title) {
    const pData = makePlaqueTexture(title, lines);
    const pMat = new THREE.MeshStandardMaterial({
      map: pData.tex,
      roughness: 0.36,
      metalness: 0.14,
      envMapIntensity: 0.9,
    });
    const pw = Math.min(w - 0.10, 1.06);
    const ph = pw * 0.46;
    const py = h + (opts.plaqueLift ?? 0.16);
    const pz = -d * (opts.plaqueBack ?? 0.22);
    const px = opts.plaqueX ?? 0;

    // Slim anodized support post if raised
    if ((opts.plaqueLift ?? 0.16) > 0.25) {
      const post = new THREE.Mesh(new THREE.BoxGeometry(0.06, (opts.plaqueLift - 0.12), 0.03), palette.steel);
      post.position.set(px, h + (opts.plaqueLift - 0.12) * 0.5, pz - 0.03);
      g.add(post);
    }

    const plaque = new THREE.Mesh(new THREE.PlaneGeometry(pw, ph), pMat);
    plaque.position.set(px, py, pz);
    plaque.rotation.x = -Math.PI * 0.26;
    g.add(plaque);

    const backing = new THREE.Mesh(new THREE.BoxGeometry(pw + 0.045, ph + 0.045, 0.028), palette.steel);
    backing.position.set(px, py - 0.01, pz - 0.016);
    backing.rotation.x = -Math.PI * 0.26;
    g.add(backing);

    plaqueRef = {
      mesh: plaque,
      mat: pMat,
      update(nextTitle, nextLines) {
        pMat.map.dispose();
        const next = makePlaqueTexture(nextTitle, nextLines);
        pMat.map = next.tex;
        pMat.needsUpdate = true;
      },
    };
  }

  parent.add(g);
  return { group: g, topY: h + 0.016, plaque: plaqueRef };
}

// ---------- AAA Batched Brutalist Architectural Shell (Quest 3 Fast) ----------

export function buildArchitecturalShell(scene, contract, palette) {
  const root = new THREE.Group();
  root.name = 'Floor04_ArchitecturalShell';
  scene.add(root);

  const dummy = new THREE.Object3D();

  // 1. Primary 42m x 18m Floor Slab with AAA Specular Fresnel + Analytical Column Shadows + Contact AO Shader
  const floorMat = createFloorGridMaterial(contract);
  const floorMesh = new THREE.Mesh(new THREE.PlaneGeometry(FLOOR.width, FLOOR.depth, 1, 1), floorMat);
  floorMesh.rotation.x = -Math.PI * 0.5;
  floorMesh.position.y = 0.0;
  floorMesh.receiveShadow = true;
  floorMesh.castShadow = false;
  floorMesh.name = 'FloorGridSlab';
  root.add(floorMesh);

  // Slab edge fascias (0.36m stereotomic slab profile) + lower cornice drip reveal
  const fasciaDefs = [
    [0, -0.18, -9.06, 42.24, 0.36, 0.12],
    [0, -0.18,  9.06, 42.24, 0.36, 0.12],
    [-21.06, -0.18, 0, 0.12, 0.36, 18.0],
    [ 21.06, -0.18, 0, 0.12, 0.36, 18.0],
  ];
  const fasciaInst = new THREE.InstancedMesh(new THREE.BoxGeometry(1, 1, 1), palette.concreteDark, fasciaDefs.length);
  fasciaDefs.forEach((d, i) => {
    dummy.position.set(d[0], d[1], d[2]);
    dummy.rotation.set(0, 0, 0);
    dummy.scale.set(d[3], d[4], d[5]);
    dummy.updateMatrix();
    fasciaInst.setMatrixAt(i, dummy.matrix);
  });
  fasciaInst.castShadow = false;
  root.add(fasciaInst);

  // 2. Deep Multi-Storey Vertical Shafts A & B (visible lower floors at -6m, -12m, -18m + architectural light ledges!)
  const shaftWalls = [];
  const shaftLedges = [];
  const shaftStrips = [];
  for (const s of FLOOR.shafts) {
    const h = 22.0;
    const cy = -h * 0.5;
    shaftWalls.push([s.cx, cy, s.cz - s.d * 0.5 - 0.08, s.w + 0.16, h, 0.16]);
    shaftWalls.push([s.cx, cy, s.cz + s.d * 0.5 + 0.08, s.w + 0.16, h, 0.16]);
    shaftWalls.push([s.cx - s.w * 0.5 - 0.08, cy, s.cz, 0.16, h, s.d]);
    shaftWalls.push([s.cx + s.w * 0.5 + 0.08, cy, s.cz, 0.16, h, s.d]);

    // Repeating lower-floor concrete slab ledges visible down inside the Void Tower shafts!
    for (const ly of [-6.0, -12.0, -18.0]) {
      shaftLedges.push([s.cx, ly, s.cz - s.d * 0.5 + 0.12, s.w, 0.38, 0.24]);
      shaftLedges.push([s.cx, ly, s.cz + s.d * 0.5 - 0.12, s.w, 0.38, 0.24]);
      shaftLedges.push([s.cx - s.w * 0.5 + 0.12, ly, s.cz, 0.24, 0.38, s.d]);
      shaftLedges.push([s.cx + s.w * 0.5 - 0.12, ly, s.cz, 0.24, 0.38, s.d]);
      // Faint architectural warm datum beacon under each lower storey ledge
      shaftStrips.push([s.cx, ly - 0.24, s.cz - s.d * 0.5 + 0.05, s.w - 0.6, 0.04, 0.04]);
      shaftStrips.push([s.cx, ly - 0.24, s.cz + s.d * 0.5 - 0.05, s.w - 0.6, 0.04, 0.04]);
    }

    const bottom = new THREE.Mesh(new THREE.PlaneGeometry(s.w, s.d), palette.shaftVoid);
    bottom.rotation.x = -Math.PI * 0.5;
    bottom.position.set(s.cx, -21.9, s.cz);
    root.add(bottom);
  }
  const addBoxBatch = (arr, mat, cast = false, recv = false, parent = root) => {
    const inst = new THREE.InstancedMesh(new THREE.BoxGeometry(1, 1, 1), mat, arr.length);
    arr.forEach((d, i) => {
      dummy.position.set(d[0], d[1], d[2]);
      dummy.rotation.set(0, 0, 0);
      dummy.scale.set(d[3], d[4], d[5]);
      dummy.updateMatrix();
      inst.setMatrixAt(i, dummy.matrix);
    });
    inst.castShadow = cast;
    inst.receiveShadow = recv;
    parent.add(inst);
    return inst;
  };
  addBoxBatch(shaftWalls, palette.concreteDark, false, false);
  addBoxBatch(shaftLedges, palette.concrete, false, false);
  addBoxBatch(shaftStrips, palette.coveGlow, false, false);

  // 3. Shaft Coaming Kerbs + Precision Dark-Steel Safety Railings + Outer Perimeter Balustrades
  const railParts = [];
  const capRails = [];
  for (const s of FLOOR.shafts) {
    const hw = s.w * 0.5 + 0.09;
    const hd = s.d * 0.5 + 0.09;
    railParts.push([s.cx, 0.06, s.cz - hd, s.w + 0.30, 0.12, 0.14]);
    railParts.push([s.cx, 0.06, s.cz + hd, s.w + 0.30, 0.12, 0.14]);
    railParts.push([s.cx - hw, 0.06, s.cz, 0.14, 0.12, s.d]);
    railParts.push([s.cx + hw, 0.06, s.cz, 0.14, 0.12, s.d]);

    // Brushed aluminum top handrail catching crisp specular highlights!
    capRails.push([s.cx, 1.03, s.cz - hd, s.w + 0.24, 0.032, 0.044]);
    capRails.push([s.cx, 1.03, s.cz + hd, s.w + 0.24, 0.032, 0.044]);
    capRails.push([s.cx - hw, 1.03, s.cz, 0.044, 0.032, s.d + 0.24]);
    capRails.push([s.cx + hw, 1.03, s.cz, 0.044, 0.032, s.d + 0.24]);

    // Slim mid-cable bars
    for (const ry of [0.36, 0.68]) {
      railParts.push([s.cx, ry, s.cz - hd, s.w + 0.20, 0.016, 0.016]);
      railParts.push([s.cx, ry, s.cz + hd, s.w + 0.20, 0.016, 0.016]);
      railParts.push([s.cx - hw, ry, s.cz, 0.016, 0.016, s.d + 0.20]);
      railParts.push([s.cx + hw, ry, s.cz, 0.016, 0.016, s.d + 0.20]);
    }
    for (const px of [-hw, 0, hw]) {
      for (const pz of [-hd, hd]) railParts.push([s.cx + px, 0.52, s.cz + pz, 0.038, 1.0, 0.038]);
    }
    railParts.push([s.cx - hw, 0.52, s.cz, 0.038, 1.0, 0.038]);
    railParts.push([s.cx + hw, 0.52, s.cz, 0.038, 1.0, 0.038]);
  }
  // Perimeter balustrade (open shakkei sky panorama!)
  capRails.push([0, 1.03, -8.92, 41.84, 0.034, 0.046]);
  capRails.push([0, 1.03,  8.92, 41.84, 0.034, 0.046]);
  capRails.push([-20.92, 1.03, 0, 0.046, 0.034, 17.84]);
  capRails.push([ 20.92, 1.03, 0, 0.046, 0.034, 17.84]);
  for (const ry of [0.34, 0.66]) {
    railParts.push([0, ry, -8.92, 41.8, 0.016, 0.016]);
    railParts.push([0, ry,  8.92, 41.8, 0.016, 0.016]);
    railParts.push([-20.92, ry, 0, 0.016, 0.016, 17.8]);
    railParts.push([ 20.92, ry, 0, 0.016, 0.016, 17.8]);
  }
  for (let x = -20; x <= 20; x += 4) {
    railParts.push([x, 0.51, -8.92, 0.036, 1.02, 0.036]);
    railParts.push([x, 0.51,  8.92, 0.036, 1.02, 0.036]);
  }
  for (let z = -8; z <= 8; z += 4) {
    railParts.push([-20.92, 0.51, z, 0.036, 1.02, 0.036]);
    railParts.push([ 20.92, 0.51, z, 0.036, 1.02, 0.036]);
  }
  addBoxBatch(railParts, palette.steel, false, false);
  addBoxBatch(capRails, palette.aluminum, false, false);

  // 4. 12 Articulated Layered Brutalist Columns (Godot PillarGuards + Multi-Layer Outer Pilaster Cladding + Corbel Capitals!)
  // Every layer batched into InstancedMesh so all 12 articulated pillars stay ultra-fast on Quest 3!
  const colPositions = [];
  for (const cx of FLOOR.columnX) {
    for (const cz of FLOOR.columnZ) colPositions.push([cx, cz]);
  }
  const cw = FLOOR.columnWidth; // 0.90 m inner structural concrete core
  const colPlinths = [];
  const colReveals = [];
  const colCores = [];
  const colOuterPanels = [];
  const colSteelCollars = [];
  const colAlumBands = [];
  const colCapGlows = [];
  const guardMatrices = [];

  for (const [cx, cz] of colPositions) {
    // Layer 0: Stepped dark concrete skirting shoe (y 0..0.14) + recessed 3cm shadow reveal (y 0.14..0.20)
    colPlinths.push([cx, 0.07, cz, cw + 0.10, 0.14, cw + 0.10]);
    colReveals.push([cx, 0.17, cz, cw - 0.06, 0.06, cw - 0.06]);

    // Layer 1: Inner recessed dark structural core (visible in the 4 crisp vertical corner kerfs & shadow reveals!)
    colCores.push([cx, 2.66, cz, cw - 0.04, 4.92, cw - 0.04]);

    // Layer 2: Proud 4-face outer board-formed concrete pilaster cladding layers (leaving 4 crisp vertical corner reveals!)
    // Split into 3 tectonic tiers: lower dado (0.20..1.52), mid shaft (1.64..3.12), upper shaft (3.22..4.78)
    const faceW = cw - 0.14; // 0.76 m proud face panel -> exposes 7 cm dark chamfered corner kerfs!
    const faceOff = cw * 0.5 + 0.018; // Stands proud outside the core!
    const tiers = [
      [0.86, 1.30], // Lower dado tier (y 0.21..1.51)
      [2.38, 1.44], // Mid shaft tier  (y 1.66..3.10)
      [4.00, 1.52], // Upper shaft tier (y 3.24..4.76)
    ];
    for (const [ty, th] of tiers) {
      colOuterPanels.push([cx, ty, cz - faceOff, faceW, th, 0.055]); // North outer layer
      colOuterPanels.push([cx, ty, cz + faceOff, faceW, th, 0.055]); // South outer layer
      colOuterPanels.push([cx - faceOff, ty, cz, 0.055, th, faceW]); // West outer layer
      colOuterPanels.push([cx + faceOff, ty, cz, 0.055, th, faceW]); // East outer layer
    }

    // Layer 3: Folded monochrome diagonal-striped PillarCornerGuards (matching Godot pillar_guards.gd, y 0.20..1.52!)
    for (let corner = 0; corner < 4; corner++) {
      const ang = corner * Math.PI * 0.5;
      const ox = (corner === 0 || corner === 3 ? 1 : -1) * (cw * 0.5 + 0.015);
      const oz = (corner === 0 || corner === 1 ? 1 : -1) * (cw * 0.5 + 0.015);
      const m = new THREE.Matrix4().compose(
        new THREE.Vector3(cx + ox, 0.86, cz + oz),
        new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 1, 0), ang),
        new THREE.Vector3(1, 1, 1)
      );
      guardMatrices.push(m);
    }

    // Layer 4: Waist steel datum collar (y = 1.58m, right above PillarGuards) + Mid-shaft tension band (y = 3.17m)
    colSteelCollars.push([cx, 1.58, cz, cw + 0.14, 0.09, cw + 0.14]);
    colAlumBands.push([cx, 1.635, cz, cw + 0.155, 0.018, cw + 0.155]);

    colSteelCollars.push([cx, 3.17, cz, cw + 0.10, 0.06, cw + 0.10]);
    colAlumBands.push([cx, 3.17, cz, cw + 0.115, 0.016, cw + 0.115]);

    // Layer 5: Recessed warm capital light reveal (y = 4.82m) + Stepped brutalist corbel capital into beams (y 4.89..5.18)
    colCapGlows.push([cx, 4.82, cz, cw + 0.04, 0.045, cw + 0.04]);
    colSteelCollars.push([cx, 4.92, cz, cw + 0.16, 0.12, cw + 0.16]);
    colPlinths.push([cx, 5.06, cz, cw + 0.24, 0.16, cw + 0.24]);
    colReveals.push([cx, 5.16, cz, cw + 0.06, 0.05, cw + 0.06]);
  }
  addBoxBatch(colPlinths, palette.concreteDark, false, true);
  addBoxBatch(colReveals, palette.revealShadow, false, false);
  addBoxBatch(colCores, palette.concreteDark, false, true);
  // Floor shader computes exact analytical raking column shadows -> disable redundant shadow-map pass on columns!
  addBoxBatch(colOuterPanels, palette.concrete, false, true);
  addBoxBatch(colSteelCollars, palette.steel, false, true);
  addBoxBatch(colAlumBands, palette.aluminum, false, false);
  addBoxBatch(colCapGlows, palette.coveGlow, false, false);

  // Diagonal-striped monochrome corner guard texture (exact echo of Godot's pillar_guards.gd!)
  const guardTexCanvas = document.createElement('canvas');
  guardTexCanvas.width = 64;
  guardTexCanvas.height = 256;
  const gtCtx = guardTexCanvas.getContext('2d');
  gtCtx.fillStyle = '#ece9e2';
  gtCtx.fillRect(0, 0, 64, 256);
  gtCtx.fillStyle = '#25272b';
  for (let y = -64; y < 320; y += 32) {
    gtCtx.beginPath();
    gtCtx.moveTo(0, y);
    gtCtx.lineTo(64, y + 18);
    gtCtx.lineTo(64, y + 34);
    gtCtx.lineTo(0, y + 16);
    gtCtx.closePath();
    gtCtx.fill();
  }
  const guardTex = new THREE.CanvasTexture(guardTexCanvas);
  guardTex.colorSpace = THREE.SRGBColorSpace;
  guardTex.wrapS = THREE.RepeatWrapping;
  guardTex.wrapT = THREE.RepeatWrapping;
  guardTex.anisotropy = 4;
  const guardMat = new THREE.MeshStandardMaterial({
    map: guardTex,
    roughness: 0.56,
    metalness: 0.12,
    envMapIntensity: 0.85,
  });
  // Chamfered corner bumper bar geometry (one InstancedMesh for all 48 corners!)
  const guardGeo = new THREE.BoxGeometry(0.11, 1.30, 0.11);
  const guardInst = new THREE.InstancedMesh(guardGeo, guardMat, guardMatrices.length);
  guardMatrices.forEach((m, i) => guardInst.setMatrixAt(i, m));
  guardInst.castShadow = false;
  guardInst.receiveShadow = true;
  root.add(guardInst);

  // 5. Stereotomic Concrete Baffle Fin Walls (strictly on BUFFER edge cells — compression & release!)
  const baffleBodies = [];
  const baffleReveals = [];
  for (const b of FLOOR.baffles) {
    baffleReveals.push([b.cx, 0.04, b.cz, b.hx * 2 - 0.06, 0.08, b.hz * 2 - 0.06]);
    baffleBodies.push([b.cx, 0.08 + (b.h - 0.16) * 0.5, b.cz, b.hx * 2, b.h - 0.16, b.hz * 2]);
    baffleReveals.push([b.cx, b.h - 0.04, b.cz, b.hx * 2 - 0.06, 0.08, b.hz * 2 - 0.06]);
  }
  addBoxBatch(baffleReveals, palette.revealShadow, false, false);
  addBoxBatch(baffleBodies, palette.concrete, true, true);

  // 6. Distant Brutalist Void Tower Skyline Silhouettes (Shakkei — monumental altitude outside!)
  const skylineTowers = [
    [-58, -14, -46, 12, 95, 12],
    [-32, -22, -62, 16, 120, 14],
    [  8, -18, -68, 14, 110, 14],
    [ 44, -10, -54, 18, 130, 12],
    [ 68, -24, -16, 14, 105, 18],
    [ 62, -16,  34, 12, 115, 14],
    [ 22, -28,  58, 18, 100, 14],
    [-26, -15,  56, 14, 124, 12],
    [-64, -20,  28, 16, 108, 16],
    [-66, -12, -12, 12, 98, 12],
  ];
  const skylineMat = new THREE.MeshStandardMaterial({
    color: 0x5c6066,
    roughness: 0.92,
    metalness: 0.05,
  });
  addBoxBatch(skylineTowers, skylineMat, false, false);

  // 7. Overhead Ceiling Cutaway Group (hidden cleanly in [Tab] Plan Cutaway View!)
  const ceilingGroup = new THREE.Group();
  ceilingGroup.name = 'OverheadCeilingCutaway';
  root.add(ceilingGroup);

  const beamDefs = [
    [0, 5.56, -7.0, 42.0, 0.76, 0.96],
    [0, 5.56,  7.0, 42.0, 0.76, 0.96],
    [0, 5.82, -8.85, 42.0, 0.36, 0.30],
    [0, 5.82,  8.85, 42.0, 0.36, 0.30],
    [-20.85, 5.82, 0, 0.30, 0.36, 17.4],
    [ 20.85, 5.82, 0, 0.30, 0.36, 17.4],
    ...FLOOR.columnX.map((cx) => [cx, 5.66, 0, 0.54, 0.52, 13.1]),
    [-10, 5.76, -3.2, 6.4, 0.38, 0.4],
    [-10, 5.76,  3.2, 6.4, 0.38, 0.4],
    [ 10, 5.76, -3.2, 6.4, 0.38, 0.4],
    [ 10, 5.76,  3.2, 6.4, 0.38, 0.4],
  ];
  addBoxBatch(beamDefs, palette.concrete, false, true, ceilingGroup);

  // Warm longitudinal architectural cove-light slots recessed along z = +-6.48 under downstand beams!
  const coveStrips = [
    [0, 5.24, -6.48, 39.0, 0.05, 0.05],
    [0, 5.24,  6.48, 39.0, 0.05, 0.05],
  ];
  addBoxBatch(coveStrips, palette.coveGlow, false, false, ceilingGroup);

  const ceilStrips = [
    [0, 5.96, -6.0, 42.0, 0.14, 6.0],
    [0, 5.96,  6.0, 42.0, 0.14, 6.0],
    [-17.0, 5.96, 0, 8.0, 0.14, 6.0],
    [  0.0, 5.96, 0, 14.0, 0.14, 6.0],
    [ 17.0, 5.96, 0, 8.0, 0.14, 6.0],
  ];
  addBoxBatch(ceilStrips, palette.concreteDark, false, false, ceilingGroup);

  // 11 Luminous Skylight Coffers + Crisp Dark-Steel Mondrian Mullions (echoing Palle's gallery references!)
  const skylights = [
    [-17.0, 5.84, -4.8, 3.6, 0.04, 2.6],
    [-17.0, 5.84,  4.8, 3.6, 0.04, 2.6],
    [ -9.5, 5.84, -5.0, 6.2, 0.04, 2.4],
    [ -9.5, 5.84,  5.0, 6.2, 0.04, 2.4],
    [  0.0, 5.84, -5.0, 7.2, 0.04, 2.4],
    [  0.0, 5.84,  0.0, 7.2, 0.04, 3.8],
    [  0.0, 5.84,  5.0, 7.2, 0.04, 2.4],
    [  9.5, 5.84, -5.0, 6.2, 0.04, 2.4],
    [  9.5, 5.84,  5.0, 6.2, 0.04, 2.4],
    [ 17.0, 5.84, -4.8, 3.6, 0.04, 2.6],
    [ 17.0, 5.84,  4.8, 3.6, 0.04, 2.6],
  ];
  addBoxBatch(skylights, palette.skylightGlow, false, false, ceilingGroup);

  // Dark steel skylight perimeter frames & asymmetric Mondrian cross-mullions (1 InstancedMesh!)
  const mullions = [];
  for (const [cx, cy, cz, w, , d] of skylights) {
    const my = cy - 0.05;
    mullions.push([cx, my, cz - d * 0.5, w + 0.08, 0.10, 0.07]);
    mullions.push([cx, my, cz + d * 0.5, w + 0.08, 0.10, 0.07]);
    mullions.push([cx - w * 0.5, my, cz, 0.07, 0.10, d]);
    mullions.push([cx + w * 0.5, my, cz, 0.07, 0.10, d]);
    // Asymmetric architectural crossbars (Mondrian rhythm!)
    mullions.push([cx - w * 0.14, my, cz, 0.05, 0.09, d]);
    mullions.push([cx + w * 0.18, my, cz + d * 0.12, w * 0.64, 0.09, 0.05]);
  }
  addBoxBatch(mullions, palette.steel, false, false, ceilingGroup);

  // 8. Whisper-Subtle Volumetric Architectural Sunbeams (3 low-cost AdditiveBlending light curtains!)
  const volBeamMat = new THREE.ShaderMaterial({
    transparent: true,
    depthWrite: false,
    side: THREE.DoubleSide,
    blending: THREE.AdditiveBlending,
    uniforms: {
      uColor: { value: new THREE.Color(0xfff1de) },
    },
    vertexShader: /* glsl */ `
      varying vec2 vUv;
      varying vec3 vNormalW;
      varying vec3 vViewDir;
      void main() {
        vUv = uv;
        vec4 wp = modelMatrix * vec4(position, 1.0);
        vNormalW = normalize(mat3(modelMatrix) * normal);
        vViewDir = normalize(cameraPosition - wp.xyz);
        gl_Position = projectionMatrix * viewMatrix * wp;
      }
    `,
    fragmentShader: /* glsl */ `
      uniform vec3 uColor;
      varying vec2 vUv;
      varying vec3 vNormalW;
      varying vec3 vViewDir;
      void main() {
        float edgeX = sin(vUv.x * 3.14159265);
        float fadeY = smoothstep(0.0, 0.25, vUv.y) * smoothstep(1.0, 0.20, vUv.y);
        float grazing = pow(abs(dot(vNormalW, vViewDir)), 1.3);
        float alpha = edgeX * edgeX * fadeY * grazing * 0.075;
        gl_FragColor = vec4(uColor * alpha, alpha);
      }
    `,
  });
  for (const [bx, bz, bw, rotY] of [
    [-0.8, -0.4, 5.6, 0.25],
    [-1.2, -0.6, 4.4, -1.15],
    [ 8.8, -4.5, 4.2, 0.15],
  ]) {
    const beam = new THREE.Mesh(new THREE.PlaneGeometry(bw, 6.6), volBeamMat);
    beam.position.set(bx, 2.85, bz);
    beam.rotation.set(0.24, rotY, -0.22);
    beam.castShadow = false;
    ceilingGroup.add(beam);
  }

  // 9. Flush Promenade Route Guide Thread (1 batched InstancedMesh — zero extra draw calls!)
  const routeGroup = new THREE.Group();
  routeGroup.name = 'PromenadeRouteGuide';
  const routePts = [
    new THREE.Vector3(10.0, 0.008, 5.5),
    new THREE.Vector3(0.0,  0.008, 5.5),
    new THREE.Vector3(0.0,  0.008, -3.2),
    new THREE.Vector3(0.0,  0.008, 5.5),
    new THREE.Vector3(-3.0, 0.008, 5.5),
    new THREE.Vector3(-15.0,0.008, 5.5),
    new THREE.Vector3(-15.0,0.008, 3.4),
    new THREE.Vector3(-15.0,0.008, -5.5),
    new THREE.Vector3(9.0,  0.008, -5.5),
    new THREE.Vector3(15.0, 0.008, -5.5),
    new THREE.Vector3(15.0, 0.008, 3.6),
    new THREE.Vector3(15.0, 0.008, -1.4),
  ];
  const segCount = routePts.length - 1;
  const routeInst = new THREE.InstancedMesh(new THREE.BoxGeometry(0.04, 0.006, 1.0), palette.steel, segCount);
  for (let i = 0; i < segCount; i++) {
    const a = routePts[i];
    const b = routePts[i + 1];
    const len = Math.max(0.01, a.distanceTo(b));
    dummy.position.copy(a).add(b).multiplyScalar(0.5);
    dummy.lookAt(b);
    dummy.scale.set(1, 1, len);
    dummy.updateMatrix();
    routeInst.setMatrixAt(i, dummy.matrix);
  }
  routeInst.castShadow = false;
  routeGroup.add(routeInst);
  const wpGeo = new THREE.CylinderGeometry(0.16, 0.16, 0.012, 20);
  const wpInst = new THREE.InstancedMesh(wpGeo, palette.aluminum, STATIONS.length + 1);
  STATIONS.forEach((st, i) => {
    dummy.position.set(st.viewPos.x, 0.007, st.viewPos.z);
    dummy.rotation.set(0, 0, 0);
    dummy.scale.set(1, 1, 1);
    dummy.updateMatrix();
    wpInst.setMatrixAt(i, dummy.matrix);
  });
  dummy.position.set(DESCENT_BAY.viewPos.x, 0.007, DESCENT_BAY.viewPos.z);
  dummy.updateMatrix();
  wpInst.setMatrixAt(STATIONS.length, dummy.matrix);
  wpInst.castShadow = false;
  routeGroup.add(wpInst);
  root.add(routeGroup);

  return {
    root,
    ceilingGroup,
    floorMesh,
    floorMat,
    routeGroup,
    setContractOverlay(enabled) {
      floorMat.uniforms.uContractOverlay.value = enabled ? 0.68 : 0.14;
    },
    setRouteVisible(visible) {
      routeGroup.visible = visible;
    },
    setCeilingVisible(visible) {
      ceilingGroup.visible = visible;
    },
  };
}

// ---------- Build All 6 Interactive Point Trace Stations + Arrival & Descent ----------

export function buildFloor4Stations(scene, contract, palette, shell, callbacks) {
  const stationsRoot = new THREE.Group();
  stationsRoot.name = 'Floor04_Stations';
  scene.add(stationsRoot);

  const interactables = [];
  const drawSurfaces = [];
  const dynamicTracesGroup = new THREE.Group();
  dynamicTracesGroup.name = 'User3DTraces';
  stationsRoot.add(dynamicTracesGroup);

  const state = {
    activeTool: 'bead_40',
    grainMeters: 0.04,
    contractOverlay: false,
    routeVisible: true,
    turnMode: 'smooth',    // 'smooth' (continuous + FOV vignette default) | 'snap' (30deg)
    vignetteEnabled: true, // Dynamic peripheral FOV comfort vignette while walking/turning
    latestRawGesture: createDefaultGesture(),
    activeBeadTrace: null,
    activeBubbleChain: null,
    rollingBalls: [],
    rampTrails: [],
  };

  function setTool(toolId, notify = true) {
    state.activeTool = toolId;
    if (toolId === 'bead_10') state.grainMeters = 0.01;
    if (toolId === 'bead_40') state.grainMeters = 0.04;
    if (toolId === 'bead_80') state.grainMeters = 0.08;
    if (glassButtons.ink) glassButtons.ink.setActive(toolId === 'glass_ink');
    if (glassButtons.erase) glassButtons.erase.setActive(toolId === 'glass_erase');
    if (beadButtons.b10) beadButtons.b10.setActive(toolId === 'bead_10');
    if (beadButtons.b40) beadButtons.b40.setActive(toolId === 'bead_40');
    if (beadButtons.b80) beadButtons.b80.setActive(toolId === 'bead_80');
    if (bubbleBtn) bubbleBtn.setActive(toolId === 'bubble');
    if (activeHalo) {
      const hx = toolId === 'bead_10' ? -0.74 : toolId === 'bead_80' ? 0.74 : 0.0;
      activeHalo.visible = toolId.startsWith('bead_');
      activeHalo.position.x = hx;
    }
    if (notify && callbacks.onToolChanged) callbacks.onToolChanged(toolId);
  }

  // =========================================================================
  // 00. ARRIVAL VESTIBULE — GRID CONTRACT & VR COMFORT PLINTH (x=+10.0, z=+7.35)
  // =========================================================================
  const arrivalPlinth = buildPlinth(stationsRoot, palette, {
    x: 10.0,
    z: 7.35,
    w: 2.18,
    d: 0.68,
    h: 0.90,
    rotY: 0,
    title: 'FLOOR 04 / POINT TRACE',
    lines: [
      'L-STICK: WALK · R-STICK: SMOOTH TURN',
      'GRIP: TELEPORT · TRIGGER: DRAW / PRESS',
      'COMFORT: FOV VIGNETTE ON BY DEFAULT',
    ],
  });

  const btnContract = addDiegeticButton(arrivalPlinth.group, interactables, {
    id: 'toggle_contract',
    label: 'GRID ZONES',
    pos: [-0.82, arrivalPlinth.topY + 0.02, 0.16],
    size: [0.34, 0.045, 0.11],
    active: false,
    onPress: (ctx, btn) => {
      state.contractOverlay = !state.contractOverlay;
      shell.setContractOverlay(state.contractOverlay);
      btn.setActive(state.contractOverlay);
      callbacks.onFeedback?.('click', ctx?.hand);
      callbacks.onNotice?.(state.contractOverlay ? 'GRID CONTRACT ZONES: VISIBLE' : 'GRID CONTRACT ZONES: SUBTLE');
    },
  });
  const btnRoute = addDiegeticButton(arrivalPlinth.group, interactables, {
    id: 'toggle_route',
    label: 'ROUTE LINE',
    pos: [-0.42, arrivalPlinth.topY + 0.02, 0.16],
    size: [0.34, 0.045, 0.11],
    active: true,
    onPress: (ctx, btn) => {
      state.routeVisible = !state.routeVisible;
      shell.setRouteVisible(state.routeVisible);
      btn.setActive(state.routeVisible);
      callbacks.onFeedback?.('click', ctx?.hand);
    },
  });
  const btnTurnMode = addDiegeticButton(arrivalPlinth.group, interactables, {
    id: 'toggle_turn_mode',
    label: 'TURN: SMOOTH',
    pos: [0.0, arrivalPlinth.topY + 0.02, 0.16],
    size: [0.38, 0.045, 0.11],
    active: true,
    onPress: (ctx, btn) => {
      state.turnMode = state.turnMode === 'smooth' ? 'snap' : 'smooth';
      btn.label = state.turnMode === 'smooth' ? 'TURN: SMOOTH' : 'TURN: SNAP';
      btn.setActive(state.turnMode === 'smooth');
      callbacks.onComfortChanged?.(state.turnMode, state.vignetteEnabled);
      callbacks.onFeedback?.('click', ctx?.hand);
      callbacks.onNotice?.(state.turnMode === 'smooth' ? 'VR TURN: CONTINUOUS SMOOTH + VIGNETTE' : 'VR TURN: 30° SNAP');
    },
  });
  const btnVignette = addDiegeticButton(arrivalPlinth.group, interactables, {
    id: 'toggle_vignette',
    label: 'VIGNETTE',
    pos: [0.42, arrivalPlinth.topY + 0.02, 0.16],
    size: [0.34, 0.045, 0.11],
    active: true,
    onPress: (ctx, btn) => {
      state.vignetteEnabled = !state.vignetteEnabled;
      btn.setActive(state.vignetteEnabled);
      callbacks.onComfortChanged?.(state.turnMode, state.vignetteEnabled);
      callbacks.onFeedback?.('click', ctx?.hand);
      callbacks.onNotice?.(state.vignetteEnabled ? 'MOVEMENT FOV VIGNETTE: ON' : 'MOVEMENT FOV VIGNETTE: OFF');
    },
  });
  addDiegeticButton(arrivalPlinth.group, interactables, {
    id: 'clear_all_traces',
    label: 'RESET',
    pos: [0.80, arrivalPlinth.topY + 0.02, 0.16],
    size: [0.28, 0.045, 0.11],
    onPress: (ctx) => {
      clearAllTraces();
      callbacks.onFeedback?.('clear', ctx?.hand);
      callbacks.onNotice?.('ALL USER TRACES CLEARED');
    },
  });

  // =========================================================================
  // 01. STATION 01 — GLASS KEEPS CONTACT (Bay 01: x = -1.0, z = -5.4)
  // =========================================================================
  const glassGroup = new THREE.Group();
  glassGroup.position.set(-1.0, 0, -5.4);
  stationsRoot.add(glassGroup);

  const paneW = 3.2;
  const paneH = 2.05;
  const paneCenterY = 1.62;

  for (const fp of [
    [0, paneCenterY - paneH * 0.5 - 0.05, 0, paneW + 0.18, 0.10, 0.14],
    [0, paneCenterY + paneH * 0.5 + 0.05, 0, paneW + 0.18, 0.10, 0.14],
    [-paneW * 0.5 - 0.05, paneCenterY, 0, 0.10, paneH + 0.10, 0.14],
    [ paneW * 0.5 + 0.05, paneCenterY, 0, 0.10, paneH + 0.10, 0.14],
    [-paneW * 0.5 - 0.05, 0.30, 0, 0.16, 0.60, 0.50],
    [ paneW * 0.5 + 0.05, 0.30, 0, 0.16, 0.60, 0.50],
  ]) {
    const m = new THREE.Mesh(new THREE.BoxGeometry(fp[3], fp[4], fp[5]), palette.steel);
    m.position.set(fp[0], fp[1], fp[2]);
    m.castShadow = true;
    m.receiveShadow = true;
    glassGroup.add(m);
  }
  // Machined brushed-aluminum corner clamps gripping the glass pane
  for (const sx of [-paneW * 0.5 + 0.08, paneW * 0.5 - 0.08]) {
    for (const sy of [paneCenterY - paneH * 0.5 + 0.14, paneCenterY + paneH * 0.5 - 0.14]) {
      const clamp = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.08, 0.07), palette.aluminum);
      clamp.position.set(sx, sy, 0);
      glassGroup.add(clamp);
    }
  }

  const glassCanvas = document.createElement('canvas');
  glassCanvas.width = 1024;
  glassCanvas.height = 640;
  const gCtx = glassCanvas.getContext('2d');

  function seedGlassCanvas() {
    gCtx.clearRect(0, 0, 1024, 640);
    gCtx.strokeStyle = 'rgba(255,255,255,0.28)';
    gCtx.lineWidth = 4;
    gCtx.strokeRect(4, 4, 1016, 632);
    gCtx.lineCap = 'round';
    gCtx.lineJoin = 'round';
    gCtx.strokeStyle = 'rgba(14, 16, 20, 0.94)';
    gCtx.lineWidth = 10;
    gCtx.beginPath();
    gCtx.moveTo(180, 380);
    gCtx.bezierCurveTo(250, 210, 360, 200, 420, 310);
    gCtx.stroke();
    gCtx.beginPath();
    gCtx.moveTo(575, 290);
    gCtx.bezierCurveTo(645, 415, 760, 370, 835, 230);
    gCtx.stroke();
  }
  seedGlassCanvas();

  const glassTex = new THREE.CanvasTexture(glassCanvas);
  glassTex.colorSpace = THREE.SRGBColorSpace;
  glassTex.anisotropy = 4;
  glassTex.needsUpdate = true;

  // Architectural glass pane catching crisp PMREM skylight reflections!
  const glassBackdrop = new THREE.Mesh(
    new THREE.PlaneGeometry(paneW, paneH),
    new THREE.MeshPhysicalMaterial({
      color: 0xe6edf2,
      roughness: 0.05,
      metalness: 0.12,
      reflectivity: 0.9,
      clearcoat: 1.0,
      transparent: true,
      opacity: 0.18,
      side: THREE.DoubleSide,
      depthWrite: false,
      envMapIntensity: 1.5,
    })
  );
  glassBackdrop.position.set(0, paneCenterY, 0);
  glassGroup.add(glassBackdrop);

  const glassDrawMesh = new THREE.Mesh(
    new THREE.PlaneGeometry(paneW, paneH),
    new THREE.MeshBasicMaterial({
      map: glassTex,
      transparent: true,
      side: THREE.DoubleSide,
      depthWrite: false,
    })
  );
  glassDrawMesh.position.set(0, paneCenterY, 0.005);
  let lastGlassUV = null;
  glassDrawMesh.userData.drawSurface = {
    id: 'glass_wall_surface',
    onStrokeStart(uv, ctx) {
      lastGlassUV = uv.clone();
      paintGlass(uv, uv, state.activeTool === 'glass_erase');
      callbacks.onFeedback?.('glass', ctx?.hand);
    },
    onStrokeMove(uv) {
      if (!lastGlassUV) lastGlassUV = uv.clone();
      paintGlass(lastGlassUV, uv, state.activeTool === 'glass_erase');
      lastGlassUV.copy(uv);
    },
    onStrokeEnd() {
      lastGlassUV = null;
    },
  };
  drawSurfaces.push(glassDrawMesh);
  glassGroup.add(glassDrawMesh);

  function paintGlass(uvA, uvB, erase) {
    const x0 = uvA.x * glassCanvas.width;
    const y0 = (1.0 - uvA.y) * glassCanvas.height;
    const x1 = uvB.x * glassCanvas.width;
    const y1 = (1.0 - uvB.y) * glassCanvas.height;
    gCtx.save();
    gCtx.lineCap = 'round';
    gCtx.lineJoin = 'round';
    if (erase) {
      gCtx.globalCompositeOperation = 'destination-out';
      gCtx.strokeStyle = 'rgba(0,0,0,1)';
      gCtx.lineWidth = 42;
    } else {
      gCtx.globalCompositeOperation = 'source-over';
      gCtx.strokeStyle = 'rgba(12, 14, 18, 0.95)';
      gCtx.lineWidth = 9;
    }
    gCtx.beginPath();
    gCtx.moveTo(x0, y0);
    gCtx.lineTo(x1, y1);
    gCtx.stroke();
    gCtx.restore();
    glassTex.needsUpdate = true;
  }

  const glassPlinth = buildPlinth(glassGroup, palette, {
    x: 0,
    z: 0.78,
    w: 1.48,
    d: 0.48,
    h: 0.86,
    title: '01 / GLASS KEEPS CONTACT',
    lines: [
      'AIM OR TOUCH PANE + HOLD TRIGGER',
      'LIFT TO LEAVE AN UNMARKED GAP',
      'WALK BEHIND TO VIEW THROUGH INK',
    ],
  });
  const glassButtons = {};
  glassButtons.ink = addDiegeticButton(glassPlinth.group, interactables, {
    id: 'glass_ink',
    label: 'INK PEN',
    pos: [-0.42, glassPlinth.topY + 0.02, 0.12],
    active: false,
    onPress: (ctx) => {
      setTool('glass_ink');
      callbacks.onFeedback?.('click', ctx?.hand);
      callbacks.onNotice?.('ACTIVE TOOL: GLASS INK PEN');
    },
  });
  glassButtons.erase = addDiegeticButton(glassPlinth.group, interactables, {
    id: 'glass_erase',
    label: 'ERASER',
    pos: [0.0, glassPlinth.topY + 0.02, 0.12],
    active: false,
    onPress: (ctx) => {
      setTool('glass_erase');
      callbacks.onFeedback?.('click', ctx?.hand);
      callbacks.onNotice?.('ACTIVE TOOL: GLASS ERASER');
    },
  });
  addDiegeticButton(glassPlinth.group, interactables, {
    id: 'glass_clear',
    label: 'WIPE PANE',
    pos: [0.42, glassPlinth.topY + 0.02, 0.12],
    onPress: (ctx) => {
      gCtx.clearRect(0, 0, glassCanvas.width, glassCanvas.height);
      gCtx.strokeStyle = 'rgba(255,255,255,0.28)';
      gCtx.lineWidth = 4;
      gCtx.strokeRect(4, 4, 1016, 632);
      glassTex.needsUpdate = true;
      callbacks.onFeedback?.('clear', ctx?.hand);
    },
  });

  // =========================================================================
  // 02. STATION 02 — THREE GRAIN BEADS (10 / 40 / 80 mm) (Bay 02: x=-3, z=+4.4)
  // =========================================================================
  const beadsGroup = new THREE.Group();
  beadsGroup.position.set(-3.0, 0, 4.4);
  stationsRoot.add(beadsGroup);

  const beadPlinth = buildPlinth(beadsGroup, palette, {
    x: 0,
    z: 0,
    w: 2.38,
    d: 0.78,
    h: 0.88,
    plaqueLift: 0.44,
    plaqueBack: 0.34,
    title: '02 / THREE GRAIN BEADS',
    lines: [
      'GRAIN: 40 mm  ·  SAMPLES: 000',
      'HOLD TRIGGER IN AIR TO DRAW 3D BEND',
      'RELEASE TO ARCHIVE TO BAYS 03 & 05',
    ],
  });

  const activeHalo = new THREE.Mesh(
    new THREE.TorusGeometry(0.115, 0.008, 10, 32),
    palette.coveGlow
  );
  activeHalo.rotation.x = Math.PI * 0.5;
  activeHalo.position.set(0.0, beadPlinth.topY + 0.02, 0.02);
  beadsGroup.add(activeHalo);

  const beadSpecs = [
    { key: 'b10', tool: 'bead_10', label: '10 mm', r: 0.038, x: -0.74, mat: palette.chalkWhite },
    { key: 'b40', tool: 'bead_40', label: '40 mm', r: 0.058, x:  0.00, mat: palette.aluminum },
    { key: 'b80', tool: 'bead_80', label: '80 mm', r: 0.084, x:  0.74, mat: palette.obsidian },
  ];
  const beadButtons = {};
  for (const bs of beadSpecs) {
    const collar = new THREE.Mesh(new THREE.CylinderGeometry(0.055, 0.068, 0.026, 20), palette.aluminum);
    collar.position.set(bs.x, beadPlinth.topY + 0.013, 0.02);
    beadsGroup.add(collar);

    const stem = new THREE.Mesh(new THREE.CylinderGeometry(0.014, 0.020, 0.14, 14), palette.steel);
    stem.position.set(bs.x, beadPlinth.topY + 0.08, 0.02);
    beadsGroup.add(stem);

    const sphere = new THREE.Mesh(new THREE.SphereGeometry(bs.r, 24, 18), bs.mat);
    sphere.position.set(bs.x, beadPlinth.topY + 0.15 + bs.r, 0.02);
    sphere.castShadow = true;
    sphere.userData.interactable = {
      id: `pick_${bs.tool}`,
      label: `Pick ${bs.label} Bead`,
      kind: 'bead',
      onPress: (ctx) => {
        setTool(bs.tool);
        callbacks.onFeedback?.('bead', ctx?.hand);
        callbacks.onNotice?.(`BEAD ARMED: ${bs.label} GRAIN — HOLD TRIGGER IN AIR TO TRACE`);
      },
    };
    interactables.push(sphere);
    beadsGroup.add(sphere);

    beadButtons[bs.key] = addDiegeticButton(beadPlinth.group, interactables, {
      id: `btn_${bs.tool}`,
      label: bs.label,
      pos: [bs.x, beadPlinth.topY + 0.02, 0.22],
      size: [0.30, 0.045, 0.12],
      active: bs.tool === 'bead_40',
      onPress: (ctx) => {
        setTool(bs.tool);
        callbacks.onFeedback?.('bead', ctx?.hand);
        callbacks.onNotice?.(`BEAD ARMED: ${bs.label} GRAIN — HOLD TRIGGER IN AIR TO TRACE`);
      },
    });
  }

  function updateBeadPlaque(sampleCount) {
    const mm = Math.round(state.grainMeters * 1000);
    beadPlinth.plaque.update('02 / THREE GRAIN BEADS', [
      `GRAIN: ${mm} mm  ·  SAMPLES: ${String(sampleCount).padStart(3, '0')}`,
      'HOLD TRIGGER IN AIR TO DRAW 3D BEND',
      'RELEASE TO ARCHIVE TO BAYS 03 & 05',
    ]);
  }

  // =========================================================================
  // 03. STATION 03 — YOUR TRACE IN THE SHAFT GRID (Bay 03: x=-18.6, z=+3.4)
  // =========================================================================
  const gridBay = new THREE.Group();
  gridBay.position.set(-18.6, 0, 3.4);
  gridBay.rotation.y = Math.PI * 0.5;
  stationsRoot.add(gridBay);

  const latticeW = 5.2;
  const latticeH = 3.0;
  const latticeCenterY = 2.05;

  for (const fp of [
    [0, latticeCenterY - latticeH * 0.5, 0, latticeW + 0.18, 0.11, 0.13],
    [0, latticeCenterY + latticeH * 0.5, 0, latticeW + 0.18, 0.11, 0.13],
    [-latticeW * 0.5, latticeCenterY, 0, 0.11, latticeH + 0.11, 0.13],
    [ latticeW * 0.5, latticeCenterY, 0, 0.11, latticeH + 0.11, 0.13],
    [-latticeW * 0.5, 0.28, 0, 0.18, 0.56, 0.50],
    [ latticeW * 0.5, 0.28, 0, 0.18, 0.56, 0.50],
  ]) {
    const m = new THREE.Mesh(new THREE.BoxGeometry(fp[3], fp[4], fp[5]), palette.steel);
    m.position.set(fp[0], fp[1], fp[2]);
    m.castShadow = true;
    gridBay.add(m);
  }

  // Real 3D metallic lattice rods (instanced — catches PMREM reflections instead of 1px lines!)
  const rodParts = [];
  const step = 0.4;
  for (let x = -latticeW * 0.5 + step; x < latticeW * 0.5 - 0.01; x += step) {
    rodParts.push([x, latticeCenterY, 0, 0.012, latticeH, 0.012]);
  }
  for (let y = latticeCenterY - latticeH * 0.5 + step; y < latticeCenterY + latticeH * 0.5 - 0.01; y += step) {
    rodParts.push([0, y, 0, latticeW, 0.012, 0.012]);
  }
  const dummyL = new THREE.Object3D();
  const latticeRodInst = new THREE.InstancedMesh(new THREE.BoxGeometry(1, 1, 1), palette.steel, rodParts.length);
  rodParts.forEach((d, i) => {
    dummyL.position.set(d[0], d[1], d[2]);
    dummyL.scale.set(d[3], d[4], d[5]);
    dummyL.updateMatrix();
    latticeRodInst.setMatrixAt(i, dummyL.matrix);
  });
  gridBay.add(latticeRodInst);

  const archiveTraceHost = new THREE.Group();
  archiveTraceHost.position.set(0, latticeCenterY, 0.06);
  gridBay.add(archiveTraceHost);

  const gridPlinth = buildPlinth(gridBay, palette, {
    x: 0,
    z: 0.92,
    w: 1.56,
    d: 0.50,
    h: 0.88,
    title: '03 / TRACE IN THE SHAFT GRID',
    lines: [
      'ARCHIVE COPY OF YOUR LATEST 3D BEND',
      'NORMALIZED TO 5.2 × 3.0 m LATTICE',
      'DRAW AT BAY 02 TO UPDATE LIVE',
    ],
  });

  function renderArchiveLattice(rawPts, grainM) {
    clearGroup(archiveTraceHost);
    const qPts = quantizePath(rawPts, grainM);
    if (qPts.length < 2) return;
    const norm = normalizePointsToBox(qPts, latticeW * 0.78, latticeH * 0.72, 0.85);
    archiveTraceHost.add(buildInstancedTubePath(norm, 0.016, palette.obsidian));
    archiveTraceHost.add(buildInstancedNodes(norm, 0.042, palette.aluminum));

    gridPlinth.plaque.update('03 / TRACE IN THE SHAFT GRID', [
      `STORED BEND: ${norm.length} VERTICES @ ${Math.round(grainM * 1000)} mm`,
      'PAUSES ARE ABSENT — ONLY ADDRESSES STAY',
      'DRAW NEW BEND AT BAY 02 TO REPLACE',
    ]);
  }

  // =========================================================================
  // 04. STATION 04 — GRAVITY CARRIES THE DRAWING (Bay 04: x=-17.4, z=-4.4)
  // =========================================================================
  const rampGroup = new THREE.Group();
  rampGroup.position.set(-17.4, 0, -4.4);
  stationsRoot.add(rampGroup);

  const rampLen = 4.2;
  const rampW = 1.45;
  const rampSlope = 0.285;
  const rampCenterY = 0.96;

  const plank = new THREE.Mesh(new THREE.BoxGeometry(rampW, 0.09, rampLen), palette.timberMono);
  plank.position.set(0, rampCenterY, 0);
  plank.rotation.x = rampSlope;
  plank.castShadow = true;
  plank.receiveShadow = true;
  rampGroup.add(plank);

  for (const sx of [-rampW * 0.5 - 0.03, rampW * 0.5 + 0.03]) {
    const rail = new THREE.Mesh(new THREE.BoxGeometry(0.06, 0.17, rampLen), palette.steel);
    rail.position.set(sx, rampCenterY + 0.045, 0);
    rail.rotation.x = rampSlope;
    rampGroup.add(rail);

    const railLip = new THREE.Mesh(new THREE.BoxGeometry(0.066, 0.014, rampLen), palette.aluminum);
    railLip.position.set(sx, rampCenterY + 0.135, 0);
    railLip.rotation.x = rampSlope;
    rampGroup.add(railLip);
  }

  const highPier = new THREE.Mesh(new THREE.BoxGeometry(rampW, 1.54, 0.28), palette.concreteDark);
  highPier.position.set(0, 0.77, -1.85);
  highPier.castShadow = true;
  rampGroup.add(highPier);
  const lowPier = new THREE.Mesh(new THREE.BoxGeometry(rampW, 0.40, 0.28), palette.concreteDark);
  lowPier.position.set(0, 0.20, 1.85);
  rampGroup.add(lowPier);

  // 3 staggered brushed-aluminum & dark-steel deflection pegs
  const pegSpecs = [
    { x: -0.26, z: -0.55 },
    { x:  0.24, z:  0.18 },
    { x: -0.10, z:  0.95 },
  ];
  const pegGeo = new THREE.CylinderGeometry(0.056, 0.062, 0.24, 18);
  const pegCapGeo = new THREE.CylinderGeometry(0.058, 0.058, 0.025, 18);
  for (const pg of pegSpecs) {
    const py = rampSurfaceY(pg.z) + 0.10;
    const peg = new THREE.Mesh(pegGeo, palette.steel);
    peg.position.set(pg.x, py, pg.z);
    peg.castShadow = true;
    rampGroup.add(peg);
    const cap = new THREE.Mesh(pegCapGeo, palette.aluminum);
    cap.position.set(pg.x, py + 0.13, pg.z);
    rampGroup.add(cap);
  }

  const tray = new THREE.Mesh(new THREE.BoxGeometry(rampW + 0.22, 0.24, 0.64), palette.concreteDark);
  tray.position.set(0, 0.12, 2.38);
  tray.receiveShadow = true;
  rampGroup.add(tray);

  function rampSurfaceY(localZ) {
    return rampCenterY - localZ * Math.sin(rampSlope) + 0.045;
  }

  const rampTrailsGroup = new THREE.Group();
  rampGroup.add(rampTrailsGroup);

  function spawnRampBall(laneX, ctx) {
    const radius = 0.105;
    const ballMesh = new THREE.Mesh(new THREE.SphereGeometry(radius, 24, 18), palette.obsidian);
    ballMesh.castShadow = true;
    const startZ = -1.92;
    const startY = rampSurfaceY(startZ) + radius;
    ballMesh.position.set(laneX, startY, startZ);
    rampGroup.add(ballMesh);

    const trailContainer = new THREE.Group();
    rampTrailsGroup.add(trailContainer);

    state.rollingBalls.push({
      mesh: ballMesh,
      radius,
      vx: (Math.random() - 0.5) * 0.08,
      vz: 0.35,
      lastPt: ballMesh.position.clone(),
      trailContainer,
      segCount: 0,
      done: false,
      age: 0,
    });
    state.rampTrails.push(trailContainer, ballMesh);
    callbacks.onFeedback?.('roll', ctx?.hand);
  }

  const rampPlinth = buildPlinth(rampGroup, palette, {
    x: 1.78,
    z: 0.0,
    w: 1.56,
    d: 0.56,
    h: 0.88,
    rotY: Math.PI * 0.5,
    title: '04 / GRAVITY CARRIES THE DRAWING',
    lines: [
      'THREAD TRACES THE SPHERE CENTER (+10 cm)',
      'COMPARE LEFT · CENTER · RIGHT RELEASES',
      'PREVIOUS TRAJECTORIES STAY SUSPENDED',
    ],
  });
  addDiegeticButton(rampPlinth.group, interactables, {
    id: 'ramp_left',
    label: 'RELEASE L',
    pos: [-0.52, rampPlinth.topY + 0.02, 0.14],
    size: [0.28, 0.045, 0.11],
    onPress: (ctx) => spawnRampBall(-0.42, ctx),
  });
  addDiegeticButton(rampPlinth.group, interactables, {
    id: 'ramp_center',
    label: 'RELEASE C',
    pos: [-0.16, rampPlinth.topY + 0.02, 0.14],
    size: [0.28, 0.045, 0.11],
    onPress: (ctx) => spawnRampBall(0.02, ctx),
  });
  addDiegeticButton(rampPlinth.group, interactables, {
    id: 'ramp_right',
    label: 'RELEASE R',
    pos: [0.20, rampPlinth.topY + 0.02, 0.14],
    size: [0.28, 0.045, 0.11],
    onPress: (ctx) => spawnRampBall(0.42, ctx),
  });
  addDiegeticButton(rampPlinth.group, interactables, {
    id: 'ramp_clear',
    label: 'CLEAR',
    pos: [0.54, rampPlinth.topY + 0.02, 0.14],
    size: [0.22, 0.045, 0.11],
    onPress: (ctx) => {
      clearRampTrails();
      callbacks.onFeedback?.('clear', ctx?.hand);
    },
  });

  function clearRampTrails() {
    for (const obj of state.rampTrails) {
      if (obj.parent) obj.parent.remove(obj);
      clearGroup(obj);
      if (obj.geometry) obj.geometry.dispose();
    }
    state.rampTrails.length = 0;
    state.rollingBalls.length = 0;
  }

  // =========================================================================
  // 05. STATION 05 — COMPARE THE SAME MOVEMENT (Bay 05: x=+9.0, z=-5.8)
  // =========================================================================
  const monitorGroup = new THREE.Group();
  monitorGroup.position.set(9.0, 0, -5.8);
  stationsRoot.add(monitorGroup);

  const monPanels = [];
  const monGrains = [
    { label: '10 mm FINE',   m: 0.01, x: -1.68 },
    { label: '40 mm MEDIUM', m: 0.04, x:  0.00 },
    { label: '80 mm COARSE', m: 0.08, x:  1.68 },
  ];
  for (const mg of monGrains) {
    const frame = new THREE.Group();
    frame.position.set(mg.x, 0, 0);
    monitorGroup.add(frame);

    const skirt = new THREE.Mesh(new THREE.BoxGeometry(1.34, 0.07, 0.30), palette.revealShadow);
    skirt.position.y = 0.035;
    frame.add(skirt);
    const toe = new THREE.Mesh(new THREE.BoxGeometry(1.38, 0.014, 0.34), palette.coveGlow);
    toe.position.y = 0.058;
    frame.add(toe);

    const stand = new THREE.Mesh(new THREE.BoxGeometry(1.44, 0.84, 0.38), palette.plinthStone);
    stand.position.y = 0.49;
    stand.castShadow = true;
    stand.receiveShadow = true;
    frame.add(stand);

    const screenBack = new THREE.Mesh(new THREE.BoxGeometry(1.46, 1.46, 0.10), palette.steel);
    screenBack.position.set(0, 1.66, -0.05);
    screenBack.castShadow = true;
    frame.add(screenBack);

    const screenBezel = new THREE.Mesh(new THREE.BoxGeometry(1.38, 1.38, 0.02), palette.aluminum);
    screenBezel.position.set(0, 1.66, 0.0);
    frame.add(screenBezel);

    const screenFace = new THREE.Mesh(
      new THREE.PlaneGeometry(1.30, 1.30),
      new THREE.MeshStandardMaterial({ color: 0xf1eee7, roughness: 0.55, metalness: 0.02 })
    );
    screenFace.position.set(0, 1.66, 0.014);
    screenFace.receiveShadow = true;
    frame.add(screenFace);

    const traceHost = new THREE.Group();
    traceHost.position.set(0, 1.66, 0.09);
    frame.add(traceHost);

    const lblPlaque = makePlaqueTexture(mg.label, ['000 VERTICES', 'SAME HAND GESTURE'], {
      width: 384,
      height: 160,
      titleSize: 32,
      bodySize: 22,
    });
    const lblMat = new THREE.MeshStandardMaterial({ map: lblPlaque.tex, roughness: 0.42 });
    const lblMesh = new THREE.Mesh(new THREE.PlaneGeometry(1.26, 0.50), lblMat);
    lblMesh.position.set(0, 0.56, 0.20);
    frame.add(lblMesh);

    monPanels.push({ grain: mg.m, label: mg.label, traceHost, lblMat });
  }

  function renderSamplingMonitors(rawPts) {
    for (const panel of monPanels) {
      clearGroup(panel.traceHost);
      const qPts = quantizePath(rawPts, panel.grain);
      if (qPts.length < 2) continue;
      const norm = normalizePointsToBox(qPts, 1.04, 1.04, 0.22);
      panel.traceHost.add(buildInstancedTubePath(norm, 0.011, palette.obsidian));
      panel.traceHost.add(buildInstancedNodes(norm, 0.024, palette.steel));

      panel.lblMat.map.dispose();
      const next = makePlaqueTexture(panel.label, [
        `${qPts.length} DISCRETE POINTS`,
        `STEP QUANTIZATION: ${Math.round(panel.grain * 1000)} mm`,
      ], { width: 384, height: 160, titleSize: 32, bodySize: 22 });
      panel.lblMat.map = next.tex;
      panel.lblMat.needsUpdate = true;
    }
  }

  // =========================================================================
  // 06. STATION 06 — WAITING TAKES UP SPACE (Bay 06: x=+17.4, z=+3.6)
  // =========================================================================
  const bubbleGroup = new THREE.Group();
  bubbleGroup.position.set(17.4, 0, 3.6);
  bubbleGroup.rotation.y = -Math.PI * 0.5;
  stationsRoot.add(bubbleGroup);

  const bubblePlinth = buildPlinth(bubbleGroup, palette, {
    x: 0,
    z: 0,
    w: 1.76,
    d: 0.64,
    h: 0.88,
    plaqueX: 0.18,
    plaqueLift: 0.16,
    plaqueBack: 0.24,
    title: '06 / WAITING TAKES UP SPACE',
    lines: [
      'HOLD STILL + TRIGGER: SPHERE SWELLS',
      'MOVE PAST ITS RIM: ROD JOINS NEXT SPHERE',
      'DURATION ACQUIRES A 3D BODY',
    ],
  });

  const bubbleCollar = new THREE.Mesh(new THREE.CylinderGeometry(0.06, 0.075, 0.024, 20), palette.aluminum);
  bubbleCollar.position.set(-0.62, bubblePlinth.topY + 0.012, 0.05);
  bubbleGroup.add(bubbleCollar);

  const bubbleStem = new THREE.Mesh(new THREE.CylinderGeometry(0.016, 0.022, 0.12, 14), palette.steel);
  bubbleStem.position.set(-0.62, bubblePlinth.topY + 0.06, 0.05);
  bubbleGroup.add(bubbleStem);

  const bubblePedestalSphere = new THREE.Mesh(new THREE.SphereGeometry(0.09, 28, 22), palette.obsidian);
  bubblePedestalSphere.position.set(-0.62, bubblePlinth.topY + 0.12 + 0.09, 0.05);
  bubblePedestalSphere.castShadow = true;
  bubblePedestalSphere.userData.interactable = {
    id: 'pick_bubble_brush',
    label: 'Arm Bubble Brush',
    kind: 'bead',
    onPress: (ctx) => {
      setTool('bubble');
      callbacks.onFeedback?.('bubble', ctx?.hand);
      callbacks.onNotice?.('BUBBLE BRUSH ARMED — HOLD TRIGGER STILL TO SWELL, MOVE TO CHAIN');
    },
  };
  interactables.push(bubblePedestalSphere);
  bubbleGroup.add(bubblePedestalSphere);

  const bubbleBtn = addDiegeticButton(bubblePlinth.group, interactables, {
    id: 'btn_bubble_brush',
    label: 'BUBBLE BRUSH',
    pos: [0.16, bubblePlinth.topY + 0.02, 0.16],
    size: [0.46, 0.045, 0.12],
    active: false,
    onPress: (ctx) => {
      setTool('bubble');
      callbacks.onFeedback?.('bubble', ctx?.hand);
      callbacks.onNotice?.('BUBBLE BRUSH ARMED — HOLD TRIGGER STILL TO SWELL, MOVE TO CHAIN');
    },
  });

  // Inaugural sculptural bubble chain catching crisp PMREM reflections!
  const sampleBubbleGroup = new THREE.Group();
  sampleBubbleGroup.position.set(0, 1.58, -1.15);
  const sampleNodes = [
    { p: new THREE.Vector3(-0.72, -0.10,  0.00), r: 0.065 },
    { p: new THREE.Vector3(-0.46,  0.09,  0.14), r: 0.135 },
    { p: new THREE.Vector3(-0.08,  0.19,  0.04), r: 0.215 },
    { p: new THREE.Vector3( 0.32,  0.05, -0.09), r: 0.105 },
    { p: new THREE.Vector3( 0.65, -0.06,  0.07), r: 0.165 },
  ];
  for (let i = 0; i < sampleNodes.length; i++) {
    const n = sampleNodes[i];
    const sm = new THREE.Mesh(new THREE.SphereGeometry(n.r, 28, 22), palette.obsidian);
    sm.position.copy(n.p);
    sm.castShadow = true;
    sampleBubbleGroup.add(sm);
    if (i > 0) sampleBubbleGroup.add(createConnectingRod(sampleNodes[i - 1].p, n.p, palette.aluminum, 0.014));
  }
  bubbleGroup.add(sampleBubbleGroup);

  // =========================================================================
  // 07. DESCENT THRESHOLD -> FLOOR 05 / TRIANGLE (East Center: x=+16.2, z=-1.4)
  // =========================================================================
  const descentGroup = new THREE.Group();
  descentGroup.position.set(DESCENT_BAY.center.x, 0, DESCENT_BAY.center.z);
  descentGroup.rotation.y = -Math.PI * 0.5;
  stationsRoot.add(descentGroup);

  const descentPad = new THREE.Mesh(new THREE.BoxGeometry(2.0, 0.06, 2.0), palette.plinthStone);
  descentPad.position.y = 0.03;
  descentPad.receiveShadow = true;
  descentGroup.add(descentPad);
  const descentRim = new THREE.Mesh(new THREE.BoxGeometry(2.04, 0.015, 2.04), palette.coveGlow);
  descentRim.position.y = 0.012;
  descentGroup.add(descentRim);

  const descentPlinth = buildPlinth(descentGroup, palette, {
    x: 0,
    z: -1.05,
    w: 1.54,
    d: 0.48,
    h: 0.90,
    title: 'DESCENT → FLOOR 05 / TRIANGLE',
    lines: [
      `GRID AUDIT: ${contract.report.walkableCells} WALKABLE · ${contract.report.voidCells} VOID`,
      'ALL 6 STATIONS + PROMENADES VERIFIED',
      'RETURN TO ARRIVAL OR EXPLORE FREELY',
    ],
  });
  addDiegeticButton(descentPlinth.group, interactables, {
    id: 'return_vestibule',
    label: 'TO ARRIVAL',
    pos: [0, descentPlinth.topY + 0.02, 0.12],
    size: [0.36, 0.045, 0.12],
    onPress: (ctx) => {
      callbacks.onTeleport?.(FLOOR.spawn.x, FLOOR.spawn.z, FLOOR.spawn.yaw);
      callbacks.onFeedback?.('click', ctx?.hand);
    },
  });

  // =========================================================================
  // LIVE 3D FREE-AIR DRAWING ENGINE (True 3D Shaded Specular Tubes & Bubbles!)
  // =========================================================================

  function beginAirStroke(worldPos, ctx) {
    if (state.activeTool.startsWith('bead_')) {
      const grain = state.grainMeters;
      const q = snapPoint(worldPos, grain);
      const rawPts = [worldPos.clone()];
      const qPts = [q.clone()];
      const group = new THREE.Group();
      const dot = new THREE.Mesh(
        new THREE.SphereGeometry(Math.max(0.015, grain * 0.34), 12, 10),
        palette.obsidian
      );
      dot.position.copy(q);
      dot.castShadow = true;
      group.add(dot);
      dynamicTracesGroup.add(group);

      state.activeBeadTrace = { grain, rawPts, qPts, group };
      updateBeadPlaque(1);
      callbacks.onFeedback?.('bead', ctx?.hand);
    } else if (state.activeTool === 'bubble') {
      const group = new THREE.Group();
      dynamicTracesGroup.add(group);
      const mesh = new THREE.Mesh(new THREE.SphereGeometry(1, 24, 18), palette.obsidian);
      mesh.position.copy(worldPos);
      mesh.scale.setScalar(0.032);
      mesh.castShadow = true;
      group.add(mesh);
      state.activeBubbleChain = {
        group,
        currentMesh: mesh,
        currentCenter: worldPos.clone(),
        currentRadius: 0.032,
        count: 1,
      };
      callbacks.onFeedback?.('bubble', ctx?.hand);
    }
  }

  function updateAirStroke(worldPos, dt, ctx) {
    if (state.activeBeadTrace) {
      const tr = state.activeBeadTrace;
      if (tr.rawPts[tr.rawPts.length - 1].distanceTo(worldPos) > 0.008) {
        tr.rawPts.push(worldPos.clone());
      }
      const q = snapPoint(worldPos, tr.grain);
      const lastQ = tr.qPts[tr.qPts.length - 1];
      if (q.distanceTo(lastQ) >= tr.grain * 0.85 && tr.qPts.length < 360) {
        tr.qPts.push(q);
        // Physical 3D cylindrical segment (catches specular highlights in stereo VR!)
        const segR = Math.max(0.008, tr.grain * 0.16);
        tr.group.add(createConnectingRod(lastQ, q, palette.steel, segR));
        const dot = new THREE.Mesh(
          new THREE.SphereGeometry(Math.max(0.013, tr.grain * 0.28), 10, 8),
          palette.obsidian
        );
        dot.position.copy(q);
        tr.group.add(dot);
        updateBeadPlaque(tr.qPts.length);
        callbacks.onFeedback?.('tick', ctx?.hand);
      }
    } else if (state.activeBubbleChain) {
      const bc = state.activeBubbleChain;
      const dist = worldPos.distanceTo(bc.currentCenter);
      if (dist <= Math.max(bc.currentRadius + 0.035, 0.075)) {
        bc.currentRadius = Math.min(0.24, bc.currentRadius + dt * 0.14);
        bc.currentMesh.scale.setScalar(bc.currentRadius);
      } else {
        const prevCenter = bc.currentCenter.clone();
        bc.group.add(createConnectingRod(prevCenter, worldPos, palette.aluminum, 0.013));
        const nextMesh = new THREE.Mesh(new THREE.SphereGeometry(1, 24, 18), palette.obsidian);
        nextMesh.position.copy(worldPos);
        nextMesh.scale.setScalar(0.032);
        nextMesh.castShadow = true;
        bc.group.add(nextMesh);

        bc.currentMesh = nextMesh;
        bc.currentCenter.copy(worldPos);
        bc.currentRadius = 0.032;
        bc.count++;
        callbacks.onFeedback?.('bubble', ctx?.hand);
      }
    }
  }

  function endAirStroke(ctx) {
    if (state.activeBeadTrace) {
      const tr = state.activeBeadTrace;
      state.activeBeadTrace = null;
      if (tr.rawPts.length >= 4) {
        state.latestRawGesture = tr.rawPts;
        renderArchiveLattice(tr.rawPts, tr.grain);
        renderSamplingMonitors(tr.rawPts);
        callbacks.onNotice?.(`TRACE KEPT (${tr.qPts.length} PTS) · ARCHIVED TO BAYS 03 & 05`);
      }
      callbacks.onFeedback?.('click', ctx?.hand);
    }
    if (state.activeBubbleChain) {
      const count = state.activeBubbleChain.count;
      state.activeBubbleChain = null;
      callbacks.onNotice?.(`BUBBLE CHAIN KEPT (${count} PAUSE SPHERES)`);
    }
  }

  function clearAllTraces() {
    clearGroup(dynamicTracesGroup);
    clearRampTrails();
    seedGlassCanvas();
    glassTex.needsUpdate = true;
    state.latestRawGesture = createDefaultGesture();
    renderArchiveLattice(state.latestRawGesture, state.grainMeters);
    renderSamplingMonitors(state.latestRawGesture);
    updateBeadPlaque(0);
  }

  let animTime = 0;
  function update(dt) {
    animTime += dt;
    // Gentle hover breathe on inaugural bubble chain & active grain halo
    sampleBubbleGroup.position.y = 1.58 + Math.sin(animTime * 1.1) * 0.025;
    if (activeHalo.visible) {
      const pulse = 1.0 + Math.sin(animTime * 3.0) * 0.06;
      activeHalo.scale.set(pulse, pulse, 1);
    }

    // Tactile button depression spring-back
    for (const mesh of interactables) {
      const it = mesh.userData.interactable;
      if (it && it.kind === 'button' && it.pressTimer > 0) {
        it.pressTimer = Math.max(0, it.pressTimer - dt);
        it.cap.position.y = it.pressTimer > 0 ? -0.018 : 0.0;
      }
    }

    // Station 04 gravity rolling spheres with true 3D tubular center-line threads!
    for (const ball of state.rollingBalls) {
      if (ball.done) continue;
      ball.age += dt;
      const p = ball.mesh.position;
      const gSlope = 9.81 * Math.sin(rampSlope) * 0.72;
      ball.vz += gSlope * dt;
      p.x += ball.vx * dt;
      p.z += ball.vz * dt;

      const maxLat = rampW * 0.5 - ball.radius - 0.02;
      if (p.x < -maxLat) { p.x = -maxLat; ball.vx = Math.abs(ball.vx) * 0.65; }
      if (p.x >  maxLat) { p.x =  maxLat; ball.vx = -Math.abs(ball.vx) * 0.65; }

      for (const pg of pegSpecs) {
        const dx = p.x - pg.x;
        const dz = p.z - pg.z;
        const minDist = ball.radius + 0.060;
        const d2 = dx * dx + dz * dz;
        if (d2 < minDist * minDist && d2 > 1e-6) {
          const dist = Math.sqrt(d2);
          const nx = dx / dist;
          const nz = dz / dist;
          p.x = pg.x + nx * minDist;
          p.z = pg.z + nz * minDist;
          const vn = ball.vx * nx + ball.vz * nz;
          if (vn < 0) {
            ball.vx -= 1.55 * vn * nx;
            ball.vz -= 1.55 * vn * nz;
          }
        }
      }

      if (p.z <= 2.08) {
        p.y = rampSurfaceY(p.z) + ball.radius;
      } else {
        p.y = Math.max(0.24 + ball.radius, p.y - 3.6 * dt);
        ball.vz *= Math.max(0, 1.0 - 4.2 * dt);
        ball.vx *= Math.max(0, 1.0 - 4.2 * dt);
        if (p.z >= 2.54) { p.z = 2.54; ball.vz = -ball.vz * 0.32; }
        if (Math.hypot(ball.vx, ball.vz) < 0.08 && p.y <= 0.25 + ball.radius) ball.done = true;
      }

      if (p.distanceTo(ball.lastPt) > 0.11 && ball.segCount < 110) {
        ball.trailContainer.add(createConnectingRod(ball.lastPt, p, palette.obsidian, 0.011));
        ball.lastPt = p.clone();
        ball.segCount++;
      }
      if (ball.age > 8.0) ball.done = true;
    }
  }

  renderArchiveLattice(state.latestRawGesture, state.grainMeters);
  renderSamplingMonitors(state.latestRawGesture);
  spawnRampBall(-0.36);

  // Batch static decorative box parts across all stations into 1 InstancedMesh per shared material (~90 -> 6 draw calls!)
  batchStaticStationBoxes(stationsRoot, [
    palette.plinthStone,
    palette.revealShadow,
    palette.coveGlow,
    palette.steel,
    palette.aluminum,
    palette.concreteDark,
  ]);

  return {
    root: stationsRoot,
    interactables,
    drawSurfaces,
    state,
    setTool,
    beginAirStroke,
    updateAirStroke,
    endAirStroke,
    clearAllTraces,
    spawnRampBall,
    update,
    hasActiveShadowMotion() {
      return state.rollingBalls.some((b) => !b.done);
    },
    toggleContractOverlay() {
      state.contractOverlay = !state.contractOverlay;
      shell.setContractOverlay(state.contractOverlay);
      btnContract.setActive(state.contractOverlay);
      return state.contractOverlay;
    },
    toggleRouteGuide() {
      state.routeVisible = !state.routeVisible;
      shell.setRouteVisible(state.routeVisible);
      btnRoute.setActive(state.routeVisible);
      return state.routeVisible;
    },
  };
}

// ---------- Pure 3D Geometry Helpers ----------

function snapPoint(v, step) {
  return new THREE.Vector3(
    Math.round(v.x / step) * step,
    Math.round(v.y / step) * step,
    Math.round(v.z / step) * step
  );
}

function quantizePath(rawPts, step) {
  const out = [];
  for (const p of rawPts) {
    const q = snapPoint(p, step);
    if (out.length === 0 || out[out.length - 1].distanceTo(q) >= step * 0.5) out.push(q);
  }
  return out;
}

function normalizePointsToBox(pts, targetW, targetH, targetD) {
  const box = new THREE.Box3();
  for (const p of pts) box.expandByPoint(p);
  const size = new THREE.Vector3();
  const center = new THREE.Vector3();
  box.getSize(size);
  box.getCenter(center);
  const sx = size.x > 0.02 ? targetW / size.x : 1.0;
  const sy = size.y > 0.02 ? targetH / size.y : 1.0;
  const sz = size.z > 0.02 ? targetD / size.z : 1.0;
  const scale = Math.min(sx, sy, sz);
  return pts.map((p) => new THREE.Vector3(
    (p.x - center.x) * scale,
    (p.y - center.y) * scale,
    (p.z - center.z) * scale
  ));
}

function createConnectingRod(a, b, mat, radius = 0.012) {
  const dir = new THREE.Vector3().subVectors(b, a);
  const len = Math.max(0.008, dir.length());
  const mesh = new THREE.Mesh(new THREE.CylinderGeometry(radius, radius, len, 8), mat);
  mesh.position.copy(a).add(b).multiplyScalar(0.5);
  mesh.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), dir.normalize());
  return mesh;
}

function buildInstancedTubePath(pts, radius, mat) {
  const count = Math.max(0, pts.length - 1);
  const geo = new THREE.CylinderGeometry(radius, radius, 1.0, 8);
  const inst = new THREE.InstancedMesh(geo, mat, count);
  const dummy = new THREE.Object3D();
  const up = new THREE.Vector3(0, 1, 0);
  const dir = new THREE.Vector3();
  for (let i = 0; i < count; i++) {
    dir.subVectors(pts[i + 1], pts[i]);
    const len = Math.max(0.004, dir.length());
    dummy.position.copy(pts[i]).add(pts[i + 1]).multiplyScalar(0.5);
    dummy.quaternion.setFromUnitVectors(up, dir.normalize());
    dummy.scale.set(1, len, 1);
    dummy.updateMatrix();
    inst.setMatrixAt(i, dummy.matrix);
  }
  return inst;
}

function buildInstancedNodes(pts, radius, mat) {
  const geo = new THREE.SphereGeometry(radius, 10, 8);
  const inst = new THREE.InstancedMesh(geo, mat, pts.length);
  const dummy = new THREE.Object3D();
  for (let i = 0; i < pts.length; i++) {
    dummy.position.copy(pts[i]);
    dummy.scale.set(1, 1, 1);
    dummy.updateMatrix();
    inst.setMatrixAt(i, dummy.matrix);
  }
  return inst;
}

function createDefaultGesture() {
  const pts = [];
  for (let i = 0; i <= 64; i++) {
    const t = i / 64;
    const a = t * Math.PI * 2.15;
    pts.push(new THREE.Vector3(
      Math.cos(a) * 0.42 + t * 0.36 - 0.18,
      Math.sin(a * 1.4) * 0.28 + Math.cos(a * 0.5) * 0.12,
      Math.sin(a) * 0.22
    ));
  }
  return pts;
}

function clearGroup(group) {
  if (!group || !group.children) return;
  while (group.children.length > 0) {
    const c = group.children.pop();
    if (c.children && c.children.length) clearGroup(c);
    if (c.geometry) c.geometry.dispose();
  }
}

function batchStaticStationBoxes(root, sharedMaterials) {
  root.updateMatrixWorld(true);
  const matSet = new Set(sharedMaterials);
  const buckets = new Map();
  const toRemove = [];

  root.traverse((obj) => {
    if (!obj.isMesh || obj.isInstancedMesh) return;
    if (obj.userData.interactable || obj.userData.drawSurface) return;
    if (!obj.geometry || obj.geometry.type !== 'BoxGeometry') return;
    if (!matSet.has(obj.material)) return;
    // Skip dynamic user traces & ramp trails
    let p = obj.parent;
    while (p && p !== root) {
      if (p.name === 'User3DTraces') return;
      p = p.parent;
    }
    const key = obj.material.uuid + '|' + (obj.castShadow ? '1' : '0');
    if (!buckets.has(key)) buckets.set(key, { mat: obj.material, cast: obj.castShadow, items: [] });
    const params = obj.geometry.parameters;
    const mat4 = obj.matrixWorld.clone().multiply(
      new THREE.Matrix4().makeScale(params.width, params.height, params.depth)
    );
    buckets.get(key).items.push(mat4);
    toRemove.push(obj);
  });

  const unitBox = new THREE.BoxGeometry(1, 1, 1);
  for (const { mat, cast, items } of buckets.values()) {
    if (items.length < 2) continue;
    const inst = new THREE.InstancedMesh(unitBox, mat, items.length);
    for (let i = 0; i < items.length; i++) inst.setMatrixAt(i, items[i]);
    inst.castShadow = cast;
    inst.receiveShadow = true;
    root.add(inst);
  }
  for (const obj of toRemove) {
    const key = obj.material.uuid + '|' + (obj.castShadow ? '1' : '0');
    if (buckets.get(key)?.items.length >= 2 && obj.parent) {
      obj.parent.remove(obj);
      obj.geometry.dispose();
    }
  }
}
