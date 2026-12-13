// Complete 39-Stage Ontological Truth Continuum — 100% coverage of all 33 formal concepts in
// commons/data/ontological_introduction_table.json + all 13 Act I floors (F000-F012) in exact spine.json order!
// Every stage is hydrated live with its real `tutorial_formula`, `capability_tier`, `anomaly_if_earlier`,
// and active `declared_waivers` straight from /data/ontology.json.

export const ACT_META = [
  { id: 1, name: 'ACT I · PRIMITIVES & DESIGN', floors: 'F000–F012 (All 13 Floors)' },
  { id: 2, name: 'ACT II · TRANSFORMS, ARRAYS & CHROMA', floors: 'F013–F047 (8 Concepts)' },
  { id: 3, name: 'ACT III · DYNAMICS, FIELDS & SYSTEMS', floors: 'F048–F147 (11 Concepts)' },
  { id: 4, name: 'ACT IV · IMPLICIT, SWARMS, ML & 6D SHTUKA', floors: 'F148–F210 (7 Concepts)' },
];

export const STAGES = [
  // ===================== ACT I · PRIMITIVES & DESIGN (ALL 13 REAL FLOORS F000–F012) =====================
  {
    id: 'f000', act: 1, floorStart: 0, floorEnd: 0, floorLabel: 'F000', ontoId: 'luminance_presence', tier: 1,
    node: 'Point Zero', kind: 'GIVEN', gramKind: 'form', axis: 'start:0', op: 'given', parents: [], termHint: 'point',
    edge: 'ORIGIN · ALREADY RUNNING (t > 0, L in [0,1], S = 0)',
    tech: 'Node3D given · luminance contrast without hue',
    handoff: 'No sphere exists yet — only the roof origin crosshair, open crate wireframe, and an already-running clock.',
    branch: 'crate · luminance',
  },
  {
    id: 'f001', act: 1, floorStart: 1, floorEnd: 1, floorLabel: 'F001', ontoId: 'point_0d', tier: 1,
    node: 'Point One', kind: 'GIVEN', gramKind: 'body', axis: 'body:1', op: 'genesis + extension', parents: [0], termHint: 'black_point',
    edge: '+ PRESENCE & BODY (absent · ghost · solid)',
    tech: 'extension(point) -> visibility + collider bit',
    handoff: 'Palle: "extension is body." Matter enters as three tests: absent ring, translucent ghost (probe slips through), solid body (stops probe).',
    branch: 'absent · ghost · solid',
  },
  {
    id: 'f002', act: 1, floorStart: 2, floorEnd: 2, floorLabel: 'F002', ontoId: 'coordinates_xyz', tier: 1,
    node: 'Coordinates', kind: 'GIVEN', gramKind: 'form', axis: 'place:1', op: 'address', parents: [1], termHint: 'point',
    edge: '+ ADDRESS · p = (x, y, z) & tolerance r',
    tech: 'Orthogonal reference axes (Waiver W05 before Vector Algebra)',
    handoff: 'Solid sphere from F001 gains a numeric address frame, moving X -> Y -> Z into the pink tolerance ring.',
    branch: 'XYZ + tolerance',
  },
  {
    id: 'f003', act: 1, floorStart: 3, floorEnd: 3, floorLabel: 'F003', ontoId: 'line_1d', tier: 1,
    node: 'Point Lines', kind: 'DERIVATION', gramKind: 'form', axis: 'form:1', op: 'distance', parents: [2], termHint: 'line',
    edge: '+ EXTENT · line = distance(point, point)',
    tech: 'L(t) = (1-t)p0 + t*p1 · invariant ||p1 - p0|| = 0.84 m',
    handoff: 'Endpoint B pulls taut out of A=(-0.42,0,0), laying a rigid pink strip whose length stays invariant under 3D rotation.',
    branch: 'distance(p, p)',
  },
  {
    id: 'f004', act: 1, floorStart: 4, floorEnd: 4, floorLabel: 'F004', ontoId: 'trace_memory', tier: 1,
    node: 'Point Trace', kind: 'GIVEN', gramKind: 'time', axis: 'path:1', op: 'trail', parents: [3], termHint: 'trace',
    edge: '+ TIME / MEMORY · trace = trail(point, time)',
    tech: 'gamma = {p(t_0)...p(t_n)} · writes user://ada_student_trace.scn',
    handoff: 'Real Lean action-state root: F004 saves user://ada_student_trace.scn, loaded by F005 & F006.',
    branch: 'leaves trace.scn',
  },
  {
    id: 'f005', act: 1, floorStart: 5, floorEnd: 5, floorLabel: 'F005', ontoId: 'face_2d', tier: 2,
    node: 'Triangle', kind: 'DERIVATION', gramKind: 'form', axis: 'form:2', op: 'closure', parents: [3, 4], termHint: 'triangle',
    edge: '+ 2D CLOSURE · triangle = closure(line × 3)',
    tech: 'Delta = (p0,p1,p2) · n = normalize((p2-p0) x (p1-p0))',
    handoff: 'Carries 3 non-collinear vertices from F004 trace: 3 pink edges close first (0 faces), then fill with 1 flat plane + normal.',
    branch: 'closure(line×3)',
  },
  {
    id: 'f006', act: 1, floorStart: 6, floorEnd: 6, floorLabel: 'F006', ontoId: 'solid_3d', tier: 2,
    node: 'Polyhedra', kind: 'DERIVATION', gramKind: 'form', axis: 'form:3', op: 'closure', parents: [4, 5], termHint: 'tetrahedron',
    edge: '+ 3D VOLUME · 4 hinged faces (V - E + F = 2)',
    tech: 'Dihedral fold arccos(1/3) = 70.53° · genus 0',
    handoff: 'Exact F005 base triangle hinges 3 sibling faces shut into a closed regular tetrahedron (first genus-0 solid).',
    branch: 'V - E + F = 2',
  },
  {
    id: 'f007', act: 1, floorStart: 7, floorEnd: 7, floorLabel: 'F007', ontoId: 'solid_3d', tier: 2,
    node: 'Cube', kind: 'DERIVATION', gramKind: 'form', axis: 'form:3', op: 'closure + extension', parents: [5, 6], termHint: 'cube',
    edge: '+ INSCRIBED CUBE (4 verts locked, zero swap)',
    tech: '4 alternating tetra corners -> 8 verts, 12 edges, 6 faces',
    handoff: 'True geometric theorem: the F006 tetrahedron stays locked inside as 4 alternating corners while the other 4 build the cube around it.',
    branch: '4 verts locked',
  },
  {
    id: 'f008', act: 1, floorStart: 8, floorEnd: 8, floorLabel: 'F008', ontoId: 'solid_3d', tier: 2,
    node: 'Primitives (Resolution)', kind: 'DERIVATION', gramKind: 'form', axis: 'form:3', op: 'subdivide', parents: [5, 7], termHint: 'sphere_collider',
    edge: '+ CURVATURE · radial projection p / ||p||',
    tech: 'N-segment radial approximation: low -> mid -> high',
    handoff: 'Real F008 Primitives_Ignorance: the F007 cube subdivides and projects onto a sphere, proving roundness is polygonal resolution.',
    branch: 'low · mid · high',
  },
  {
    id: 'f009', act: 1, floorStart: 9, floorEnd: 9, floorLabel: 'F009', ontoId: 'solid_3d', tier: 2,
    node: 'Columns', kind: 'DERIVATION', gramKind: 'form', axis: 'form:3', op: 'sweep (MISSING OP)', parents: [7, 8], termHint: 'column',
    edge: '+ VERTICAL SWEEP · sweep(polygon, line)',
    tech: 'Missing grammar op: extrude closed cross-section (4->24 facets)',
    handoff: 'Exact spine order (F009 before F010): sweeps a closed section vertically into a load-bearing shaft (still genus 0).',
    branch: 'sweep(disk, line)',
  },
  {
    id: 'f010', act: 1, floorStart: 10, floorEnd: 10, floorLabel: 'F010', ontoId: 'solid_3d', tier: 2,
    node: 'Profiles', kind: 'DESIGN', gramKind: 'name', axis: 'value:1', op: 'sweep + config',
    designThreshold: 'DESIGN I · FREE PROFILE CHOICE', parents: [9], termHint: 'bowling_pin',
    edge: '+ PROFILE SWEEP · DESIGN THRESHOLD I (free curve)',
    tech: 'sweep(free 2D curve r(y), circle) -> opens into ∩ arch contour',
    handoff: 'DESIGN ENTERS (I — Underdetermination): geometry stops dictating r(y)! Revolves a chosen curve 360°, then opens into the ∩ contour for F011.',
    branch: 'DESIGN I · r(y)',
  },
  {
    id: 'f011', act: 1, floorStart: 11, floorEnd: 11, floorLabel: 'F011', ontoId: 'solid_3d', tier: 2,
    node: 'Portals (Profile -> Passage)', kind: 'DESIGN', gramKind: 'form', axis: 'form:3+', op: 'sweep(∩/O, path)',
    designThreshold: 'DESIGN II · BODY-SCALED VOID (GENUS 0→1)', parents: [9, 10], termHint: 'care_clearance_frame',
    edge: '+ APERTURE · portal = sweep(∩/O profile, path)',
    tech: 'ExtrudeGeometry(∩ profile) + repeated rings · genus 0 -> 1',
    handoff: 'Portal IS a profile! Sweeps F010\'s exact ∩ contour along a Z rail & repeats rings around a body-scale silhouette.',
    branch: 'GENUS 0→1 · DESIGN II',
  },
  {
    id: 'f012', act: 1, floorStart: 12, floorEnd: 12, floorLabel: 'F012', ontoId: 'solid_3d', tier: 2,
    node: 'Melencolia', kind: 'DESIGN', gramKind: 'form', axis: 'parts:2', op: 'assemblage',
    designThreshold: 'DESIGN III · COMPOSITION / PLACE', parents: [5, 7, 11], termHint: 'elevated_plank',
    edge: '+ COMPOSITION · DESIGN THRESHOLD III (assemblage)',
    tech: 'assemblage(portal, pyramids, dark_sphere, durer_polyhedron)',
    handoff: 'DESIGN ENTERS (III — Composition): no axiom forces where the sphere stands beside Durer\'s polyhedron; primitives become a designed court.',
    branch: 'DESIGN III · court',
  },

  // ===================== ACT II · TRANSFORMS, ARRAYS & CHROMA (F013–F047 · ALL 8 CONCEPTS) =====================
  {
    id: 'f015', act: 2, floorStart: 13, floorEnd: 15, floorLabel: 'F013–15', ontoId: 'translation', tier: 3,
    node: 'Translation', kind: 'DERIVATION', gramKind: 'form', axis: 'place:1', op: 'transform (T)', parents: [7, 12], termHint: 'moved_cube',
    edge: '+ AFFINE SHIFT · p\' = p + v',
    tech: 'Position shifts along vector v; orientation & size stay invariant',
    handoff: 'Kinetic motion unlocks (Waiver W03 held static placement until here). The unit cube glides cleanly along displacement vector v.',
    branch: 'p\' = p + v',
  },
  {
    id: 'f016', act: 2, floorStart: 16, floorEnd: 20, floorLabel: 'F016–20', ontoId: 'rotation', tier: 3,
    node: 'Rotation & 720° Spin', kind: 'DERIVATION', gramKind: 'form', axis: 'place:1', op: 'transform (R)', parents: [13], termHint: 'turned_cube',
    edge: '+ ORIENTATION · p\' = R_u(θ)p · arc s = r·θ',
    tech: 'Same turn θ traces larger arc at larger radius + F020 720° double-cover',
    handoff: 'Same cube rotates around pivot axis u; concentric orbit rings prove s = r·θ while the F020 ghost cage tracks 720° spin-1/2.',
    branch: 'R_u(θ) · 720°',
  },
  {
    id: 'f021', act: 2, floorStart: 21, floorEnd: 24, floorLabel: 'F021–24', ontoId: 'scale_matrix', tier: 3,
    node: 'Scale & R·T ≠ T·R', kind: 'DERIVATION', gramKind: 'form', axis: 'place:1', op: 'transform (S)', parents: [13, 14], termHint: 'scaled_cube',
    edge: '+ PROPORTION & NON-COMMUTATIVE MATRICES',
    tech: 'p\' = S(sx,sy,sz)p · live dual-path proof: R*T != T*R',
    handoff: 'Non-uniform scaling alters proportion — and applying Translate-then-Rotate lands at a different place from Rotate-then-Translate!',
    branch: 'R·T ≠ T·R',
  },
  {
    id: 'f025', act: 2, floorStart: 25, floorEnd: 25, floorLabel: 'F025', ontoId: 'logic_condition', tier: 4,
    node: 'Logic & Threshold', kind: 'GIVEN', gramKind: 'decision', axis: 'react:1', op: 'decide', parents: [13], termHint: 'and_gate',
    edge: '+ CONDITION · if C(state) then E',
    tech: 'Discrete predicate plane -> binary state split (AND / OR / NOT)',
    handoff: 'New computational kind (decision): a sweeping pink threshold plane flips state cleanly from FALSE to TRUE.',
    branch: 'if C then E',
  },
  {
    id: 'f026', act: 2, floorStart: 26, floorEnd: 27, floorLabel: 'F026–27', ontoId: 'array_indexing', tier: 4,
    node: 'Array (1D→2D→3D)', kind: 'DERIVATION', gramKind: 'number', axis: 'many:1', op: 'array', parents: [7, 13], termHint: 'lattice',
    edge: '+ ADDRESSES · A[i] -> A[i,j] -> A[i,j,k]',
    tech: 'InstancedMesh 4 -> 4x4 -> 4x4x4 with 1 absent address framed',
    handoff: 'One unit unfolds via nested indices; removing cell (2,2,1) leaves its pink frame intact ("an address survives an absence").',
    branch: 'A[i,j,k] · gap',
  },
  {
    id: 'f028', act: 2, floorStart: 28, floorEnd: 30, floorLabel: 'F028–30', ontoId: 'tiling_clock', tier: 4,
    node: 'Clocked Tiling', kind: 'DERIVATION', gramKind: 'time', axis: 'many:2', op: 'array + drive', parents: [16, 17], termHint: 'cube_row',
    edge: '+ MODULAR CLOCK · T(i,j) = f(i mod p, j mod q, t mod N)',
    tech: 'Step-sequencer monochrome grid · writes user://ada_array_pattern.png',
    handoff: 'Real Lean action-state (F028->F029): array indices fold under modulo + beat clock — still strictly monochrome + pink signal before F031!',
    branch: 'mod(i,j,t) clock',
  },
  {
    id: 'f031', act: 2, floorStart: 31, floorEnd: 38, floorLabel: 'F031–38', ontoId: 'color_chroma', tier: 5,
    node: 'Colour (Chroma Gate)', kind: 'GIVEN', gramKind: 'name', axis: 'value:2', op: 'config', parents: [17, 18], termHint: 'rainbow_row',
    edge: '+ FULL SPECTRUM · ChromaGate uAmount: 1.0 -> 0.0',
    tech: 'C = (R,G,B) <-> (H,S,V) · 4x4x4 colour cube + 23 gallery columns',
    handoff: 'LIVE SHADER BLOOM: Waivers W01 & W02 end here — hue chroma unlocks across the 4x4x4 cube and all 23 witness columns ignite!',
    branch: '23 columns bloom',
  },
  {
    id: 'f039', act: 2, floorStart: 39, floorEnd: 47, floorLabel: 'F039–47', ontoId: 'pattern_symmetry', tier: 5,
    node: 'Wallpaper Symmetry', kind: 'DERIVATION', gramKind: 'number', axis: 'many:3', op: 'times', parents: [18, 19], termHint: 'reflection_tiling',
    edge: '+ 17 WALLPAPER GROUPS · times(motif, G_k)',
    tech: 'Periodic planar reflections, glides & 4-fold p4m symmetry',
    handoff: 'The coloured lattice flattens into a periodic tiled plane where one motif repeats under crisp crystallographic symmetries.',
    branch: 'p4m · 17 groups',
  },

  // ===================== ACT III · DYNAMICS, FIELDS & SYSTEMS (F048–F147 · ALL 11 CONCEPTS) =====================
  {
    id: 'f048', act: 3, floorStart: 48, floorEnd: 58, floorLabel: 'F048–58', ontoId: 'vectors_forces', tier: 6,
    node: 'Vectors & Forces', kind: 'GIVEN', gramKind: 'body', axis: 'direction:1', op: 'step + distance', parents: [13, 14], termHint: 'arrow',
    edge: '+ NEWTONIAN DYNAMICS · F = m·a · v\' = v + (F/m)dt',
    tech: 'Directional vector field arrows driving parabolic & orbital motion',
    handoff: 'Direction gains force: arrows push bodies through a velocity/gravity field, tracing true ballistic arcs and force vectors.',
    branch: 'F = m·a arrows',
  },
  {
    id: 'f059', act: 3, floorStart: 59, floorEnd: 64, floorLabel: 'F059–64', ontoId: 'form_finding', tier: 6,
    node: 'Form-Finding', kind: 'DERIVATION', gramKind: 'body', axis: 'rest:1', op: 'step (min E)', parents: [20, 21], termHint: 'catenary',
    edge: '+ EQUILIBRIUM · min E(x) -> catenary relaxation',
    tech: 'Gravity + tension constraints relax until F_net = 0 (Waiver W10 ancestor)',
    handoff: 'The flat sheet sags into a hanging catenary then inverts into a pure-compression arch: "the form is where it stops."',
    branch: 'min E · catenary',
  },
  {
    id: 'f065', act: 3, floorStart: 65, floorEnd: 76, floorLabel: 'F065–76', ontoId: 'wavefunctions', tier: 6,
    node: 'Wavefunctions', kind: 'DERIVATION', gramKind: 'time', axis: 'drive:2', op: 'drive', parents: [21, 22], termHint: 'standing_wave',
    edge: '+ SUPERPOSITION · y(x,t) = Σ A_k sin(kx - ωt + φ)',
    tech: 'Two harmonic waves interfere across the equilibrium membrane',
    handoff: 'Energy oscillates through the relaxed mesh as superposed standing harmonics and traveling interference crests.',
    branch: 'Σ A sin(kx-ωt)',
  },
  {
    id: 'f077', act: 3, floorStart: 77, floorEnd: 91, floorLabel: 'F077–91', ontoId: 'randomness', tier: 7,
    node: 'Randomness & Entropy', kind: 'GIVEN', gramKind: 'chance', axis: 'chance:1', op: 'sample', parents: [17, 23], termHint: 'random_sizes',
    edge: '+ CHANCE · X ~ P(x) · H(X) = -Σ p_i log₂(p_i)',
    tech: 'Uncorrelated stochastic sampling + 3D random walk + Gaussian bins',
    handoff: 'Smooth wave order breaks into uncorrelated random draws, a jagged 3D random walk, and emergent bell-curve distribution.',
    branch: 'X ~ P(x) · H(X)',
  },
  {
    id: 'f092', act: 3, floorStart: 92, floorEnd: 102, floorLabel: 'F092–102', ontoId: 'noise_fields', tier: 7,
    node: 'Coherent Noise (fBm)', kind: 'DERIVATION', gramKind: 'chance', axis: 'chance:2', op: 'field', parents: [23, 24], termHint: 'noise_heights',
    edge: '+ SPATIAL COHERENCE · f(p) = Σ 2^-o noise(2^o p)',
    tech: 'Multi-octave coherent 3D noise columns — nearby points stay close',
    handoff: 'Randomness gains spatial continuity: jagged uncorrelated bars smooth into rolling multi-octave terrain columns.',
    branch: 'fBm octaves',
  },
  {
    id: 'f103', act: 3, floorStart: 103, floorEnd: 108, floorLabel: 'F103–108', ontoId: 'shaders', tier: 7,
    node: 'Programmable Shaders', kind: 'GIVEN', gramKind: 'form', axis: 'light:1', op: 'field (GPU)', parents: [19, 25], termHint: 'glow_cube',
    edge: '+ SURFACE LAW · ALBEDO = f_frag(UV, N, TIME, VIEW)',
    tech: 'Live custom GLSL ShaderMaterial reacting to view Fresnel & domain warp',
    handoff: 'Every pixel computes its own law in parallel: orbit the camera and watch view-dependent Fresnel & warped contours respond live!',
    branch: 'live GLSL frag',
  },
  {
    id: 'f109', act: 3, floorStart: 109, floorEnd: 116, floorLabel: 'F109–116', ontoId: 'cellular_automata', tier: 8,
    node: 'Cellular Automata', kind: 'GIVEN', gramKind: 'rule', axis: 'rule:1', op: 'rule', parents: [16, 17, 25], termHint: 'lingering_cells',
    edge: '+ LOCAL RULES · s_i(t+1) = φ(s_j(t) : j ∈ N(i))',
    tech: 'Live discrete 12x12 cellular automaton generations (Conway / Rule 30)',
    handoff: 'Continuous noise quantizes into discrete binary/multi-state cells evolving strictly from immediate neighbours.',
    branch: 'neighbour rule',
  },
  {
    id: 'f117', act: 3, floorStart: 117, floorEnd: 123, floorLabel: 'F117–123', ontoId: 'fractals', tier: 8,
    node: 'Fractals & Recursion', kind: 'DERIVATION', gramKind: 'rule', axis: 'rule:2', op: 'recurse', parents: [7, 27], termHint: 'sierpinski',
    edge: '+ SELF-SIMILARITY · D = log(N) / log(1/r)',
    tech: 'Menger Sponge Level 0 -> 1 -> 2 recursive carving (D = 2.727)',
    handoff: 'A rule applied to its own output: one cube carves 7 tunnels (20 cubes), then carves every sub-cube recursively.',
    branch: 'Menger D=2.73',
  },
  {
    id: 'f124', act: 3, floorStart: 124, floorEnd: 131, floorLabel: 'F124–131', ontoId: 'l_systems', tier: 8,
    node: 'L-Systems (Rewrite)', kind: 'DERIVATION', gramKind: 'rule', axis: 'rule:3', op: 'rewrite', parents: [28], termHint: 'koch_curve',
    edge: '+ REWRITING · axiom -> A -> A[+B][-B] -> 3D turtle',
    tech: 'Symbolic string grammar interpreted sequentially by a branching turtle',
    handoff: 'Recursion becomes language: a short axiom rewrites into a branching 3D canopy drawn segment-by-segment by a turtle.',
    branch: 'turtle grammar',
  },
  {
    id: 'f132', act: 3, floorStart: 132, floorEnd: 138, floorLabel: 'F132–138', ontoId: 'procedural_generation', tier: 8,
    node: 'Procedural Generation', kind: 'DERIVATION', gramKind: 'chance', axis: 'chance:3', op: 'sample + rule', parents: [24, 27, 29], termHint: 'percolation',
    edge: '+ WORLD GRAMMAR · World = G(seed, grammar, fitness)',
    tech: 'Percolation threshold p_c + connected path fitness filter',
    handoff: 'Seeded rooms generate across a lattice; a connectivity flood-fill highlights the surviving navigable spanning cluster in pink.',
    branch: 'percolation p_c',
  },
  {
    id: 'f139', act: 3, floorStart: 139, floorEnd: 147, floorLabel: 'F139–147', ontoId: 'soft_bodies', tier: 9,
    node: 'Soft Bodies & Springs', kind: 'GIVEN', gramKind: 'body', axis: 'joint:2', op: 'tie', parents: [22, 28], termHint: 'soft_cube',
    edge: '+ ELASTICITY · F_spring = -k(|x_i - x_j| - L_0)u_ij',
    tech: 'SoftBody3D given · 3x3x3 coupled spring-mass lattice deforming live',
    handoff: 'Rigid geometry yields: a 27-node spring cube compresses, shears, and rebounds elastically while every tie preserves connectivity.',
    branch: '27-node springs',
  },

  // ===================== ACT IV · IMPLICIT, SWARMS, ML & 6D SHTUKA (F148–F210 · ALL 7 CONCEPTS) =====================
  {
    id: 'f148', act: 4, floorStart: 148, floorEnd: 160, floorLabel: 'F148–160', ontoId: 'isosurfaces_mc', tier: 9,
    node: 'Isosurfaces (Marching Cubes)', kind: 'DERIVATION', gramKind: 'form', axis: 'form:4', op: 'field (MC)', parents: [25, 31], termHint: 'metaballs',
    edge: '+ IMPLICIT FIELD · S = {F(x,y,z) = τ}',
    tech: 'REAL Three.js MarchingCubes enters ONLY HERE (15 unique cases)',
    handoff: 'Boundary meshes give way to scalar fields: metaballs merge organically across an extracted iso-level τ without manual stitching.',
    branch: 'MC enters F148',
  },
  {
    id: 'f161', act: 4, floorStart: 161, floorEnd: 163, floorLabel: 'F161–163', ontoId: 'boolean_csg', tier: 9,
    node: 'Boolean Surfaces (CSG)', kind: 'DERIVATION', gramKind: 'form', axis: 'form:5', op: 'boolean', parents: [32], termHint: 'bool_union',
    edge: '+ CSG · A ∪ B · A ∩ B · A \\ B',
    tech: 'Signed-distance min(dA, dB) union & negative-field subtraction cavity',
    handoff: 'Two implicit solids combine by their insides — carving a live negative-field through-cavity directly inside the Marching Cubes volume!',
    branch: 'A ∪ B · A \\ B',
  },
  {
    id: 'f164', act: 4, floorStart: 164, floorEnd: 170, floorLabel: 'F164–170', ontoId: 'swarm_intelligence', tier: 9,
    node: 'Swarm Intelligence', kind: 'GIVEN', gramKind: 'time', axis: 'drive:3', op: 'drive (boids)', parents: [21, 32], termHint: 'boids',
    edge: '+ DECENTRALISED FLOCK · sep + align + cohesion',
    tech: '18 live 3D boid agents steering from local neighbours + pheromone trails',
    handoff: 'No central controller: 18 autonomous agents orbit, align, and leave glowing pheromone vectors around the plinth.',
    branch: 'boids · trails',
  },
  {
    id: 'f171', act: 4, floorStart: 171, floorEnd: 178, floorLabel: 'F171–178', ontoId: 'graph_theory', tier: 9,
    node: 'Graph Theory & MST', kind: 'DERIVATION', gramKind: 'relation', axis: 'relation:1', op: 'connect', parents: [34], termHint: 'graph',
    edge: '+ TOPOLOGY · G = (V, E) · Prim\'s Minimum Spanning Tree',
    tech: 'F164 swarm agents freeze into V; live Prim\'s MST lights up in pink',
    handoff: 'Direct handoff from F164: moving agents freeze into vertices V, proximity links form E, and Prim\'s exact MST connects all nodes.',
    branch: 'G=(V,E) · MST',
  },
  {
    id: 'f179', act: 4, floorStart: 179, floorEnd: 186, floorLabel: 'F179–186', ontoId: 'machine_learning', tier: 10,
    node: 'Machine Learning', kind: 'DERIVATION', gramKind: 'decision', axis: 'react:3', op: 'decide (∇L)', parents: [16, 22, 35], termHint: 'neural_net',
    edge: '+ ADAPTATION · θ_{t+1} = θ_t - η ∇L(θ_t)',
    tech: 'Live 3D loss landscape + gradient descent trajectory + weighted graph',
    handoff: 'Decisions update their own rules: a parameter state rolls downhill along -∇L(θ) toward minimum loss while graph weights adapt.',
    branch: 'θ ← θ - η∇L',
  },
  {
    id: 'f187', act: 4, floorStart: 187, floorEnd: 194, floorLabel: 'F187–194', ontoId: 'foundations_crisis', tier: 10,
    node: 'Foundations Crisis', kind: 'DERIVATION', gramKind: 'rule', axis: 'rule:4', op: 'reflect', parents: [5, 16, 36], termHint: 'euclid_vs_sphere',
    edge: '+ AXIOM REFLECTION · K > 0 (>180°) · K < 0 (<180°)',
    tech: 'Triangle sum bends off 180° on sphere & hyperbolic saddle + P ∧ ¬P',
    handoff: 'The system turns on its own axioms: the F005 triangle curves onto K>0 and K<0 surfaces while classical truth splits into paraconsistency.',
    branch: 'K≠0 · Gödel',
  },
  {
    id: 'f195', act: 4, floorStart: 195, floorEnd: 210, floorLabel: 'F195–210', ontoId: 'qfep_formula', tier: 10,
    node: 'QFEP & 6D PrefabManifold6D', kind: 'DERIVATION', gramKind: 'rule', axis: 'parts:3', op: 'reflect + SDF 6D', parents: [32, 36, 37], termHint: 'lambda_route',
    edge: '+ 6D SHTUKA · F(x,y,z,w,v,twist) = 0 + 84cm Pink Tape Mark',
    tech: 'Exact PrefabManifold6D SDF: Plank(0)->Wedge(.2)->Col(.4)->Arch(.6)->Crate(.8)->Lattice',
    handoff: 'Equation-for-equation port of prefab_manifold_6d.gd! Drag w, v, twist live and watch the 84 cm pink tape vanish in the Arch doorway and reappear intact on Refold.',
    branch: 'exact 6D SDF · tape',
  },
];

export async function hydrateAllFormalData() {
  const result = { spine: null, terms: null, grammar: null, ontology: null, leanDag: null };
  const fetchJson = async (url) => {
    const r = await fetch(url);
    if (!r.ok) throw new Error(`${url}: HTTP ${r.status}`);
    return r.json();
  };
  await Promise.allSettled([
    fetchJson('/data/spine.json').then((d) => { result.spine = d; }),
    fetchJson('/data/terms.json').then((d) => { result.terms = d; }),
    fetchJson('/data/grammar.json').then((d) => { result.grammar = d; }),
    fetchJson('/data/ontology.json').then((d) => { result.ontology = d; }),
    fetchJson('/data/lean_dag.json').then((d) => { result.leanDag = d; }),
  ]);

  if (result.spine?.floors) {
    const floors = result.spine.floors;
    for (const st of STAGES) {
      const matched = floors.filter((f) => f.floor >= st.floorStart && f.floor <= st.floorEnd);
      st.spineFloors = matched;
      if (matched.length === 1) {
        st.spineTitle = matched[0].title;
        st.spineMap = matched[0].map;
      } else if (matched.length > 1) {
        st.spineTitle = `${matched[0].title} -> ${matched[matched.length - 1].title}`;
        st.spineMap = `${matched[0].map} .. ${matched[matched.length - 1].map}`;
      }
    }
  }

  // Hydrate every stage directly with its formal ontological_introduction_table.json axiom & active waivers!
  if (result.ontology) {
    const rulesById = Object.fromEntries((result.ontology.introduction_rules || []).map((r) => [r.id, r]));
    const waivers = result.ontology.declared_waivers || [];
    for (const st of STAGES) {
      const rule = rulesById[st.ontoId];
      if (rule) {
        st.ontoFormula = rule.tutorial_formula;
        st.ontoConcept = rule.concept;
        st.ontoTier = rule.capability_tier;
        st.ontoAnomalyRule = rule.anomaly_if_earlier;
      }
      st.activeWaivers = waivers.filter((w) => {
        const [lo, hi] = w.scope_floors || [999, -1];
        return st.floorStart <= hi && st.floorEnd >= lo;
      });
    }
  }
  return result;
}
