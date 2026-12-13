// Live Three.js port of commons/modular/builder.gd + mod_sweep.gd!
// Compiles ANY of the 275 terms & 44 authored transition cards directly from live /data/terms.json,
// animating Palle's real `"scaffold": true` construction/dissolve cycle and `collider` physics visibility
// ("extension is body, association is name"; "the tape ends alone, line and points gone").

import * as THREE from 'three';

const DEG = Math.PI / 180;
const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
const easeIO = (x) => { const t = clamp(x, 0, 1); return t * t * (3 - 2 * t); };

function parseHex(hex, fallback = 0xeae6de) {
  if (!hex || typeof hex !== 'string') return fallback;
  const clean = hex.replace(/^#/, '').trim();
  if (/^[0-9a-fA-F]{6}$/.test(clean)) return parseInt(clean, 16);
  if (/^[0-9a-fA-F]{8}$/.test(clean)) return parseInt(clean.slice(0, 6), 16);
  return fallback;
}

function bindArguments(value, bindings) {
  if (Array.isArray(value)) return value.map((v) => bindArguments(v, bindings));
  if (value && typeof value === 'object') {
    const keys = Object.keys(value);
    if (keys.length === 1 && keys[0] === 'arg') {
      return bindings[String(value.arg)];
    }
    const out = {};
    for (const k of keys) out[k] = bindArguments(value[k], bindings);
    if (out.calc && Array.isArray(out.values) && out.values.length > 0) {
      let acc = Number(out.values[0]) || 0;
      for (let i = 1; i < out.values.length; i++) {
        const v = Number(out.values[i]) || 0;
        if (out.calc === 'add') acc += v;
        else if (out.calc === 'sub') acc -= v;
        else if (out.calc === 'mul') acc *= v;
        else if (out.calc === 'div') acc = v === 0 ? 0 : acc / v;
      }
      return acc;
    }
    return out;
  }
  return value;
}

function placeNode(node, spec) {
  if (Array.isArray(spec.at) && spec.at.length >= 3) {
    node.position.x += Number(spec.at[0]) || 0;
    node.position.y += Number(spec.at[1]) || 0;
    node.position.z += Number(spec.at[2]) || 0;
  }
  if (Array.isArray(spec.rot) && spec.rot.length >= 3) {
    node.rotation.x += (Number(spec.rot[0]) || 0) * DEG;
    node.rotation.y += (Number(spec.rot[1]) || 0) * DEG;
    node.rotation.z += (Number(spec.rot[2]) || 0) * DEG;
  }
  if (Array.isArray(spec.scale) && spec.scale.length >= 3) {
    node.scale.set(Number(spec.scale[0]) || 1, Number(spec.scale[1]) || 1, Number(spec.scale[2]) || 1);
  } else if (typeof spec.scale === 'number') {
    node.scale.setScalar(spec.scale);
  }
}

function makeMeshGeom(shape, sizeRaw) {
  const s = Array.isArray(sizeRaw) ? sizeRaw.map((v) => Number(v) || 0.2) : [Number(sizeRaw) || 0.2];
  const sx = s[0] || 0.2;
  const sy = s[1] !== undefined ? s[1] : sx;
  const sz = s[2] !== undefined ? s[2] : sx;
  switch (String(shape || 'box')) {
    case 'sphere':
      return new THREE.SphereGeometry(sx * 0.5, 22, 14);
    case 'cylinder':
      return new THREE.CylinderGeometry(sx * 0.5, sx * 0.5, sy, 20);
    case 'cone':
      return new THREE.ConeGeometry(sx * 0.5, sy, 20);
    case 'pyramid': {
      const g = new THREE.ConeGeometry(sx * 0.707, sy, 4);
      g.rotateY(Math.PI / 4);
      return g;
    }
    case 'tetra':
      return new THREE.TetrahedronGeometry(sx * 0.62, 0);
    case 'dodeca':
      return new THREE.DodecahedronGeometry(sx * 0.55, 0);
    case 'torus':
      return new THREE.TorusGeometry(sx * 0.5, (sy || sx * 0.25) * 0.25, 14, 36);
    case 'capsule':
      return new THREE.CapsuleGeometry(sx * 0.5, Math.max(0.02, sy - sx), 8, 18);
    case 'dome':
      return new THREE.SphereGeometry(sx * 0.5, 24, 12, 0, Math.PI * 2, 0, Math.PI * 0.5);
    case 'plane': {
      const g = new THREE.PlaneGeometry(sx, sy);
      g.rotateX(-Math.PI / 2);
      return g;
    }
    case 'triangle': {
      const g = new THREE.BufferGeometry();
      const r = sx * 0.55;
      const verts = new Float32Array([
        -r, 0, r * 0.58,
         r, 0, r * 0.58,
         0, 0, -r * 1.15,
      ]);
      g.setAttribute('position', new THREE.BufferAttribute(verts, 3));
      g.computeVertexNormals();
      return g;
    }
    case 'wedge': {
      const sh = new THREE.Shape();
      sh.moveTo(-sx * 0.5, -sy * 0.5);
      sh.lineTo( sx * 0.5, -sy * 0.5);
      sh.lineTo(-sx * 0.5,  sy * 0.5);
      sh.closePath();
      const g = new THREE.ExtrudeGeometry(sh, { depth: sz, bevelEnabled: false });
      g.translate(0, 0, -sz * 0.5);
      return g;
    }
    case 'cube_edges':
      return new THREE.EdgesGeometry(new THREE.BoxGeometry(sx, sy, sz));
    case 'box':
    default:
      return new THREE.BoxGeometry(sx, sy, sz);
  }
}

export class TermsCompiler {
  constructor() {
    this.terms = {};
    this._disposables = [];
    this.stats = { meshCount: 0, scaffoldCount: 0, colliderCount: 0, hasBody: false, hasGrabbable: false, realSpanM: 1.0 };
  }

  setTerms(termsDict) {
    this.terms = termsDict || {};
  }

  disposeBuilt(container) {
    while (container.children.length > 0) container.remove(container.children[0]);
    for (const d of this._disposables) {
      if (d && typeof d.dispose === 'function') d.dispose();
    }
    this._disposables.length = 0;
  }

  _track(res) {
    this._disposables.push(res);
    return res;
  }

  _mat(hex, alpha = 1.0, wireframe = false, isScaffold = false) {
    const m = this._track(new THREE.MeshStandardMaterial({
      color: parseHex(hex),
      roughness: wireframe ? 0.3 : 0.48,
      metalness: wireframe ? 0.1 : 0.14,
      transparent: alpha < 0.99 || wireframe || isScaffold,
      opacity: alpha,
      wireframe,
      side: THREE.DoubleSide,
    }));
    if (isScaffold) {
      m.emissive = new THREE.Color(0xf43f88);
      m.emissiveIntensity = 0.42;
    }
    m.userData.baseOpacity = alpha;
    return m;
  }

  _tintNode(node, hex) {
    const col = new THREE.Color(parseHex(hex));
    node.traverse((ch) => {
      if (ch.isMesh && ch.material && !ch.userData.isCollider && !ch.userData.isScaffold) {
        if (!ch.userData._clonedMat) {
          ch.material = this._track(ch.material.clone());
          ch.userData._clonedMat = true;
        }
        ch.material.color.copy(col);
      }
    });
  }

  _buildPrimitive(expr, inScaffold) {
    const p = String(expr.p || '');
    const g = new THREE.Group();
    g.userData.primitive = p;
    if (inScaffold) g.userData.isScaffold = true;

    if (p === 'point') {
      const r = Number(expr.radius) || 0.035;
      const geom = this._track(new THREE.SphereGeometry(r, 18, 12));
      const mat = this._mat(expr.color || 'ffffff', 1.0, false, inScaffold);
      const m = new THREE.Mesh(geom, mat);
      m.userData.isScaffold = inScaffold;
      g.add(m);
      this.stats.meshCount++;
    } else if (p === 'mesh') {
      const shape = String(expr.shape || 'box');
      const geom = this._track(makeMeshGeom(shape, expr.size));
      if (shape === 'cube_edges') {
        const lm = this._track(new THREE.LineBasicMaterial({ color: parseHex(expr.color || 'f43f88') }));
        const lines = new THREE.LineSegments(geom, lm);
        lines.userData.isScaffold = inScaffold;
        g.add(lines);
      } else {
        const alpha = expr.alpha !== undefined ? Number(expr.alpha) : 1.0;
        const mat = this._mat(expr.color || 'e8e4dc', alpha, false, inScaffold);
        const m = new THREE.Mesh(geom, mat);
        m.userData.isScaffold = inScaffold;
        g.add(m);
      }
      this.stats.meshCount++;
    } else if (p === 'collider') {
      const geom = this._track(makeMeshGeom(expr.shape || 'box', expr.size));
      const edges = this._track(new THREE.EdgesGeometry(geom));
      const lm = this._track(new THREE.LineBasicMaterial({ color: 0xf43f88, transparent: true, opacity: 0.85 }));
      const wire = new THREE.LineSegments(edges, lm);
      wire.scale.setScalar(1.04);
      wire.userData.isCollider = true;
      g.add(wire);
      this.stats.colliderCount++;
    } else if (p === 'body') {
      this.stats.hasBody = true;
      g.userData.bodyKind = expr.kind || 'static';
    } else if (p === 'grabbable') {
      this.stats.hasGrabbable = true;
      const tg = this._track(new THREE.TorusGeometry(0.08, 0.004, 8, 28));
      const tm = this._track(new THREE.MeshBasicMaterial({ color: 0xf43f88, transparent: true, opacity: 0.65 }));
      const ring = new THREE.Mesh(tg, tm);
      ring.userData.isCollider = true;
      g.add(ring);
    } else if (p === 'sweep') {
      // Live JS port of commons/modular/mod_sweep.gd!
      const path = Array.isArray(expr.path) ? expr.path : [];
      const prof = Array.isArray(expr.profile) ? expr.profile : [];
      if (path.length >= 2 && prof.length >= 3) {
        const p0 = new THREE.Vector3(...path[0].map(Number));
        const rings = [];
        for (let i = 0; i < path.length; i++) {
          const prev = new THREE.Vector3(...path[Math.max(0, i - 1)].map(Number));
          const next = new THREE.Vector3(...path[Math.min(path.length - 1, i + 1)].map(Number));
          const tan = next.clone().sub(prev);
          const right = new THREE.Vector3().crossVectors(tan, new THREE.Vector3(0, 1, 0)).normalize();
          if (right.lengthSq() < 0.2) right.set(1, 0, 0);
          const cur = new THREE.Vector3(...path[i].map(Number)).sub(p0);
          rings.push(prof.map((v) => cur.clone().addScaledVector(right, Number(v[0]) || 0).add(new THREE.Vector3(0, Number(v[1]) || 0, 0))));
        }
        const verts = [];
        for (let i = 0; i < rings.length - 1; i++) {
          for (let k = 0; k < prof.length; k++) {
            const kn = (k + 1) % prof.length;
            const a = rings[i][k], b = rings[i][kn], c = rings[i + 1][kn], d = rings[i + 1][k];
            verts.push(a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z, a.x, a.y, a.z, c.x, c.y, c.z, d.x, d.y, d.z);
          }
        }
        const geom = this._track(new THREE.BufferGeometry());
        geom.setAttribute('position', new THREE.Float32BufferAttribute(verts, 3));
        geom.computeVertexNormals();
        const m = new THREE.Mesh(geom, this._mat(expr.color || 'eee9df', Number(expr.alpha ?? 1), false, inScaffold));
        m.userData.isScaffold = inScaffold;
        g.add(m);
        this.stats.meshCount++;
      }
    } else if (p === 'portal_piece' || p === 'boolean_passage') {
      const w = Number(expr.width) || 1.2, h = Number(expr.height) || 2.1, d = Number(expr.depth) || 0.4, th = 0.16;
      const sh = new THREE.Shape();
      sh.moveTo(-w / 2, 0); sh.lineTo(-w / 2, h); sh.lineTo(w / 2, h); sh.lineTo(w / 2, 0);
      sh.lineTo(w / 2 - th, 0); sh.lineTo(w / 2 - th, h - th); sh.lineTo(-w / 2 + th, h - th); sh.lineTo(-w / 2 + th, 0);
      sh.closePath();
      const geom = this._track(new THREE.ExtrudeGeometry(sh, { depth: d, bevelEnabled: false }));
      geom.translate(0, -h * 0.5, -d * 0.5);
      const m = new THREE.Mesh(geom, this._mat(expr.color || 'd8d4cc', 1.0, false, inScaffold));
      m.userData.isScaffold = inScaffold;
      g.add(m);
      this.stats.meshCount++;
    } else if (p === 'prefab') {
      const fp = Array.isArray(expr.fit_box) ? expr.fit_box.map(Number) : [0.5, 0.5, 0.5];
      const geom = this._track(new THREE.BoxGeometry(fp[0], fp[1], fp[2]));
      const m = new THREE.Mesh(geom, this._mat('d4cfc6', 0.8, false, inScaffold));
      m.userData.isScaffold = inScaffold;
      g.add(m);
      this.stats.meshCount++;
    }

    placeNode(g, expr);
    return g;
  }

  _dressCopy(node, expr, lin, cx, cy, cz, u) {
    const pal = Array.isArray(expr.palette) ? expr.palette : [];
    if (pal.length > 0) {
      let idx = lin;
      const by = String(expr.palette_by || 'index');
      if (by === 'checker') idx = cx + cy + cz;
      else if (by === 'row') idx = cz;
      else if (by === 'column') idx = cx;
      else if (by === 'layer') idx = cy;
      this._tintNode(node, pal[Math.abs(idx) % pal.length]);
    }
    const prof = String(expr.profile || '');
    if (prof) {
      let h = u;
      if (prof === 'sin') h = 0.5 + 0.5 * Math.sin(Math.PI * 2 * u);
      else if (prof === 'parabola') h = 1 - Math.pow(2 * u - 1, 2);
      else if (prof === 'gauss') h = Math.exp(-0.5 * Math.pow((u - 0.5) / 0.17, 2));
      else if (prof === 'beat') h = 0.5 + 0.25 * (Math.sin(Math.PI * 14 * u) + Math.sin(Math.PI * 16 * u));
      if (expr.rise !== undefined) node.position.y += Number(expr.rise) * h;
      else node.scale.y *= Math.max(0.08, h);
    }
  }

  _buildExpr(expr, depth = 0, inScaffold = false) {
    if (!expr || typeof expr !== 'object' || depth > 18) return new THREE.Group();
    const scaf = inScaffold || Boolean(expr.scaffold);

    if (expr.t) {
      const name = String(expr.t);
      const tdef = this.terms[name];
      if (!tdef || !tdef.build) return new THREE.Group();
      const bindings = { ...(tdef.parameters || {}), ...(expr.with || {}) };
      const bound = bindArguments(tdef.build, bindings);
      const n = this._buildExpr(bound, depth + 1, scaf);
      n.name = name;
      n.userData.term = name;
      if (name === 'point' && depth > 0 && !scaf) this._tintNode(n, '2b1d14');
      if (scaf) { n.userData.isScaffold = true; this.stats.scaffoldCount++; }
      return n;
    }

    if (expr.p) return this._buildPrimitive(expr, scaf);

    const op = String(expr.op || '');
    const root = new THREE.Group();
    root.userData.op = op;
    if (scaf) root.userData.isScaffold = true;

    if (op === 'compose') {
      for (const part of (expr.parts || [])) {
        const child = this._buildExpr(part, depth, scaf || Boolean(part && part.scaffold));
        root.add(child);
      }
      return root;
    }
    if (op === 'assemblage') {
      for (const part of (expr.parts || [])) {
        const child = this._buildExpr(part.of, depth, scaf || Boolean(part.scaffold));
        placeNode(child, part);
        root.add(child);
      }
      return root;
    }
    if (op === 'transform') {
      const child = this._buildExpr(expr.of, depth, scaf);
      placeNode(child, expr);
      return child;
    }
    if (op === 'associate' || op === 'engine' || op === 'exhibit') {
      const child = this._buildExpr(expr.of, depth, scaf);
      if (op === 'associate' && expr.surface) {
        const surfColors = {
          wood: 'b98b5a', timber: 'b98b5a', brass: 'c9a44a', rubber: '4a332b',
          concrete: 'a8a6a0', steel: '6a727e', tape: 'f43f88', warning: 'e8c426',
        };
        const sc = surfColors[String(expr.surface).toLowerCase()];
        if (sc) this._tintNode(child, sc);
      }
      root.add(child);
      return root;
    }
    if (op === 'times') {
      const n = Math.min(64, Math.max(1, parseInt(expr.n, 10) || 2));
      const layout = String(expr.layout || 'row');
      const gap = Number(expr.gap ?? 0.3);
      const axis = String(expr.axis || 'x');
      const phase = (Number(expr.phase) || 0) * DEG;
      const ratio = Number(expr.scale_ratio ?? 1.0);
      for (let i = 0; i < n; i++) {
        let c = this._buildExpr(expr.of, depth, scaf);
        if (layout === 'row') {
          const off = (i - (n - 1) / 2) * gap;
          c.position.set(axis === 'x' ? off : 0, 0, axis === 'x' ? 0 : off);
        } else if (layout === 'stack') {
          c.position.set(0, i * gap, 0);
        } else if (layout === 'radial') {
          const a = phase + (Number(expr.angle_step ?? 36) * DEG) * i;
          const r = Number(expr.radius ?? 0.65);
          c.position.set(r * Math.cos(a), 0, r * Math.sin(a));
          c.rotation.y = a;
        } else if (layout === 'ring') {
          c.rotation.y = phase + (Math.PI * i) / n;
        } else if (layout === 'fan') {
          const piv = new THREE.Group();
          piv.rotation.y = phase + (Math.PI * 2 * i) / n;
          c.position.x += Number(expr.radius) || 0;
          piv.add(c);
          c = piv;
        } else if (layout === 'polygon') {
          const r = 1 / (2 * Math.sin(Math.PI / Math.max(3, n)));
          const a0 = (Math.PI * 2 * i) / n, a1 = (Math.PI * 2 * (i + 1)) / n;
          const v0 = new THREE.Vector3(r * Math.cos(a0), 0, r * Math.sin(a0));
          const v1 = new THREE.Vector3(r * Math.cos(a1), 0, r * Math.sin(a1));
          const d = v1.clone().sub(v0);
          c.position.copy(v0).add(v1).multiplyScalar(0.5);
          c.rotation.y = -Math.atan2(d.z, d.x);
          c.scale.x *= d.length();
        } else if (layout === 'mirror') {
          c.rotation.y = Math.PI * i;
        } else if (layout === 'circle') {
          const rad = Number(expr.radius ?? 0.5);
          const arc = (Number(expr.arc ?? 360)) * DEG;
          const ang = arc >= Math.PI * 2 - 1e-5 ? (Math.PI * 2 * i) / n : (arc * i) / Math.max(1, n - 1);
          c.position.set(rad * Math.cos(ang), rad * Math.sin(ang), 0);
        } else if (layout === 'phyllotaxis') {
          const a = 137.508 * DEG * i;
          const rr = gap * Math.sqrt(i);
          c.position.set(rr * Math.cos(a), 0, rr * Math.sin(a));
        } else {
          c.position.set(i * gap, 0, 0);
        }
        c.scale.multiplyScalar(Math.pow(ratio, i));
        if (Array.isArray(expr.twist) && expr.twist.length >= 3) {
          c.rotation.x += expr.twist[0] * DEG * i;
          c.rotation.y += expr.twist[1] * DEG * i;
          c.rotation.z += expr.twist[2] * DEG * i;
        }
        this._dressCopy(c, expr, i, 0, 0, i, i / Math.max(1, n - 1));
        root.add(c);
      }
      return root;
    }
    if (op === 'array') {
      const n = Math.min(10, Math.max(1, parseInt(expr.n, 10) || 3));
      const step = Number(expr.step ?? 0.3);
      const dims = parseInt(expr.dims, 10) || 2;
      const lift = Number(expr.y ?? 0);
      const ny = dims === 3 ? n : 1;
      const nx = Math.min(10, parseInt(expr.columns, 10) || (dims === 1 ? 1 : n));
      const nz = Math.min(10, parseInt(expr.rows, 10) || n);
      const omit = Array.isArray(expr.omit) ? expr.omit : [];
      let lin = 0;
      for (let i = 0; i < nx; i++) {
        for (let j = 0; j < ny; j++) {
          for (let k = 0; k < nz; k++) {
            if (omit.some((cell) => Number(cell[0]) === i && Number(cell[1]) === k)) continue;
            const c = this._buildExpr(expr.of, depth, scaf);
            c.position.set((i - (nx - 1) / 2) * step, lift + j * step, (k - (nz - 1) / 2) * step);
            if (Array.isArray(expr.rot_col)) c.rotation.y += (expr.rot_col[1] || 0) * DEG * i;
            if (Array.isArray(expr.rot_row)) c.rotation.y += (expr.rot_row[1] || 0) * DEG * k;
            this._dressCopy(c, expr, lin, i, j, k, k / Math.max(1, nz - 1));
            lin++;
            root.add(c);
          }
        }
      }
      return root;
    }
    if (op === 'recurse') {
      const rules = Array.isArray(expr.rules) ? expr.rules : [];
      let levels = parseInt(expr.depth, 10) || 2;
      const per = Math.max(1, rules.length);
      while (levels > 0 && Math.pow(per, levels) > 350) levels--;
      let gen = this._buildExpr(expr.of, depth, scaf);
      for (let d = 0; d < levels; d++) {
        const g = new THREE.Group();
        if (expr.keep === 'seed') g.add(this._buildExpr(expr.of, depth, scaf));
        for (const r of rules) {
          const clone = gen.clone(true);
          placeNode(clone, r);
          g.add(clone);
        }
        gen = g;
      }
      root.add(gen);
      return root;
    }
    if (op === 'rewrite') {
      let s = String(expr.axiom || 'F');
      const rules = expr.rules || {};
      const maxD = Math.min(5, parseInt(expr.depth, 10) || 3);
      for (let i = 0; i < maxD; i++) {
        let out = '';
        for (const ch of s) out += (rules[ch] !== undefined ? String(rules[ch]) : ch);
        if (out.length > 1500) break;
        s = out;
      }
      const angle = (Number(expr.angle) || 25) * DEG;
      const step = Number(expr.step) || 0.1;
      let head = (Number(expr.heading ?? 90)) * DEG;
      let pos = new THREE.Vector3();
      const saved = [];
      const segGeom = this._track(new THREE.BoxGeometry(step, 0.014, 0.014));
      const segMat = this._mat('f43f88', 1.0, false, scaf);
      for (const ch of s) {
        if (ch === 'F' || ch === 'G') {
          const nxt = pos.clone().add(new THREE.Vector3(Math.cos(head) * step, Math.sin(head) * step, 0));
          const m = new THREE.Mesh(segGeom, segMat);
          m.position.copy(pos).add(nxt).multiplyScalar(0.5);
          m.rotation.z = head;
          root.add(m);
          pos = nxt;
          this.stats.meshCount++;
        } else if (ch === 'f') {
          pos.add(new THREE.Vector3(Math.cos(head) * step, Math.sin(head) * step, 0));
        } else if (ch === '+') head += angle;
        else if (ch === '-') head -= angle;
        else if (ch === '[') saved.push([pos.clone(), head]);
        else if (ch === ']' && saved.length > 0) { const st = saved.pop(); pos = st[0]; head = st[1]; }
      }
      return root;
    }
    if (op === 'connect') {
      const inner = this._buildExpr(expr.of, depth, scaf);
      root.add(inner);
      const kids = inner.children;
      const ties = Array.isArray(expr.ties) ? expr.ties : (expr.a !== undefined ? [[expr.a, expr.b, expr.kind || 'rod']] : []);
      const cyl = this._track(new THREE.CylinderGeometry(0.008, 0.008, 1, 8));
      const mat = this._mat('f43f88', 1.0, false, false);
      for (const tie of ties) {
        const aNode = kids[Number(tie[0])];
        const bNode = kids[Number(tie[1])];
        if (!aNode || !bNode) continue;
        const diff = bNode.position.clone().sub(aNode.position);
        const len = diff.length();
        if (len < 1e-4) continue;
        const m = new THREE.Mesh(cyl, mat);
        m.position.copy(aNode.position).add(bNode.position).multiplyScalar(0.5);
        m.scale.set(1, len, 1);
        m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), diff.normalize());
        root.add(m);
      }
      return root;
    }
    if (op === 'sort') {
      const inner = this._buildExpr(expr.of, depth, scaf);
      const parts = [...inner.children];
      const gap = Number(expr.gap ?? 0.25);
      parts.sort((a, b) => {
        const ba = new THREE.Box3().setFromObject(a).getSize(new THREE.Vector3()).length();
        const bb = new THREE.Box3().setFromObject(b).getSize(new THREE.Vector3()).length();
        return ba - bb;
      });
      parts.forEach((p, idx) => {
        inner.remove(p);
        p.position.set((idx - (parts.length - 1) / 2) * gap, 0, 0);
        root.add(p);
      });
      return root;
    }
    if (op === 'field') {
      // Visual scalar-field shell preview for field terms (metaballs, bool_union, gyroid, etc.)
      const fnName = JSON.stringify(expr.fn || '').toLowerCase();
      if (fnName.includes('gyroid')) {
        const g = this._track(new THREE.TorusKnotGeometry(0.28, 0.085, 80, 14, 2, 3));
        root.add(new THREE.Mesh(g, this._mat('45c8d8', 1.0, false, scaf)));
      } else if (fnName.includes('sub') || fnName.includes('diff')) {
        const b = new THREE.Mesh(this._track(new THREE.BoxGeometry(0.45, 0.45, 0.45)), this._mat('d4d0c8', 1.0, false, scaf));
        const cut = new THREE.Mesh(this._track(new THREE.SphereGeometry(0.30, 22, 16)), this._mat('f43f88', 0.45, true, false));
        cut.position.set(0.14, 0.12, 0.14);
        root.add(b, cut);
      } else {
        const g1 = this._track(new THREE.SphereGeometry(0.22, 24, 16));
        const m = this._mat('45c8d8', 1.0, false, scaf);
        for (const [x, y, z] of [[-0.14, 0, 0], [0.14, 0.06, 0.04], [0, -0.10, -0.06]]) {
          const s = new THREE.Mesh(g1, m);
          s.position.set(x, y, z);
          root.add(s);
        }
      }
      this.stats.meshCount += 2;
      return root;
    }

    return root;
  }

  compileInto(termName, container) {
    this.disposeBuilt(container);
    this.stats = { meshCount: 0, scaffoldCount: 0, colliderCount: 0, hasBody: false, hasGrabbable: false, realSpanM: 1.0 };

    const built = this._buildExpr({ t: termName }, 0, false);
    // Auto-center & normalize bounding box cleanly onto the gallery plinth (target span ~ 0.86 m)
    const box = new THREE.Box3().setFromObject(built);
    const size = box.getSize(new THREE.Vector3());
    const center = box.getCenter(new THREE.Vector3());
    const maxDim = Math.max(size.x, size.y, size.z, 0.001);
    this.stats.realSpanM = maxDim;

    const targetSpan = 0.82;
    const fitScale = clamp(targetSpan / maxDim, 0.15, 7.0);

    const wrapper = new THREE.Group();
    built.position.sub(center);
    wrapper.add(built);
    wrapper.scale.setScalar(fitScale);
    container.add(wrapper);
    return { wrapper, stats: this.stats };
  }

  // Animate Palle's 3-beat scaffold construction cycle (t in [0..1]):
  //   0.00 -> 0.35: `"scaffold": true` parent parts appear glowing; child scales in
  //   0.35 -> 0.72: child fully formed over scaffold
  //   0.72 -> 1.00: `"scaffold": true` dissolves away ("the tape ends alone, line and points gone")!
  applyPhase(container, t, forceShowScaffold = false, showColliders = true) {
    const childGrow = easeIO(t / 0.45);
    const scafFade = forceShowScaffold ? 1.0 : (1.0 - easeIO((t - 0.68) / 0.28));

    container.traverse((obj) => {
      if (obj.userData.isCollider) {
        obj.visible = showColliders && childGrow > 0.25;
        return;
      }
      if (obj.isMesh || obj.isLineSegments) {
        if (obj.userData.isScaffold) {
          obj.visible = scafFade > 0.02;
          if (obj.material) {
            obj.material.transparent = true;
            obj.material.opacity = scafFade * 0.85;
          }
        } else {
          obj.visible = childGrow > 0.02;
          const base = obj.material?.userData?.baseOpacity ?? 1.0;
          if (obj.material && childGrow < 0.99) {
            obj.material.transparent = true;
            obj.material.opacity = base * childGrow;
          } else if (obj.material) {
            obj.material.transparent = base < 0.99;
            obj.material.opacity = base;
          }
        }
      }
    });
  }
}
