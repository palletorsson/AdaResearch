// Floor 04 / Point Trace — AAA WebXR + Desktop Engine (Three.js 0.183 · Quest 3 Ready)
// Domain Vocabulary applied:
//   - Performant: AgXToneMapping, Quest FFR foveation(0.55), procedural PMREM IBL, 1 shadow light (<=4 active lights)
//   - Look Good: Chiaroscuro warm key + cool bounce fill + atmospheric sky dome + specular reflections + 3D tubes
//   - Feel Good: Silky continuous VR walk (head-oriented matrixWorld), smooth head-pivot continuous yaw turn,
//                A/X 0.90 m jump, grip parabolic teleport, traction/drag inertia, chamfered collision, haptics & Web Audio

import * as THREE from 'three';
import { VRButton } from 'three/addons/webxr/VRButton.js';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import {
  FLOOR,
  ROLE_META,
  STATIONS,
  DESCENT_BAY,
  worldToCell,
  buildFloorGridContract,
  resolveFloorCollision,
  createArchitecturalPMREM,
  createAtmosphericSkyDome,
  createMonochromePalette,
} from './floor4_grid_contract.js?v=5';
import {
  buildArchitecturalShell,
  buildFloor4Stations,
} from './floor4_stations.js?v=5';

// ---------- Synthesized Tactile Web Audio ----------

class TactileAudio {
  constructor() {
    this.ctx = null;
  }
  _ensure() {
    if (!this.ctx && (window.AudioContext || window.webkitAudioContext)) {
      this.ctx = new (window.AudioContext || window.webkitAudioContext)();
    }
    if (this.ctx && this.ctx.state === 'suspended') this.ctx.resume().catch(() => {});
    return this.ctx;
  }
  play(kind) {
    const ctx = this._ensure();
    if (!ctx) return;
    const now = ctx.currentTime;
    const osc = ctx.createOscillator();
    const gain = ctx.createGain();
    osc.connect(gain);
    gain.connect(ctx.destination);

    if (kind === 'click') {
      osc.type = 'triangle';
      osc.frequency.setValueAtTime(520, now);
      osc.frequency.exponentialRampToValueAtTime(220, now + 0.055);
      gain.gain.setValueAtTime(0.08, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.06);
      osc.start(now); osc.stop(now + 0.065);
    } else if (kind === 'tick') {
      osc.type = 'sine';
      osc.frequency.setValueAtTime(860, now);
      gain.gain.setValueAtTime(0.03, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.024);
      osc.start(now); osc.stop(now + 0.028);
    } else if (kind === 'bead') {
      osc.type = 'sine';
      osc.frequency.setValueAtTime(340, now);
      osc.frequency.exponentialRampToValueAtTime(620, now + 0.08);
      gain.gain.setValueAtTime(0.07, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.09);
      osc.start(now); osc.stop(now + 0.10);
    } else if (kind === 'bubble') {
      osc.type = 'sine';
      osc.frequency.setValueAtTime(280, now);
      osc.frequency.exponentialRampToValueAtTime(160, now + 0.11);
      gain.gain.setValueAtTime(0.08, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.12);
      osc.start(now); osc.stop(now + 0.13);
    } else if (kind === 'roll') {
      osc.type = 'sawtooth';
      osc.frequency.setValueAtTime(135, now);
      osc.frequency.exponentialRampToValueAtTime(88, now + 0.16);
      gain.gain.setValueAtTime(0.05, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.18);
      osc.start(now); osc.stop(now + 0.19);
    } else if (kind === 'glass') {
      osc.type = 'sine';
      osc.frequency.setValueAtTime(1180, now);
      gain.gain.setValueAtTime(0.025, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.03);
      osc.start(now); osc.stop(now + 0.035);
    } else if (kind === 'land') {
      osc.type = 'sine';
      osc.frequency.setValueAtTime(115, now);
      osc.frequency.exponentialRampToValueAtTime(48, now + 0.09);
      gain.gain.setValueAtTime(0.08, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.10);
      osc.start(now); osc.stop(now + 0.11);
    } else if (kind === 'clear') {
      osc.type = 'triangle';
      osc.frequency.setValueAtTime(320, now);
      osc.frequency.exponentialRampToValueAtTime(140, now + 0.14);
      gain.gain.setValueAtTime(0.07, now);
      gain.gain.exponentialRampToValueAtTime(0.001, now + 0.15);
      osc.start(now); osc.stop(now + 0.16);
    }
  }
}

// ---------- Renderer, PMREM IBL & Chiaroscuro Scene Bootstrap ----------

const mountEl = document.getElementById('canvas-host');
const hudCellEl = document.getElementById('hud-cell');
const hudRoleEl = document.getElementById('hud-role');
const hudToolEl = document.getElementById('hud-tool');
const hudPerfEl = document.getElementById('hud-perf');
const noticeEl = document.getElementById('hud-notice');

const audio = new TactileAudio();

const renderer = new THREE.WebGLRenderer({
  antialias: true,
  powerPreference: 'high-performance',
});
renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
renderer.setSize(window.innerWidth, window.innerHeight);
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.AgXToneMapping;
renderer.toneMappingExposure = 1.06;
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.shadowMap.autoUpdate = false;
renderer.shadowMap.needsUpdate = true; // Bake static shadows once; re-update on demand when balls/traces move!
renderer.xr.enabled = true;
if (typeof renderer.xr.setFoveation === 'function') {
  renderer.xr.setFoveation(0.85); // Strong Quest 3 Fixed Foveated Rendering for locked 72/90 Hz!
}
mountEl.appendChild(renderer.domElement);

const vrBtn = VRButton.createButton(renderer);
vrBtn.id = 'vr-enter-btn';
document.getElementById('vr-slot').appendChild(vrBtn);

const scene = new THREE.Scene();
scene.background = new THREE.Color(0xbec2c8);
scene.fog = new THREE.Fog(0xc1c4c8, 24, 82);

// Procedural Architectural PMREM IBL (gleaming skylight reflections on obsidian, steel, aluminum & glass!)
scene.environment = createArchitecturalPMREM(renderer);
scene.environmentIntensity = 0.92;

// Atmospheric Horizon Sky Dome with Drifting Stratus Clouds & Mie Solar Scattering (Shakkei!)
const skyDome = createAtmosphericSkyDome();
scene.add(skyDome);

// AAA Chiaroscuro Lighting Rig (strictly within Quest 3 MAX_LIGHTS=4, MAX_SHADOWS=1!)
const hemi = new THREE.HemisphereLight(0xeef2f7, 0x3f3e3b, 0.38);
scene.add(hemi);

const warmSun = new THREE.DirectionalLight(0xffe3c8, 2.25);
warmSun.position.set(-18, 21, 16);
warmSun.castShadow = true;
warmSun.shadow.mapSize.set(1024, 1024);
warmSun.shadow.camera.near = 2;
warmSun.shadow.camera.far = 68;
warmSun.shadow.camera.left = -24;
warmSun.shadow.camera.right = 24;
warmSun.shadow.camera.top = 15;
warmSun.shadow.camera.bottom = -15;
warmSun.shadow.bias = -0.0005;
scene.add(warmSun);

const coolFill = new THREE.DirectionalLight(0xb2c9e6, 0.52);
coolFill.position.set(16, 11, -14);
coolFill.castShadow = false;
scene.add(coolFill);

// 2 subtle shadowless gallery accent lights (staying within MAX_LIGHTS <= 4!)
const galleryLightA = new THREE.PointLight(0xfff0dc, 2.6, 12.0, 1.8);
galleryLightA.position.set(-1.0, 3.6, -4.4); // Grazing Bay 01 Glass Wall
scene.add(galleryLightA);

const galleryLightB = new THREE.PointLight(0xeaf2ff, 2.2, 11.0, 1.8);
galleryLightB.position.set(16.2, 3.4, 3.6); // Specular rim on Bay 06 Obsidian Bubble Chain
scene.add(galleryLightB);

// ---------- Build Floor 04 Contract, AAA Shell, and 6 Stations ----------

const contract = buildFloorGridContract();
const palette = createMonochromePalette(renderer.capabilities.getMaxAnisotropy());
const shell = buildArchitecturalShell(scene, contract, palette);

const playerRig = new THREE.Group();
playerRig.name = 'PlayerRig';
playerRig.position.set(FLOOR.spawn.x, 0, FLOOR.spawn.z);
playerRig.rotation.y = FLOOR.spawn.yaw;
scene.add(playerRig);

const fpCamera = new THREE.PerspectiveCamera(68, window.innerWidth / window.innerHeight, 0.05, 160);
fpCamera.position.set(0, 1.65, 0);
playerRig.add(fpCamera);

// Clip-Space NDC Peripheral FOV Comfort Vignette (stereo-perfect in BOTH Quest 3 eyes, 0 lag, 0 overdraw when still!)
const vignetteMat = new THREE.ShaderMaterial({
  transparent: true,
  depthTest: false,
  depthWrite: false,
  uniforms: {
    uStrength: { value: 0.0 },
  },
  vertexShader: /* glsl */ `
    varying vec2 vNdc;
    void main() {
      vNdc = position.xy;
      gl_Position = vec4(position.xy, 0.0, 1.0);
    }
  `,
  fragmentShader: /* glsl */ `
    uniform float uStrength;
    varying vec2 vNdc;
    void main() {
      float r = length(vNdc);
      // Smooth feathered tunnel shielding peripheral optical flow (vection) during smooth walk & turn
      float innerR = mix(1.05, 0.42, uStrength);
      float outerR = mix(1.42, 0.96, uStrength);
      float a = smoothstep(innerR, outerR, r) * (0.94 * uStrength);
      gl_FragColor = vec4(0.02, 0.024, 0.03, a);
    }
  `,
});
const vignetteMesh = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), vignetteMat);
vignetteMesh.renderOrder = 9999;
vignetteMesh.frustumCulled = false;
vignetteMesh.visible = false;
scene.add(vignetteMesh);

let comfortTurnMode = 'smooth'; // 'smooth' (continuous + FOV vignette default) | 'snap'
let comfortVignetteOn = true;
let vignetteCurrent = 0.0;
let snapTurnArmed = true;

const planCamera = new THREE.PerspectiveCamera(48, window.innerWidth / window.innerHeight, 0.2, 190);
planCamera.position.set(0, 26, 22);
const orbitControls = new OrbitControls(planCamera, renderer.domElement);
orbitControls.target.set(0, 0.5, 0);
orbitControls.enableDamping = true;
orbitControls.dampingFactor = 0.08;
orbitControls.enabled = false;
let cameraMode = 'walk';

let noticeTimer = 0;
function showNotice(msg) {
  if (!noticeEl) return;
  noticeEl.textContent = msg;
  noticeEl.classList.add('show');
  noticeTimer = 2.6;
}

function syncHudCellNow() {
  const { gx, gz } = worldToCell(playerRig.position.x, playerRig.position.z);
  const role = contract.roleAtCell(gx, gz);
  if (hudCellEl) hudCellEl.textContent = `CELL (${gx}, ${gz})`;
  if (hudRoleEl) hudRoleEl.textContent = ROLE_META[role]?.label || 'VOID';
}

function triggerHaptic(hand, intensity = 0.45, durationMs = 26) {
  const session = renderer.xr.getSession();
  if (!session) return;
  for (const src of session.inputSources) {
    if (hand && src.handedness !== hand) continue;
    const gp = src.gamepad;
    if (gp && gp.hapticActuators && gp.hapticActuators[0]) {
      gp.hapticActuators[0].pulse(intensity, durationMs).catch?.(() => {});
    }
  }
}

// Smooth velocity & jump physics state (matches player_rules.gd SPEED 3.0 / JUMP 4.2 -> 0.90 m apex!)
const moveVel = new THREE.Vector3();
let verticalVel = 0;
let grounded = true;
let jumpLatch = false;
let desktopPitch = 0;

function teleportTo(x, z, yaw = null) {
  playerRig.position.set(x, 0, z);
  moveVel.set(0, 0, 0);
  verticalVel = 0;
  grounded = true;
  resolveFloorCollision(playerRig.position);
  if (yaw !== null) {
    playerRig.rotation.y = yaw;
    desktopPitch = 0;
    fpCamera.rotation.x = 0;
  }
  syncHudCellNow();
}

const stations = buildFloor4Stations(scene, contract, palette, shell, {
  onToolChanged(toolId) {
    updateWandNibs(toolId);
    updateHudTool(toolId);
  },
  onComfortChanged(turnMode, vignetteOn) {
    comfortTurnMode = turnMode;
    comfortVignetteOn = vignetteOn;
  },
  onFeedback(kind, hand) {
    audio.play(kind);
    const pulse = kind === 'tick' ? [0.18, 12] : kind === 'bubble' ? [0.38, 30] : [0.5, 25];
    triggerHaptic(hand, pulse[0], pulse[1]);
    if (kind === 'bead' || kind === 'bubble' || kind === 'clear' || kind === 'roll') {
      renderer.shadowMap.needsUpdate = true;
    }
  },
  onNotice(msg) {
    showNotice(msg);
  },
  onTeleport(x, z, yaw) {
    teleportTo(x, z, yaw);
  },
});

// ---------- Procedural Brutalist VR Controller Wands (Offline, Reflective Steel + Live Tool Nib) ----------

const controllers = [];
const raycaster = new THREE.Raycaster();
const tmpMat4 = new THREE.Matrix4();
const tmpVec3 = new THREE.Vector3();

const teleArcPoints = 24;
const teleArcPos = new Float32Array(teleArcPoints * 3);
const teleArcGeo = new THREE.BufferGeometry();
teleArcGeo.setAttribute('position', new THREE.BufferAttribute(teleArcPos, 3));
const teleArcLine = new THREE.Line(
  teleArcGeo,
  new THREE.LineBasicMaterial({ color: 0xf7f3e8, transparent: true, opacity: 0.9 })
);
teleArcLine.visible = false;
scene.add(teleArcLine);

const teleRing = new THREE.Mesh(
  new THREE.RingGeometry(0.24, 0.34, 28),
  new THREE.MeshBasicMaterial({ color: 0xf7f3e8, side: THREE.DoubleSide })
);
teleRing.rotation.x = -Math.PI * 0.5;
teleRing.position.y = 0.025;
teleRing.visible = false;
scene.add(teleRing);

let teleportTarget = null;
let teleportingController = null;

function createControllerWand(index) {
  const ctrl = renderer.xr.getController(index);
  playerRig.add(ctrl);

  const grip = new THREE.Mesh(new THREE.CylinderGeometry(0.015, 0.020, 0.145, 16), palette.steel);
  grip.rotation.x = Math.PI * 0.5;
  grip.position.z = 0.05;
  ctrl.add(grip);

  const collar = new THREE.Mesh(new THREE.CylinderGeometry(0.0185, 0.0185, 0.020, 16), palette.aluminum);
  collar.rotation.x = Math.PI * 0.5;
  collar.position.z = -0.026;
  ctrl.add(collar);

  const stem = new THREE.Mesh(new THREE.CylinderGeometry(0.005, 0.009, 0.055, 12), palette.aluminum);
  stem.rotation.x = Math.PI * 0.5;
  stem.position.z = -0.060;
  ctrl.add(stem);

  const nib = new THREE.Mesh(new THREE.SphereGeometry(0.022, 18, 14), palette.obsidian);
  nib.position.set(0, 0, -0.092);
  ctrl.add(nib);

  const rayGeo = new THREE.BufferGeometry().setFromPoints([
    new THREE.Vector3(0, 0, -0.095),
    new THREE.Vector3(0, 0, -4.5),
  ]);
  const rayMat = new THREE.LineBasicMaterial({ color: 0x16181e, transparent: true, opacity: 0.42 });
  const ray = new THREE.Line(rayGeo, rayMat);
  ctrl.add(ray);

  const entry = {
    index,
    ctrl,
    nib,
    ray,
    hand: index === 0 ? 'left' : 'right',
    selecting: false,
    drawingGlass: false,
    drawingAir: false,
    squeezing: false,
  };

  ctrl.addEventListener('connected', (e) => {
    entry.hand = e.data.handedness || entry.hand;
  });

  ctrl.addEventListener('selectstart', () => {
    entry.selecting = true;
    const hit = raycastController(ctrl);
    if (hit.button) {
      hit.button.userData.interactable.onPress({ hand: entry.hand });
      return;
    }
    if (hit.glass) {
      entry.drawingGlass = true;
      hit.glass.object.userData.drawSurface.onStrokeStart(hit.glass.uv, { hand: entry.hand });
      return;
    }
    const tipWorld = new THREE.Vector3();
    nib.getWorldPosition(tipWorld);
    entry.drawingAir = true;
    stations.beginAirStroke(tipWorld, { hand: entry.hand });
  });

  ctrl.addEventListener('selectend', () => {
    entry.selecting = false;
    if (entry.drawingGlass) {
      entry.drawingGlass = false;
      stations.drawSurfaces[0]?.userData.drawSurface.onStrokeEnd();
    }
    if (entry.drawingAir) {
      entry.drawingAir = false;
      stations.endAirStroke({ hand: entry.hand });
    }
  });

  ctrl.addEventListener('squeezestart', () => {
    entry.squeezing = true;
    teleportingController = entry;
  });

  ctrl.addEventListener('squeezeend', () => {
    entry.squeezing = false;
    if (teleportingController === entry) {
      if (teleportTarget) {
        teleportTo(teleportTarget.x, teleportTarget.z);
        audio.play('click');
        triggerHaptic(entry.hand, 0.35, 22);
      }
      teleportingController = null;
      teleportTarget = null;
      teleArcLine.visible = false;
      teleRing.visible = false;
    }
  });

  controllers.push(entry);
}

createControllerWand(0);
createControllerWand(1);

function updateWandNibs(toolId) {
  const scaleMap = {
    glass_ink: 0.55,
    glass_erase: 1.0,
    bead_10: 0.65,
    bead_40: 1.05,
    bead_80: 1.55,
    bubble: 1.35,
  };
  const s = scaleMap[toolId] || 1.0;
  for (const c of controllers) {
    c.nib.scale.setScalar(s);
    c.nib.material = toolId === 'glass_erase' || toolId === 'bead_10' ? palette.chalkWhite : palette.obsidian;
  }
}
updateWandNibs(stations.state.activeTool);

function raycastController(ctrl) {
  tmpMat4.identity().extractRotation(ctrl.matrixWorld);
  raycaster.ray.origin.setFromMatrixPosition(ctrl.matrixWorld);
  raycaster.ray.direction.set(0, 0, -1).applyMatrix4(tmpMat4);
  raycaster.far = 8.0;

  const btnHits = raycaster.intersectObjects(stations.interactables, false);
  const glassHits = raycaster.intersectObjects(stations.drawSurfaces, false);
  const b0 = btnHits[0] || null;
  const g0 = glassHits[0] || null;

  if (b0 && (!g0 || b0.distance <= g0.distance)) return { button: b0.object, distance: b0.distance };
  if (g0) return { glass: g0, distance: g0.distance };
  return {};
}

function updateVRTeleportArc(entry) {
  if (!entry) return;
  tmpMat4.identity().extractRotation(entry.ctrl.matrixWorld);
  const p0 = new THREE.Vector3().setFromMatrixPosition(entry.ctrl.matrixWorld);
  const v0 = new THREE.Vector3(0, 0, -1).applyMatrix4(tmpMat4).multiplyScalar(7.8);
  const g = -9.8;
  let landed = null;

  for (let i = 0; i < teleArcPoints; i++) {
    const t = (i / (teleArcPoints - 1)) * 1.45;
    const x = p0.x + v0.x * t;
    const y = p0.y + v0.y * t + 0.5 * g * t * t;
    const z = p0.z + v0.z * t;
    teleArcPos[i * 3 + 0] = x;
    teleArcPos[i * 3 + 1] = Math.max(0.02, y);
    teleArcPos[i * 3 + 2] = z;
    if (!landed && i > 0 && y <= 0.02) {
      landed = new THREE.Vector3(x, 0.02, z);
    }
  }
  teleArcGeo.attributes.position.needsUpdate = true;

  if (landed && contract.isWalkableWorld(landed.x, landed.z, 0.42)) {
    teleportTarget = landed;
    teleArcLine.visible = true;
    teleRing.visible = true;
    teleRing.position.set(landed.x, 0.025, landed.z);
  } else {
    teleportTarget = null;
    teleArcLine.visible = true;
    teleRing.visible = false;
  }
}

// ---------- Zero-GC Comfort VR Locomotion (Instant Crisp Walk + Default 30deg Snap Turn + FOV Vignette) ----------

const _upY = new THREE.Vector3(0, 1, 0);
const _fwd = new THREE.Vector3();
const _right = new THREE.Vector3();
const _wish = new THREE.Vector3();
const _headBefore = new THREE.Vector3();
const _headAfter = new THREE.Vector3();
const _stickOut = { x: 0, y: 0 };

function readThumbstick(gp) {
  _stickOut.x = 0;
  _stickOut.y = 0;
  if (!gp || !gp.axes) return _stickOut;
  let ax = gp.axes.length >= 4 ? (gp.axes[2] || 0) : (gp.axes[0] || 0);
  let ay = gp.axes.length >= 4 ? (gp.axes[3] || 0) : (gp.axes[1] || 0);
  if (Math.hypot(ax, ay) < 0.01 && gp.axes.length >= 2) {
    ax = gp.axes[0] || 0;
    ay = gp.axes[1] || 0;
  }
  _stickOut.x = ax;
  _stickOut.y = ay;
  return _stickOut;
}

function rotateRigAroundHead(deltaYaw) {
  const xrCam = renderer.xr.getCamera();
  _headBefore.setFromMatrixPosition(xrCam.matrixWorld);
  playerRig.rotation.y += deltaYaw;
  playerRig.updateMatrixWorld(true);
  _headAfter.setFromMatrixPosition(xrCam.matrixWorld);
  playerRig.position.x += (_headBefore.x - _headAfter.x);
  playerRig.position.z += (_headBefore.z - _headAfter.z);
}

function updateVRLocomotion(dt) {
  const session = renderer.xr.getSession();
  if (!session) return;

  const xrCam = renderer.xr.getCamera();
  const m = xrCam.matrixWorld.elements;
  _fwd.set(-m[8], 0, -m[10]);
  if (_fwd.lengthSq() > 1e-5) _fwd.normalize();
  else _fwd.set(0, 0, -1).applyAxisAngle(_upY, playerRig.rotation.y);
  _right.set(-_fwd.z, 0, _fwd.x);

  let moveX = 0;
  let moveZ = 0;
  let sprint = false;
  let turnInput = 0;
  let jumpPressed = false;

  for (const src of session.inputSources) {
    const gp = src.gamepad;
    if (!gp) continue;
    const stick = readThumbstick(gp);

    if (src.handedness === 'left') {
      const mag = Math.hypot(stick.x, stick.y);
      if (mag > 0.16) {
        const norm = Math.min(1.0, (mag - 0.16) / 0.84);
        moveX += (stick.x / mag) * norm;
        moveZ += (-stick.y / mag) * norm;
      }
      if (gp.buttons[3]?.pressed) sprint = true;
      if (gp.buttons[4]?.pressed) jumpPressed = true;
    } else if (src.handedness === 'right') {
      if (comfortTurnMode === 'snap') {
        if (Math.abs(stick.x) > 0.58 && snapTurnArmed) {
          rotateRigAroundHead(-Math.sign(stick.x) * (Math.PI / 6)); // Crisp 30deg comfort snap turn
          snapTurnArmed = false;
          triggerHaptic('right', 0.16, 12);
        } else if (Math.abs(stick.x) < 0.22) {
          snapTurnArmed = true;
        }
      } else {
        if (Math.abs(stick.x) > 0.16) {
          const s = Math.sign(stick.x);
          const mag = Math.min(1.0, (Math.abs(stick.x) - 0.16) / 0.84);
          turnInput = s * mag * (0.4 + 0.6 * mag);
        }
      }
      if (gp.buttons[4]?.pressed) jumpPressed = true;
    }
  }

  if (comfortTurnMode === 'smooth' && Math.abs(turnInput) > 0.001) {
    rotateRigAroundHead(-turnInput * 1.55 * dt);
  }

  // Zero-inertia constant-velocity walk (avoids prolonged acceleration conflict in the inner ear!)
  const maxSpeed = sprint ? 4.2 : 2.6;
  _wish.set(0, 0, 0).addScaledVector(_right, moveX).addScaledVector(_fwd, moveZ);
  const moveRatio = Math.min(1.0, _wish.length());
  if (moveRatio > 0.001) {
    _wish.multiplyScalar(maxSpeed / Math.max(1.0, _wish.length()));
    playerRig.position.x += _wish.x * dt;
    playerRig.position.z += _wish.z * dt;
    resolveFloorCollision(playerRig.position);
  }

  // Smooth peripheral FOV comfort vignette — engages quickly on smooth turn & walk, melts smoothly on stop!
  const turnVig = Math.min(1.0, Math.abs(turnInput) * 1.2);
  const walkVig = moveRatio * (sprint ? 0.95 : 0.72);
  const targetVig = comfortVignetteOn ? Math.max(walkVig, turnVig) : 0.0;
  const rate = targetVig > vignetteCurrent ? 18.0 : 6.0;
  vignetteCurrent += (targetVig - vignetteCurrent) * Math.min(1.0, rate * dt);
  if (vignetteCurrent < 0.005) {
    vignetteCurrent = 0.0;
    vignetteMesh.visible = false;
  } else {
    vignetteMesh.visible = true;
    vignetteMat.uniforms.uStrength.value = vignetteCurrent;
  }

  // Optional 0.90 m jump (A / X)
  if (jumpPressed && !jumpLatch && grounded) {
    verticalVel = 4.2;
    grounded = false;
    jumpLatch = true;
    audio.play('click');
  } else if (!jumpPressed) {
    jumpLatch = false;
  }

  if (!grounded) {
    verticalVel -= 9.81 * dt;
    playerRig.position.y += verticalVel * dt;
    if (playerRig.position.y <= 0) {
      playerRig.position.y = 0;
      verticalVel = 0;
      grounded = true;
      audio.play('land');
      triggerHaptic('left', 0.22, 18);
      triggerHaptic('right', 0.22, 18);
    }
  }
}

// ---------- Desktop First-Person Controls + Direct Mouse Drawing/Interaction ----------

const keys = new Set();
let pointerLocked = false;
let mouseDrawingGlass = false;
let mouseDrawingAir = false;
const mouseNdc = new THREE.Vector2(0, 0);

renderer.domElement.addEventListener('pointerdown', (e) => {
  if (e.button !== 0 || renderer.xr.isPresenting || cameraMode === 'plan') return;
  const hit = raycastDesktop(e);
  if (hit.button) {
    hit.button.userData.interactable.onPress({ hand: null });
    return;
  }
  if (hit.glass) {
    mouseDrawingGlass = true;
    hit.glass.object.userData.drawSurface.onStrokeStart(hit.glass.uv, {});
    return;
  }
  if (pointerLocked) {
    mouseDrawingAir = true;
    stations.beginAirStroke(desktopAirDrawPoint(), {});
  }
});

renderer.domElement.addEventListener('pointermove', (e) => {
  if (renderer.xr.isPresenting) return;
  if (pointerLocked && cameraMode === 'walk') {
    playerRig.rotation.y -= e.movementX * 0.0022;
    desktopPitch = Math.max(-1.28, Math.min(1.28, desktopPitch - e.movementY * 0.0022));
    fpCamera.rotation.x = desktopPitch;
  }
  if (mouseDrawingGlass) {
    const hit = raycastDesktop(e);
    if (hit.glass) hit.glass.object.userData.drawSurface.onStrokeMove(hit.glass.uv);
  }
});

window.addEventListener('pointerup', () => {
  if (mouseDrawingGlass) {
    mouseDrawingGlass = false;
    stations.drawSurfaces[0]?.userData.drawSurface.onStrokeEnd();
  }
  if (mouseDrawingAir) {
    mouseDrawingAir = false;
    stations.endAirStroke({});
  }
});

renderer.domElement.addEventListener('dblclick', () => {
  if (cameraMode === 'walk' && !renderer.xr.isPresenting) {
    renderer.domElement.requestPointerLock?.();
  }
});

document.addEventListener('pointerlockchange', () => {
  pointerLocked = document.pointerLockElement === renderer.domElement;
  document.getElementById('crosshair')?.classList.toggle('active', pointerLocked);
});

function raycastDesktop(e) {
  if (pointerLocked) {
    mouseNdc.set(0, 0);
  } else {
    const rect = renderer.domElement.getBoundingClientRect();
    mouseNdc.set(
      ((e.clientX - rect.left) / rect.width) * 2 - 1,
      -((e.clientY - rect.top) / rect.height) * 2 + 1
    );
  }
  raycaster.setFromCamera(mouseNdc, fpCamera);
  raycaster.far = 9.0;
  const btnHits = raycaster.intersectObjects(stations.interactables, false);
  const glassHits = raycaster.intersectObjects(stations.drawSurfaces, false);
  const b0 = btnHits[0] || null;
  const g0 = glassHits[0] || null;
  if (b0 && (!g0 || b0.distance <= g0.distance)) return { button: b0.object };
  if (g0) return { glass: g0 };
  return {};
}

function desktopAirDrawPoint() {
  const dir = new THREE.Vector3();
  fpCamera.getWorldDirection(dir);
  const pos = new THREE.Vector3();
  fpCamera.getWorldPosition(pos);
  return pos.addScaledVector(dir, 1.15);
}

window.addEventListener('keydown', (e) => {
  keys.add(e.code);
  if (e.code === 'Space' && cameraMode === 'walk' && grounded) {
    verticalVel = 4.2;
    grounded = false;
  } else if (e.code === 'KeyG') {
    const on = stations.toggleContractOverlay();
    showNotice(on ? 'GRID CONTRACT ZONES: VISIBLE' : 'GRID CONTRACT ZONES: SUBTLE');
  } else if (e.code === 'KeyR') {
    stations.toggleRouteGuide();
  } else if (e.code === 'Tab') {
    e.preventDefault();
    toggleCameraMode();
  } else if (e.code === 'Digit0') {
    setWalkCamera();
    teleportTo(FLOOR.spawn.x, FLOOR.spawn.z, FLOOR.spawn.yaw);
    showNotice('ARRIVAL VESTIBULE');
  } else if (e.code >= 'Digit1' && e.code <= 'Digit6') {
    jumpToStation(parseInt(e.code.slice(5), 10) - 1);
  } else if (e.code === 'Digit7') {
    setWalkCamera();
    teleportTo(DESCENT_BAY.viewPos.x, DESCENT_BAY.viewPos.z, DESCENT_BAY.viewPos.yaw);
    showNotice(DESCENT_BAY.title);
  }
});
window.addEventListener('keyup', (e) => keys.delete(e.code));

function setWalkCamera() {
  cameraMode = 'walk';
  orbitControls.enabled = false;
  shell.setCeilingVisible(true);
  document.getElementById('btn-cam-mode')?.classList.remove('active');
}

function toggleCameraMode() {
  if (cameraMode === 'walk') {
    if (document.pointerLockElement) document.exitPointerLock();
    cameraMode = 'plan';
    orbitControls.enabled = true;
    shell.setCeilingVisible(false);
    document.getElementById('btn-cam-mode')?.classList.add('active');
    showNotice('PLAN CUTAWAY VIEW — FULL 21 × 9 FLOOR GRID CONTRACT');
  } else {
    setWalkCamera();
    showNotice('FIRST-PERSON WALK MODE');
  }
}

function jumpToStation(idx) {
  const st = STATIONS[idx];
  if (!st) return;
  setWalkCamera();
  teleportTo(st.viewPos.x, st.viewPos.z, st.viewPos.yaw);
  showNotice(`${st.title} — ${st.subtitle}`);
}

function updateDesktopWalk(dt) {
  if (renderer.xr.isPresenting || cameraMode !== 'walk') return;
  const fwd = new THREE.Vector3();
  fpCamera.getWorldDirection(fwd);
  fwd.y = 0;
  if (fwd.lengthSq() > 1e-4) fwd.normalize();
  const right = new THREE.Vector3(-fwd.z, 0, fwd.x);

  const speed = keys.has('ShiftLeft') ? 5.2 : 3.2;
  let moveF = 0;
  let moveR = 0;
  if (keys.has('KeyW') || keys.has('ArrowUp')) moveF += 1;
  if (keys.has('KeyS') || keys.has('ArrowDown')) moveF -= 1;
  if (keys.has('KeyD')) moveR += 1;
  if (keys.has('KeyA')) moveR -= 1;
  if (keys.has('KeyQ') || keys.has('ArrowLeft')) playerRig.rotation.y += 1.9 * dt;
  if (keys.has('KeyE') || keys.has('ArrowRight')) playerRig.rotation.y -= 1.9 * dt;

  const wish = new THREE.Vector3();
  if (moveF !== 0 || moveR !== 0) {
    wish.addScaledVector(fwd, moveF).addScaledVector(right, moveR).normalize().multiplyScalar(speed);
  }
  const blend = wish.lengthSq() > 0.01 ? Math.min(1.0, 15.0 * dt) : Math.min(1.0, 11.0 * dt);
  moveVel.lerp(wish, blend);
  if (moveVel.lengthSq() > 0.0004) {
    playerRig.position.x += moveVel.x * dt;
    playerRig.position.z += moveVel.z * dt;
    resolveFloorCollision(playerRig.position);
  }

  if (!grounded) {
    verticalVel -= 9.81 * dt;
    playerRig.position.y += verticalVel * dt;
    if (playerRig.position.y <= 0) {
      playerRig.position.y = 0;
      verticalVel = 0;
      grounded = true;
      audio.play('land');
    }
  }

  if (mouseDrawingAir) {
    stations.updateAirStroke(desktopAirDrawPoint(), dt, {});
  }
}

// ---------- Desktop Toolbar UI & Telemetry ----------

function updateHudTool(toolId) {
  const map = {
    glass_ink: 'Glass Ink Pen',
    glass_erase: 'Glass Eraser',
    bead_10: '10 mm Fine Bead',
    bead_40: '40 mm Medium Bead',
    bead_80: '80 mm Coarse Bead',
    bubble: 'Obsidian Bubble Brush',
  };
  if (hudToolEl) hudToolEl.textContent = map[toolId] || toolId;
}
updateHudTool(stations.state.activeTool);

document.getElementById('btn-grid-zones')?.addEventListener('click', (e) => {
  const on = stations.toggleContractOverlay();
  e.currentTarget.classList.toggle('active', on);
});
document.getElementById('btn-route-line')?.addEventListener('click', (e) => {
  const on = stations.toggleRouteGuide();
  e.currentTarget.classList.toggle('active', on);
});
document.getElementById('btn-cam-mode')?.addEventListener('click', () => toggleCameraMode());
document.getElementById('btn-reset-traces')?.addEventListener('click', () => {
  stations.clearAllTraces();
  showNotice('ALL TRACES RESET');
});
document.querySelectorAll('[data-jump]').forEach((btn) => {
  btn.addEventListener('click', () => {
    const val = btn.getAttribute('data-jump');
    if (val === 'arrival') {
      setWalkCamera();
      teleportTo(FLOOR.spawn.x, FLOOR.spawn.z, FLOOR.spawn.yaw);
      showNotice('ARRIVAL VESTIBULE');
    } else if (val === 'descent') {
      setWalkCamera();
      teleportTo(DESCENT_BAY.viewPos.x, DESCENT_BAY.viewPos.z, DESCENT_BAY.viewPos.yaw);
      showNotice(DESCENT_BAY.title);
    } else {
      jumpToStation(parseInt(val, 10));
    }
  });
});

window.__FLOOR4_VR__ = {
  contract,
  stations,
  shell,
  playerRig,
  jumpToStation,
  teleportTo,
  toggleCameraMode,
  getStats: () => ({
    report: contract.report,
    drawCalls: renderer.info.render.calls,
    triangles: renderer.info.render.triangles,
    tool: stations.state.activeTool,
    pos: playerRig.position.toArray(),
  }),
};

// ---------- Main Frame Loop ----------

let prevTime = performance.now();
let fpsAccum = 0;
let fpsFrames = 0;
let currentFps = 0;

renderer.setAnimationLoop((now) => {
  const dt = Math.min(0.05, Math.max(0.001, (now - prevTime) * 0.001));
  prevTime = now;

  shell.floorMat.uniforms.uTime.value = now * 0.001;
  skyDome.material.uniforms.uTime.value = now * 0.001;

  if (renderer.xr.isPresenting) {
    updateVRLocomotion(dt);
    for (const c of controllers) {
      if (c.drawingGlass) {
        const hit = raycastController(c.ctrl);
        if (hit.glass) hit.glass.object.userData.drawSurface.onStrokeMove(hit.glass.uv);
      } else if (c.drawingAir) {
        c.nib.getWorldPosition(tmpVec3);
        stations.updateAirStroke(tmpVec3, dt, { hand: c.hand });
      }
      if (c.squeezing && teleportingController === c) {
        updateVRTeleportArc(c);
      }
    }
  } else {
    updateDesktopWalk(dt);
    if (cameraMode === 'plan') orbitControls.update();
  }

  stations.update(dt);
  if (stations.hasActiveShadowMotion()) {
    renderer.shadowMap.needsUpdate = true;
  }

  const activeCam = renderer.xr.isPresenting || cameraMode === 'walk' ? fpCamera : planCamera;
  renderer.render(scene, activeCam);

  fpsAccum += dt;
  fpsFrames++;
  if (fpsAccum >= 0.4) {
    currentFps = Math.round(fpsFrames / fpsAccum);
    fpsAccum = 0;
    fpsFrames = 0;
    syncHudCellNow();
    if (hudPerfEl) {
      hudPerfEl.textContent = `${currentFps} FPS · ${renderer.info.render.calls} DRAW CALLS · ${Math.round(renderer.info.render.triangles / 1000)}k TRIS`;
    }
  }

  if (noticeTimer > 0) {
    noticeTimer -= dt;
    if (noticeTimer <= 0 && noticeEl) noticeEl.classList.remove('show');
  }
});

window.addEventListener('resize', () => {
  const w = window.innerWidth;
  const h = window.innerHeight;
  fpCamera.aspect = w / h;
  fpCamera.updateProjectionMatrix();
  planCamera.aspect = w / h;
  planCamera.updateProjectionMatrix();
  renderer.setSize(w, h);
});

syncHudCellNow();
showNotice(`FLOOR 04 / POINT TRACE · AAA + CONTINUOUS MOVEMENT · ${contract.report.walkableCells} CELLS`);
