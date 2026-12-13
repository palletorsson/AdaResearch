import { ACT_META, STAGES, hydrateAllFormalData } from './stages_data.js';
import { TowerContinuumEngine } from './continuum_engine.js';
import { TermsCompiler } from './terms_compiler.js';
import { renderDagGraphOverlay } from './dag_graph.js';
import { TFB_PRESETS } from './tile_fold_bend_lab.js';
import { PATTERN_PRESETS } from './pattern_logic_lab.js';

const ALL_TFB_PRESETS = [...TFB_PRESETS, ...PATTERN_PRESETS];

const canvas = document.getElementById('gl-canvas');
const treeScroll = document.getElementById('tree-scroll');
const spineStatusEl = document.getElementById('spine-status');
const modeTabs = document.querySelectorAll('.mode-tab');
const termsFilterBar = document.getElementById('terms-filter-bar');
const termSearch = document.getElementById('term-search');
const btnCardsOnly = document.getElementById('btn-cards-only');
const btnAllTerms = document.getElementById('btn-all-terms');
const auditOverlay = document.getElementById('audit-overlay');
const dagOverlay = document.getElementById('dag-overlay');
const shtukaBar = document.getElementById('shtuka-bar');
const slW = document.getElementById('sl-w');
const slV = document.getElementById('sl-v');
const slTw = document.getElementById('sl-tw');
const valW = document.getElementById('val-w');
const valV = document.getElementById('val-v');
const valTw = document.getElementById('val-tw');
const btnShAuto = document.getElementById('btn-sh-auto');
const tfbBar = document.getElementById('tfb-bar');
const slTfbK = document.getElementById('sl-tfb-k');
const slTfbFold = document.getElementById('sl-tfb-fold');
const valTfbK = document.getElementById('val-tfb-k');
const valTfbFold = document.getElementById('val-tfb-fold');
const btnTfbBreathe = document.getElementById('btn-tfb-breathe');
const btnTfbRings = document.getElementById('btn-tfb-rings');
const tfbCurvRows = document.getElementById('tfb-curv-rows');
const tfbPatRows = document.getElementById('tfb-pat-rows');
const btnPatScaffold = document.getElementById('btn-pat-scaffold');
const btnPatStrapwork = document.getElementById('btn-pat-strapwork');
const btnPatSeed = document.getElementById('btn-pat-seed');
const btnPatGen = document.getElementById('btn-pat-gen');

const banFloor = document.getElementById('ban-floor');
const banTier = document.getElementById('ban-tier');
const banKind = document.getElementById('ban-kind');
const banAxis = document.getElementById('ban-axis');
const banDesign = document.getElementById('ban-design');
const banEdge = document.getElementById('ban-edge');
const banTech = document.getElementById('ban-tech');
const banDesc = document.getElementById('ban-desc');
const dagChips = document.getElementById('dag-chips');
const filterPill = document.getElementById('filter-pill');
const filterText = document.getElementById('filter-text');
const liveReadout = document.getElementById('live-readout');
const scrubber = document.getElementById('scrubber');
const stageCounter = document.getElementById('stage-counter');

const btnPrev = document.getElementById('btn-prev');
const btnPlay = document.getElementById('btn-play');
const btnNext = document.getElementById('btn-next');
const btnSpeed = document.getElementById('btn-speed');
const btnScaffold = document.getElementById('btn-scaffold');
const btnColliders = document.getElementById('btn-colliders');
const btnFilter = document.getElementById('btn-filter');
const btnOrbit = document.getElementById('btn-orbit');
const btnRec = document.getElementById('btn-rec');

const engine = new TowerContinuumEngine(canvas);
const compiler = new TermsCompiler();

// Shared state
let formalData = { spine: null, terms: null, grammar: null, ontology: null, leanDag: null };
let activeMode = 'continuum'; // 'continuum' | 'terms' | 'audit'
let playing = true;
let speedIdx = 1;
const SPEEDS = [0.5, 1.0, 2.0];
const BASE_STAGE_SEC = 4.0;

// Continuum mode state
let globalProgress = 0.0;
let lastContinuumStage = -1;
const continuumEls = [];

// Live terms.json compiler state
let cardsOnly = true;
let termList = [];
let activeTermName = 'black_point';
let termPhase = 0.52;
let forceShowScaffold = false;
let showColliders = true;
let childrenIndex = {};

// Live TILE · FOLD · BEND lab state
let activeTfbPreset = 'k6';

// Parse URL params for deep links (?mode=continuum&stage=11&t=0.65&play=0 | ?mode=terms&term=plank&t=0.5 | ?mode=tfb&preset=k7 | ?mode=audit)
const params = new URLSearchParams(window.location.search);
if (params.has('mode')) activeMode = params.get('mode');
if (params.has('stage')) {
  const s = Math.max(0, Math.min(STAGES.length - 1, parseInt(params.get('stage'), 10) || 0));
  const lt = Math.max(0, Math.min(0.999, parseFloat(params.get('t') ?? '0.5') || 0));
  globalProgress = s + lt;
}
if (params.has('term')) {
  activeTermName = params.get('term');
  if (params.has('t')) termPhase = Math.max(0, Math.min(1, parseFloat(params.get('t')) || 0.5));
}
if (params.get('play') === '0') {
  playing = false;
  btnPlay.textContent = '▶ Play';
}
if (params.get('orbit') === '0') {
  engine.autoOrbit = false;
  btnOrbit.textContent = 'Auto-Orbit: OFF';
  btnOrbit.classList.remove('active-toggle');
}
if (params.get('scaffold') === '1') {
  forceShowScaffold = true;
  btnScaffold.textContent = 'Scaffold: PINNED ON';
  btnScaffold.classList.add('active-toggle');
}
if (params.has('lens')) dagOverlay.dataset.subLens = params.get('lens');
if (params.has('preset')) activeTfbPreset = params.get('preset');
if (params.has('embed')) {
  engine.tfbLab.autoBreathe = false;
  engine.tfbLab.foldAmount = Math.max(0, Math.min(1, parseFloat(params.get('embed')) || 1));
}
if (params.has('w') || params.has('v') || params.has('tw')) {
  engine.shtuka6D.manual = true;
  if (params.has('w')) engine.shtuka6D.w = parseFloat(params.get('w')) || 0;
  if (params.has('v')) engine.shtuka6D.v = parseFloat(params.get('v')) || 0;
  if (params.has('tw')) engine.shtuka6D.twist = parseFloat(params.get('tw')) || 0;
}

function badgeClassFor(st) {
  if (st.designThreshold) return 'design';
  if (st.gramKind === 'body') return 'body';
  if (st.gramKind === 'name') return 'name';
  if (st.gramKind === 'form') return 'form';
  return 'other';
}

function buildContinuumSidebar() {
  treeScroll.innerHTML = '';
  continuumEls.length = 0;

  for (const act of ACT_META) {
    const head = document.createElement('div');
    head.className = 'act-heading';
    head.innerHTML = `<span>${act.name}</span><span>${act.floors}</span>`;
    treeScroll.appendChild(head);

    STAGES.forEach((st, idx) => {
      if (st.act !== act.id) return;
      const el = document.createElement('div');
      el.className = 'tree-node';
      const bCls = badgeClassFor(st);
      const bTxt = st.designThreshold ? 'DESIGN' : (st.gramKind || st.kind).toUpperCase();
      el.innerHTML = `
        <span class="node-dot"></span>
        <div class="node-body">
          <div class="node-row1">
            <span class="node-title">${st.floorLabel} · ${st.node}</span>
            <span class="badge ${bCls}">${bTxt}</span>
          </div>
          <div class="node-sub">${st.branch}</div>
        </div>
      `;
      el.addEventListener('click', () => {
        globalProgress = idx + 0.01;
        syncContinuumUI(true);
      });
      treeScroll.appendChild(el);
      continuumEls[idx] = el;
    });
  }
}

function buildTermsSidebar() {
  treeScroll.innerHTML = '';
  if (!formalData.terms || !formalData.terms.terms) {
    treeScroll.innerHTML = '<div style="padding:14px;color:#9ba0b2">Loading terms.json...</div>';
    return;
  }
  const q = termSearch.value.trim().toLowerCase();
  const termsDict = formalData.terms.terms;
  const keys = Object.keys(termsDict);

  // Order authored cards first by chapter order
  const chapOrder = formalData.terms.chapters || [];
  const filtered = keys.filter((k) => {
    const t = termsDict[k];
    if (cardsOnly && !t.card) return false;
    if (!q) return true;
    return k.toLowerCase().includes(q)
      || String(t.chapter || '').toLowerCase().includes(q)
      || String(t.card?.formula || '').toLowerCase().includes(q)
      || String(t.card?.op || '').toLowerCase().includes(q);
  }).sort((a, b) => {
    const ca = chapOrder.indexOf(termsDict[a].chapter);
    const cb = chapOrder.indexOf(termsDict[b].chapter);
    if (ca !== cb) return (ca < 0 ? 999 : ca) - (cb < 0 ? 999 : cb);
    return a.localeCompare(b);
  });

  termList = filtered;
  const activeDef = termsDict[activeTermName];
  const activeParents = new Set(activeDef?.from || []);

  let curChap = '';
  for (const k of filtered) {
    const t = termsDict[k];
    const ch = t.chapter || 'other';
    if (ch !== curChap) {
      curChap = ch;
      const head = document.createElement('div');
      head.className = 'act-heading';
      head.innerHTML = `<span>${ch.toUpperCase()}</span><span>${t.card ? 'CARD' : 'TERM'}</span>`;
      treeScroll.appendChild(head);
    }
    const el = document.createElement('div');
    el.className = 'tree-node';
    if (k === activeTermName) el.classList.add('active');
    else if (activeParents.has(k)) el.classList.add('is-parent');

    const op = t.card?.op || t.build?.op || t.build?.p || 'term';
    const opMeta = formalData.grammar?.operations?.[op];
    const gKind = opMeta?.kind || 'form';
    const bCls = ['form', 'body', 'name'].includes(gKind) ? gKind : 'other';
    el.innerHTML = `
      <span class="node-dot"></span>
      <div class="node-body">
        <div class="node-row1">
          <span class="node-title">${k}</span>
          <span class="badge ${bCls}">${op}</span>
        </div>
        <div class="node-sub">${t.card?.formula || (t.from?.length ? 'from: ' + t.from.join(', ') : 'primitive root')}</div>
      </div>
    `;
    el.addEventListener('click', () => selectTerm(k, true));
    treeScroll.appendChild(el);
  }
}

function updateFilterPill() {
  const amt = engine.chromaAmount;
  if (amt > 0.95) {
    filterPill.classList.remove('open');
    filterText.textContent = 'PRE-F031 CHROMA GATE · ACTIVE';
  } else if (amt > 0.05) {
    filterPill.classList.add('open');
    filterText.textContent = `F031 CHROMA GATE · BLOOMING (${Math.round((1 - amt) * 100)}%)`;
  } else {
    filterPill.classList.add('open');
    filterText.textContent = 'F031+ FULL SPECTRUM · OPEN';
  }
}

function syncContinuumUI(force = false) {
  const s = Math.max(0, Math.min(STAGES.length - 1, Math.floor(globalProgress)));
  const lt = globalProgress - s;
  const st = STAGES[s];

  engine.evaluate(s, lt);
  scrubber.value = globalProgress.toFixed(3);
  stageCounter.textContent = `STAGE ${String(s + 1).padStart(2, '0')} / ${STAGES.length} · ${Math.round(lt * 100)}%`;
  liveReadout.textContent = engine.liveReadout;
  updateFilterPill();

  // Show interactive 6D PrefabManifold6D sliders automatically on Stage 38 (F195-F210)!
  const is6D = (activeMode === 'continuum' && s === STAGES.length - 1);
  shtukaBar.classList.toggle('visible', is6D);
  if (is6D) {
    slW.value = engine.shtuka6D.w.toFixed(2); valW.textContent = engine.shtuka6D.w.toFixed(2);
    slV.value = engine.shtuka6D.v.toFixed(2); valV.textContent = engine.shtuka6D.v.toFixed(2);
    slTw.value = engine.shtuka6D.twist.toFixed(2); valTw.textContent = engine.shtuka6D.twist.toFixed(2);
    btnShAuto.classList.toggle('active-toggle', !engine.shtuka6D.manual);
  }

  if (s !== lastContinuumStage || force) {
    lastContinuumStage = s;
    banFloor.textContent = `${st.floorLabel}  ·  ${st.node.toUpperCase()}`;
    const tierNum = st.ontoTier || st.tier || 1;
    banTier.textContent = `TIER ${tierNum} / 10`;
    banKind.textContent = `${(st.gramKind || st.kind).toUpperCase()} · ${st.op}`;
    banKind.className = `pill ${st.kind === 'GIVEN' ? 'given' : 'deriv'}`;
    banAxis.textContent = `AXIS ${st.axis}`;
    if (st.designThreshold) {
      banDesign.style.display = 'inline-block';
      banDesign.textContent = st.designThreshold;
    } else {
      banDesign.style.display = 'none';
    }
    banEdge.textContent = st.edge;
    banTech.textContent = st.ontoFormula ? `${st.ontoFormula}   [${st.ontoConcept || st.tech}]` : st.tech;
    banDesc.textContent = st.handoff;

    // Clickable REAL parent DAG chips + active ontological waivers + direct jump into live terms.json compiler!
    dagChips.innerHTML = '';
    if (st.parents && st.parents.length > 0) {
      const lbl = document.createElement('span');
      lbl.className = 'ban-label';
      lbl.textContent = 'REAL PARENTS:';
      dagChips.appendChild(lbl);
      for (const pIdx of st.parents) {
        const pst = STAGES[pIdx];
        if (!pst) continue;
        const chip = document.createElement('span');
        chip.className = 'dag-chip parent';
        chip.textContent = `↑ ${pst.floorLabel} ${pst.node}`;
        chip.addEventListener('click', () => { globalProgress = pIdx + 0.01; syncContinuumUI(true); });
        dagChips.appendChild(chip);
      }
    }
    // Show active formal waivers from ontological_introduction_table.json (hover to read ok_because!)
    const waivers = (st.activeWaivers || []).slice(0, 2);
    for (const w of waivers) {
      const wc = document.createElement('span');
      wc.className = 'dag-chip';
      wc.style.borderColor = 'rgba(87, 214, 230, 0.55)';
      wc.style.color = '#9ceaf5';
      wc.title = `${w.id} (${w.category}): ${w.ok_because}`;
      wc.textContent = `⚖ ${w.id.replace(/^W\d+_/, '').toLowerCase().replace(/_/g, ' ')}`;
      wc.addEventListener('click', () => switchMode('audit'));
      dagChips.appendChild(wc);
    }
    if (st.termHint && formalData.terms?.terms?.[st.termHint]) {
      const j = document.createElement('span');
      j.className = 'dag-chip jump';
      j.textContent = `⚙ Compile "${st.termHint}" →`;
      j.addEventListener('click', () => {
        activeTermName = st.termHint;
        switchMode('terms');
      });
      dagChips.appendChild(j);
    }

    const parentSet = new Set(st.parents || []);
    continuumEls.forEach((el, idx) => {
      if (!el) return;
      el.classList.toggle('active', idx === s);
      el.classList.toggle('is-parent', parentSet.has(idx));
      el.classList.toggle('done', idx < s && !parentSet.has(idx));
    });
    if (continuumEls[s]) continuumEls[s].scrollIntoView({ block: 'nearest' });
  }
}

function selectTerm(termName, resetPhase = false) {
  if (!formalData.terms?.terms?.[termName]) return;
  activeTermName = termName;
  if (resetPhase) termPhase = 0.02;

  const tdef = formalData.terms.terms[termName];
  const res = compiler.compileInto(termName, engine.termsGroup);

  // Determine chroma gate auto state based on term chapter (pre-color chapters stay Pre-F031 mono+pink!)
  const preColorChapters = new Set(['point', 'line', 'association', 'triangle', 'solid', 'assemblage', 'transformation', 'array', 'logic', 'care_unit']);
  const autoAmt = preColorChapters.has(tdef.chapter) ? 1.0 : 0.0;
  engine.setChromaOverride(autoAmt);
  updateFilterPill();

  const op = tdef.card?.op || tdef.build?.op || tdef.build?.p || 'term';
  const opInfo = formalData.grammar?.operations?.[op];
  const gKind = opInfo?.kind || 'form';

  banFloor.textContent = `TERM · ${termName.toUpperCase()}`;
  banTier.textContent = `TERMS.JSON`;
  banKind.textContent = `${gKind.toUpperCase()} · op: ${op}`;
  banKind.className = `pill ${gKind === 'body' || gKind === 'form' ? 'deriv' : 'given'}`;
  banAxis.textContent = `CHAPTER: ${tdef.chapter || '?'}`;
  if (tdef.card?.axes?.length) {
    banDesign.style.display = 'inline-block';
    banDesign.textContent = `AXIS ${tdef.card.axes.join(', ')}`;
  } else {
    banDesign.style.display = 'none';
  }
  banEdge.textContent = tdef.card?.formula || tdef.expr || termName;
  banTech.textContent = `meshes=${res.stats.meshCount} · scaffold_parts=${res.stats.scaffoldCount} · colliders=${res.stats.colliderCount} · real_span=${res.stats.realSpanM.toFixed(2)}m`;
  banDesc.textContent = tdef.card?.motive
    ? `${tdef.card.motive}${tdef.card.said ? '  [' + tdef.card.said + ']' : ''}`
    : (tdef.expr || 'Compiled live from commons/modular/terms.json');

  // Clickable real DAG parents (`from`) AND children!
  dagChips.innerHTML = '';
  const parents = tdef.from || [];
  if (parents.length > 0) {
    const lbl = document.createElement('span');
    lbl.className = 'ban-label';
    lbl.textContent = 'FROM (PARENTS):';
    dagChips.appendChild(lbl);
    for (const p of parents) {
      const chip = document.createElement('span');
      chip.className = 'dag-chip parent';
      chip.textContent = `↑ ${p}`;
      chip.addEventListener('click', () => {
        if (!formalData.terms.terms[p]?.card) { cardsOnly = false; updateTermsFilterButtons(); }
        selectTerm(p, true);
      });
      dagChips.appendChild(chip);
    }
  } else {
    const rootLbl = document.createElement('span');
    rootLbl.className = 'ban-label';
    rootLbl.textContent = 'ROOT PRIMITIVE (from: [])';
    dagChips.appendChild(rootLbl);
  }
  const kids = (childrenIndex[termName] || []).slice(0, 6);
  if (kids.length > 0) {
    const lbl = document.createElement('span');
    lbl.className = 'ban-label';
    lbl.style.marginLeft = '8px';
    lbl.textContent = 'USED BY:';
    dagChips.appendChild(lbl);
    for (const ch of kids) {
      const chip = document.createElement('span');
      chip.className = 'dag-chip';
      chip.textContent = `↓ ${ch}`;
      chip.addEventListener('click', () => {
        if (!formalData.terms.terms[ch]?.card) { cardsOnly = false; updateTermsFilterButtons(); }
        selectTerm(ch, true);
      });
      dagChips.appendChild(chip);
    }
  }

  buildTermsSidebar();
  syncTermPhase();
}

function buildTfbSidebar() {
  treeScroll.innerHTML = '';
  const groups = [
    { name: '1. ANGLE DEFECT SPECTRUM (K > 0 · K = 0 · K < 0)', items: TFB_PRESETS.filter((p) => p.submode === 'vertex') },
    { name: '2. TOPOLOGICAL INTEGER PROOFS (LEAN 4)', items: TFB_PRESETS.filter((p) => p.submode !== 'vertex') },
    { name: '3. PATTERN LOGIC & MOORISH CARPETS', items: PATTERN_PRESETS },
  ];
  for (const grp of groups) {
    const head = document.createElement('div');
    head.className = 'act-heading';
    head.innerHTML = `<span>${grp.name}</span><span>${grp.items === PATTERN_PRESETS ? 'LOGIC' : 'ℤ'}</span>`;
    treeScroll.appendChild(head);
    for (const p of grp.items) {
      const el = document.createElement('div');
      el.className = 'tree-node' + (p.id === activeTfbPreset ? ' active' : '');
      let bCls = 'design';
      let bTxt = 'ℤ';
      if (p.submode === 'vertex') {
        bCls = p.k < 6 ? 'body' : (p.k === 6 ? 'name' : 'other');
        bTxt = p.k < 6 ? `+${6 - p.k}` : (p.k === 6 ? '0' : `${6 - p.k}`);
      } else if (p.submode === 'torus') {
        bTxt = 'χ=0';
      } else if (p.submode === 'pattern') {
        bCls = p.kind === 'girih' ? 'design' : (p.kind === 'hex' ? 'other' : 'form');
        bTxt = p.kind === 'girih' ? 'φ' : (p.kind === 'truchet' ? 'C¹' : (p.kind === 'hex' ? 'p6m' : 'JSON'));
      }
      el.innerHTML = `
        <span class="node-dot"></span>
        <div class="node-body">
          <div class="node-row1">
            <span class="node-title">${p.label}</span>
            <span class="badge ${bCls}">${bTxt}</span>
          </div>
          <div class="node-sub">${p.regime}</div>
        </div>
      `;
      el.addEventListener('click', () => selectTfbPreset(p.id));
      treeScroll.appendChild(el);
    }
  }
}

function selectTfbPreset(presetId) {
  activeTfbPreset = presetId;
  const patP = PATTERN_PRESETS.find((x) => x.id === presetId);
  const isPat = Boolean(patP);
  tfbCurvRows.style.display = isPat ? 'none' : 'block';
  tfbPatRows.style.display = isPat ? 'block' : 'none';

  let p;
  if (isPat) {
    p = patP;
    engine.setMode('pattern');
    engine.patternLab.kind = p.kind;
    engine.patternLab.rebuild(engine.patternLab._time);
  } else {
    engine.setMode('tfb');
    p = engine.tfbLab.setPreset(presetId);
  }
  engine.setChromaOverride(0.0); // Full colour so +K pink / 0 bone / -K cyan & Moorish strapwork read clearly!
  updateFilterPill();

  banFloor.textContent = p.floor;
  banTier.textContent = isPat ? 'PATTERN LOGIC' : 'TILE · FOLD · BEND';
  banKind.textContent = p.regime;
  banKind.className = `pill ${isPat ? 'deriv' : (p.k < 6 ? 'deriv' : (p.submode === 'vertex' && p.k === 6 ? 'given' : 'axis'))}`;
  banAxis.textContent = p.defect;
  banDesign.style.display = 'inline-block';
  banDesign.textContent = isPat ? 'SCAFFOLD ↔ STRAPWORK' : 'LEAN 4 PROVED';
  banEdge.textContent = p.formula;
  banTech.textContent = isPat
    ? 'commons/patterns/ + commons/pattern_grammar/ + Penrose P3 Girih inflation (36°/72°)'
    : 'formal/TileFoldBendLaws.lean (LEAN_EXIT=0, zero sorry) · grammar.json: fold + sweep + times + tie';
  banDesc.textContent = p.note;

  dagChips.innerHTML = '';
  const laws = isPat
    ? ['C¹ edge-port continuity', 'Jordan 2-color parity', 'crystallographic_restriction', '5-fold -> Girih/Penrose φ']
    : [
        'exactly_five_platonic_folds',
        'exactly_three_flat_tilings',
        'infinitely_many_hyperbolic_bends',
        'every_integer_is_a_fold_tile_bend_mesh',
        'discrete_gauss_bonnet',
        'crystallographic_restriction',
      ];
  const lbl = document.createElement('span');
  lbl.className = 'ban-label';
  lbl.textContent = isPat ? 'PATTERN LAWS:' : 'KERNEL LAWS:';
  dagChips.appendChild(lbl);
  for (const lw of laws) {
    const ch = document.createElement('span');
    ch.className = 'dag-chip';
    ch.style.borderColor = 'rgba(244, 63, 136, 0.5)';
    ch.textContent = `⊢ ${lw}`;
    ch.addEventListener('click', () => switchMode('audit'));
    dagChips.appendChild(ch);
  }
  syncTfbUI();
  buildTfbSidebar();
}

function syncTfbUI() {
  const isPat = PATTERN_PRESETS.some((x) => x.id === activeTfbPreset);
  if (isPat) {
    const pl = engine.patternLab;
    btnPatScaffold.textContent = `Tile Scaffold: ${pl.showScaffold ? 'ON' : 'OFF'}`;
    btnPatScaffold.classList.toggle('active-toggle', pl.showScaffold);
    btnPatStrapwork.textContent = `Continuous Strapwork: ${pl.showStrapwork ? 'ON' : 'OFF'}`;
    btnPatStrapwork.classList.toggle('active-toggle', pl.showStrapwork);
    btnPatGen.textContent = `Girih Gen: ${pl.girihGen}`;
    stageCounter.textContent = pl.kind === 'girih' ? `GIRIH GEN ${pl.girihGen}` : (pl.kind === 'repo' ? `REPO CARPET ${pl.repoIdx + 1}/6` : `SEED ${pl.seed}`);
    liveReadout.textContent = pl.liveReadout;
    return;
  }
  const lab = engine.tfbLab;
  const d = 6 - lab.k;
  const dStr = d > 0 ? `+${d}` : `${d}`;
  slTfbK.value = String(lab.k);
  valTfbK.textContent = `${lab.k} (d = ${dStr})`;
  slTfbFold.value = lab.foldAmount.toFixed(2);
  valTfbFold.textContent = `${Math.round(lab.foldAmount * 100)}%`;
  btnTfbBreathe.textContent = `Auto-Morph: ${lab.autoBreathe ? 'ON' : 'OFF'}`;
  btnTfbBreathe.classList.toggle('active-toggle', lab.autoBreathe);
  btnTfbRings.textContent = `2-Ring Complex: ${lab.showGhost ? 'ON' : 'OFF'}`;
  btnTfbRings.classList.toggle('active-toggle', lab.showGhost);
  scrubber.value = lab.foldAmount.toFixed(3);
  stageCounter.textContent = lab.submode === 'integers'
    ? `ℤ SUM = ${lab.totalIntDefect() > 0 ? '+' : ''}${lab.totalIntDefect()}`
    : (lab.submode === 'torus' ? 'TORUS · χ = 0' : `{3,${lab.k}} · d = ${dStr}`);
  liveReadout.textContent = lab.liveReadout;
}

function syncTermPhase() {
  compiler.applyPhase(engine.termsGroup, termPhase, forceShowScaffold, showColliders);
  scrubber.value = termPhase.toFixed(3);
  const beat = termPhase < 0.35
    ? 'BEAT 1: SCAFFOLD & PARENTS'
    : (termPhase < 0.72 ? 'BEAT 2: CHILD BUILT + COLLIDERS' : (forceShowScaffold ? 'BEAT 3: SCAFFOLD PINNED ON' : 'BEAT 3: SCAFFOLD REMOVED (STANDS ALONE)'));
  stageCounter.textContent = `BUILD PHASE · ${Math.round(termPhase * 100)}%`;
  liveReadout.textContent = `${activeTermName} · ${beat} · span ${compiler.stats.realSpanM.toFixed(2)} m`;
}

function renderAuditOverlay() {
  const dag = formalData.leanDag;
  const onto = formalData.ontology;
  if (!dag || !dag.ok) {
    auditOverlay.innerHTML = '<h2>Loading live Lean 4 DAG &amp; Ontological Audit...</h2>';
    return;
  }
  const givensList = (dag.givens || []).map((g) => `<li><code>${g.name}</code> — first used on <code>F${String(g.floor).padStart(3, '0')} ${g.map}</code></li>`).join('');
  const leaveList = (dag.leavings || []).filter((l) => l.found_on.length > 0).map((l) => {
    const finds = l.found_on.map((f) => `F${String(f.floor).padStart(3, '0')} ${f.map}`).join(', ');
    return `<li><code>${l.file}</code> — left on <b>F${String(l.left_floor).padStart(3, '0')} ${l.left_map}</b> → loaded on <b>${finds}</b></li>`;
  }).join('');
  const anomList = (dag.works_anomalies || []).map((a) => `<li><b>${a.category}:</b> <code>${a.name}</code> (${a.detail})</li>`).join('');
  const waiverCount = onto?.declared_waivers?.length ?? 12;
  const conceptCount = onto?.introduction_rules?.length ?? 33;
  const waiverList = (onto?.declared_waivers || []).map((w) =>
    `<li><code>${w.id}</code> (<code>F${String(w.scope_floors[0]).padStart(3,'0')}–F${String(w.scope_floors[1]).padStart(3,'0')}</code> · <b>${w.category}</b>): ${w.ok_because}</li>`
  ).join('');

  const ga = dag.grammar_audit || { ok: false, summary: 'unavailable', violations: [], disagreements: [], unread_words: '' };
  const gaViolHtml = (ga.violations || []).map((v) => `<li><code>VIOLATION:</code> ${v}</li>`).join('') || '<li>0 earned/spine violations</li>';
  const gaDisHtml = (ga.disagreements || []).slice(0, 6).map((d) => `<li>${d}</li>`).join('');

  auditOverlay.innerHTML = `
    <div style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:12px;">
      <div>
        <h2 style="font-size:18px;letter-spacing:0.06em;">TRUTH AUDIT · KERNEL-CHECKED DEPENDENCY GRAPH</h2>
        <div style="font-size:11.5px;color:#9ba0b2;margin-top:3px;">Read live from <code>formal/AdaKnowledgeTree.lean</code>, <code>commons/modular/grammar.json</code>, and <code>commons/data/ontological_introduction_table.json</code></div>
      </div>
      <button class="primary" id="btn-close-audit">← Back to 3D Stage</button>
    </div>

    <div class="stat-row">
      <div class="stat-box"><div class="num">${dag.total_halls}</div><div class="lbl">TOWER HALLS</div></div>
      <div class="stat-box"><div class="num">${dag.alone_count}</div><div class="lbl">STANDALONE HALLS</div></div>
      <div class="stat-box"><div class="num">${dag.linked_count}</div><div class="lbl">CODE-LINKED HALLS</div></div>
      <div class="stat-box"><div class="num">${dag.givens.length}</div><div class="lbl">LEAN ENGINE/REPO GIVENS</div></div>
      <div class="stat-box"><div class="num">${conceptCount} / ${waiverCount}</div><div class="lbl">CONCEPTS / WAIVERS</div></div>
    </div>

    <div class="audit-grid">
      <div class="audit-card warn">
        <h3>1. MISSING OPERATOR &amp; DESIGN HINGE (F009 → F012)</h3>
        <p>${dag.missing_grammar_op}</p>
        <ul>
          <li><b>F009 Columns:</b> <code>sweep(closed polygon, line)</code> — solid extrusion (genus 0).</li>
          <li><b>F010 Profiles (Design I):</b> <code>sweep(free 2D curve r(y), circle)</code> — geometry stops forcing the shape; free silhouette choice enters.</li>
          <li><b>F011 Portals (Design II):</b> <code>sweep(hollow ∩ / O profile, rail / repeated rings)</code> — topology jumps <b>genus 0 → 1</b> and void is scaled to a human body.</li>
          <li><b>F012 Melencolia (Design III):</b> <code>assemblage</code> — intentional spatial composition of primitives into a place.</li>
        </ul>
      </div>

      <div class="audit-card warn">
        <h3>2. REAL BREAKS &amp; ANOMALIES (NOT HIDDEN)</h3>
        <ul>
          ${anomList}
          <li><b>ORDER ANOMALY:</b> ${dag.order_anomaly}</li>
          <li><b>UNPLACED CARD:</b> <code>pallet_sorted</code> (43 of 44 cards placed in timeline).</li>
        </ul>
      </div>

      <div class="audit-card">
        <h3>3. REAL VISITOR ACTION-STATE CHAINS (user://)</h3>
        <p>Lean theorem <code>pass_one_hall_and_a_later_one_stops</code> proves skipping any of these floors genuinely halts a later floor:</p>
        <ul>${leaveList}</ul>
      </div>

      <div class="audit-card">
        <h3>4. THE 14 KERNEL-PROVED GIVENS</h3>
        <p>Names the tower uses that no tutorial prints (proved necessary by <code>closed_iff_anomalies_given</code>):</p>
        <ul>${givensList}</ul>
      </div>

      <div class="audit-card warn" style="grid-column: 1 / -1;">
        <h3>6. LIVE tools/grammar.py check AUDIT (${ga.summary || 'checking'})</h3>
        <ul>
          ${gaViolHtml}
          <li><b>Card vs. Expression Disagreements (${(ga.disagreements || []).length}):</b><ul>${gaDisHtml}</ul></li>
          <li><b>Unread Expression Words (31):</b> <code>${(ga.unread_words || '').slice(0, 260)}</code></li>
        </ul>
      </div>

      <div class="audit-card" style="grid-column: 1 / -1;">
        <h3>7. TILE · FOLD · BEND &amp; INTEGER QUANTIZATION (formal/TileFoldBendLaws.lean · LEAN_EXIT=0)</h3>
        <p>Kernel-checked in Core Lean 4 (zero Mathlib, zero <code>sorry</code>) alongside <code>fold</code> &amp; <code>sweep</code> now formalized in <code>commons/modular/grammar.json</code>:</p>
        <ul>
          <li><code>exactly_five_platonic_folds</code> &amp; <code>exactly_three_flat_tilings</code> &amp; <code>infinitely_many_hyperbolic_bends</code>: Δ(p,q) = 4 − (p−2)(q−2) partitions all regular {p,q} into 5 folds (K&gt;0), 3 flat tilings (K=0), and ∞ hyperbolic bends (K&lt;0).</li>
          <li><code>every_integer_is_a_fold_tile_bend_mesh</code>: Every signed integer <code>z ∈ ℤ</code> is realized physically as a mesh of <code>{5 (+1 fold), 6 (0 tile), 7 (−1 bend)}</code> vertices; gluing meshes is integer addition (<code>totalDefect_append</code>) and <code>fold_and_bend_cancel_to_tile</code> gives exact additive inverses.</li>
          <li><code>discrete_gauss_bonnet</code>: On any closed triangulated surface, continuous bending locks total defect to an exact integer multiple of 6: <code>∑(6 − deg v) = 6·χ</code> (<code>sphere_requires_fold</code>, <code>torus_balances_fold_and_bend</code>, <code>higher_genus_requires_hyperbolic_bend</code>).</li>
          <li><code>crystallographic_restriction</code>: Flat 2D lattice tiling forces rotation matrix trace <code>2 cos(2π/n) ∈ {-2,-1,0,1,2} ⊂ ℤ</code>, selecting exclusively orders <code>{1, 2, 3, 4, 6}</code> (<code>F044 Symmetry_Seventeen</code>).</li>
        </ul>
      </div>

      <div class="audit-card" style="grid-column: 1 / -1;">
        <h3>5. ALL ${waiverCount} DECLARED ONTOLOGICAL WAIVERS (commons/data/ontological_introduction_table.json)</h3>
        <p>Legitimate early uses explicitly justified rather than hidden:</p>
        <ul>${waiverList}</ul>
      </div>
    </div>
  `;
  document.getElementById('btn-close-audit').addEventListener('click', () => switchMode('continuum'));
}

function updateTermsFilterButtons() {
  btnCardsOnly.classList.toggle('active-toggle', cardsOnly);
  btnAllTerms.classList.toggle('active-toggle', !cardsOnly);
}

function switchMode(mode) {
  activeMode = mode;
  modeTabs.forEach((b) => b.classList.toggle('active', b.dataset.mode === mode));
  auditOverlay.classList.toggle('visible', mode === 'audit');
  dagOverlay.classList.toggle('visible', mode === 'dag');
  termsFilterBar.classList.toggle('visible', mode === 'terms');
  btnScaffold.style.display = mode === 'terms' ? 'inline-block' : 'none';
  btnColliders.style.display = mode === 'terms' ? 'inline-block' : 'none';
  if (mode !== 'continuum') shtukaBar.classList.remove('visible');
  tfbBar.classList.toggle('visible', mode === 'tfb');

  if (mode === 'continuum') {
    engine.setMode('continuum');
    scrubber.min = '0';
    scrubber.max = (STAGES.length - 0.001).toFixed(3);
    buildContinuumSidebar();
    syncContinuumUI(true);
  } else if (mode === 'terms') {
    engine.setMode('terms');
    scrubber.min = '0';
    scrubber.max = '1';
    selectTerm(activeTermName, false);
  } else if (mode === 'tfb') {
    engine.setMode('tfb');
    scrubber.min = '0';
    scrubber.max = '1';
    selectTfbPreset(activeTfbPreset);
  } else if (mode === 'dag') {
    renderDagGraphOverlay(dagOverlay, formalData, {
      onClose: () => switchMode('continuum'),
      onSelectStage: (idx) => { globalProgress = idx + 0.02; switchMode('continuum'); },
      onSelectTerm: (name) => { activeTermName = name; switchMode('terms'); },
    });
  } else if (mode === 'audit') {
    renderAuditOverlay();
  }
}

// Wire live 6D PrefabManifold6D sliders & quick anchors
function applyManual6D() {
  engine.shtuka6D.manual = true;
  engine.shtuka6D.w = parseFloat(slW.value);
  engine.shtuka6D.v = parseFloat(slV.value);
  engine.shtuka6D.twist = parseFloat(slTw.value);
  syncContinuumUI(false);
}
slW.addEventListener('input', applyManual6D);
slV.addEventListener('input', applyManual6D);
slTw.addEventListener('input', applyManual6D);
document.querySelectorAll('.sh-preset').forEach((btn) => {
  btn.addEventListener('click', () => {
    engine.shtuka6D.manual = true;
    engine.shtuka6D.w = parseFloat(btn.dataset.w);
    engine.shtuka6D.v = parseFloat(btn.dataset.v);
    engine.shtuka6D.twist = parseFloat(btn.dataset.tw);
    syncContinuumUI(false);
  });
});
btnShAuto.addEventListener('click', () => {
  engine.shtuka6D.manual = false;
  syncContinuumUI(false);
});

// Wire live TILE · FOLD · BEND Lab controls & ℤ Machine
slTfbK.addEventListener('input', () => {
  const kVal = parseInt(slTfbK.value, 10) || 6;
  selectTfbPreset(`k${kVal}`);
});
slTfbFold.addEventListener('input', () => {
  engine.tfbLab.autoBreathe = false;
  engine.tfbLab.foldAmount = parseFloat(slTfbFold.value);
  engine.tfbLab.rebuild(engine.tfbLab._time);
  syncTfbUI();
});
btnTfbBreathe.addEventListener('click', () => {
  engine.tfbLab.autoBreathe = !engine.tfbLab.autoBreathe;
  syncTfbUI();
});
btnTfbRings.addEventListener('click', () => {
  engine.tfbLab.showGhost = !engine.tfbLab.showGhost;
  engine.tfbLab.rebuild(engine.tfbLab._time);
  syncTfbUI();
});
document.querySelectorAll('.tfb-preset').forEach((btn) => {
  btn.addEventListener('click', () => selectTfbPreset(btn.dataset.preset));
});
document.getElementById('btn-int-plus').addEventListener('click', () => {
  activeTfbPreset = 'integers';
  engine.tfbLab.pushQuantum(5);
  selectTfbPreset('integers');
});
document.getElementById('btn-int-zero').addEventListener('click', () => {
  activeTfbPreset = 'integers';
  engine.tfbLab.pushQuantum(6);
  selectTfbPreset('integers');
});
document.getElementById('btn-int-minus').addEventListener('click', () => {
  activeTfbPreset = 'integers';
  engine.tfbLab.pushQuantum(7);
  selectTfbPreset('integers');
});
document.getElementById('btn-int-cancel').addEventListener('click', () => {
  activeTfbPreset = 'integers';
  engine.tfbLab.cancelPair();
  selectTfbPreset('integers');
});
document.getElementById('btn-int-sphere').addEventListener('click', () => {
  activeTfbPreset = 'integers';
  engine.tfbLab.resetChain([5,5,5,5,5,5,5,5,5,5,5,5]);
  selectTfbPreset('integers');
});
document.getElementById('btn-int-reset').addEventListener('click', () => {
  activeTfbPreset = 'integers';
  engine.tfbLab.resetChain([5, 5, 6, 7]);
  selectTfbPreset('integers');
});

// Wire live Pattern Logic & Moorish Carpets buttons
btnPatScaffold.addEventListener('click', () => {
  engine.patternLab.showScaffold = !engine.patternLab.showScaffold;
  engine.patternLab.rebuild(engine.patternLab._time);
  syncTfbUI();
});
btnPatStrapwork.addEventListener('click', () => {
  engine.patternLab.showStrapwork = !engine.patternLab.showStrapwork;
  engine.patternLab.rebuild(engine.patternLab._time);
  syncTfbUI();
});
btnPatSeed.addEventListener('click', () => {
  engine.patternLab.nextSeed();
  syncTfbUI();
});
btnPatGen.addEventListener('click', () => {
  if (activeTfbPreset !== 'pat_girih') selectTfbPreset('pat_girih');
  engine.patternLab.cycleGirihGen();
  syncTfbUI();
});

// Event wiring
modeTabs.forEach((tab) => tab.addEventListener('click', () => switchMode(tab.dataset.mode)));
termSearch.addEventListener('input', () => buildTermsSidebar());
btnCardsOnly.addEventListener('click', () => { cardsOnly = true; updateTermsFilterButtons(); buildTermsSidebar(); });
btnAllTerms.addEventListener('click', () => { cardsOnly = false; updateTermsFilterButtons(); buildTermsSidebar(); });

scrubber.addEventListener('input', () => {
  if (activeMode === 'continuum') {
    globalProgress = parseFloat(scrubber.value);
    syncContinuumUI(false);
  } else if (activeMode === 'terms') {
    termPhase = parseFloat(scrubber.value);
    syncTermPhase();
  } else if (activeMode === 'tfb') {
    engine.tfbLab.autoBreathe = false;
    engine.tfbLab.foldAmount = parseFloat(scrubber.value);
    engine.tfbLab.rebuild(engine.tfbLab._time);
    syncTfbUI();
  }
});

btnPlay.addEventListener('click', () => {
  playing = !playing;
  btnPlay.textContent = playing ? '❚❚ Pause' : '▶ Play';
});

btnPrev.addEventListener('click', () => {
  if (activeMode === 'continuum') {
    const cur = Math.floor(globalProgress);
    globalProgress = ((cur - 1 + STAGES.length) % STAGES.length) + 0.01;
    syncContinuumUI(true);
  } else if (activeMode === 'terms' && termList.length > 0) {
    const idx = Math.max(0, termList.indexOf(activeTermName));
    selectTerm(termList[(idx - 1 + termList.length) % termList.length], true);
  } else if (activeMode === 'tfb') {
    const idx = Math.max(0, ALL_TFB_PRESETS.findIndex((p) => p.id === activeTfbPreset));
    selectTfbPreset(ALL_TFB_PRESETS[(idx - 1 + ALL_TFB_PRESETS.length) % ALL_TFB_PRESETS.length].id);
  }
});

btnNext.addEventListener('click', () => {
  if (activeMode === 'continuum') {
    const cur = Math.floor(globalProgress);
    globalProgress = ((cur + 1) % STAGES.length) + 0.01;
    syncContinuumUI(true);
  } else if (activeMode === 'terms' && termList.length > 0) {
    const idx = Math.max(0, termList.indexOf(activeTermName));
    selectTerm(termList[(idx + 1) % termList.length], true);
  } else if (activeMode === 'tfb') {
    const idx = Math.max(0, ALL_TFB_PRESETS.findIndex((p) => p.id === activeTfbPreset));
    selectTfbPreset(ALL_TFB_PRESETS[(idx + 1) % ALL_TFB_PRESETS.length].id);
  }
});

btnSpeed.addEventListener('click', () => {
  speedIdx = (speedIdx + 1) % SPEEDS.length;
  btnSpeed.textContent = `Speed: ${SPEEDS[speedIdx].toFixed(1)}×`;
});

btnScaffold.addEventListener('click', () => {
  forceShowScaffold = !forceShowScaffold;
  btnScaffold.textContent = forceShowScaffold ? 'Scaffold: PINNED ON' : 'Scaffold: AUTO DISSOLVE';
  btnScaffold.classList.toggle('active-toggle', forceShowScaffold);
  if (activeMode === 'terms') syncTermPhase();
});

btnColliders.addEventListener('click', () => {
  showColliders = !showColliders;
  btnColliders.textContent = showColliders ? 'Colliders: ON' : 'Colliders: OFF';
  btnColliders.classList.toggle('active-toggle', showColliders);
  if (activeMode === 'terms') syncTermPhase();
});

const FILTER_MODES = ['auto', 'mono', 'full'];
const FILTER_LABELS = ['Chroma Gate: AUTO (F031)', 'Chroma Gate: FORCE MONO', 'Chroma Gate: FULL COLOUR'];
let filterIdx = 0;
btnFilter.addEventListener('click', () => {
  filterIdx = (filterIdx + 1) % FILTER_MODES.length;
  engine.filterMode = FILTER_MODES[filterIdx];
  btnFilter.textContent = FILTER_LABELS[filterIdx];
  if (activeMode === 'continuum') syncContinuumUI(false);
  else if (activeMode === 'terms') selectTerm(activeTermName, false);
});

btnOrbit.addEventListener('click', () => {
  engine.autoOrbit = !engine.autoOrbit;
  btnOrbit.textContent = engine.autoOrbit ? 'Auto-Orbit: ON' : 'Auto-Orbit: OFF';
  btnOrbit.classList.toggle('active-toggle', engine.autoOrbit);
});

// Live WebM recorder
let recorder = null;
let recChunks = [];
btnRec.addEventListener('click', () => {
  if (recorder && recorder.state === 'recording') {
    recorder.stop();
    btnRec.textContent = '● Record WebM';
    btnRec.classList.remove('primary');
    return;
  }
  try {
    const stream = canvas.captureStream(30);
    recorder = new MediaRecorder(stream, { mimeType: 'video/webm;codecs=vp9' });
    recChunks = [];
    recorder.ondataavailable = (e) => { if (e.data.size > 0) recChunks.push(e.data); };
    recorder.onstop = () => {
      const blob = new Blob(recChunks, { type: 'video/webm' });
      const url = URL.createObjectURL(blob);
      const a = document.createElement('a');
      a.href = url;
      a.download = `ada_truth_continuum_${activeMode}.webm`;
      a.click();
      setTimeout(() => URL.revokeObjectURL(url), 4000);
    };
    recorder.start();
    btnRec.textContent = '■ Stop & Save WebM';
    btnRec.classList.add('primary');
  } catch (err) {
    alert('WebM recording unavailable: ' + err);
  }
});

window.addEventListener('keydown', (e) => {
  if (document.activeElement === termSearch) return;
  if (e.code === 'Space') { e.preventDefault(); btnPlay.click(); }
  else if (e.code === 'ArrowRight') { e.preventDefault(); btnNext.click(); }
  else if (e.code === 'ArrowLeft') { e.preventDefault(); btnPrev.click(); }
  else if (e.key === 'f' || e.key === 'F') { btnFilter.click(); }
});
window.addEventListener('resize', () => engine.resize());

// Hydrate ALL formal repo files live!
hydrateAllFormalData().then((data) => {
  formalData = data;
  if (data.terms && data.terms.terms) {
    compiler.setTerms(data.terms.terms);
    // Build reverse children index from `from` edges (428 real edges!)
    childrenIndex = {};
    for (const [k, v] of Object.entries(data.terms.terms)) {
      for (const p of (v.from || [])) {
        if (!childrenIndex[p]) childrenIndex[p] = [];
        childrenIndex[p].push(k);
      }
    }
  }
  const nFl = data.spine?.floors?.length ?? 0;
  const nTerms = data.terms?.terms ? Object.keys(data.terms.terms).length : 0;
  const nOnto = data.ontology?.introduction_rules?.length ?? 0;
  spineStatusEl.textContent = `Live: ${nFl} floors · ${nOnto}/33 axioms · ${nTerms} terms`;
  // Hydrate live repo patterns from /data/patterns.json for Pattern Logic Lab
  fetch('/data/patterns.json').then((r) => (r.ok ? r.json() : null)).then((patData) => {
    if (patData) {
      engine.patternLab.setRepoData(patData);
      if (activeMode === 'tfb' && activeTfbPreset === 'pat_repo') {
        engine.patternLab.rebuild(engine.patternLab._time);
        syncTfbUI();
      }
    }
  }).catch(() => {});
  switchMode(activeMode);
});

// Animation loop
let lastTime = performance.now();
function loop(now) {
  const dt = Math.min(0.1, (now - lastTime) / 1000);
  lastTime = now;
  if (playing) {
    if (activeMode === 'continuum') {
      globalProgress += (dt * SPEEDS[speedIdx]) / BASE_STAGE_SEC;
      if (globalProgress >= STAGES.length) globalProgress -= STAGES.length;
      syncContinuumUI(false);
    } else if (activeMode === 'terms') {
      termPhase += (dt * SPEEDS[speedIdx]) / 4.2;
      if (termPhase >= 1.0) termPhase -= 1.0;
      syncTermPhase();
    } else if (activeMode === 'tfb') {
      if (PATTERN_PRESETS.some((x) => x.id === activeTfbPreset)) {
        engine.patternLab.update(dt * SPEEDS[speedIdx]);
      } else {
        engine.tfbLab.update(dt * SPEEDS[speedIdx]);
      }
      syncTfbUI();
    }
  } else if (activeMode === 'tfb') {
    // Keep readout synced even when paused
  }
  engine.renderFrame(dt);
  requestAnimationFrame(loop);
}
buildContinuumSidebar();
syncContinuumUI(true);
requestAnimationFrame(loop);
