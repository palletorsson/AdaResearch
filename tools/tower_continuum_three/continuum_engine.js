import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { ShaderPass } from 'three/addons/postprocessing/ShaderPass.js';
import { MarchingCubes } from 'three/addons/objects/MarchingCubes.js';
import { ChromaGateShader } from './chroma_gate.js';
import { STAGES } from './stages_data.js';
import { renderActs2To4, createF103ShaderMaterial } from './acts_2_to_4.js';
import { TileFoldBendLab } from './tile_fold_bend_lab.js';
import { PatternLogicLab } from './pattern_logic_lab.js';

const easeIO = (x) => {
  const t = Math.max(0, Math.min(1, x));
  return t * t * (3 - 2 * t);
};
const easeOut = (x) => {
  const t = Math.max(0, Math.min(1, x));
  return 1 - Math.pow(1 - t, 3);
};
const lerp = (a, b, t) => a + (b - a) * t;
const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));

// Deterministic lightweight 3D value noise for Stage 19 (F092 Noise)
function hash3(x, y, z) {
  let n = Math.sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453123;
  return n - Math.floor(n);
}
function noise3(x, y, z) {
  const ix = Math.floor(x), iy = Math.floor(y), iz = Math.floor(z);
  const fx = x - ix, fy = y - iy, fz = z - iz;
  const ux = fx * fx * (3 - 2 * fx);
  const uy = fy * fy * (3 - 2 * fy);
  const uz = fz * fz * (3 - 2 * fz);
  const c000 = hash3(ix, iy, iz),     c100 = hash3(ix + 1, iy, iz);
  const c010 = hash3(ix, iy + 1, iz), c110 = hash3(ix + 1, iy + 1, iz);
  const c001 = hash3(ix, iy, iz + 1), c101 = hash3(ix + 1, iy, iz + 1);
  const c011 = hash3(ix, iy + 1, iz + 1), c111 = hash3(ix + 1, iy + 1, iz + 1);
  const x00 = lerp(c000, c100, ux), x10 = lerp(c010, c110, ux);
  const x01 = lerp(c001, c101, ux), x11 = lerp(c011, c111, ux);
  return lerp(lerp(x00, x10, uy), lerp(x01, x11, uy), uz);
}

export class TowerContinuumEngine {
  constructor(canvas) {
    this.canvas = canvas;
    this.renderer = new THREE.WebGLRenderer({ canvas, antialias: true, preserveDrawingBuffer: true });
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.02;
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;

    this.scene = new THREE.Scene();
    this.scene.background = new THREE.Color(0x0b0c10);
    this.scene.fog = new THREE.Fog(0x0b0c10, 5.5, 13.5);

    this.camera = new THREE.PerspectiveCamera(38, 16 / 9, 0.05, 50);
    this.camera.position.set(0.38, 1.18, 2.55);

    this.controls = new OrbitControls(this.camera, canvas);
    this.controls.enableDamping = true;
    this.controls.dampingFactor = 0.07;
    this.controls.target.set(0.0, 0.72, 0.0);
    this.controls.minDistance = 1.1;
    this.controls.maxDistance = 6.5;
    this.controls.maxPolarAngle = Math.PI * 0.56;

    // Post-processing: RenderPass -> OutputPass (ACES + sRGB) -> live Pre-F031 ChromaGateShader!
    this.composer = new EffectComposer(this.renderer);
    this.composer.addPass(new RenderPass(this.scene, this.camera));
    this.composer.addPass(new OutputPass());
    this.chromaPass = new ShaderPass(ChromaGateShader);
    this.composer.addPass(this.chromaPass);

    this.filterMode = 'auto'; // 'auto' | 'mono' | 'full'
    this.autoOrbit = true;
    this.orbitAngle = 0.16;
    this.frameCounter = 4120;
    this.liveReadout = '';
    this.chromaAmount = 1.0;
    this.shtuka6D = { manual: false, w: 0.60, v: 0.0, twist: 0.0 };

    // Shared reusable geometries (never recreated!)
    this.gSphere = new THREE.SphereGeometry(1, 28, 18);
    this.gBox = new THREE.BoxGeometry(1, 1, 1);
    this.gCyl = new THREE.CylinderGeometry(1, 1, 1, 14);
    this.gTorus = new THREE.TorusGeometry(1, 0.06, 12, 48);

    // Shared materials
    this.mats = {
      white: new THREE.MeshStandardMaterial({ color: 0xf2f0eb, roughness: 0.34, metalness: 0.06 }),
      whiteDS: new THREE.MeshStandardMaterial({ color: 0xf2f0eb, roughness: 0.34, metalness: 0.06, side: THREE.DoubleSide }),
      ghost: new THREE.MeshStandardMaterial({
        color: 0xeaf0ff, roughness: 0.18, metalness: 0.04,
        transparent: true, opacity: 0.28, depthWrite: false, side: THREE.DoubleSide,
      }),
      slate: new THREE.MeshStandardMaterial({ color: 0x353842, roughness: 0.58, metalness: 0.28 }),
      steel: new THREE.MeshStandardMaterial({ color: 0x1d1f26, roughness: 0.34, metalness: 0.78 }),
      concrete: new THREE.MeshStandardMaterial({ color: 0xb2b0aa, roughness: 0.78, metalness: 0.05 }),
      concreteDS: new THREE.MeshStandardMaterial({ color: 0xb2b0aa, roughness: 0.78, metalness: 0.05, side: THREE.DoubleSide }),
      pink: new THREE.MeshStandardMaterial({
        color: 0xf43f88, roughness: 0.28, metalness: 0.1,
        emissive: 0xf43f88, emissiveIntensity: 0.55,
      }),
      crimson: new THREE.MeshStandardMaterial({
        color: 0xe61e34, roughness: 0.26, metalness: 0.1,
        emissive: 0xe61e34, emissiveIntensity: 0.72,
      }),
      pinkFace: new THREE.MeshStandardMaterial({
        color: 0xf25292, roughness: 0.38, metalness: 0.08,
        emissive: 0xf25292, emissiveIntensity: 0.2,
        transparent: true, opacity: 0.74, side: THREE.DoubleSide,
      }),
      cubeSkin: new THREE.MeshStandardMaterial({
        color: 0xebe9e3, roughness: 0.38, metalness: 0.06,
        transparent: true, opacity: 0.26, depthWrite: false, side: THREE.DoubleSide,
      }),
      wireDark: new THREE.MeshBasicMaterial({ color: 0x161820, wireframe: true, transparent: true, opacity: 0.55 }),
      wirePink: new THREE.MeshBasicMaterial({ color: 0xf43f88, wireframe: true, transparent: true, opacity: 0.48 }),
      isoMat: new THREE.MeshStandardMaterial({
        color: 0x45c8d8, roughness: 0.26, metalness: 0.22,
        emissive: 0x0d2838, emissiveIntensity: 0.22,
      }),
      waveMat: new THREE.MeshStandardMaterial({
        vertexColors: true, roughness: 0.35, metalness: 0.16, side: THREE.DoubleSide,
      }),
      shtukaMat: new THREE.MeshStandardMaterial({
        vertexColors: true, roughness: 0.32, metalness: 0.24, side: THREE.DoubleSide,
      }),
    };

    this._buildLightsAndStudio();

    // Specimen stage root (sits cleanly centered above the plinth top y=0.0)
    this.stageRoot = new THREE.Group();
    this.stageRoot.position.set(0, 0.72, 0);
    this.scene.add(this.stageRoot);

    this.dynGroup = new THREE.Group();
    this.stageRoot.add(this.dynGroup);
    this._tempGeoms = [];

    // Dedicated mount for Mode 2 (Live commons/modular/terms.json Compiler!)
    this.termsGroup = new THREE.Group();
    this.termsGroup.visible = false;
    this.stageRoot.add(this.termsGroup);

    // Dedicated mount for Mode 3 (Live TILE · FOLD · BEND Curvature & Integer Quantization Lab!)
    this.tfbGroup = new THREE.Group();
    this.tfbGroup.visible = false;
    this.stageRoot.add(this.tfbGroup);
    this.tfbLab = new TileFoldBendLab(this.tfbGroup, {
      gSphere: this.gSphere,
      gBox: this.gBox,
      gCyl: this.gCyl,
      mats: this.mats,
    });
    this.patternGroup = new THREE.Group();
    this.patternGroup.visible = false;
    this.stageRoot.add(this.patternGroup);
    this.patternLab = new PatternLogicLab(this.patternGroup, {
      gSphere: this.gSphere,
      gBox: this.gBox,
      gCyl: this.gCyl,
      mats: this.mats,
    });
    this.mode = 'continuum'; // 'continuum' | 'terms' | 'tfb' | 'pattern'

    // Canonical F004 trace path & F005 triangle points
    this._initCanonicalData();
    // Persistent reusable heavy pools (InstancedMesh, Wave grid, MarchingCubes, 6D Shtuka)
    this._initReusablePools();

    this.resize();
  }

  _buildLightsAndStudio() {
    const hemi = new THREE.HemisphereLight(0xd8e0f0, 0x1c1e26, 0.65);
    this.scene.add(hemi);

    const key = new THREE.DirectionalLight(0xfffaf2, 1.85);
    key.position.set(2.4, 3.8, 2.8);
    key.castShadow = true;
    key.shadow.mapSize.set(1024, 1024);
    key.shadow.bias = -0.0005;
    this.scene.add(key);

    const rim = new THREE.DirectionalLight(0xb8c8f2, 0.95);
    rim.position.set(-2.8, 2.2, -2.4);
    this.scene.add(rim);

    const fill = new THREE.PointLight(0xf6f2ec, 0.75, 6);
    fill.position.set(-0.5, 1.0, 1.7);
    this.scene.add(fill);

    const studio = new THREE.Group();
    this.scene.add(studio);

    const mFloor = new THREE.MeshStandardMaterial({ color: 0x12141a, roughness: 0.85, metalness: 0.08 });
    const mPlinth = new THREE.MeshStandardMaterial({ color: 0x1c1e26, roughness: 0.56, metalness: 0.22 });
    const mPlinthTop = new THREE.MeshStandardMaterial({ color: 0x252832, roughness: 0.44, metalness: 0.26 });
    const mAlcove = new THREE.MeshStandardMaterial({ color: 0x0d0e13, roughness: 0.95, metalness: 0.02 });

    // Architectural floor at y = -0.56
    const floor = new THREE.Mesh(this.gBox, mFloor);
    floor.scale.set(18, 0.1, 18);
    floor.position.set(0, -0.61, 0);
    floor.receiveShadow = true;
    studio.add(floor);

    const grid = new THREE.GridHelper(12, 24, 0x2a2d3a, 0x1a1c24);
    grid.position.set(0, -0.558, 0);
    studio.add(grid);

    // Sculptural 2-tier plinth whose top surface sits at y = 0.0
    const pBase = new THREE.Mesh(this.gBox, mPlinth);
    pBase.scale.set(2.0, 0.12, 1.7);
    pBase.position.set(0, -0.50, 0);
    pBase.receiveShadow = true;
    studio.add(pBase);

    const pBlock = new THREE.Mesh(this.gBox, mPlinth);
    pBlock.scale.set(1.42, 0.42, 1.24);
    pBlock.position.set(0, -0.23, 0);
    pBlock.receiveShadow = true;
    studio.add(pBlock);

    const pTop = new THREE.Mesh(this.gBox, mPlinthTop);
    pTop.scale.set(1.46, 0.024, 1.28);
    pTop.position.set(0, -0.012, 0);
    pTop.receiveShadow = true;
    studio.add(pTop);

    // Recessed dark charcoal gallery alcove behind plinth so white/pink forms NEVER fight background stripes
    const alcove = new THREE.Mesh(this.gBox, mAlcove);
    alcove.scale.set(2.15, 3.2, 0.14);
    alcove.position.set(0, 1.0, -2.55);
    studio.add(alcove);

    // 23 Colour Witness Columns (honouring F031 "Colour / a celebration of 23 columns")
    // Arranged in a wide gallery hemicycle flanking left & right of the specimen alcove.
    // Under Pre-F031 filter (uAmount=1.0), non-pink/red columns stay calm slate/concrete gray;
    // at F031 (uAmount -> 0.0), all 23 bloom into vivid full-spectrum colour!
    this.witnessCols = [];
    const totalCols = 23;
    for (let i = 0; i < totalCols; i++) {
      const frac = i / (totalCols - 1);
      // Angle around rear semicircle [-78 deg .. +78 deg], skipping central alcove bay [-17..+17 deg]
      const side = i < 11 ? -1 : 1;
      const localIdx = i < 11 ? i : (i - 11);
      const localCount = i < 11 ? 11 : 12;
      const tSide = localIdx / Math.max(1, localCount - 1);
      const deg = side < 0 ? lerp(-78, -21, tSide) : lerp(21, 78, tSide);
      const rad = THREE.MathUtils.degToRad(deg);
      const radius = 3.55;
      const cx = Math.sin(rad) * radius;
      const cz = -Math.cos(rad) * radius;

      const hue = (frac * 0.96 + 0.56) % 1.0; // spread cobalt, cyan, emerald, ochre, orange, crimson, Ada pink
      const col = new THREE.Color().setHSL(hue, 0.82, 0.46);
      const mat = new THREE.MeshStandardMaterial({
        color: col,
        roughness: 0.62,
        metalness: 0.06,
        emissive: col.clone(),
        emissiveIntensity: 0.16,
      });
      const mesh = new THREE.Mesh(this.gBox, mat);
      mesh.scale.set(0.15, 2.85, 0.15);
      mesh.position.set(cx, 0.86, cz);
      mesh.rotation.y = -rad;
      studio.add(mesh);
      this.witnessCols.push({ mesh, mat, baseColor: col });
    }
  }

  _initCanonicalData() {
    // 32-sample F004 Trace starting exactly at B = (+0.42, 0, 0)
    this.tracePts = [];
    const n = 32;
    for (let i = 0; i < n; i++) {
      const u = i / (n - 1);
      if (i === 0) {
        this.tracePts.push(new THREE.Vector3(0.42, 0.0, 0.0));
      } else {
        const ang = u * Math.PI * 2 * 0.88 - 0.12;
        this.tracePts.push(new THREE.Vector3(
          0.42 * Math.cos(ang) + 0.06 * Math.sin(u * Math.PI * 2),
          0.38 * Math.sin(ang) + 0.04 * Math.cos(u * Math.PI * 3),
          0.16 * Math.sin(u * Math.PI * 2) * (1 - u),
        ));
      }
    }
    this.triPts = [
      new THREE.Vector3(-0.42, -0.26, 0.0),
      new THREE.Vector3( 0.42, -0.26, 0.0),
      new THREE.Vector3( 0.00,  0.44, 0.0),
    ];
    // Snap 3 exact non-collinear beads on the F004 trace onto triPts (real user://ada_student_trace.scn handoff to F005 & F006!)
    this.traceHiIndices = [17, 29, 7];
    this.tracePts[7]  = this.triPts[2].clone();
    this.tracePts[17] = this.triPts[0].clone();
    this.tracePts[29] = this.triPts[1].clone();
    // Flat equilateral base triangle for F005 exit -> F006 entry (circumradius matching regular tetrahedron inscribed in cube of half=0.33!)
    // Side length of inscribed tetrahedron in cube [-h,+h]^3 is s = 2*sqrt(2)*h; circumradius of equilateral face is s / sqrt(3)
    this.cubeHalf = 0.30;
    const tetSide = 2 * Math.SQRT2 * this.cubeHalf;
    const rEq = tetSide / Math.sqrt(3);
    this.flatTriPts = [210, 330, 90].map((deg) => {
      const rad = THREE.MathUtils.degToRad(deg);
      return new THREE.Vector3(Math.cos(rad) * rEq, -0.26, Math.sin(rad) * rEq);
    });
    this.tetHeight = tetSide * Math.sqrt(2 / 3);
    this.tetCenterY = -0.26 + this.tetHeight * 0.25;

    // Precompute exact quaternion Q_align that aligns the cube's inscribed tetrahedron
    // {T0=(+h,+h,+h), T1=(+h,-h,-h), T2=(-h,+h,-h), T3=(-h,-h,+h)}
    // onto the flat F006 tetrahedron (apex at (0, -0.26 + tetHeight, 0), base at flatTriPts)!
    const h = this.cubeHalf;
    const T0 = new THREE.Vector3( h,  h,  h);
    const T1 = new THREE.Vector3( h, -h, -h);
    const T2 = new THREE.Vector3(-h,  h, -h);
    const T3 = new THREE.Vector3(-h, -h,  h);
    // Source basis: y' = normalize(T0), x' = normalize(T1 - proj), z' = x' x y'
    const srcY = T0.clone().normalize();
    const t1Proj = T1.clone().addScaledVector(srcY, -T1.dot(srcY)).normalize();
    const srcZ = new THREE.Vector3().crossVectors(t1Proj, srcY).normalize();
    const mSrc = new THREE.Matrix4().makeBasis(t1Proj, srcY, srcZ);

    // Target basis in F006 space (relative to centroid (0, tetCenterY, 0)):
    const tgtApex = new THREE.Vector3(0, -0.26 + this.tetHeight - this.tetCenterY, 0);
    const tgtY = tgtApex.clone().normalize();
    const f0Rel = this.flatTriPts[0].clone().sub(new THREE.Vector3(0, this.tetCenterY, 0));
    const tgtX = f0Rel.clone().addScaledVector(tgtY, -f0Rel.dot(tgtY)).normalize();
    const tgtZ = new THREE.Vector3().crossVectors(tgtX, tgtY).normalize();
    const mTgt = new THREE.Matrix4().makeBasis(tgtX, tgtY, tgtZ);

    // R = mTgt * mSrc^T rotates canonical cube frame -> flat-sitting F006 tetrahedron!
    const mRot = mTgt.clone().multiply(mSrc.clone().transpose());
    this.qAlignTet = new THREE.Quaternion().setFromRotationMatrix(mRot);
    this.qIdentity = new THREE.Quaternion();
  }

  _initReusablePools() {
    // 1. Reusable InstancedMesh for Act II 4x4x4 Array (F026) & Colour Bloom (F031) & Noise/CA (F077-116)
    const maxInst = 12 * 12; // 144 instances (handles 4x4x4=64 AND 12x12=144 CA/Noise grid!)
    this.instMat = new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 0.34, metalness: 0.14 });
    this.instMesh = new THREE.InstancedMesh(this.gBox, this.instMat, maxInst);
    this.instMesh.visible = false;
    this.instMesh.castShadow = true;
    this.instMesh.receiveShadow = true;
    this.stageRoot.add(this.instMesh);
    this._dummy = new THREE.Object3D();
    this._tmpCol = new THREE.Color();

    // 2. Reusable 28x28 Wave / Catenary mesh (Stage 18 · F048-F076)
    this.waveGeom = new THREE.PlaneGeometry(1.16, 1.16, 28, 28);
    this.waveGeom.rotateX(-Math.PI / 2);
    const wCount = this.waveGeom.attributes.position.count;
    this.waveBase = new Float32Array(this.waveGeom.attributes.position.array);
    this.waveGeom.setAttribute('color', new THREE.BufferAttribute(new Float32Array(wCount * 3), 3));
    this.waveMesh = new THREE.Mesh(this.waveGeom, this.mats.waveMat);
    this.waveMesh.visible = false;
    this.stageRoot.add(this.waveMesh);

    this.waveWire = new THREE.Mesh(this.waveGeom, this.mats.wireDark);
    this.waveWire.visible = false;
    this.stageRoot.add(this.waveWire);

    // 3. REAL Three.js MarchingCubes — enters ONLY on Stage 21 (F148-F178 Isosurfaces)!
    this.mc = new MarchingCubes(28, this.mats.isoMat, true, false, 45000);
    this.mc.position.set(0, 0.04, 0);
    this.mc.scale.set(0.56, 0.56, 0.56);
    this.mc.visible = false;
    this.mc.rotation.set(0, 0, 0);
    this.mc.material.color.setHex(0x45c8d8);
    this.stageRoot.add(this.mc);

    // 4. Reusable 6D Shtuka & Hyperbolic Saddle parametric surface (Stage 22 · F187-F210)
    this.shtukaU = 44;
    this.shtukaV = 22;
    this.shtukaGeom = new THREE.PlaneGeometry(1, 1, this.shtukaU, this.shtukaV);
    const sCount = this.shtukaGeom.attributes.position.count;
    this.shtukaGeom.setAttribute('color', new THREE.BufferAttribute(new Float32Array(sCount * 3), 3));
    this.shtukaMesh = new THREE.Mesh(this.shtukaGeom, this.mats.shtukaMat);
    this.shtukaMesh.visible = false;
    this.stageRoot.add(this.shtukaMesh);

    this.shtukaWire = new THREE.Mesh(this.shtukaGeom, this.mats.wireDark);
    this.shtukaWire.visible = false;
    this.stageRoot.add(this.shtukaWire);

    // 5. Real custom GLSL ShaderMaterial for F103 Programmable Shaders!
    this.f103Mat = createF103ShaderMaterial();
  }

  _clearDynamic() {
    while (this.dynGroup.children.length > 0) {
      this.dynGroup.remove(this.dynGroup.children[0]);
    }
    for (const g of this._tempGeoms) {
      g.dispose();
    }
    this._tempGeoms.length = 0;

    this.instMesh.visible = false;
    this.instMesh.rotation.set(0, 0, 0);
    this.waveMesh.visible = false;
    this.waveMesh.rotation.set(0, 0, 0);
    this.waveWire.visible = false;
    this.waveWire.rotation.set(0, 0, 0);
    this.mc.visible = false;
    this.mc.rotation.set(0, 0, 0);
    this.mc.material.color.setHex(0x45c8d8);
    this.shtukaMesh.visible = false;
    this.shtukaMesh.rotation.set(0, 0, 0);
    this.shtukaWire.visible = false;
    this.shtukaWire.rotation.set(0, 0, 0);
  }

  _trackGeom(g) {
    this._tempGeoms.push(g);
    return g;
  }

  // --- Geometry helpers ---
  _sphere(parent, pos, r, mat) {
    const m = new THREE.Mesh(this.gSphere, mat);
    m.position.copy(pos);
    m.scale.setScalar(r);
    parent.add(m);
    return m;
  }

  _box(parent, pos, sx, sy, sz, mat) {
    const m = new THREE.Mesh(this.gBox, mat);
    m.position.copy(pos);
    m.scale.set(sx, sy, sz);
    parent.add(m);
    return m;
  }

  _ring(parent, pos, r, tubeRatio, mat, rotX = 0, rotY = 0, rotZ = 0) {
    const g = this._trackGeom(new THREE.TorusGeometry(r, Math.max(0.003, tubeRatio), 12, 48));
    const m = new THREE.Mesh(g, mat);
    m.position.copy(pos);
    m.rotation.set(rotX, rotY, rotZ);
    parent.add(m);
    return m;
  }

  _seg(parent, a, b, r, mat) {
    const diff = new THREE.Vector3().subVectors(b, a);
    const len = diff.length();
    if (len < 0.0008) return null;
    const m = new THREE.Mesh(this.gCyl, mat);
    m.position.copy(a).add(b).multiplyScalar(0.5);
    m.scale.set(r, len, r);
    m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), diff.normalize());
    parent.add(m);
    return m;
  }

  _tri(parent, a, b, c, mat) {
    const g = this._trackGeom(new THREE.BufferGeometry());
    const arr = new Float32Array([a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z]);
    g.setAttribute('position', new THREE.BufferAttribute(arr, 3));
    g.computeVertexNormals();
    const m = new THREE.Mesh(g, mat);
    parent.add(m);
    return m;
  }

  _pyramid(parent, baseW, h, pos, mat) {
    const g = this._trackGeom(new THREE.ConeGeometry(baseW * 0.707, h, 4));
    g.rotateY(Math.PI / 4);
    const m = new THREE.Mesh(g, mat);
    m.position.set(pos.x, pos.y + h * 0.5, pos.z);
    parent.add(m);
    return m;
  }

  _drawCubeFrame(parent, half, r, matEdge, matVert, diagProg = 0) {
    const cs = [];
    for (const sx of [-1, 1]) {
      for (const sy of [-1, 1]) {
        for (const sz of [-1, 1]) {
          const v = new THREE.Vector3(sx * half, sy * half, sz * half);
          cs.push(v);
          this._sphere(parent, v, r * 1.9, matVert);
        }
      }
    }
    const edges = [
      [0,1],[2,3],[4,5],[6,7],
      [0,2],[1,3],[4,6],[5,7],
      [0,4],[1,5],[2,6],[3,7],
    ];
    for (const [i, j] of edges) this._seg(parent, cs[i], cs[j], r, matEdge);
    if (diagProg > 0.01) {
      const end = cs[0].clone().lerp(cs[7], clamp(diagProg, 0, 1));
      this._seg(parent, cs[0], end, r * 1.35, this.mats.pink);
    }
    return cs;
  }

  // Subdivided cube-to-sphere projection geometry for REAL F008 Primitives_Ignorance!
  _buildCubeSphereGeom(half, segs, sphereBlend) {
    const g = this._trackGeom(new THREE.BoxGeometry(half * 2, half * 2, half * 2, segs, segs, segs));
    const pos = g.attributes.position;
    const rad = half * 1.24;
    const v = new THREE.Vector3();
    for (let i = 0; i < pos.count; i++) {
      v.fromBufferAttribute(pos, i);
      const onSphere = v.clone().normalize().multiplyScalar(rad);
      v.lerp(onSphere, sphereBlend);
      pos.setXYZ(i, v.x, v.y, v.z);
    }
    pos.needsUpdate = true;
    g.computeVertexNormals();
    return g;
  }

  // ============================================================================
  // MASTER STAGE EVALUATION: stageIdx [0..38], localT [0..1]
  // ============================================================================
  evaluate(stageIdx, localT) {
    const s = clamp(Math.floor(stageIdx), 0, STAGES.length - 1);
    const t = clamp(localT, 0, 1);
    const u = easeIO(t);
    this.frameCounter++;
    this._clearDynamic();

    // Live Pre-F031 Chroma Gate (strictly driven by floorStart from stages_data.js!):
    // F000..F030 (stages 0..18) => 1.0 (monochrome + Ada pink/crimson)
    // F031 Colour (stage 19)    => smoothly blooms 1.0 -> 0.0!
    // F039..F210 (stages 20..38)=> 0.0 (full spectrum!)
    const st = STAGES[s];
    let autoFilter = 1.0;
    if (st && st.ontoId === 'color_chroma') autoFilter = 1.0 - easeIO(t / 0.72);
    else if (st && st.floorStart >= 31) autoFilter = 0.0;
    this.setChromaOverride(autoFilter);

    if (s <= 12) {
      switch (s) {
        case 0:  this._s00_pointZero(t, u); break;
        case 1:  this._s01_pointOne(t, u); break;
        case 2:  this._s02_coordinates(t, u); break;
        case 3:  this._s03_lines(t, u); break;
        case 4:  this._s04_trace(t, u); break;
        case 5:  this._s05_triangle(t, u); break;
        case 6:  this._s06_polyhedra(t, u); break;
        case 7:  this._s07_cubeInscribed(t, u); break;
        case 8:  this._s08_primitivesIgnorance(t, u); break;
        case 9:  this._s09_columns(t, u); break;
        case 10: this._s10_profiles(t, u); break;
        case 11: this._s11_portals(t, u); break;
        case 12: this._s12_melencolia(t, u); break;
      }
    } else {
      renderActs2To4(this, s, t);
    }
  }

  // ==================== ACT I · ALL 13 REAL FLOORS (F000–F012) ====================

  // 00 · F000 Point_Zero: NO invented sphere! Open wire crate + origin crosshair + ticking frame clock.
  _s00_pointZero(t, u) {
    const g = new THREE.Group();
    g.rotation.y = 0.25 + t * 0.35;
    this.dynGroup.add(g);

    // Open wireframe care-unit crate silhouette (empty inside — no white sphere yet!)
    const h = 0.36 * (0.85 + 0.15 * easeOut(t));
    const cs = [];
    for (const sx of [-1, 1]) for (const sy of [-1, 1]) for (const sz of [-1, 1]) cs.push(new THREE.Vector3(sx * h, sy * h, sz * h));
    const edges = [[0,1],[2,3],[4,5],[6,7],[0,2],[1,3],[4,6],[5,7],[0,4],[1,5],[2,6],[3,7]];
    for (const [i, j] of edges) this._seg(g, cs[i], cs[j], 0.007, this.mats.slate);

    // Open pink origin crosshair & pulsing calibration ring (0D address, NO solid body yet!)
    const cl = 0.16;
    this._seg(g, new THREE.Vector3(-cl, 0, 0), new THREE.Vector3(cl, 0, 0), 0.006, this.mats.pink);
    this._seg(g, new THREE.Vector3(0, -cl, 0), new THREE.Vector3(0, cl, 0), 0.006, this.mats.pink);
    this._seg(g, new THREE.Vector3(0, 0, -cl), new THREE.Vector3(0, 0, cl), 0.006, this.mats.pink);
    this._ring(g, new THREE.Vector3(0, 0, 0), lerp(0.07, 0.22, u), 0.005, this.mats.pink, Math.PI * 0.5 * u, 0, 0);

    const cnt = 4120 + Math.floor(t * 240) + (this.frameCounter % 100);
    this.liveReadout = `F000 ROOF · FRAME ${String(cnt).padStart(6, '0')} · ORIGIN (0, 0, 0) · NO BODY YET`;
  }

  // 01 · F001 Point_One: First appearance of the white sphere — absent ring, ghost, solid + probe rod!
  _s01_pointOne(t) {
    const split = easeIO(t / 0.24);
    const gather = easeIO((t - 0.80) / 0.20);
    const sep = 0.46 * split * (1 - gather);

    if (gather < 0.85) {
      this._ring(this.dynGroup, new THREE.Vector3(-sep, 0, 0), 0.095, 0.005, this.mats.slate, 0, t * 1.4, 0);
      this._sphere(this.dynGroup, new THREE.Vector3(0, 0, 0), 0.095, this.mats.ghost);
    }
    this._sphere(this.dynGroup, new THREE.Vector3(sep, 0, 0), 0.095, this.mats.white);

    let probeState = 'SPLITTING: ABSENT · GHOST · SOLID';
    if (t > 0.24 && t < 0.82) {
      const pt = (t - 0.24) / 0.58;
      if (pt < 0.5) {
        const gt = pt / 0.5;
        const zTip = lerp(0.36, -0.26, easeIO(gt));
        this._seg(this.dynGroup, new THREE.Vector3(0, 0, zTip + 0.26), new THREE.Vector3(0, 0, zTip), 0.013, this.mats.pink);
        probeState = 'PROBE PASSES THROUGH GHOST SPHERE (VISIBLE, COLLISION=0)';
      } else {
        const st = (pt - 0.5) / 0.5;
        const zTip = Math.max(0.105, lerp(0.38, 0.04, easeIO(st)));
        this._seg(this.dynGroup, new THREE.Vector3(sep, 0, zTip + 0.28), new THREE.Vector3(sep, 0, zTip), 0.014, this.mats.crimson);
        if (zTip <= 0.115) {
          this._ring(this.dynGroup, new THREE.Vector3(sep, 0, 0.102), 0.045 + 0.045 * clamp(st - 0.35, 0, 0.65), 0.007, this.mats.crimson, 0, 0, 0);
        }
        probeState = 'PROBE STOPPED DEAD ON SOLID SPHERE (COLLISION=1)';
      }
    } else if (t >= 0.82) {
      probeState = 'SOLID SPHERE RETURNS TO ORIGIN FOR F002';
    }
    this.liveReadout = probeState;
  }

  // 02 · F002 Point_Coordinates: XYZ axes unfold; sphere walks X -> Y -> Z into pink tolerance ring!
  _s02_coordinates(t) {
    const axOpen = easeIO(t / 0.18) * (1 - easeIO((t - 0.80) / 0.20));
    const axLen = 0.52 * axOpen;
    if (axLen > 0.01) {
      this._seg(this.dynGroup, new THREE.Vector3(-axLen, 0, 0), new THREE.Vector3(axLen, 0, 0), 0.007, this.mats.pink);
      this._seg(this.dynGroup, new THREE.Vector3(0, -axLen, 0), new THREE.Vector3(0, axLen, 0), 0.007, this.mats.white);
      this._seg(this.dynGroup, new THREE.Vector3(0, 0, -axLen), new THREE.Vector3(0, 0, axLen), 0.007, this.mats.slate);
    }

    const tgt = new THREE.Vector3(0.34, 0.22, 0.16);
    let pos = new THREE.Vector3();
    if (t < 0.20) pos.set(0, 0, 0);
    else if (t < 0.40) pos.set(lerp(0, tgt.x, easeIO((t - 0.20) / 0.20)), 0, 0);
    else if (t < 0.58) pos.set(tgt.x, lerp(0, tgt.y, easeIO((t - 0.40) / 0.18)), 0);
    else if (t < 0.76) pos.set(tgt.x, tgt.y, lerp(0, tgt.z, easeIO((t - 0.58) / 0.18)));
    else pos.copy(tgt).lerp(new THREE.Vector3(-0.42, 0, 0), easeIO((t - 0.76) / 0.24));

    if (axOpen > 0.1) {
      const arrived = pos.distanceTo(tgt) <= 0.13;
      this._ring(this.dynGroup, tgt, 0.135 * axOpen, arrived ? 0.009 : 0.005, arrived ? this.mats.crimson : this.mats.pink, 0, 0, 0);
      this._seg(this.dynGroup, pos, new THREE.Vector3(pos.x, 0, pos.z), 0.004, this.mats.slate);
      this._seg(this.dynGroup, new THREE.Vector3(pos.x, 0, pos.z), new THREE.Vector3(pos.x, 0, 0), 0.004, this.mats.slate);
    }
    const r = t > 0.76 ? lerp(0.084, 0.072, easeIO((t - 0.76) / 0.24)) : lerp(0.095, 0.084, easeIO(t / 0.20));
    this._sphere(this.dynGroup, pos, r, this.mats.white);
    this.liveReadout = `POS (${pos.x.toFixed(2)}, ${pos.y.toFixed(2)}, ${pos.z.toFixed(2)})  ·  DIST TO TARGET = ${pos.distanceTo(tgt).toFixed(2)} m`;
  }

  // 03 · F003 Point_Lines: endpoint B pulls taut from A, then rotates in 3D proving invariant length 0.84 m!
  _s03_lines(t) {
    let a = new THREE.Vector3(-0.42, 0, 0);
    let b = new THREE.Vector3(-0.42, 0, 0);
    if (t < 0.40) {
      b.lerp(new THREE.Vector3(0.42, 0, 0), easeIO(t / 0.40));
    } else {
      const rt = (t - 0.40) / 0.60;
      const eul = new THREE.Euler(Math.sin(rt * Math.PI * 2) * 0.36, Math.sin(rt * Math.PI) * 0.82, Math.sin(rt * Math.PI) * 0.44);
      a = new THREE.Vector3(-0.42, 0, 0).applyEuler(eul);
      b = new THREE.Vector3( 0.42, 0, 0).applyEuler(eul);
    }
    this._sphere(this.dynGroup, a, 0.072, this.mats.white);
    this._sphere(this.dynGroup, b, 0.072, this.mats.white);
    if (a.distanceTo(b) > 0.01) this._seg(this.dynGroup, a, b, 0.024, this.mats.pink);
    this.liveReadout = `SEGMENT LENGTH = ${a.distanceTo(b).toFixed(2)} m  (INVARIANT UNDER 3D ROTATION)`;
  }

  // 04 · F004 Point_Trace: moving point B records Array[Vector3] beads + highlights 3 exact carried corners -> user://ada_student_trace.scn!
  _s04_trace(t) {
    const n = this.tracePts.length;
    const drawU = clamp(t / 0.76, 0, 1);
    const keepU = easeIO((t - 0.76) / 0.24);
    const activeF = drawU * (n - 1);
    const lastI = Math.floor(activeF);

    if (t < 0.20) {
      const fa = 1 - t / 0.20;
      this._sphere(this.dynGroup, new THREE.Vector3(-0.42, 0, 0), 0.072 * fa, this.mats.ghost);
      this._seg(this.dynGroup, new THREE.Vector3(-0.42, 0, 0), new THREE.Vector3(0.42, 0, 0), 0.020 * fa, this.mats.ghost);
    }
    for (let i = 0; i < lastI; i++) {
      const isHi = this.traceHiIndices.includes(i);
      if (keepU < 0.94) {
        this._seg(this.dynGroup, this.tracePts[i], this.tracePts[i + 1], lerp(0.015, 0.005, keepU), keepU < 0.45 ? this.mats.pink : this.mats.ghost);
      }
      if (!isHi && keepU < 0.90) {
        this._sphere(this.dynGroup, this.tracePts[i], lerp(0.024, 0.008, keepU), keepU < 0.45 ? this.mats.white : this.mats.ghost);
      }
    }
    let tip = this.tracePts[Math.min(lastI, n - 1)].clone();
    if (lastI < n - 1 && drawU < 1) {
      tip.lerp(this.tracePts[lastI + 1], activeF - lastI);
      this._seg(this.dynGroup, this.tracePts[lastI], tip, 0.015, this.mats.pink);
    }
    if (keepU < 0.85) this._sphere(this.dynGroup, tip, 0.056 * (1 - keepU * 0.6), this.mats.white);

    // Highlight the 3 exact non-collinear corners carried straight into F005 Triangle via user://ada_student_trace.scn!
    for (let k = 0; k < 3; k++) {
      const hiIdx = this.traceHiIndices[k];
      if (lastI >= hiIdx) {
        const pCur = this.tracePts[hiIdx];
        this._sphere(this.dynGroup, pCur, lerp(0.036, 0.052, keepU), this.mats.white);
        const rVis = keepU > 0.05 ? Math.sin(keepU * Math.PI * 0.85) : 0.4;
        this._ring(this.dynGroup, pCur, 0.095 * Math.max(0.35, rVis), 0.006, this.mats.pink, 0, 0, 0);
      }
    }
    this.liveReadout = keepU < 0.15
      ? `F004 TRACE SAMPLES: ${lastI + 1} / ${n} · WRITING user://ada_student_trace.scn`
      : 'F004 -> F005 HANDOFF: 3 NON-COLLINEAR TRACE CORNERS CARRIED FORWARD';
  }

  // 05 · F005 Point_Triangle_Context: Loads exact 3 F004 trace vertices -> 3 pink edges (open) -> flat BufferGeometry face + normal -> lays flat!
  _s05_triangle(t) {
    const edgeU = easeIO(t / 0.34);
    const faceU = easeIO((t - 0.36) / 0.34);
    const layU = easeIO((t - 0.72) / 0.28);

    // Keep fading ghost memory of the F004 trace ribbon during opening 28% (exact user://ada_student_trace.scn load!)
    if (t < 0.28) {
      const gh = 1 - t / 0.28;
      for (let i = 0; i < this.tracePts.length - 1; i++) {
        this._seg(this.dynGroup, this.tracePts[i], this.tracePts[i + 1], 0.005 * gh, this.mats.ghost);
      }
    }

    const p0 = this.triPts[0].clone().lerp(this.flatTriPts[0], layU);
    const p1 = this.triPts[1].clone().lerp(this.flatTriPts[1], layU);
    const p2 = this.triPts[2].clone().lerp(this.flatTriPts[2], layU);

    for (const p of [p0, p1, p2]) this._sphere(this.dynGroup, p, 0.052, this.mats.white);

    const e0 = clamp(edgeU * 3, 0, 1);
    const e1 = clamp(edgeU * 3 - 1, 0, 1);
    const e2 = clamp(edgeU * 3 - 2, 0, 1);
    if (e0 > 0.01) this._seg(this.dynGroup, p0, p0.clone().lerp(p1, e0), 0.020, this.mats.pink);
    if (e1 > 0.01) this._seg(this.dynGroup, p1, p1.clone().lerp(p2, e1), 0.020, this.mats.pink);
    if (e2 > 0.01) this._seg(this.dynGroup, p2, p2.clone().lerp(p0, e2), 0.020, this.mats.pink);

    if (faceU > 0.01) {
      const ctr = new THREE.Vector3().add(p0).add(p1).add(p2).divideScalar(3);
      this._tri(this.dynGroup, ctr.clone().lerp(p0, faceU), ctr.clone().lerp(p1, faceU), ctr.clone().lerp(p2, faceU), this.mats.pinkFace);
      const nrm = new THREE.Vector3().subVectors(p1, p0).cross(new THREE.Vector3().subVectors(p2, p0)).normalize();
      if (nrm.y < 0 && layU > 0.4) nrm.negate();
      const nLen = 0.28 * faceU * (1 - layU * 0.65);
      if (nLen > 0.02) {
        const tip = ctr.clone().addScaledVector(nrm, nLen);
        this._seg(this.dynGroup, ctr, tip, 0.010, this.mats.white);
        this._sphere(this.dynGroup, tip, 0.024, this.mats.white);
      }
    }
    this.liveReadout = faceU < 0.1 ? '3 EDGES · 0 FACES (OPEN BRACE)' : '3 VERTICES · 1 FLAT FACE + SURFACE NORMAL';
  }

  // 06 · F006 Primitives_Polythedra: Exact F005 base spawns 3 hinged faces folding to exact dihedral 70.53° -> Regular Tetrahedron!
  _s06_polyhedra(t) {
    const spawnU = easeIO(t / 0.22);
    const foldU = easeIO((t - 0.22) / 0.66);

    const [b0, b1, b2] = this.flatTriPts;
    const apex = new THREE.Vector3(0, -0.26 + this.tetHeight, 0);

    // Base triangle
    this._tri(this.dynGroup, b0, b1, b2, foldU > 0.85 ? this.mats.whiteDS : this.mats.pinkFace);
    this._seg(this.dynGroup, b0, b1, 0.018, this.mats.pink);
    this._seg(this.dynGroup, b1, b2, 0.018, this.mats.pink);
    this._seg(this.dynGroup, b2, b0, 0.018, this.mats.pink);
    for (const bv of [b0, b1, b2]) this._sphere(this.dynGroup, bv, lerp(0.052, 0.036, spawnU), this.mats.white);

    if (spawnU > 0.01) {
      const pairs = [[b0, b1, b2], [b1, b2, b0], [b2, b0, b1]];
      for (const [ea, eb, opp] of pairs) {
        const mid = ea.clone().add(eb).multiplyScalar(0.5);
        const flatTip = mid.clone().add(mid.clone().sub(opp));
        const hingeR = mid.distanceTo(apex) * spawnU;
        const dir = flatTip.clone().lerp(apex, foldU).sub(mid).normalize();
        const curTip = mid.clone().addScaledVector(dir, hingeR);
        this._tri(this.dynGroup, ea, eb, curTip, foldU > 0.88 ? this.mats.whiteDS : this.mats.pinkFace);
        this._seg(this.dynGroup, ea, curTip, 0.015, foldU > 0.88 ? this.mats.steel : this.mats.pink);
        this._seg(this.dynGroup, eb, curTip, 0.015, foldU > 0.88 ? this.mats.steel : this.mats.pink);
        this._sphere(this.dynGroup, curTip, 0.036 * spawnU, this.mats.white);
      }
    }
    const deg = (foldU * 70.53).toFixed(1);
    this.liveReadout = `DIHEDRAL FOLD: ${deg}° / 70.5°  ·  4 FACES ENCLOSING VOLUME`;
  }

  // 07 · F007 Point_Animatedcube: ZERO-CHEAT INSCRIBED CUBE!
  // Exact 4 F006 tetrahedron vertices STAY LOCKED as 4 alternating corners of the circumscribing cube!
  _s07_cubeInscribed(t) {
    const rotU = easeIO(t / 0.42);
    const growU = easeIO((t - 0.18) / 0.68);
    const h = this.cubeHalf;

    const holder = new THREE.Group();
    holder.position.set(0, lerp(this.tetCenterY, 0.0, rotU), 0);
    holder.quaternion.slerpQuaternions(this.qAlignTet, this.qIdentity, rotU);
    if (t > 0.45) {
      holder.rotation.y += easeIO((t - 0.45) / 0.55) * 0.48;
    }
    this.dynGroup.add(holder);

    // The 4 LOCKED tetrahedron corners (exact alternating cube corners!)
    const tetVerts = [
      new THREE.Vector3( h,  h,  h),
      new THREE.Vector3( h, -h, -h),
      new THREE.Vector3(-h,  h, -h),
      new THREE.Vector3(-h, -h,  h),
    ];
    // The 4 complementary cube corners that grow out from the tetrahedron faces!
    const compVerts = [
      new THREE.Vector3(-h, -h, -h),
      new THREE.Vector3(-h,  h,  h),
      new THREE.Vector3( h, -h,  h),
      new THREE.Vector3( h,  h, -h),
    ];

    // Keep the inscribed tetrahedron edges visible as face diagonals of the cube!
    const tetEdges = [[0,1],[0,2],[0,3],[1,2],[2,3],[3,1]];
    for (const [i, j] of tetEdges) {
      this._seg(holder, tetVerts[i], tetVerts[j], lerp(0.015, 0.008, growU), growU > 0.5 ? this.mats.pink : this.mats.steel);
    }
    for (const tv of tetVerts) this._sphere(holder, tv, 0.036, this.mats.white);

    // Subtle translucent tetrahedron faces fading slightly as cube skin emerges
    if (growU < 0.85) {
      const fMat = this.mats.whiteDS;
      if (growU < 0.35) {
        this._tri(holder, tetVerts[0], tetVerts[1], tetVerts[2], fMat);
        this._tri(holder, tetVerts[0], tetVerts[2], tetVerts[3], fMat);
        this._tri(holder, tetVerts[0], tetVerts[3], tetVerts[1], fMat);
        this._tri(holder, tetVerts[1], tetVerts[3], tetVerts[2], fMat);
      }
    }

    // Grow the 4 complementary corners + 12 real cube edges directly out from the 4 locked tetrahedron corners!
    if (growU > 0.01) {
      // Each complementary vertex connects to 3 of the 4 tetrahedron vertices (exact cube bipartite graph!)
      const links = [
        [0, [1, 2, 3]], // (-,-,-) connects to (+,-,-), (-,+,-), (-,-,+)
        [1, [0, 2, 3]], // (-,+,+) connects to (+,+,+), (-,+,-), (-,-,+)
        [2, [0, 1, 3]], // (+,-,+) connects to (+,+,+), (+,-,-), (-,-,+)
        [3, [0, 1, 2]], // (+,+,-) connects to (+,+,+), (+,-,-), (-,+,-)
      ];
      for (const [ci, tList] of links) {
        const target = compVerts[ci];
        // Start each complementary corner at the centroid of its 3 neighbouring tetrahedron vertices (face center!)
        const faceCtr = new THREE.Vector3().add(tetVerts[tList[0]]).add(tetVerts[tList[1]]).add(tetVerts[tList[2]]).divideScalar(3);
        const curC = faceCtr.clone().lerp(target, growU);
        this._sphere(holder, curC, 0.034 * growU, this.mats.white);
        for (const ti of tList) {
          this._seg(holder, tetVerts[ti], curC, 0.015 * growU, this.mats.steel);
        }
      }
      // Translucent cube volume + pink body diagonal (-h,-h,-h) -> (+h,+h,+h)
      if (growU > 0.45) {
        const su = (growU - 0.45) / 0.55;
        this._box(holder, new THREE.Vector3(), h * 2 * su, h * 2 * su, h * 2 * su, this.mats.cubeSkin);
        const dEnd = compVerts[0].clone().lerp(tetVerts[0], su);
        this._seg(holder, compVerts[0], dEnd, 0.018, this.mats.pink);
      }
    }
    this.liveReadout = 'ZERO SWAP: 4 TETRAHEDRON VERTICES REMAIN LOCKED AS 4 CUBE CORNERS (12 EDGES)';
  }

  // 08 · F008 Primitives_Ignorance (NO LONGER SKIPPED!): Cube subdivides & inflates into sphere, stepping low -> mid -> high!
  _s08_primitivesIgnorance(t) {
    const morphU = easeIO(t / 0.36);
    const resU = clamp((t - 0.36) / 0.64, 0, 1);
    const segSteps = [2, 4, 8, 16];
    const idx = Math.min(segSteps.length - 1, Math.floor(resU * segSteps.length));
    const segs = t < 0.36 ? 4 : segSteps[idx];

    const holder = new THREE.Group();
    holder.rotation.y = 0.48 + t * 0.75;
    holder.rotation.x = 0.16 * Math.sin(t * Math.PI);
    this.dynGroup.add(holder);

    const g = this._buildCubeSphereGeom(this.cubeHalf, segs, morphU);
    holder.add(new THREE.Mesh(g, this.mats.concrete));
    const w = new THREE.Mesh(g, this.mats.wirePink);
    w.scale.setScalar(1.006);
    holder.add(w);

    const labels = ['LOW (2x2/FACE · 48 TRIS)', 'MID-LOW (4x4/FACE · 192 TRIS)', 'MID (8x8/FACE · 768 TRIS)', 'HIGH (16x16/FACE · 3072 TRIS)'];
    this.liveReadout = t < 0.36
      ? `F008 RADIAL PROJECTION p/||p||: ${Math.round(morphU * 100)}% SPHERICAL`
      : `F008 RESOLUTION STEP: ${labels[idx]}`;
  }

  // 09 · F009 Primitives_Columns (EXACT REAL ORDER — BEFORE F010 PROFILES!):
  // Curved solid stretches vertically along Y into a stepped architectural shaft, stepping radial facets 4 -> 24!
  _s09_columns(t) {
    const stretchU = easeIO(t / 0.42);
    const resU = clamp((t - 0.42) / 0.58, 0, 1);
    const segSteps = [4, 6, 10, 16, 24];
    const segs = t < 0.42 ? 20 : segSteps[Math.min(segSteps.length - 1, Math.floor(resU * segSteps.length))];

    const holder = new THREE.Group();
    holder.rotation.y = 0.25 + t * 0.65;
    this.dynGroup.add(holder);

    const hShaft = lerp(0.56, 0.94, stretchU);
    const rShaft = lerp(0.36, 0.17, stretchU);
    const gShaft = this._trackGeom(new THREE.CylinderGeometry(rShaft * 0.94, rShaft, hShaft, segs, 1));
    const shaft = new THREE.Mesh(gShaft, this.mats.concrete);
    holder.add(shaft);
    const wire = new THREE.Mesh(gShaft, this.mats.wireDark);
    wire.scale.setScalar(1.005);
    holder.add(wire);

    // Base plinth & capital drums emerge as the column establishes load-bearing proportion
    if (stretchU > 0.25) {
      const capU = (stretchU - 0.25) / 0.75;
      const gCap = this._trackGeom(new THREE.CylinderGeometry(0.24 * capU, 0.21 * capU, 0.11 * capU, segs));
      const top = new THREE.Mesh(gCap, this.mats.concrete);
      top.position.y = hShaft * 0.5 - 0.04;
      holder.add(top);
      const bot = new THREE.Mesh(gCap, this.mats.concrete);
      bot.position.y = -hShaft * 0.5 + 0.04;
      holder.add(bot);
    }

    // Pink axial spine line
    this._seg(holder, new THREE.Vector3(0, -hShaft * 0.56, 0), new THREE.Vector3(0, hShaft * 0.56, 0), 0.007, this.mats.pink);
    this.liveReadout = `F009 COLUMN EXTRUSION · RADIAL FACETS = ${segs} SIDES`;
  }

  setMode(mode) {
    this.mode = mode;
    const isCont = mode === 'continuum';
    const isTerms = mode === 'terms';
    const isTfb = mode === 'tfb';
    const isPat = mode === 'pattern';
    this.dynGroup.visible = isCont;
    this.termsGroup.visible = isTerms;
    this.tfbGroup.visible = isTfb;
    this.patternGroup.visible = isPat;
    if (!isCont) {
      this.instMesh.visible = false;
      this.waveMesh.visible = false;
      this.waveWire.visible = false;
      this.mc.visible = false;
      this.mc.rotation.set(0, 0, 0);
      this.mc.material.color.setHex(0x45c8d8);
      this.shtukaMesh.visible = false;
      this.shtukaWire.visible = false;
    }
  }

  setChromaOverride(autoAmount) {
    if (this.filterMode === 'mono') this.chromaAmount = 1.0;
    else if (this.filterMode === 'full') this.chromaAmount = 0.0;
    else this.chromaAmount = autoAmount;
    this.chromaPass.uniforms.uAmount.value = this.chromaAmount;
    const bloomLift = 1.0 - this.chromaAmount;
    for (const wc of this.witnessCols) {
      wc.mat.emissiveIntensity = lerp(0.14, 0.34, bloomLift);
    }
  }

  // Canonical open ∩ portal arch profile (2D cross-section handed seamlessly from F010 -> F011!)
  _makePortalArchShape(outerW = 0.96, outerH = 0.92, wallT = 0.14) {
    const hw = outerW * 0.5;
    const hh = outerH * 0.5;
    const iw = hw - wallT;
    const ih = hh - wallT;
    const shape = new THREE.Shape();
    shape.moveTo(-hw, -hh);
    shape.lineTo(-hw,  hh);
    shape.lineTo( hw,  hh);
    shape.lineTo( hw, -hh);
    shape.lineTo( iw, -hh);
    shape.lineTo( iw,  ih);
    shape.lineTo(-iw,  ih);
    shape.lineTo(-iw, -hh);
    shape.closePath();
    return shape;
  }

  // 10 · F010 Primitives_Profiles (DESIGN THRESHOLD I · FREE PROFILE CHOICE!):
  // Pink silhouette slices off the F009 shaft, bends parametrically, sweeps 360° via LatheGeometry,
  // THEN unfolds cleanly into the upright open ∩ portal profile for F011!
  _s10_profiles(t) {
    const bendU = easeIO(t / 0.24);
    const sweepU = easeIO((t - 0.18) / 0.52);
    const openArchU = easeIO((t - 0.74) / 0.26);
    const sweepRad = Math.max(0.05, Math.PI * 2 * sweepU * (1 - openArchU));

    const holder = new THREE.Group();
    holder.rotation.y = (0.22 + t * 0.42) * (1 - openArchU);
    this.dynGroup.add(holder);

    // Parametric 2D profile transitioning from F009 straight column -> sculptural F010 lathe profile!
    const prof2D = [];
    const pts = 18;
    for (let i = 0; i < pts; i++) {
      const v = i / (pts - 1);
      const y = lerp(-0.46, 0.46, v);
      const rCyl = (v < 0.12 || v > 0.88) ? 0.23 : 0.165;
      const rVase = 0.18 + 0.095 * Math.sin(v * Math.PI * 2.2 - 0.4) - 0.05 * Math.sin(v * Math.PI * 4.0) + (v < 0.1 ? 0.06 : 0);
      const r = lerp(rCyl, Math.max(0.07, rVase), bendU);
      prof2D.push(new THREE.Vector2(r, y));
    }

    // Lathe revolution fades cleanly as the profile flattens into the upright ∩ portal contour!
    if (openArchU < 0.92) {
      for (let i = 0; i < prof2D.length - 1; i++) {
        const a = new THREE.Vector3(prof2D[i].x + 0.012, prof2D[i].y, 0);
        const b = new THREE.Vector3(prof2D[i + 1].x + 0.012, prof2D[i + 1].y, 0);
        this._seg(holder, a, b, 0.013 * (1 - openArchU), this.mats.pink);
        if (sweepU > 0.04 && sweepU < 0.98 && openArchU < 0.1) {
          const ca = Math.cos(-sweepRad), sa = Math.sin(-sweepRad);
          const a2 = new THREE.Vector3(ca * (prof2D[i].x + 0.012), prof2D[i].y, sa * (prof2D[i].x + 0.012));
          const b2 = new THREE.Vector3(ca * (prof2D[i + 1].x + 0.012), prof2D[i + 1].y, sa * (prof2D[i + 1].x + 0.012));
          this._seg(holder, a2, b2, 0.013, this.mats.crimson);
        }
      }
      this._seg(holder, new THREE.Vector3(0, -0.52, 0), new THREE.Vector3(0, 0.52, 0), 0.006 * (1 - openArchU), this.mats.slate);

      if (sweepU > 0.02 && sweepRad > 0.08) {
        const gLathe = this._trackGeom(new THREE.LatheGeometry(prof2D, 28, Math.PI * 0.5, sweepRad));
        holder.add(new THREE.Mesh(gLathe, this.mats.concreteDS));
      }
    }

    // At t > 0.72, mirror & open the 2D profile into the exact upright ∩ portal contour handed straight to F011!
    if (openArchU > 0.02) {
      const hw = lerp(0.18, 0.48, openArchU);
      const hh = 0.46;
      const iw = hw - 0.14;
      const ih = hh - 0.14;
      const archPts = [
        new THREE.Vector3(-hw, -hh, 0),
        new THREE.Vector3(-hw,  hh, 0),
        new THREE.Vector3( hw,  hh, 0),
        new THREE.Vector3( hw, -hh, 0),
        new THREE.Vector3( iw, -hh, 0),
        new THREE.Vector3( iw,  ih, 0),
        new THREE.Vector3(-iw,  ih, 0),
        new THREE.Vector3(-iw, -hh, 0),
      ];
      for (let i = 0; i < archPts.length; i++) {
        this._seg(this.dynGroup, archPts[i], archPts[(i + 1) % archPts.length], 0.014 * openArchU, this.mats.pink);
      }
    }

    this.liveReadout = openArchU < 0.15
      ? `F010 DESIGN I (FREE CURVE r(y)) · LATHE SWEEP ${Math.round(sweepU * 360)}°`
      : `F010 -> F011 · OPENING PROFILE INTO HOLLOW ∩ ARCH CONTOUR (GENUS 0 -> 1)`;
  }

  // 11 · F011 Primitives_Portals (PORTAL = SWEPT PROFILE · GENUS 0 -> 1 · DESIGN THRESHOLD II: BODY-SCALED VOID!):
  // Zero box swap! Takes F010's exact upright ∩ profile, sweeps it along a Z rail via ExtrudeGeometry,
  // then repeats closed profile rings (portal_rings / portal_sweep) around a human-scale clearance silhouette!
  _s11_portals(t) {
    const extrudeU = easeIO(t / 0.48);
    const ringsU = easeIO((t - 0.48) / 0.46);

    const holder = new THREE.Group();
    holder.rotation.y = lerp(0.0, 0.46, easeIO(t));
    this.dynGroup.add(holder);

    const hw = 0.48, hh = 0.46, wallT = 0.14;
    const iw = hw - wallT, ih = hh - wallT;
    const archPts = [
      new THREE.Vector3(-hw, -hh, 0), new THREE.Vector3(-hw,  hh, 0),
      new THREE.Vector3( hw,  hh, 0), new THREE.Vector3( hw, -hh, 0),
      new THREE.Vector3( iw, -hh, 0), new THREE.Vector3( iw,  ih, 0),
      new THREE.Vector3(-iw,  ih, 0), new THREE.Vector3(-iw, -hh, 0),
    ];

    // 1. Always show the glowing Ada-pink generating ∩ profile at the front face (exact F010 exit!)
    const depth = lerp(0.02, 0.56, extrudeU) * (1 - ringsU * 0.72);
    for (let i = 0; i < archPts.length; i++) {
      const a = archPts[i].clone().add(new THREE.Vector3(0, 0, depth * 0.5 + 0.005));
      const b = archPts[(i + 1) % archPts.length].clone().add(new THREE.Vector3(0, 0, depth * 0.5 + 0.005));
      this._seg(holder, a, b, 0.013, this.mats.pink);
    }

    // 2. Real ExtrudeGeometry sweeping the ∩ profile continuously along Z (making a walkable portal vault!)
    if (extrudeU > 0.02) {
      const shape = this._makePortalArchShape(hw * 2, hh * 2, wallT);
      const gExt = this._trackGeom(new THREE.ExtrudeGeometry(shape, { depth: Math.max(0.02, depth), bevelEnabled: false }));
      gExt.translate(0, 0, -depth * 0.5);
      holder.add(new THREE.Mesh(gExt, this.mats.concrete));
    }

    // 3. Repeated travelling profile rings along the Z passage ("Close a travelling profile into a ring, then repeat to make a passage")
    if (ringsU > 0.04) {
      const shape = this._makePortalArchShape(hw * 2, hh * 2, wallT * 0.75);
      const gRing = this._trackGeom(new THREE.ExtrudeGeometry(shape, { depth: 0.055, bevelEnabled: false }));
      gRing.translate(0, 0, -0.0275);
      for (const idx of [-2, -1, 1, 2]) {
        const rm = new THREE.Mesh(gRing, this.mats.concrete);
        rm.position.z = idx * 0.22 * ringsU;
        holder.add(rm);
      }
      // Pink sweep path rail piercing straight through the Genus-1 hole!
      this._seg(holder, new THREE.Vector3(0, -0.04, -0.58 * ringsU), new THREE.Vector3(0, -0.04, 0.58 * ringsU), 0.009, this.mats.pink);
    }

    // 4. Translucent body-scale clearance witness figure walking through the void (DESIGN II: aperture proportioned to a body!)
    const bodyZ = lerp(-0.36, 0.34, t);
    const bodyG = new THREE.Group();
    bodyG.position.set(0, -0.46, bodyZ);
    holder.add(bodyG);
    // Torso + head proportioned cleanly inside the 0.68 m × 0.78 m scaled portal opening (representing 820 mm × 1.85 m human clearance)
    this._box(bodyG, new THREE.Vector3(0, 0.31, 0), 0.22, 0.42, 0.11, this.mats.ghost);
    this._sphere(bodyG, new THREE.Vector3(0, 0.59, 0), 0.075, this.mats.ghost);
    // Pink horizontal body-clearance gauge across the aperture
    this._seg(holder, new THREE.Vector3(-iw, -0.04, depth * 0.5 + 0.02), new THREE.Vector3(iw, -0.04, depth * 0.5 + 0.02), 0.011, this.mats.crimson);

    this.liveReadout = ringsU < 0.1
      ? `F011 PORTAL = sweep(∩ PROFILE, Z-RAIL) · DEPTH ${depth.toFixed(2)} m · GENUS 0 -> 1`
      : 'F011 DESIGN II · REPEATED PROFILE RINGS + BODY-SCALED APERTURE PASSAGE';
  }

  // 12 · F012 Primitives_Melencolia: Framed portal opens around Durer truncated polyhedron, dark sphere, and 3 rear pyramids!
  _s12_melencolia(t) {
    const melU = easeIO(t / 0.72);
    const holder = new THREE.Group();
    holder.rotation.y = 0.12 + 0.14 * Math.sin(t * Math.PI);
    this.dynGroup.add(holder);

    const pierX = lerp(0.44, 0.58, melU);
    this._box(holder, new THREE.Vector3(-pierX, 0, -0.05), 0.10, 0.94, 0.12, this.mats.concrete);
    this._box(holder, new THREE.Vector3( pierX, 0, -0.05), 0.10, 0.94, 0.12, this.mats.concrete);
    this._box(holder, new THREE.Vector3(0, 0.47, -0.05), pierX * 2 + 0.12, 0.10, 0.14, this.mats.concrete);

    // 3 aligned rear pyramids (melencolia_pyramid_group)
    for (let k = 0; k < 3; k++) {
      this._pyramid(holder, 0.24 * melU, 0.36 * melU, new THREE.Vector3(-0.34 + k * 0.34, -0.44, -0.26), this.mats.concrete);
    }
    // Dark Melencolia sphere (front-left)
    this._sphere(holder, new THREE.Vector3(-0.32, -0.32, 0.16), 0.12 * melU, this.mats.steel);

    // Durer truncated polyhedron / cube study (front-right, tilted for 3D clarity)
    const durer = new THREE.Group();
    durer.position.set(0.22 * melU, -0.22 * melU, 0.16 * melU);
    durer.rotation.set(0.22, -0.52 + t * 0.3, 0.12);
    holder.add(durer);
    const gDurer = this._trackGeom(new THREE.DodecahedronGeometry(0.21 * Math.max(0.05, melU), 0));
    durer.add(new THREE.Mesh(gDurer, this.mats.white));
    durer.add(new THREE.Mesh(gDurer, this.mats.wirePink));

    this.liveReadout = 'F012 MELENCOLIA TABLEAU · PYRAMIDS + DARK SPHERE + DURER POLYHEDRON';
  }

  // ==================== ACT II · STRUCTURE & CHROMA (F013–F047) ====================

  // 13 · F013–F024 Transformation: Live Translate -> Rotate (with 720° Spin-1/2 double-cover ghost!) -> Non-uniform Scale!
  _s13_transformation(t) {
    const holder = new THREE.Group();
    this.dynGroup.add(holder);

    // Reference origin ghost frame
    this._drawCubeFrame(holder, 0.26, 0.005, this.mats.slate, this.mats.slate, 0);

    const body = new THREE.Group();
    holder.add(body);

    let mode = '';
    if (t < 0.33) {
      const u = easeIO(t / 0.33);
      const dx = Math.sin(u * Math.PI) * 0.42;
      const dy = Math.sin(u * Math.PI * 2) * 0.12;
      body.position.set(dx, dy, 0);
      this._seg(holder, new THREE.Vector3(), body.position, 0.012, this.mats.pink);
      mode = `TRANSLATE  dx=${dx.toFixed(2)}  dy=${dy.toFixed(2)}`;
    } else if (t < 0.68) {
      const u = easeIO((t - 0.33) / 0.35);
      const deg = u * 720; // Honours F020 Trans_SymmetrySpin 720 deg spin-1/2!
      body.rotation.set(u * Math.PI * 0.5, THREE.MathUtils.degToRad(deg), 0);
      // Ghost cage at half angle (360° vs 720° double cover!)
      const ghostCage = new THREE.Group();
      ghostCage.rotation.y = THREE.MathUtils.degToRad(deg * 0.5);
      holder.add(ghostCage);
      this._drawCubeFrame(ghostCage, 0.34, 0.007, this.mats.pink, this.mats.pink, 0);
      mode = `ROTATE  ${Math.round(deg)}° / 720°  (F020 DOUBLE-COVER GHOST CAGE)`;
    } else {
      const u = easeIO((t - 0.68) / 0.32);
      const s = Math.sin(u * Math.PI);
      body.scale.set(1 + 0.55 * s, 1 - 0.42 * s, 1 + 0.35 * s);
      mode = `SCALE  (${body.scale.x.toFixed(2)}, ${body.scale.y.toFixed(2)}, ${body.scale.z.toFixed(2)})`;
    }

    this._drawCubeFrame(body, 0.26, 0.013, this.mats.steel, this.mats.white, 1.0);
    this._box(body, new THREE.Vector3(), 0.51, 0.51, 0.51, this.mats.cubeSkin);
    this.liveReadout = `F013–24 MATRIX4  ·  ${mode}`;
  }

  // 14 · F025 Logic: Event & Consequence — sweeping pink trigger plane flips binary state!
  _s14_logic(t) {
    const gateX = lerp(-0.58, 0.58, easeIO(t));
    const triggered = gateX >= 0.0;

    // Sweeping vertical pink event plane
    this._box(this.dynGroup, new THREE.Vector3(gateX, 0, 0), 0.012, 0.86, 0.86, this.mats.pinkFace);
    this._seg(this.dynGroup, new THREE.Vector3(gateX, -0.43, 0.43), new THREE.Vector3(gateX, 0.43, 0.43), 0.012, this.mats.pink);

    const split = triggered ? easeOut((t - 0.5) / 0.45) * 0.24 : 0;
    const mat = triggered ? this.mats.crimson : this.mats.white;
    this._box(this.dynGroup, new THREE.Vector3(-split, 0, 0), 0.24, 0.46, 0.46, mat);
    this._box(this.dynGroup, new THREE.Vector3( split, 0, 0), 0.24, 0.46, 0.46, mat);
    if (triggered) {
      this._ring(this.dynGroup, new THREE.Vector3(0, 0, 0), 0.38 + split * 0.6, 0.010, this.mats.crimson, Math.PI * 0.5, 0, 0);
    }
    this.liveReadout = triggered
      ? 'F025 LOGIC · EVENT FIRED (TRUE) -> CONSEQUENCE: SPLIT + SIGNAL'
      : 'F025 LOGIC · AWAITING THRESHOLD CROSSING (FALSE)';
  }

  // 15 · F026–F030 Array Tutorial: 1D (4) -> 2D (4x4) -> 3D (4x4x4 = 64) with 1 absent address framed in pink!
  _s15_array4x4x4(t) {
    const u1 = easeIO(t / 0.30);
    const u2 = easeIO((t - 0.30) / 0.32);
    const u3 = easeIO((t - 0.62) / 0.34);

    this.instMesh.visible = true;
    this.instMesh.count = 64;
    this.instMesh.rotation.set(0.18 * u3, 0.35 + t * 0.55, 0);

    const step = 0.24;
    let idx = 0;
    const missingIdx = 1 * 16 + 2 * 4 + 2; // (x=2, y=2, z=1) — "an address survives an absence"
    for (let z = 0; z < 4; z++) {
      for (let y = 0; y < 4; y++) {
        for (let x = 0; x < 4; x++) {
          const px = (x - 1.5) * step * u1;
          const pz = (z - 1.5) * step * u2;
          const py = (y - 1.5) * step * u3;
          let sc = 0.145;
          if (idx === missingIdx && u3 > 0.35) sc = 0.0001; // Absent address!
          this._dummy.position.set(px, py, pz);
          this._dummy.rotation.set(0, 0, 0);
          this._dummy.scale.setScalar(sc);
          this._dummy.updateMatrix();
          this.instMesh.setMatrixAt(idx, this._dummy.matrix);
          this._tmpCol.setHex(0xe8e6e0);
          this.instMesh.setColorAt(idx, this._tmpCol);
          idx++;
        }
      }
    }
    this.instMesh.instanceMatrix.needsUpdate = true;
    if (this.instMesh.instanceColor) this.instMesh.instanceColor.needsUpdate = true;

    // Frame the absent address (2, 2, 1) with an Ada-pink wire cube!
    if (u3 > 0.35) {
      const mHolder = new THREE.Group();
      mHolder.rotation.copy(this.instMesh.rotation);
      mHolder.position.set(0, 0, 0);
      this.dynGroup.add(mHolder);
      const slot = new THREE.Group();
      slot.position.set((2 - 1.5) * step, (2 - 1.5) * step * u3, (1 - 1.5) * step);
      mHolder.add(slot);
      this._drawCubeFrame(slot, 0.082, 0.007, this.mats.pink, this.mats.crimson, 0);
    }

    const dimStr = t < 0.30 ? '1D ROW (4)' : (t < 0.62 ? '2D GRID (4×4 = 16)' : '3D LATTICE (4×4×4 = 64 · 1 ADDRESS ABSENT)');
    this.liveReadout = `F026–30 INSTANCED ARRAY · ${dimStr}`;
  }

  // 16 · F031–F039 Colour (LIVE CHROMA GATE BLOOM!):
  // Pre-F031 shader opens 1.0 -> 0.0! All 64 cubes map RGB cube & all 23 gallery columns ignite!
  _s16_colourChromaGate(t) {
    const bloom = easeIO(t / 0.72);
    this.instMesh.visible = true;
    this.instMesh.count = 64;
    this.instMesh.rotation.set(0.22, 0.45 + t * 0.85, 0.08 * Math.sin(t * Math.PI));

    const step = lerp(0.24, 0.27, Math.sin(t * Math.PI));
    let idx = 0;
    for (let z = 0; z < 4; z++) {
      for (let y = 0; y < 4; y++) {
        for (let x = 0; x < 4; x++) {
          this._dummy.position.set((x - 1.5) * step, (y - 1.5) * step, (z - 1.5) * step);
          this._dummy.rotation.set(0, 0, 0);
          this._dummy.scale.setScalar(0.145);
          this._dummy.updateMatrix();
          this.instMesh.setMatrixAt(idx, this._dummy.matrix);
          // True RGB colour-cube mapping across (x, y, z)
          this._tmpCol.setRGB(lerp(0.12, 0.96, x / 3), lerp(0.12, 0.92, y / 3), lerp(0.14, 0.96, z / 3));
          this.instMesh.setColorAt(idx, this._tmpCol);
          idx++;
        }
      }
    }
    this.instMesh.instanceMatrix.needsUpdate = true;
    if (this.instMesh.instanceColor) this.instMesh.instanceColor.needsUpdate = true;

    this.liveReadout = `F031 CHROMA GATE OPENING · FILTER = ${Math.round(this.chromaAmount * 100)}% -> FULL SPECTRUM (23 COLUMNS BLOOM)`;
  }

  // 17 · F040–F047 Tiling & Symmetry: Flattened coloured tiles forming a periodic p4m wallpaper lattice!
  _s17_tilingSymmetry(t) {
    const flatU = easeIO(t / 0.35);
    const spinU = easeIO((t - 0.35) / 0.65);
    this.instMesh.visible = true;
    const gridN = 8;
    this.instMesh.count = gridN * gridN;
    this.instMesh.rotation.set(lerp(0.22, 0.45, flatU), 0.2 + t * 0.45, 0);

    const step = 0.145;
    let idx = 0;
    for (let j = 0; j < gridN; j++) {
      for (let i = 0; i < gridN; i++) {
        const px = (i - (gridN - 1) * 0.5) * step;
        const pz = (j - (gridN - 1) * 0.5) * step;
        // p4m mirror/rotation symmetry index around tile center
        const sym = ((i % 2) ^ (j % 2)) ? 1 : -1;
        const rotY = sym * spinU * Math.PI * 0.5;
        this._dummy.position.set(px, 0, pz);
        this._dummy.rotation.set(0, rotY, 0);
        this._dummy.scale.set(0.125, lerp(0.14, 0.032, flatU), 0.085);
        this._dummy.updateMatrix();
        this.instMesh.setMatrixAt(idx, this._dummy.matrix);
        const hue = ((Math.abs(i - 3.5) + Math.abs(j - 3.5)) * 0.11 + (sym > 0 ? 0.55 : 0.92)) % 1.0;
        this._tmpCol.setHSL(hue, 0.78, 0.54);
        this.instMesh.setColorAt(idx, this._tmpCol);
        idx++;
      }
    }
    this.instMesh.instanceMatrix.needsUpdate = true;
    if (this.instMesh.instanceColor) this.instMesh.instanceColor.needsUpdate = true;
    this.liveReadout = 'F040–47 WALLPAPER GROUP p4m · PERIODIC ROTATION & MIRROR TILING';
  }

  // ==================== ACT III · DYNAMICS & SYSTEMS (F048–F147) ====================

  // 18 · F048–F076 Forces, Form-Finding & Waves: Gravity catenary sag (F059) -> standing harmonic wave superposition (F065)!
  _s18_forcesWaves(t) {
    const catU = easeIO(t / 0.45);
    const waveU = easeIO((t - 0.35) / 0.55);

    this.waveMesh.visible = true;
    this.waveWire.visible = true;
    this.waveMesh.rotation.y = 0.25 + t * 0.35;
    this.waveWire.rotation.copy(this.waveMesh.rotation);

    const pos = this.waveGeom.attributes.position;
    const col = this.waveGeom.attributes.color;
    const phase = t * Math.PI * 4.0;
    const c = new THREE.Color();

    for (let i = 0; i < pos.count; i++) {
      const bx = this.waveBase[i * 3];
      const bz = this.waveBase[i * 3 + 2];
      const r2 = (bx * bx + bz * bz) / (0.58 * 0.58);
      // Catenary dome / hanging membrane (pinned at corners)
      const yCat = -0.34 * (1 - clamp(r2 * 0.65, 0, 1)) * Math.sin(catU * Math.PI * 0.85);
      // Superposed standing wave harmonics
      const yWave = (
        0.16 * Math.sin(bx * 8.5 - phase) * Math.cos(bz * 5.2) +
        0.11 * Math.cos((bx + bz) * 7.2 + phase * 1.3)
      ) * waveU;
      const y = yCat * (1 - waveU * 0.7) + yWave;
      pos.setY(i, y);

      const hNorm = clamp((y + 0.32) / 0.64, 0, 1);
      c.setHSL(lerp(0.62, 0.94, hNorm), 0.78, lerp(0.38, 0.64, hNorm));
      col.setXYZ(i, c.r, c.g, c.b);
    }
    pos.needsUpdate = true;
    col.needsUpdate = true;
    this.waveGeom.computeVertexNormals();

    this.liveReadout = t < 0.45
      ? 'F048–64 FORCES & FORM-FINDING · GRAVITY CATENARY EQUILIBRIUM'
      : 'F065–76 WAVEFUNCTIONS · STANDING HARMONIC SUPERPOSITION sin(kx - wt)';
  }

  // 19 · F077–F116 Randomness, Noise & Cellular Automata: Coherent 3D noise columns -> discrete quantized CA steps!
  _s19_noiseAutomata(t) {
    const caBlend = easeIO((t - 0.50) / 0.38);
    const gridN = 12;
    this.instMesh.visible = true;
    this.instMesh.count = gridN * gridN;
    this.instMesh.rotation.set(0.14, 0.3 + t * 0.45, 0);

    const step = 0.095;
    const gen = Math.floor(t * 10);
    let idx = 0;
    for (let j = 0; j < gridN; j++) {
      for (let i = 0; i < gridN; i++) {
        const px = (i - (gridN - 1) * 0.5) * step;
        const pz = (j - (gridN - 1) * 0.5) * step;
        const nVal = noise3(i * 0.36 + t * 1.4, j * 0.36, t * 1.1) * 0.65 + noise3(i * 0.8, j * 0.8, 2.5) * 0.35;
        // Discrete deterministic CA-style cellular state (XOR + neighbour parity across generations)
        const caState = (((i ^ j ^ gen) + ((i + gen) % 3)) % 4) / 3.0;
        const h = lerp(0.06 + nVal * 0.68, 0.05 + caState * 0.66, caBlend);

        this._dummy.position.set(px, h * 0.5 - 0.34, pz);
        this._dummy.rotation.set(0, 0, 0);
        this._dummy.scale.set(0.078, h, 0.078);
        this._dummy.updateMatrix();
        this.instMesh.setMatrixAt(idx, this._dummy.matrix);

        const hue = lerp(0.55 - nVal * 0.45, caState > 0.6 ? 0.94 : 0.58, caBlend);
        this._tmpCol.setHSL((hue + 1) % 1, 0.78, lerp(0.32, 0.62, clamp(h, 0, 1)));
        this.instMesh.setColorAt(idx, this._tmpCol);
        idx++;
      }
    }
    this.instMesh.instanceMatrix.needsUpdate = true;
    if (this.instMesh.instanceColor) this.instMesh.instanceColor.needsUpdate = true;
    this.liveReadout = caBlend < 0.3
      ? 'F077–102 RANDOMNESS & NOISE · COHERENT 3D VALUE NOISE COLUMNS'
      : `F109–116 CELLULAR AUTOMATA · DISCRETE STATE GENERATION #${gen}`;
  }

  // 20 · F117–F147 Fractals, L-Systems & Soft Bodies: Menger sponge recursion + branching L-system + elastic squash!
  _s20_fractalsLsysSoft(t) {
    const branchU = easeIO((t - 0.32) / 0.48);
    const softPhase = t * Math.PI * 5.0;
    const squash = 1 + 0.12 * Math.sin(softPhase) * easeIO((t - 0.65) / 0.35);

    const holder = new THREE.Group();
    holder.rotation.y = 0.3 + t * 0.7;
    holder.scale.set(1 / Math.sqrt(squash), squash, 1 / Math.sqrt(squash));
    this.dynGroup.add(holder);

    // Level-1 Menger Sponge (20 sub-cubes — 7 center tunnels carved cleanly out of 27!)
    const mScale = lerp(1.0, 0.68, branchU);
    const sub = 0.21 * mScale;
    for (let x = -1; x <= 1; x++) {
      for (let y = -1; y <= 1; y++) {
        for (let z = -1; z <= 1; z++) {
          const zeros = (x === 0 ? 1 : 0) + (y === 0 ? 1 : 0) + (z === 0 ? 1 : 0);
          if (zeros >= 2) continue; // Menger carve rule!
          this._box(holder, new THREE.Vector3(x * sub, y * sub - 0.08 * branchU, z * sub), sub * 0.92, sub * 0.92, sub * 0.92, this.mats.white);
        }
      }
    }

    // Recursive 3-level L-System branching tree sprouting out of the top tunnel (F124)!
    if (branchU > 0.05) {
      const growBranch = (origin, dir, len, depth) => {
        if (depth <= 0 || len < 0.04) return;
        const end = origin.clone().addScaledVector(dir, len);
        this._seg(holder, origin, end, 0.012 * (depth / 3), depth === 1 ? this.mats.pink : this.mats.concrete);
        if (depth === 1) this._sphere(holder, end, 0.024, this.mats.pink);
        const spread = 0.56 * branchU;
        for (let k = 0; k < 3; k++) {
          const az = (k / 3) * Math.PI * 2 + depth * 0.7;
          const axis = new THREE.Vector3(Math.cos(az), 0, Math.sin(az)).cross(dir).normalize();
          const nd = dir.clone().applyAxisAngle(axis, spread).normalize();
          growBranch(end, nd, len * 0.66, depth - 1);
        }
      };
      growBranch(new THREE.Vector3(0, 0.14, 0), new THREE.Vector3(0, 1, 0), 0.26 * branchU, 3);
    }

    this.liveReadout = t < 0.38
      ? 'F117 FRACTALS · LEVEL-1 MENGER SPONGE (20/27 SUB-CUBES)'
      : (t < 0.72 ? 'F124 L-SYSTEMS · RECURSIVE 3-WAY BRANCH GRAMMAR' : 'F139–147 SOFT BODIES · VOLUME-PRESERVING ELASTIC DEFORMATION');
  }

  // ==================== ACT IV · FIELDS, NETWORKS & 6D SHTUKA (F148–F210) ====================

  // 21 · F148–F178 Isosurfaces (REAL MarchingCubes enters HERE!), Booleans & Graphs!
  _s21_isosurfacesMarchingCubes(t) {
    this.mc.visible = true;
    this.mc.reset();

    const boolU = easeIO((t - 0.36) / 0.34);
    const graphU = easeIO((t - 0.62) / 0.36);

    // 4 orbiting positive metaballs fusing smoothly via real Marching Cubes scalar field f(x,y,z)=0!
    const ang = t * Math.PI * 2.2;
    const balls = [
      [0.5 + 0.14 * Math.cos(ang), 0.5 + 0.10 * Math.sin(ang * 1.3), 0.5 + 0.12 * Math.sin(ang), 0.58],
      [0.5 - 0.14 * Math.cos(ang), 0.5 - 0.08 * Math.sin(ang),       0.5 - 0.12 * Math.cos(ang), 0.58],
      [0.5 + 0.10 * Math.sin(ang * 1.5), 0.5 + 0.14 * Math.cos(ang), 0.5 - 0.09 * Math.sin(ang), 0.52],
      [0.5, 0.5, 0.5, 0.68],
    ];
    for (const [bx, by, bz, str] of balls) {
      this.mc.addBall(bx, by, bz, str, 12);
    }
    // Negative boolean subtraction metaball carving a live cavity at F161!
    if (boolU > 0.05) {
      this.mc.addBall(0.5 + 0.08 * Math.cos(ang), 0.5, 0.62, -0.44 * boolU, 12);
    }
    this.mc.isolation = 68;
    this.mc.update();
    this.mc.material.transparent = graphU > 0.05;
    this.mc.material.opacity = lerp(1.0, 0.34, graphU);

    // Expose inner dual graph / swarm network at F164-F178!
    if (graphU > 0.05) {
      const nodes = [];
      for (let k = 0; k < 10; k++) {
        const a = (k / 10) * Math.PI * 2 + t * 1.4;
        const r = 0.24 + 0.12 * Math.sin(k * 2.1 + t * 3);
        nodes.push(new THREE.Vector3(Math.cos(a) * r, 0.24 * Math.cos(k * 1.7 + t * 2), Math.sin(a) * r));
      }
      for (let i = 0; i < nodes.length; i++) {
        this._sphere(this.dynGroup, nodes[i], 0.028 * graphU, this.mats.pink);
        for (let j = i + 1; j < nodes.length; j++) {
          if (nodes[i].distanceTo(nodes[j]) < 0.36) {
            this._seg(this.dynGroup, nodes[i], nodes[j], 0.006 * graphU, this.mats.white);
          }
        }
      }
    }
    this.liveReadout = t < 0.40
      ? 'F148 MARCHING CUBES ENTERS HERE · SCALAR ISOSURFACE f(x,y,z) = 0'
      : (t < 0.68 ? 'F161 BOOLEAN SURFACES · NEGATIVE FIELD SUBTRACTION' : 'F164–178 SWARM & GRAPH THEORY · DUAL NETWORK TOPOLOGY');
  }

  // 22 · F187–F210 Non-Euclidean & 6D Shtuka Refold:
  // Hyperbolic saddle (F188) folds along (w, v, twist) into a 6D Shtuka slice with one continuous Ada-pink mark ribbon!
  _s22_nonEuclidShtuka6D(t) {
    const foldU = easeIO((t - 0.25) / 0.75);
    const wPhase = t * Math.PI * 2.0;

    this.shtukaMesh.visible = true;
    this.shtukaWire.visible = true;
    this.shtukaMesh.rotation.y = 0.2 + t * 0.9;
    this.shtukaWire.rotation.copy(this.shtukaMesh.rotation);

    const pos = this.shtukaGeom.attributes.position;
    const col = this.shtukaGeom.attributes.color;
    const nu = this.shtukaU + 1;
    const nv = this.shtukaV + 1;
    const c = new THREE.Color();

    const ribbonPts = [];

    for (let j = 0; j < nv; j++) {
      const v = j / (nv - 1) - 0.5; // [-0.5 .. +0.5]
      for (let i = 0; i < nu; i++) {
        const u = i / (nu - 1); // [0 .. 1]
        const idx = j * nu + i;

        // 1. Hyperbolic saddle patch (F188 Non-Euclidean negative curvature z = x^2 - y^2)
        const sx = (u - 0.5) * 1.05;
        const sz = v * 0.95;
        const sy = (sx * sx - sz * sz) * 1.15;

        // 2. 6D Shtuka twisted folded manifold projection (u -> angle, v -> width, w/twist -> Möbius-toroidal fold!)
        const theta = u * Math.PI * 2.0;
        const twist = theta * 1.5 + wPhase;
        const R = 0.36 + 0.08 * Math.cos(theta * 2.0 + wPhase);
        const wOff = v * 0.42;
        const fx = (R + wOff * Math.cos(twist)) * Math.cos(theta);
        const fz = (R + wOff * Math.cos(twist)) * Math.sin(theta);
        const fy = wOff * Math.sin(twist) + 0.14 * Math.sin(theta * 2.0 - wPhase);

        const px = lerp(sx, fx, foldU);
        const py = lerp(sy, fy, foldU);
        const pz = lerp(sz, fz, foldU);
        pos.setXYZ(idx, px, py, pz);

        // Colour encoding higher-dimensional w/v slice phase
        const hue = (0.58 + 0.38 * u + 0.12 * Math.sin(twist)) % 1.0;
        c.setHSL(hue, 0.72, lerp(0.36, 0.62, 0.5 + 0.5 * Math.sin(twist)));
        col.setXYZ(idx, c.r, c.g, c.b);

        if (j === Math.floor(nv / 2)) {
          ribbonPts.push(new THREE.Vector3(px, py, pz));
        }
      }
    }
    pos.needsUpdate = true;
    col.needsUpdate = true;
    this.shtukaGeom.computeVertexNormals();

    // Continuous Ada-pink mark ribbon surviving across the hyperbolic & 6D Shtuka fold!
    const rHolder = new THREE.Group();
    rHolder.rotation.copy(this.shtukaMesh.rotation);
    this.dynGroup.add(rHolder);
    for (let k = 0; k < ribbonPts.length - 1; k++) {
      this._seg(rHolder, ribbonPts[k], ribbonPts[k + 1], 0.014, this.mats.pink);
    }

    this.liveReadout = foldU < 0.25
      ? 'F188 NON-EUCLIDEAN · HYPERBOLIC SADDLE (NEGATIVE GAUSSIAN CURVATURE K < 0)'
      : `F203–210 6D SHTUKA SLICE · w=${(wPhase % (Math.PI * 2)).toFixed(2)} rad · PINK MARK SURVIVES REFOLD`;
  }

  resize() {
    const parent = this.canvas.parentElement;
    if (!parent) return;
    const w = Math.max(320, parent.clientWidth);
    const h = Math.max(240, parent.clientHeight);
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
    this.renderer.setSize(w, h, false);
    this.composer.setSize(w, h);
  }

  renderFrame(dt) {
    if (this.autoOrbit) {
      this.orbitAngle += dt * 0.14;
      const dist = this.camera.position.distanceTo(this.controls.target);
      const y = this.camera.position.y;
      const horiz = Math.max(0.6, Math.sqrt(Math.max(0.01, dist * dist - (y - this.controls.target.y) ** 2)));
      this.camera.position.x = this.controls.target.x + Math.sin(this.orbitAngle) * horiz;
      this.camera.position.z = this.controls.target.z + Math.cos(this.orbitAngle) * horiz;
    }
    this.controls.update();
    this.composer.render();
  }
}
