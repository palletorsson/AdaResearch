// Floor 04 / Point Trace — AAA Architectural 21x9 (2.0 m) Grid Contract, PBR Triplet, PMREM & Specular Floor Shader
// Grounded in Ada Research's layout.json (42m x 18m x 6m) and doc/DOMAIN_VOCABULARY_DICTIONARY.md:
//   - Performant: Procedural PMREM IBL (zero runtime GI cost), analytic shadows + skylight reflections in floor shader
//   - Look Good: True albedo+normal+roughness PBR triplets, AgX tone mapping, chiaroscuro, shakkei atmospheric sky dome
//   - Feel Good: Chamfered collision around shafts, columns & architectural baffles; clear 2.0 m circulation promenades

import * as THREE from 'three';

export const FLOOR = Object.freeze({
  width: 42,
  depth: 18,
  storeyHeight: 6.0,
  slabThickness: 0.36,
  cellSize: 2.0,
  cols: 21, // x in [-21, +21]
  rows: 9,  // z in [-9, +9]
  columnX: [-20, -14, -5, 5, 14, 20],
  columnZ: [-7, 7],
  columnWidth: 0.9,
  shafts: [
    { name: 'A', cx: -10, cz: 0, w: 6, d: 6 }, // gx 4..6, gz 3..5
    { name: 'B', cx:  10, cz: 0, w: 6, d: 6 }, // gx 14..16, gz 3..5
  ],
  // Stereotomic concrete architectural baffle walls strictly on BUFFER/edge zones (compression & release, 0 promenade overlap!)
  baffles: [
    { cx: -5.0, cz: -7.9, hx: 0.24, hz: 1.0,  h: 5.10 }, // North gallery baffle framing Bay 01 west
    { cx:  5.0, cz: -7.9, hx: 0.24, hz: 1.0,  h: 5.10 }, // North gallery baffle framing Bay 01 east
    { cx: -14.0, cz: -7.9, hx: 0.24, hz: 1.0, h: 5.10 }, // West ramp alcove screen
    { cx:  14.0, cz:  7.9, hx: 0.24, hz: 1.0, h: 5.10 }, // Arrival vestibule threshold fin
    { cx: -20.55, cz: 0.0, hx: 0.22, hz: 2.6, h: 5.10 }, // West gallery monolith backdrop between Bays 3 & 4
  ],
  spawn: { x: 10.0, y: 0.0, z: 5.2, yaw: Math.PI * 0.5 }, // Looking West down South Promenade enfilade
});

export const CELL_ROLES = Object.freeze({
  VOID:             0,
  PROMENADE:        1,
  VESTIBULE:        2,
  BAY_01_GLASS:     3,
  BAY_02_BEADS:     4,
  BAY_03_GRID:      5,
  BAY_04_RAMP:      6,
  BAY_05_MONITOR:   7,
  BAY_06_BUBBLE:    8,
  DESCENT:          9,
  BUFFER:           10,
});

export const ROLE_META = Object.freeze({
  [CELL_ROLES.VOID]:           { key: 'VOID',           label: 'Vertical Shaft Void (A / B)',         walkable: false, color: [0.06, 0.06, 0.07] },
  [CELL_ROLES.PROMENADE]:      { key: 'PROMENADE',      label: 'Clear 2.0 m Circulation Promenade',   walkable: true,  color: [0.82, 0.80, 0.77] },
  [CELL_ROLES.VESTIBULE]:      { key: 'VESTIBULE',      label: 'Arrival Vestibule (Calm Sanctuary)',  walkable: true,  color: [0.74, 0.79, 0.82] },
  [CELL_ROLES.BAY_01_GLASS]:   { key: 'BAY_01_GLASS',   label: '01 / Glass Keeps Contact',            walkable: true,  color: [0.68, 0.76, 0.82] },
  [CELL_ROLES.BAY_02_BEADS]:   { key: 'BAY_02_BEADS',   label: '02 / Three Grain Beads (10/40/80mm)', walkable: true,  color: [0.82, 0.76, 0.68] },
  [CELL_ROLES.BAY_03_GRID]:    { key: 'BAY_03_GRID',    label: '03 / Your Trace in the Shaft Grid',   walkable: true,  color: [0.74, 0.74, 0.82] },
  [CELL_ROLES.BAY_04_RAMP]:    { key: 'BAY_04_RAMP',    label: '04 / Gravity Carries the Drawing On', walkable: true,  color: [0.80, 0.72, 0.66] },
  [CELL_ROLES.BAY_05_MONITOR]: { key: 'BAY_05_MONITOR', label: '05 / Compare the Same Movement',      walkable: true,  color: [0.70, 0.80, 0.76] },
  [CELL_ROLES.BAY_06_BUBBLE]:  { key: 'BAY_06_BUBBLE',  label: '06 / Waiting Takes Up Space',         walkable: true,  color: [0.78, 0.72, 0.80] },
  [CELL_ROLES.DESCENT]:        { key: 'DESCENT',        label: 'Descent Threshold -> F05 / Triangle', walkable: true,  color: [0.86, 0.82, 0.68] },
  [CELL_ROLES.BUFFER]:         { key: 'BUFFER',         label: 'Structural Poché / Column Buffer',    walkable: true,  color: [0.58, 0.58, 0.57] },
});

export const STATIONS = Object.freeze([
  {
    num: 1,
    role: CELL_ROLES.BAY_01_GLASS,
    id: 'glass_wall',
    title: '01 / GLASS KEEPS CONTACT',
    subtitle: 'Draw on the pane · lift to leave a gap · walk behind it',
    cells: { x0: 8, x1: 11, z0: 0, z1: 2 },
    center: { x: -1.0, z: -5.4 },
    viewPos: { x: -1.0, z: -3.1, yaw: 0.0 },
  },
  {
    num: 2,
    role: CELL_ROLES.BAY_02_BEADS,
    id: 'grain_beads',
    title: '02 / THREE GRAIN BEADS',
    subtitle: 'Pick 10 · 40 · 80 mm · draw in air · let go to keep the bend',
    cells: { x0: 7, x1: 10, z0: 5, z1: 7 },
    center: { x: -3.0, z: 4.4 },
    viewPos: { x: -3.0, z: 6.5, yaw: 0.0 },
  },
  {
    num: 3,
    role: CELL_ROLES.BAY_03_GRID,
    id: 'shaft_grid',
    title: '03 / TRACE IN THE SHAFT GRID',
    subtitle: 'Your released 3D bend copied into a 5.2 × 3.0 m measuring lattice',
    cells: { x0: 0, x1: 3, z0: 5, z1: 7 },
    center: { x: -17.2, z: 3.4 },
    viewPos: { x: -14.8, z: 3.4, yaw: Math.PI * 0.5 },
  },
  {
    num: 4,
    role: CELL_ROLES.BAY_04_RAMP,
    id: 'ball_ramp',
    title: '04 / GRAVITY CARRIES THE DRAWING',
    subtitle: 'Release a sphere from Left · Center · Right · trace follows its center',
    cells: { x0: 0, x1: 3, z0: 0, z1: 3 },
    center: { x: -17.0, z: -4.4 },
    viewPos: { x: -13.6, z: -4.4, yaw: Math.PI * 0.5 },
  },
  {
    num: 5,
    role: CELL_ROLES.BAY_05_MONITOR,
    id: 'sampling_monitor',
    title: '05 / COMPARE THE SAME MOVEMENT',
    subtitle: 'One hand gesture read simultaneously at 10 · 40 · 80 mm',
    cells: { x0: 13, x1: 16, z0: 0, z1: 2 },
    center: { x: 9.0, z: -5.8 },
    viewPos: { x: 9.0, z: -2.8, yaw: 0.0 },
  },
  {
    num: 6,
    role: CELL_ROLES.BAY_06_BUBBLE,
    id: 'bubble_brush',
    title: '06 / WAITING TAKES UP SPACE',
    subtitle: 'Hold still to swell a sphere · move beyond its rim to link the next',
    cells: { x0: 17, x1: 20, z0: 5, z1: 7 },
    center: { x: 17.0, z: 3.6 },
    viewPos: { x: 14.5, z: 3.6, yaw: -Math.PI * 0.5 },
  },
]);

export const DESCENT_BAY = Object.freeze({
  title: 'DESCENT → FLOOR 05 / TRIANGLE',
  subtitle: 'Step onto the east threshold pad when ready to descend',
  cells: { x0: 17, x1: 19, z0: 2, z1: 4 },
  center: { x: 16.2, z: -1.4 },
  viewPos: { x: 14.4, z: -1.4, yaw: -Math.PI * 0.5 },
});

export function cellToWorld(gx, gz) {
  return {
    x: -FLOOR.width * 0.5 + (gx + 0.5) * FLOOR.cellSize,
    z: -FLOOR.depth * 0.5 + (gz + 0.5) * FLOOR.cellSize,
  };
}

export function worldToCell(x, z) {
  const gx = Math.floor((x + FLOOR.width * 0.5) / FLOOR.cellSize);
  const gz = Math.floor((z + FLOOR.depth * 0.5) / FLOOR.cellSize);
  return { gx, gz };
}

export function buildFloorGridContract() {
  const grid = new Uint8Array(FLOOR.cols * FLOOR.rows);
  const idx = (gx, gz) => gz * FLOOR.cols + gx;
  const setRect = (x0, x1, z0, z1, role) => {
    for (let gz = z0; gz <= z1; gz++) {
      for (let gx = x0; gx <= x1; gx++) {
        if (gx >= 0 && gx < FLOOR.cols && gz >= 0 && gz < FLOOR.rows) {
          grid[idx(gx, gz)] = role;
        }
      }
    }
  };

  grid.fill(CELL_ROLES.BUFFER);
  setRect(1, 19, 1, 1, CELL_ROLES.PROMENADE);
  setRect(1, 19, 7, 7, CELL_ROLES.PROMENADE);
  setRect(7, 13, 3, 5, CELL_ROLES.PROMENADE);
  setRect(10, 10, 1, 7, CELL_ROLES.PROMENADE);
  setRect(3, 3, 1, 7, CELL_ROLES.PROMENADE);
  setRect(17, 17, 1, 7, CELL_ROLES.PROMENADE);

  for (const st of STATIONS) {
    setRect(st.cells.x0, st.cells.x1, st.cells.z0, st.cells.z1, st.role);
  }
  setRect(14, 16, 6, 8, CELL_ROLES.VESTIBULE);
  setRect(DESCENT_BAY.cells.x0, DESCENT_BAY.cells.x1, DESCENT_BAY.cells.z0, DESCENT_BAY.cells.z1, CELL_ROLES.DESCENT);
  setRect(4, 16, 7, 7, CELL_ROLES.PROMENADE);
  setRect(14, 16, 6, 7, CELL_ROLES.VESTIBULE);

  setRect(4, 6, 3, 5, CELL_ROLES.VOID);
  setRect(14, 16, 3, 5, CELL_ROLES.VOID);

  const report = validateContract(grid);

  return {
    grid,
    roleAtCell(gx, gz) {
      if (gx < 0 || gx >= FLOOR.cols || gz < 0 || gz >= FLOOR.rows) return CELL_ROLES.VOID;
      return grid[idx(gx, gz)];
    },
    roleAtWorld(x, z) {
      const { gx, gz } = worldToCell(x, z);
      return this.roleAtCell(gx, gz);
    },
    isWalkableWorld(x, z, pad = 0.35) {
      if (Math.abs(x) > FLOOR.width * 0.5 - pad || Math.abs(z) > FLOOR.depth * 0.5 - pad) return false;
      for (const s of FLOOR.shafts) {
        if (Math.abs(x - s.cx) < s.w * 0.5 + pad && Math.abs(z - s.cz) < s.d * 0.5 + pad) return false;
      }
      for (const b of FLOOR.baffles) {
        if (Math.abs(x - b.cx) < b.hx + pad && Math.abs(z - b.cz) < b.hz + pad) return false;
      }
      return true;
    },
    report,
  };
}

function validateContract(grid) {
  const idx = (gx, gz) => gz * FLOOR.cols + gx;
  const start = worldToCell(FLOOR.spawn.x, FLOOR.spawn.z);
  const visited = new Uint8Array(FLOOR.cols * FLOOR.rows);
  const queue = [start];
  visited[idx(start.gx, start.gz)] = 1;
  let reachable = 0;

  while (queue.length > 0) {
    const { gx, gz } = queue.shift();
    reachable++;
    for (const [dx, dz] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
      const nx = gx + dx;
      const nz = gz + dz;
      if (nx < 0 || nx >= FLOOR.cols || nz < 0 || nz >= FLOOR.rows) continue;
      const k = idx(nx, nz);
      if (visited[k] || grid[k] === CELL_ROLES.VOID) continue;
      visited[k] = 1;
      queue.push({ gx: nx, gz: nz });
    }
  }

  let voidCount = 0;
  let walkableCount = 0;
  for (let i = 0; i < grid.length; i++) {
    if (grid[i] === CELL_ROLES.VOID) voidCount++;
    else walkableCount++;
  }

  const reachableStations = STATIONS.filter((st) => {
    const c = worldToCell(st.viewPos.x, st.viewPos.z);
    return visited[idx(c.gx, c.gz)] === 1;
  }).length;

  const descentCell = worldToCell(DESCENT_BAY.viewPos.x, DESCENT_BAY.viewPos.z);
  const descentReachable = visited[idx(descentCell.gx, descentCell.gz)] === 1;

  return {
    totalCells: FLOOR.cols * FLOOR.rows,
    voidCells: voidCount,
    walkableCells: walkableCount,
    reachableCells: reachable,
    reachableStations,
    totalStations: STATIONS.length,
    descentReachable,
    pass: reachable === walkableCount && reachableStations === STATIONS.length && descentReachable,
  };
}

export function resolveFloorCollision(pos, radius = 0.36) {
  const halfW = FLOOR.width * 0.5 - 0.30 - radius;
  const halfD = FLOOR.depth * 0.5 - 0.30 - radius;
  pos.x = Math.max(-halfW, Math.min(halfW, pos.x));
  pos.z = Math.max(-halfD, Math.min(halfD, pos.z));

  for (const s of FLOOR.shafts) {
    pushOutRoundedRect(pos, s.cx, s.cz, s.w * 0.5 + 0.14, s.d * 0.5 + 0.14, radius, 0.25);
  }
  const colHalf = FLOOR.columnWidth * 0.5;
  for (const cx of FLOOR.columnX) {
    for (const cz of FLOOR.columnZ) {
      pushOutRoundedRect(pos, cx, cz, colHalf, colHalf, radius, 0.12);
    }
  }
  for (const b of FLOOR.baffles) {
    pushOutRoundedRect(pos, b.cx, b.cz, b.hx, b.hz, radius, 0.10);
  }
}

function pushOutRoundedRect(pos, cx, cz, hx, hz, r, chamfer) {
  const ihx = Math.max(0.01, hx - chamfer);
  const ihz = Math.max(0.01, hz - chamfer);
  const dx = pos.x - cx;
  const dz = pos.z - cz;
  const qx = Math.abs(dx) - ihx;
  const qz = Math.abs(dz) - ihz;
  const outer = chamfer + r;

  if (qx <= 0 && qz <= 0) {
    if (qx > qz) pos.x = cx + Math.sign(dx || 1) * (hx + r);
    else pos.z = cz + Math.sign(dz || 1) * (hz + r);
    return;
  }
  const ox = Math.max(qx, 0);
  const oz = Math.max(qz, 0);
  const dist = Math.hypot(ox, oz);
  if (dist < outer && dist > 1e-6) {
    const push = outer - dist;
    pos.x += (ox / dist) * push * Math.sign(dx || 1);
    pos.z += (oz / dist) * push * Math.sign(dz || 1);
  }
}

// ---------- AAA Procedural Architectural PMREM Environment Map (Zero Runtime GI Cost!) ----------

export function createArchitecturalPMREM(renderer) {
  const pmrem = new THREE.PMREMGenerator(renderer);
  pmrem.compileEquirectangularShader();

  const envScene = new THREE.Scene();
  envScene.background = new THREE.Color(0x2d323a);

  // Sculpted overhead gallery skylight light-boxes (gives crisp specular reflections on obsidian, steel & glass!)
  const warmBoxMat = new THREE.MeshBasicMaterial({ color: new THREE.Color(2.4, 2.25, 2.05) });
  const coolSkyMat = new THREE.MeshBasicMaterial({ color: new THREE.Color(1.25, 1.40, 1.62) });
  const bounceFloorMat = new THREE.MeshBasicMaterial({ color: new THREE.Color(0.32, 0.31, 0.30) });

  // Skylight strips overhead
  for (const [x, z, w, d] of [
    [0, 0, 8, 4],
    [-8, -5, 5, 2.5],
    [8, -5, 5, 2.5],
    [-8, 5, 5, 2.5],
    [8, 5, 5, 2.5],
  ]) {
    const strip = new THREE.Mesh(new THREE.PlaneGeometry(w, d), warmBoxMat);
    strip.position.set(x, 8, z);
    strip.rotation.x = Math.PI * 0.5;
    envScene.add(strip);
  }

  // Horizon daylight clerestory band (shakkei reflection ring)
  const horizonBand = new THREE.Mesh(
    new THREE.CylinderGeometry(16, 16, 4.5, 24, 1, true),
    coolSkyMat
  );
  horizonBand.material.side = THREE.BackSide;
  horizonBand.position.y = 2.0;
  envScene.add(horizonBand);

  // Warm sun key disc
  const sunDisc = new THREE.Mesh(
    new THREE.SphereGeometry(2.2, 16, 12),
    new THREE.MeshBasicMaterial({ color: new THREE.Color(4.5, 3.9, 3.3) })
  );
  sunDisc.position.set(-12, 10, 9);
  envScene.add(sunDisc);

  // Ground bounce plane
  const ground = new THREE.Mesh(new THREE.PlaneGeometry(36, 36), bounceFloorMat);
  ground.rotation.x = -Math.PI * 0.5;
  ground.position.y = -4;
  envScene.add(ground);

  const rt = pmrem.fromScene(envScene, 0.035);
  pmrem.dispose();
  return rt.texture;
}

// ---------- AAA Atmospheric Sky Dome + Cloud Strata (Shakkei Horizon) ----------

export function createAtmosphericSkyDome() {
  const geo = new THREE.SphereGeometry(125, 32, 20);
  const mat = new THREE.ShaderMaterial({
    side: THREE.BackSide,
    depthWrite: false,
    uniforms: {
      uSunDir: { value: new THREE.Vector3(-0.52, 0.62, 0.58).normalize() },
      uTime: { value: 0 },
    },
    vertexShader: /* glsl */ `
      varying vec3 vDir;
      void main() {
        vDir = normalize(position);
        gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
      }
    `,
    fragmentShader: /* glsl */ `
      uniform vec3 uSunDir;
      uniform float uTime;
      varying vec3 vDir;

      float hash(vec2 p) {
        return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
      }
      float noise(vec2 p) {
        vec2 i = floor(p), f = fract(p);
        f = f * f * (3.0 - 2.0 * f);
        return mix(
          mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
          mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
          f.y
        );
      }
      float fbm(vec2 p) {
        float v = 0.0;
        float a = 0.5;
        for (int i = 0; i < 4; i++) {
          v += a * noise(p);
          p *= 2.04;
          a *= 0.5;
        }
        return v;
      }

      void main() {
        vec3 d = normalize(vDir);
        float h = clamp(d.y, -0.4, 1.0);

        // Monochrome-Nordic architectural sky gradient (warm horizon haze -> cool slate zenith)
        vec3 abyssCol   = vec3(0.16, 0.17, 0.19);
        vec3 horizonCol = vec3(0.79, 0.78, 0.76);
        vec3 zenithCol  = vec3(0.42, 0.46, 0.52);

        vec3 col = h >= 0.0
          ? mix(horizonCol, zenithCol, pow(h, 0.55))
          : mix(horizonCol, abyssCol, smoothstep(0.0, -0.35, h));

        // Soft Mie solar glow (motivated warm sun key)
        float sunDot = max(dot(d, uSunDir), 0.0);
        col += vec3(0.32, 0.28, 0.24) * pow(sunDot, 10.0);
        col += vec3(0.85, 0.78, 0.70) * pow(sunDot, 140.0);

        // High drifting stratus clouds above horizon
        if (d.y > 0.02) {
          vec2 cloudUV = d.xz / (d.y + 0.18) * 1.15 + vec2(uTime * 0.004, uTime * 0.0015);
          float c = fbm(cloudUV);
          float cloudMask = smoothstep(0.46, 0.76, c) * smoothstep(0.02, 0.20, d.y) * (1.0 - smoothstep(0.65, 0.98, d.y));
          vec3 cloudCol = mix(vec3(0.68, 0.70, 0.73), vec3(0.95, 0.93, 0.89), 0.45 + 0.55 * pow(sunDot, 3.0));
          col = mix(col, cloudCol, cloudMask * 0.65);
        }

        // Subtle atmospheric mist band below horizon (hides lower Void Tower drop gracefully)
        float mistBand = exp(-pow((d.y + 0.03) * 9.0, 2.0));
        col = mix(col, vec3(0.76, 0.76, 0.75), mistBand * 0.55);

        gl_FragColor = vec4(col, 1.0);
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
      }
    `,
  });
  const mesh = new THREE.Mesh(geo, mat);
  mesh.name = 'AtmosphericSkyDome';
  mesh.frustumCulled = false;
  return mesh;
}

// ---------- AAA Procedural PBR Triplet (Albedo + Sobel Normal + Roughness Map) ----------

function heightToNormalCanvas(heightBuf, size, strength = 2.6) {
  const c = document.createElement('canvas');
  c.width = size;
  c.height = size;
  const ctx = c.getContext('2d');
  const img = ctx.createImageData(size, size);
  const idx = (x, y) => ((y + size) % size) * size + ((x + size) % size);

  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      const l = heightBuf[idx(x - 1, y)];
      const r = heightBuf[idx(x + 1, y)];
      const u = heightBuf[idx(x, y - 1)];
      const d = heightBuf[idx(x, y + 1)];
      let nx = (l - r) * strength;
      let ny = (u - d) * strength;
      let nz = 1.0;
      const inv = 1.0 / Math.hypot(nx, ny, nz);
      nx *= inv; ny *= inv; nz *= inv;
      const o = (y * size + x) * 4;
      img.data[o + 0] = Math.round((nx * 0.5 + 0.5) * 255);
      img.data[o + 1] = Math.round((ny * 0.5 + 0.5) * 255);
      img.data[o + 2] = Math.round((nz * 0.5 + 0.5) * 255);
      img.data[o + 3] = 255;
    }
  }
  ctx.putImageData(img, 0, 0);
  return c;
}

export function createBoardFormedConcretePBR(maxAnisotropy = 8) {
  const size = 512;
  const height = new Float32Array(size * size);
  const albedoCanvas = document.createElement('canvas');
  albedoCanvas.width = size;
  albedoCanvas.height = size;
  const aCtx = albedoCanvas.getContext('2d');

  const roughCanvas = document.createElement('canvas');
  roughCanvas.width = size;
  roughCanvas.height = size;
  const rCtx = roughCanvas.getContext('2d');

  let seed = 42019;
  const rand = () => {
    seed = (seed * 1664525 + 1013904223) & 0x7fffffff;
    return seed / 0x7fffffff;
  };

  // Fill base
  height.fill(0.55);
  aCtx.fillStyle = '#cac6be';
  aCtx.fillRect(0, 0, size, size);
  rCtx.fillStyle = '#dcdcdc'; // ~0.86 roughness baseline
  rCtx.fillRect(0, 0, size, size);

  // 8 horizontal formwork shuttering planks with micro wood-grain, kerf joints, and recessed tie-rod cones
  const boards = 8;
  const bh = size / boards;
  for (let b = 0; b < boards; b++) {
    const y0 = Math.floor(b * bh);
    const y1 = Math.floor((b + 1) * bh);
    const tone = 194 + Math.floor((rand() - 0.5) * 18);
    const boardRough = 205 + Math.floor((rand() - 0.5) * 28); // Burnished vs chalky plank contrast!
    aCtx.fillStyle = `rgb(${tone}, ${tone - 3}, ${tone - 8})`;
    aCtx.fillRect(0, y0, size, y1 - y0);
    rCtx.fillStyle = `rgb(${boardRough}, ${boardRough}, ${boardRough})`;
    rCtx.fillRect(0, y0, size, y1 - y0);

    const baseH = 0.52 + (rand() - 0.5) * 0.06;
    for (let y = y0; y < y1; y++) {
      const grainPhase = (y - y0) / bh;
      const woodRipple = Math.sin(grainPhase * Math.PI * (3.0 + (b % 3))) * 0.025;
      for (let x = 0; x < size; x++) {
        height[y * size + x] = baseH + woodRipple + (rand() - 0.5) * 0.03;
      }
    }

    // Horizontal formwork seam groove (deep normal recess + darker crevice AO + rougher mortar)
    for (let dy = 0; dy < 3; dy++) {
      const sy = (y0 + dy) % size;
      const depth = dy === 1 ? 0.14 : 0.30;
      for (let x = 0; x < size; x++) height[sy * size + x] = depth;
    }
    aCtx.fillStyle = 'rgba(34, 32, 30, 0.34)';
    aCtx.fillRect(0, y0, size, 3);
    aCtx.fillStyle = 'rgba(255, 252, 245, 0.11)';
    aCtx.fillRect(0, y0 + 3, size, 1);
    rCtx.fillStyle = '#f5f5f5';
    rCtx.fillRect(0, y0, size, 3);

    // Brutalist recessed tie-rod cones (Ando / Béton Brut architectural rhythm)
    if (b % 2 === 1) {
      const cy = Math.floor(y0 + bh * 0.5);
      for (const cx of [Math.floor(size * 0.25), Math.floor(size * 0.75)]) {
        for (let dy = -7; dy <= 7; dy++) {
          for (let dx = -7; dx <= 7; dx++) {
            const dist = Math.hypot(dx, dy);
            if (dist < 6.5) {
              const py = (cy + dy + size) % size;
              const px = (cx + dx + size) % size;
              height[py * size + px] = 0.10 + (dist / 6.5) * 0.38;
            }
          }
        }
        const grad = aCtx.createRadialGradient(cx, cy, 1, cx, cy, 7);
        grad.addColorStop(0, 'rgba(28, 27, 25, 0.55)');
        grad.addColorStop(0.7, 'rgba(70, 68, 65, 0.25)');
        grad.addColorStop(1, 'rgba(70, 68, 65, 0)');
        aCtx.fillStyle = grad;
        aCtx.beginPath();
        aCtx.arc(cx, cy, 7, 0, Math.PI * 2);
        aCtx.fill();
      }
    }
  }

  // Subtle air-void bug-holes & aggregate mineral variation
  for (let i = 0; i < 4200; i++) {
    const x = Math.floor(rand() * size);
    const y = Math.floor(rand() * size);
    const pit = rand() < 0.08;
    if (pit) {
      height[y * size + x] = 0.20;
      aCtx.fillStyle = 'rgba(28,27,26,0.28)';
      aCtx.fillRect(x, y, 2, 2);
    } else {
      aCtx.fillStyle = rand() > 0.5 ? 'rgba(255,255,255,0.045)' : 'rgba(25,24,22,0.045)';
      aCtx.fillRect(x, y, 2, 2);
    }
  }

  const normalCanvas = heightToNormalCanvas(height, size, 2.8);

  const wrap = (canvas, isColor) => {
    const tex = new THREE.CanvasTexture(canvas);
    if (isColor) tex.colorSpace = THREE.SRGBColorSpace;
    tex.wrapS = THREE.RepeatWrapping;
    tex.wrapT = THREE.RepeatWrapping;
    tex.anisotropy = Math.min(8, maxAnisotropy);
    tex.generateMipmaps = true;
    tex.needsUpdate = true;
    return tex;
  };

  return {
    map: wrap(albedoCanvas, true),
    normalMap: wrap(normalCanvas, false),
    roughnessMap: wrap(roughCanvas, false),
  };
}

function createBrushedMetalRoughness(maxAnisotropy = 8) {
  const size = 256;
  const c = document.createElement('canvas');
  c.width = size;
  c.height = size;
  const ctx = c.getContext('2d');
  ctx.fillStyle = '#5a5a5a';
  ctx.fillRect(0, 0, size, size);
  let s = 918273;
  const r = () => ((s = (s * 1664525 + 1013904223) & 0x7fffffff) / 0x7fffffff);
  for (let y = 0; y < size; y++) {
    const v = 64 + Math.floor(r() * 44);
    ctx.fillStyle = `rgb(${v},${v},${v})`;
    ctx.fillRect(0, y, size, 1);
  }
  const tex = new THREE.CanvasTexture(c);
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.anisotropy = Math.min(8, maxAnisotropy);
  tex.needsUpdate = true;
  return tex;
}

/**
 * Shared AAA Monochrome PBR Palette honoring Floor 04's Chromatic Gate (pre-Colour)
 * with rich roughness contrast, real normal relief, and PMREM skylight reflections.
 */
export function createMonochromePalette(maxAnisotropy = 8) {
  const concretePBR = createBoardFormedConcretePBR(maxAnisotropy);
  const brushedRough = createBrushedMetalRoughness(maxAnisotropy);

  return {
    concrete: new THREE.MeshStandardMaterial({
      color: 0xd8d4cc,
      map: concretePBR.map,
      normalMap: concretePBR.normalMap,
      normalScale: new THREE.Vector2(0.55, 0.55),
      roughnessMap: concretePBR.roughnessMap,
      roughness: 0.92,
      metalness: 0.02,
      envMapIntensity: 0.65,
    }),
    concreteDark: new THREE.MeshStandardMaterial({
      color: 0x525356,
      map: concretePBR.map,
      normalMap: concretePBR.normalMap,
      normalScale: new THREE.Vector2(0.40, 0.40),
      roughness: 0.86,
      metalness: 0.04,
      envMapIntensity: 0.55,
    }),
    plinthStone: new THREE.MeshStandardMaterial({
      color: 0xc8c4bc,
      map: concretePBR.map,
      normalMap: concretePBR.normalMap,
      normalScale: new THREE.Vector2(0.24, 0.24),
      roughnessMap: concretePBR.roughnessMap,
      roughness: 0.58, // Honed limestone satin sheen contrasting with matte columns!
      metalness: 0.05,
      envMapIntensity: 0.9,
    }),
    revealShadow: new THREE.MeshStandardMaterial({
      color: 0x121316,
      roughness: 0.95,
      metalness: 0.02,
      envMapIntensity: 0.2,
    }),
    steel: new THREE.MeshStandardMaterial({
      color: 0x22262d,
      roughnessMap: brushedRough,
      roughness: 0.34,
      metalness: 0.84,
      envMapIntensity: 1.25,
    }),
    aluminum: new THREE.MeshStandardMaterial({
      color: 0xd2d6dc,
      roughnessMap: brushedRough,
      roughness: 0.28,
      metalness: 0.88,
      envMapIntensity: 1.35,
    }),
    timberMono: new THREE.MeshStandardMaterial({
      color: 0xb6b0a6,
      map: concretePBR.map,
      normalMap: concretePBR.normalMap,
      normalScale: new THREE.Vector2(0.32, 0.32),
      roughness: 0.72,
      metalness: 0.0,
      envMapIntensity: 0.65,
    }),
    obsidian: new THREE.MeshPhysicalMaterial({
      color: 0x0d0f13,
      roughness: 0.10,
      metalness: 0.22,
      clearcoat: 0.85,
      clearcoatRoughness: 0.08,
      envMapIntensity: 1.55,
    }),
    chalkWhite: new THREE.MeshStandardMaterial({
      color: 0xf0ede6,
      roughness: 0.42,
      metalness: 0.04,
      envMapIntensity: 0.9,
    }),
    skylightGlow: new THREE.MeshBasicMaterial({
      color: new THREE.Color(1.45, 1.42, 1.36), // Gentle HDR push under AgX tone mapping!
    }),
    coveGlow: new THREE.MeshBasicMaterial({
      color: new THREE.Color(1.55, 1.38, 1.15), // Warm architectural toe-kick / cove strip!
    }),
    shaftVoid: new THREE.MeshBasicMaterial({
      color: 0x090a0d,
    }),
  };
}

/**
 * AAA Honed-Concrete Floor Grid Shader:
 *   - World-space 2.0m poured concrete slab joints with beveled specular catch-lights
 *   - fwidth() analytic anti-aliasing & moire suppression
 *   - Analytical soft column & beam shadows cast cleanly across the floor (zero shadow acne, zero extra GPU pass!)
 *   - Grazing Fresnel specular reflections of the overhead skylight coffers + horizon glow!
 *   - Analytical Contact AO around columns, shafts, baffles, and perimeter rim
 */
export function createFloorGridMaterial(contract) {
  const data = new Uint8Array(FLOOR.cols * FLOOR.rows * 4);
  for (let gz = 0; gz < FLOOR.rows; gz++) {
    for (let gx = 0; gx < FLOOR.cols; gx++) {
      const role = contract.roleAtCell(gx, gz);
      const rgb = ROLE_META[role].color;
      const o = (gz * FLOOR.cols + gx) * 4;
      data[o + 0] = Math.round(rgb[0] * 255);
      data[o + 1] = Math.round(rgb[1] * 255);
      data[o + 2] = Math.round(rgb[2] * 255);
      data[o + 3] = Math.round((role / 15.0) * 255);
    }
  }
  const roleTex = new THREE.DataTexture(data, FLOOR.cols, FLOOR.rows, THREE.RGBAFormat);
  roleTex.magFilter = THREE.NearestFilter;
  roleTex.minFilter = THREE.NearestFilter;
  roleTex.needsUpdate = true;

  return new THREE.ShaderMaterial({
    uniforms: {
      uRoleMap: { value: roleTex },
      uContractOverlay: { value: 0.14 },
      uGridStrength: { value: 0.90 },
      uSunDir: { value: new THREE.Vector3(-0.52, 0.62, 0.58).normalize() },
      uTime: { value: 0.0 },
    },
    vertexShader: /* glsl */ `
      varying vec3 vWorldPos;
      void main() {
        vec4 wp = modelMatrix * vec4(position, 1.0);
        vWorldPos = wp.xyz;
        gl_Position = projectionMatrix * viewMatrix * wp;
      }
    `,
    fragmentShader: /* glsl */ `
      uniform sampler2D uRoleMap;
      uniform float uContractOverlay;
      uniform float uGridStrength;
      uniform vec3 uSunDir;
      uniform float uTime;
      varying vec3 vWorldPos;

      float hash21(vec2 p) {
        p = fract(p * vec2(123.34, 456.21));
        p += dot(p, p + 45.32);
        return fract(p.x * p.y);
      }

      float vnoise(vec2 p) {
        vec2 i = floor(p), f = fract(p);
        f = f * f * (3.0 - 2.0 * f);
        return mix(
          mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
          mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
          f.y
        );
      }

      float gridLine(vec2 coord, float halfWidth) {
        vec2 fw = max(fwidth(coord), vec2(0.0005));
        vec2 dist = abs(fract(coord - 0.5) - 0.5);
        vec2 aa = 1.0 - smoothstep(halfWidth - fw, halfWidth + fw, dist);
        vec2 moireFade = clamp(1.0 - fw * 2.2, 0.0, 1.0);
        return max(aa.x * moireFade.x, aa.y * moireFade.y);
      }

      // Soft skylight rectangle specular reflection evaluated analytically on the floor!
      float skylightReflect(vec2 hitXZ, vec2 center, vec2 halfSize, float blur) {
        vec2 d = abs(hitXZ - center) - halfSize;
        float dist = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
        return 1.0 - smoothstep(-blur * 0.25, blur, dist);
      }

      void main() {
        vec2 p = vWorldPos.xz;
        vec2 cellUV = vec2((p.x + 21.0) / 42.0, (p.y + 9.0) / 18.0);
        vec4 roleSample = texture2D(uRoleMap, clamp(cellUV, 0.001, 0.999));
        float roleId = floor(roleSample.a * 15.0 + 0.5);
        if (roleId < 0.5) discard;

        // Multi-scale poured concrete terrazzo texture (macro clouding + fine mineral speckle)
        vec2 cellIdx = floor((p + vec2(21.0, 9.0)) * 0.5);
        float slabTone = (hash21(cellIdx) - 0.5) * 0.038;
        float trowelMottle = (vnoise(p * 0.65) - 0.5) * 0.065 + (vnoise(p * 2.4) - 0.5) * 0.032;
        float microGrain = (hash21(floor(p * 22.0)) - 0.5) * 0.018;

        // Albedo-conserved architectural honed concrete
        vec3 baseCol = vec3(0.56, 0.55, 0.53) + slabTone + trowelMottle + microGrain;

        bool isPromenade = abs(roleId - 1.0) < 0.25;
        bool isVestibule = abs(roleId - 2.0) < 0.25;
        bool isStation   = roleId >= 2.75 && roleId <= 8.25;
        bool isDescent   = abs(roleId - 9.0) < 0.25;
        bool isBuffer    = abs(roleId - 10.0) < 0.25;

        // Roughness contrast across floor contract zones! (Promenade = honed satin; Station = calm matte stone)
        float roughness = 0.66;
        if (isPromenade) { baseCol += vec3(0.065, 0.062, 0.056); roughness = 0.34; }
        if (isVestibule) { baseCol += vec3(0.045, 0.050, 0.055); roughness = 0.38; }
        if (isStation)   { baseCol -= vec3(0.048, 0.046, 0.044); roughness = 0.72; }
        if (isDescent)   { baseCol += vec3(0.075, 0.068, 0.048); roughness = 0.30; }
        if (isBuffer)    { baseCol -= vec3(0.088, 0.085, 0.082); roughness = 0.84; }
        roughness = clamp(roughness + trowelMottle * 1.4, 0.22, 0.92);

        // Optional Grid Contract tint overlay
        baseCol = mix(baseCol, roleSample.rgb * 0.80, uContractOverlay * 0.58);

        // Crisp 2.0m structural expansion joints (recessed dark kerf + subtle bright chamfered shoulder)
        float majorJoint = gridLine(p * 0.5 + 0.5, 0.010);
        float jointBevel = gridLine(p * 0.5 + 0.506, 0.005) * (1.0 - majorJoint);
        baseCol = mix(baseCol, vec3(0.14, 0.145, 0.155), majorJoint * 0.75 * uGridStrength);
        baseCol += vec3(0.055, 0.052, 0.048) * jointBevel * uGridStrength;
        roughness = mix(roughness, 0.95, majorJoint);

        // 0.5m fine architectural drafting ticks inside Station Bays & Vestibule
        if (isStation || isVestibule || isDescent) {
          float minorGrid = gridLine(p * 2.0, 0.014);
          baseCol = mix(baseCol, vec3(0.28, 0.29, 0.30), minorGrid * 0.24 * uGridStrength);
        }

        // Brushed-aluminum threshold seam along every contract zone boundary
        vec2 texel = vec2(1.0 / 21.0, 1.0 / 9.0);
        vec2 fCell = fract(vec2((p.x + 21.0) * 0.5, (p.y + 9.0) * 0.5));
        float edgeMask = 0.0;
        float fwEdge = max(length(fwidth(p * 0.5)), 0.004);
        float bw = 0.028;
        if (fCell.x < bw + fwEdge) {
          float nRole = floor(texture2D(uRoleMap, clamp(cellUV - vec2(texel.x, 0.0), 0.001, 0.999)).a * 15.0 + 0.5);
          if (abs(nRole - roleId) > 0.5) edgeMask = max(edgeMask, 1.0 - smoothstep(bw - fwEdge, bw + fwEdge, fCell.x));
        }
        if (fCell.x > 1.0 - bw - fwEdge) {
          float nRole = floor(texture2D(uRoleMap, clamp(cellUV + vec2(texel.x, 0.0), 0.001, 0.999)).a * 15.0 + 0.5);
          if (abs(nRole - roleId) > 0.5) edgeMask = max(edgeMask, 1.0 - smoothstep(bw - fwEdge, bw + fwEdge, 1.0 - fCell.x));
        }
        if (fCell.y < bw + fwEdge) {
          float nRole = floor(texture2D(uRoleMap, clamp(cellUV - vec2(0.0, texel.y), 0.001, 0.999)).a * 15.0 + 0.5);
          if (abs(nRole - roleId) > 0.5) edgeMask = max(edgeMask, 1.0 - smoothstep(bw - fwEdge, bw + fwEdge, fCell.y));
        }
        if (fCell.y > 1.0 - bw - fwEdge) {
          float nRole = floor(texture2D(uRoleMap, clamp(cellUV + vec2(0.0, texel.y), 0.001, 0.999)).a * 15.0 + 0.5);
          if (abs(nRole - roleId) > 0.5) edgeMask = max(edgeMask, 1.0 - smoothstep(bw - fwEdge, bw + fwEdge, 1.0 - fCell.y));
        }
        baseCol = mix(baseCol, vec3(0.84, 0.83, 0.80), edgeMask * (0.42 + 0.35 * uContractOverlay));
        roughness = mix(roughness, 0.24, edgeMask);

        // Analytical Contact AO (glues columns, shafts, perimeter & baffles to the slab!)
        float ao = 1.0;
        float rimDist = min(21.0 - abs(p.x), 9.0 - abs(p.y));
        ao *= smoothstep(0.0, 0.95, rimDist) * 0.26 + 0.74;

        float dShaftA = max(abs(p.x + 10.0) - 3.0, abs(p.y) - 3.0);
        float dShaftB = max(abs(p.x - 10.0) - 3.0, abs(p.y) - 3.0);
        ao *= smoothstep(0.0, 0.75, min(dShaftA, dShaftB)) * 0.34 + 0.66;

        // 12 columns Contact AO + crisp raking directional column shadows (analytical penumbra!)
        float colX[6];
        colX[0] = -20.0; colX[1] = -14.0; colX[2] = -5.0;
        colX[3] = 5.0;   colX[4] = 14.0;  colX[5] = 20.0;
        float shadow = 1.0;
        vec2 sunStep = uSunDir.xz / max(uSunDir.y, 0.25);

        for (int i = 0; i < 6; i++) {
          for (int j = 0; j < 2; j++) {
            vec2 cpos = vec2(colX[i], j == 0 ? -7.0 : 7.0);
            float dc = max(abs(p.x - cpos.x) - 0.46, abs(p.y - cpos.y) - 0.46);
            ao *= smoothstep(0.0, 0.65, dc) * 0.38 + 0.62;

            // Cast soft directional raking column shadow across floor!
            vec2 toCol = cpos - p;
            float proj = dot(toCol, normalize(sunStep));
            if (proj > 0.0 && proj < 6.5) {
              vec2 perp = toCol - normalize(sunStep) * proj;
              float w = 0.50 + proj * 0.055;
              float sMask = 1.0 - smoothstep(w * 0.55, w * 1.15, length(perp));
              shadow *= 1.0 - sMask * (1.0 - smoothstep(3.8, 6.5, proj)) * 0.34;
            }
          }
        }

        // Architectural chiaroscuro light pools directly beneath the skylight coffers!
        float skyPools = 0.0;
        skyPools += exp(-pow(p.x * 0.16, 2.0) - pow(p.y * 0.24, 2.0)) * 0.45;          // Central skylight nave
        skyPools += exp(-pow((p.x + 17.0) * 0.24, 2.0) - pow((p.y + 4.6) * 0.28, 2.0)) * 0.32; // Bay 04 Ramp
        skyPools += exp(-pow((p.x + 17.0) * 0.24, 2.0) - pow((p.y - 3.6) * 0.28, 2.0)) * 0.30; // Bay 03 Grid
        skyPools += exp(-pow((p.x - 9.0)  * 0.22, 2.0) - pow((p.y + 5.2) * 0.30, 2.0)) * 0.34; // Bay 05 Monitor
        skyPools += exp(-pow((p.x - 17.0) * 0.24, 2.0) - pow((p.y - 3.6) * 0.28, 2.0)) * 0.32; // Bay 06 Bubble
        skyPools += exp(-pow((p.x - 10.0) * 0.22, 2.0) - pow((p.y - 5.8) * 0.30, 2.0)) * 0.28; // Arrival Vestibule

        // Warm architectural sun-shaft splash entering south-east & center
        float sunBeamPool = exp(-pow((p.x + 1.2) * 0.25, 2.0) - pow((p.y + 0.5) * 0.25, 2.0)) * 0.38;

        // Warm key vs cool shadow chiaroscuro diffuse
        vec3 ambientCool = vec3(0.54, 0.58, 0.65);
        vec3 warmKey     = vec3(0.62, 0.56, 0.48) * (0.48 + skyPools + sunBeamPool) * shadow;
        vec3 lit = baseCol * ao * (ambientCool + warmKey);

        // AAA Grazing Fresnel Specular Reflections of the Overhead Skylight Coffers & Horizon!
        vec3 V = normalize(cameraPosition - vWorldPos);
        vec3 N = normalize(vec3(
          (vnoise(p * 3.5 + 0.1) - vnoise(p * 3.5 - 0.1)) * 0.06,
          1.0,
          (vnoise(p * 3.5 + vec2(0.0, 0.1)) - vnoise(p * 3.5 - vec2(0.0, 0.1))) * 0.06
        ));
        float NdotV = max(dot(N, V), 0.001);
        float fresnel = 0.035 + 0.55 * pow(1.0 - NdotV, 4.2) * (1.0 - roughness * 0.85);

        // Ray-plane intersection of reflected view vector against ceiling height y = 5.84m!
        vec3 R = reflect(-V, N);
        float tCeil = 5.84 / max(R.y, 0.08);
        vec2 reflXZ = p + R.xz * tCeil;
        float blur = 0.35 + roughness * 2.4;
        float reflSky = 0.0;
        reflSky = max(reflSky, skylightReflect(reflXZ, vec2(0.0, 0.0),    vec2(3.6, 1.9), blur));
        reflSky = max(reflSky, skylightReflect(reflXZ, vec2(0.0, -5.0),   vec2(3.6, 1.2), blur));
        reflSky = max(reflSky, skylightReflect(reflXZ, vec2(0.0, 5.0),    vec2(3.6, 1.2), blur));
        reflSky = max(reflSky, skylightReflect(reflXZ, vec2(-9.5, -5.0),  vec2(3.1, 1.2), blur));
        reflSky = max(reflSky, skylightReflect(reflXZ, vec2(-9.5, 5.0),   vec2(3.1, 1.2), blur));
        reflSky = max(reflSky, skylightReflect(reflXZ, vec2(9.5, -5.0),   vec2(3.1, 1.2), blur));
        reflSky = max(reflSky, skylightReflect(reflXZ, vec2(9.5, 5.0),    vec2(3.1, 1.2), blur));
        reflSky = max(reflSky, skylightReflect(reflXZ, vec2(-17.0, -4.8), vec2(1.8, 1.3), blur));
        reflSky = max(reflSky, skylightReflect(reflXZ, vec2(-17.0, 4.8),  vec2(1.8, 1.3), blur));
        reflSky = max(reflSky, skylightReflect(reflXZ, vec2(17.0, -4.8),  vec2(1.8, 1.3), blur));
        reflSky = max(reflSky, skylightReflect(reflXZ, vec2(17.0, 4.8),   vec2(1.8, 1.3), blur));

        // Open perimeter sky reflection when ray exits beyond roof overhang
        float outsideRoof = smoothstep(0.0, 2.5, max(abs(reflXZ.x) - 20.5, abs(reflXZ.y) - 8.8));
        vec3 envRefl = mix(vec3(0.24, 0.26, 0.30), vec3(0.92, 0.94, 0.97), outsideRoof * 0.72);
        envRefl = mix(envRefl, vec3(1.28, 1.24, 1.16), reflSky * (1.0 - roughness * 0.45));

        lit += envRefl * fresnel * ao;

        // Aerial perspective depth fog matching atmospheric sky dome horizon
        float camDist = length(cameraPosition - vWorldPos);
        float fogAmt = smoothstep(22.0, 68.0, camDist) * 0.62;
        lit = mix(lit, vec3(0.75, 0.76, 0.77), fogAmt);

        gl_FragColor = vec4(lit, 1.0);
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
      }
    `,
  });
}
