// Interactive Branching SVG Knowledge Graph Viewer (3 Real-Data DAG Lenses):
//   1. ONTOLOGY DAG (39 Stages grouped by Tier 1..10, real parent bridges)
//   2. TERMS.JSON DAG (44 Authored Transition Cards via real `from` edges, colour-coded by 10 grammar kinds)
//   3. LEAN 4 DEPENDENCY GRAPH (50 code-linked halls + 5 crimson user:// action-state chains + 164 standalone note)

import { STAGES } from './stages_data.js';

const KIND_COLORS = {
  form: '#f43f88',
  body: '#e61e34',
  name: '#e8e6de',
  design: '#f5b942',
  number: '#57d6e6',
  time: '#6fe0b8',
  chance: '#b088ff',
  rule: '#ff8a4c',
  relation: '#5aa6ff',
  measure: '#d8e068',
  decision: '#ff6699',
};

function esc(s) {
  return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
}

export function renderDagGraphOverlay(container, formalData, callbacks) {
  let subLens = container.dataset.subLens || 'ontology';

  const draw = () => {
    container.dataset.subLens = subLens;
    let svgHtml = '';
    let legendHtml = '';

    if (subLens === 'ontology') {
      svgHtml = buildOntologySvg();
      legendHtml = `
        <span><i style="background:#f43f88"></i>Direct progression</span>
        <span><i style="background:#f5b942"></i>Cross-act conceptual bridge (e.g. F005→F187, F059→F179)</span>
        <span><i style="background:#f5b942;border-radius:2px"></i>Design Threshold (F010–F012)</span>
        <span style="color:#9ba0b2">Click any node to jump directly to its 3D stage</span>
      `;
    } else if (subLens === 'terms') {
      svgHtml = buildTermsCardSvg(formalData);
      legendHtml = `
        <span><i style="background:#f43f88"></i>form</span>
        <span><i style="background:#e61e34"></i>body (extension/step/hand/tie)</span>
        <span><i style="background:#e8e6de"></i>name (association/config)</span>
        <span><i style="background:#57d6e6"></i>number / time / chance / rule / relation / decision</span>
        <span style="color:#9ba0b2">Click any card to compile live from terms.json</span>
      `;
    } else {
      svgHtml = buildLeanDagSvg(formalData);
      legendHtml = `
        <span><i style="background:#57d6e6"></i>Code-linked track (50 halls in AdaKnowledgeTree.lean)</span>
        <span><i style="background:#e61e34"></i>Hard user:// visitor action-state dependency (skipping halts later hall)</span>
        <span style="color:#9ba0b2">164 of 214 halls stand completely alone (not falsely chained)</span>
      `;
    }

    container.innerHTML = `
      <div style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:12px;">
        <div>
          <h2 style="font-size:17px;letter-spacing:0.06em;">BRANCHING KNOWLEDGE GRAPH (TRUE DAG · NO FAKE LINEAR CHAIN)</h2>
          <div style="font-size:11px;color:#9ba0b2;margin-top:3px;">Inspect real parent edges, cross-tower conceptual bridges, 44 authored grammar cards, and Lean 4 code dependencies.</div>
        </div>
        <div style="display:flex;gap:6px;flex-wrap:wrap;align-items:center;">
          <button class="dag-lens-btn ${subLens === 'ontology' ? 'primary' : ''}" data-lens="ontology">39-Stage Ontology DAG</button>
          <button class="dag-lens-btn ${subLens === 'terms' ? 'primary' : ''}" data-lens="terms">44-Card terms.json DAG</button>
          <button class="dag-lens-btn ${subLens === 'lean' ? 'primary' : ''}" data-lens="lean">Lean 4 Code + user:// DAG</button>
          <button id="btn-close-dag">← Back to 3D</button>
        </div>
      </div>
      <div class="dag-legend">${legendHtml}</div>
      <div class="dag-svg-wrap">${svgHtml}</div>
    `;

    container.querySelectorAll('.dag-lens-btn').forEach((b) => {
      b.addEventListener('click', () => { subLens = b.dataset.lens; draw(); });
    });
    const closeBtn = container.querySelector('#btn-close-dag');
    if (closeBtn) closeBtn.addEventListener('click', () => callbacks.onClose());

    // Wire clickable SVG nodes
    container.querySelectorAll('[data-stage-idx]').forEach((el) => {
      el.addEventListener('click', () => callbacks.onSelectStage(parseInt(el.dataset.stageIdx, 10)));
    });
    container.querySelectorAll('[data-term-name]').forEach((el) => {
      el.addEventListener('click', () => callbacks.onSelectTerm(el.dataset.termName));
    });
  };

  draw();
}

function buildOntologySvg() {
  // Group 39 stages horizontally by Tier (1..10) so strictly rising tiers read left -> right!
  const tiers = new Map();
  STAGES.forEach((st, idx) => {
    const tr = st.ontoTier || st.tier || 1;
    if (!tiers.has(tr)) tiers.set(tr, []);
    tiers.get(tr).push({ st, idx });
  });
  const colW = 166, rowH = 74, padX = 24, padY = 54;
  const maxRows = Math.max(...[...tiers.values()].map((a) => a.length));
  const W = padX * 2 + 10 * colW;
  const H = padY + maxRows * rowH + 34;

  const coords = {};
  for (let tr = 1; tr <= 10; tr++) {
    const list = tiers.get(tr) || [];
    const x = padX + (tr - 1) * colW;
    list.forEach(({ idx }, r) => {
      coords[idx] = { x, y: padY + r * rowH };
    });
  }

  let headers = '';
  for (let tr = 1; tr <= 10; tr++) {
    const x = padX + (tr - 1) * colW;
    headers += `<text x="${x + 68}" y="26" text-anchor="middle" fill="#9ba0b2" font-size="11" font-weight="700" letter-spacing="1">TIER ${tr}</text>`;
    headers += `<line x1="${x - 8}" y1="36" x2="${x - 8}" y2="${H - 12}" stroke="rgba(74,80,98,0.22)" stroke-dasharray="3,4"/>`;
  }

  let edges = '';
  STAGES.forEach((st, idx) => {
    const dst = coords[idx];
    for (const pIdx of (st.parents || [])) {
      const src = coords[pIdx];
      if (!src || !dst) continue;
      const x1 = src.x + 138, y1 = src.y + 24;
      const x2 = dst.x, y2 = dst.y + 24;
      const isJump = Math.abs(idx - pIdx) > 1;
      const stroke = isJump ? 'rgba(245,185,66,0.72)' : 'rgba(244,63,136,0.58)';
      const sw = isJump ? 1.8 : 1.5;
      const dx = Math.max(36, Math.abs(x2 - x1) * 0.45);
      // Same-tier vertical curve vs forward tier cubic bezier
      const path = Math.abs(src.x - dst.x) < 10
        ? `M ${src.x + 68} ${src.y + 48} C ${src.x + 68} ${src.y + 62}, ${dst.x + 68} ${dst.y - 12}, ${dst.x + 68} ${dst.y}`
        : `M ${x1} ${y1} C ${x1 + dx} ${y1}, ${x2 - dx} ${y2}, ${x2} ${y2}`;
      edges += `<path d="${path}" fill="none" stroke="${stroke}" stroke-width="${sw}" ${isJump ? 'stroke-dasharray="5,3"' : ''}/>`;
    }
  });

  let nodes = '';
  STAGES.forEach((st, idx) => {
    const { x, y } = coords[idx];
    const col = st.designThreshold ? KIND_COLORS.design : (KIND_COLORS[st.gramKind] || '#f43f88');
    nodes += `
      <g class="dag-node" data-stage-idx="${idx}" style="cursor:pointer">
        <rect x="${x}" y="${y}" width="138" height="48" rx="6" fill="#131620" stroke="${col}" stroke-width="1.5"/>
        <rect x="${x}" y="${y}" width="4" height="48" rx="2" fill="${col}"/>
        <text x="${x + 10}" y="${y + 17}" fill="${col}" font-size="9.5" font-weight="700">${esc(st.floorLabel)} · ${esc(st.designThreshold ? 'DESIGN' : (st.gramKind || '').toUpperCase())}</text>
        <text x="${x + 10}" y="${y + 32}" fill="#f2f0eb" font-size="10.5" font-weight="600">${esc(st.node.slice(0, 19))}</text>
        <text x="${x + 10}" y="${y + 43}" fill="#8a90a4" font-size="8.5">${esc(st.branch.slice(0, 22))}</text>
      </g>
    `;
  });

  return `<svg width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">${headers}${edges}${nodes}</svg>`;
}

function buildTermsCardSvg(formalData) {
  const terms = formalData.terms?.terms;
  if (!terms) return '<div style="padding:20px;color:#9ba0b2">terms.json still loading...</div>';
  const cardNames = Object.keys(terms).filter((k) => terms[k].card);
  const cardSet = new Set(cardNames);

  // Compute DAG depth over all terms so cards align horizontally by true derivation depth!
  const depthMemo = {};
  const getDepth = (k, seen = new Set()) => {
    if (depthMemo[k] !== undefined) return depthMemo[k];
    if (seen.has(k) || !terms[k]) return 0;
    seen.add(k);
    const parents = terms[k].from || [];
    if (parents.length === 0) return (depthMemo[k] = 0);
    const d = 1 + Math.max(...parents.map((p) => getDepth(p, new Set(seen))));
    return (depthMemo[k] = Math.min(d, 7));
  };

  const cols = new Map();
  for (const k of cardNames) {
    const d = getDepth(k);
    if (!cols.has(d)) cols.set(d, []);
    cols.get(d).push(k);
  }
  const maxDepth = Math.max(...cols.keys(), 1);
  const maxRows = Math.max(...[...cols.values()].map((a) => a.length), 1);
  const colW = 190, rowH = 62, padX = 24, padY = 48;
  const W = padX * 2 + (maxDepth + 1) * colW;
  const H = padY + maxRows * rowH + 28;

  const pos = {};
  for (let d = 0; d <= maxDepth; d++) {
    const arr = (cols.get(d) || []).sort();
    arr.forEach((k, r) => { pos[k] = { x: padX + d * colW, y: padY + r * rowH }; });
  }

  // Find nearest ancestor card for each card so indirect `from` edges still draw cleanly!
  const ancestorCards = (k, seen = new Set()) => {
    const out = new Set();
    for (const p of (terms[k]?.from || [])) {
      if (seen.has(p)) continue;
      seen.add(p);
      if (cardSet.has(p)) out.add(p);
      else for (const a of ancestorCards(p, seen)) out.add(a);
    }
    return [...out];
  };

  let headers = '';
  for (let d = 0; d <= maxDepth; d++) {
    headers += `<text x="${padX + d * colW + 78}" y="24" text-anchor="middle" fill="#9ba0b2" font-size="10.5" font-weight="700">DEPTH ${d}</text>`;
  }

  let edges = '';
  for (const k of cardNames) {
    const dst = pos[k];
    for (const p of ancestorCards(k)) {
      const src = pos[p];
      if (!src || !dst || src === dst) continue;
      const x1 = src.x + 158, y1 = src.y + 22;
      const x2 = dst.x, y2 = dst.y + 22;
      const dx = Math.max(28, Math.abs(x2 - x1) * 0.45);
      edges += `<path d="M ${x1} ${y1} C ${x1 + dx} ${y1}, ${x2 - dx} ${y2}, ${x2} ${y2}" fill="none" stroke="rgba(244,63,136,0.42)" stroke-width="1.4"/>`;
    }
  }

  let nodes = '';
  for (const k of cardNames) {
    const { x, y } = pos[k];
    const t = terms[k];
    const op = t.card?.op || 'term';
    const gKind = formalData.grammar?.operations?.[op]?.kind || 'form';
    const col = KIND_COLORS[gKind] || '#57d6e6';
    nodes += `
      <g class="dag-node" data-term-name="${esc(k)}" style="cursor:pointer">
        <rect x="${x}" y="${y}" width="158" height="44" rx="5" fill="#131620" stroke="${col}" stroke-width="1.4"/>
        <text x="${x + 9}" y="${y + 16}" fill="${col}" font-size="9" font-weight="700">${esc(op.toUpperCase())} · ${esc(gKind.toUpperCase())}</text>
        <text x="${x + 9}" y="${y + 30}" fill="#fff" font-size="10.5" font-weight="600">${esc(k)}</text>
        <text x="${x + 9}" y="${y + 40}" fill="#8a90a4" font-size="8.2">${esc((t.card?.formula || '').slice(0, 26))}</text>
      </g>
    `;
  }

  return `<svg width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">${headers}${edges}${nodes}</svg>`;
}

function buildLeanDagSvg(formalData) {
  const dag = formalData.leanDag;
  if (!dag || !dag.ok) return '<div style="padding:20px;color:#9ba0b2">Lean DAG still loading...</div>';

  // Lay out the real 4 code-linked clusters from formal/AdaKnowledgeTree.lean (tracksByHand) + 5 user:// crimson chains!
  const clusters = [
    { title: 'PRIMITIVES CLUSTER (F003–F012)', floors: [3, 4, 5, 6, 7, 8, 9, 11, 12], y: 54 },
    { title: 'TRANSFORMATION STAR HUB (F013 -> F014..F024)', floors: [13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24], y: 186 },
    { title: 'ML CHAINS (F178->182 & F183->186)', floors: [178, 179, 180, 181, 182, 183, 184, 185, 186], y: 318 },
    { title: 'FOUNDATIONS · QFEP · POST-CRISIS SPINE (F187->F213)', floors: [187, 189, 190, 191, 192, 193, 194, 195, 198, 203, 208, 209, 210, 211, 212, 213], y: 450 },
  ];

  const W = 1360, H = 560;
  const pos = {};
  const mapByFloor = {};
  for (const tr of (dag.tracks || [])) mapByFloor[tr.floor] = tr.map;
  for (const fl of (formalData.spine?.floors || [])) if (!mapByFloor[fl.floor]) mapByFloor[fl.floor] = fl.map;

  let svg = '';
  for (const cl of clusters) {
    svg += `<text x="20" y="${cl.y - 14}" fill="#9ba0b2" font-size="11" font-weight="700" letter-spacing="0.8">${esc(cl.title)}</text>`;
    const stepX = Math.min(118, (W - 60) / Math.max(1, cl.floors.length));
    cl.floors.forEach((f, i) => {
      pos[f] = { x: 20 + i * stepX, y: cl.y };
    });
  }

  // Draw direct code-dependency edges from tracksByHand (penultimate -> last in each shortest chain!)
  for (const tr of (dag.tracks || [])) {
    const ch = tr.chain || [];
    if (ch.length < 2) continue;
    const dstF = tr.floor;
    const srcF = ch[ch.length - 2];
    const s = pos[srcF], d = pos[dstF];
    if (!s || !d) continue;
    const x1 = s.x + 42, y1 = s.y + 44, x2 = d.x + 42, y2 = d.y + 44;
    const dip = Math.min(54, 18 + Math.abs(x2 - x1) * 0.14);
    svg += `<path d="M ${x1} ${y1} Q ${(x1 + x2) * 0.5} ${y1 + dip}, ${x2} ${y2}" fill="none" stroke="rgba(87,214,230,0.62)" stroke-width="1.6"/>`;
  }

  // Draw the 5 HARD user:// visitor action-state dependencies in bright crimson dashed arcs!
  for (const lv of (dag.leavings || [])) {
    for (const f of (lv.found_on || [])) {
      const s = pos[lv.left_floor], d = pos[f.floor];
      if (!s || !d) continue;
      const x1 = s.x + 42, y1 = s.y, x2 = d.x + 42, y2 = d.y;
      svg += `<path d="M ${x1} ${y1} Q ${(x1 + x2) * 0.5} ${Math.min(y1, y2) - 36}, ${x2} ${y2}" fill="none" stroke="#e61e34" stroke-width="2.2" stroke-dasharray="5,3"/>`;
    }
  }

  // Draw floor boxes
  for (const [fStr, p] of Object.entries(pos)) {
    const f = Number(fStr);
    const stageIdx = STAGES.findIndex((st) => f >= st.floorStart && f <= st.floorEnd);
    const label = (mapByFloor[f] || `F${f}`).replace(/^(Primitives|Trans|WaveFunctions|Foundations|SpeculativeComputation|CriticalAlgorithms|AdvancedLaboratory)_/, '').slice(0, 12);
    const isLeavingRoot = (dag.leavings || []).some((l) => l.left_floor === f && l.found_on.length > 0);
    const stroke = isLeavingRoot ? '#e61e34' : '#57d6e6';
    svg += `
      <g ${stageIdx >= 0 ? `data-stage-idx="${stageIdx}" style="cursor:pointer"` : ''}>
        <rect x="${p.x}" y="${p.y}" width="84" height="44" rx="5" fill="#131620" stroke="${stroke}" stroke-width="${isLeavingRoot ? 2 : 1.3}"/>
        <text x="${p.x + 7}" y="${p.y + 17}" fill="${stroke}" font-size="10" font-weight="700">F${String(f).padStart(3, '0')}</text>
        <text x="${p.x + 7}" y="${p.y + 32}" fill="#e8e6de" font-size="8.8">${esc(label)}</text>
      </g>
    `;
  }

  return `<svg width="${W}" height="${H}" viewBox="0 0 ${W} ${H}">${svg}</svg>`;
}
