import KnowledgeTreeLaws

/-!
# Ada Research as a dependent knowledge tree

Written by `formal/build_knowledge_tree.py` from the repository as it stands; do not edit by hand.
The laws it applies are in `formal/KnowledgeTreeLaws.lean`, which is written by hand and holds no data.
This file holds the data and what follows from it. Check both (Lean 4 core only, no Mathlib):

    python formal/build_knowledge_tree.py --check

The principle (Palle, 2026-12-08): a thing is introduced and placed before it is used. A world that runs
at all already uses things nothing in it introduced. Those are the GIVENS below; `anomalies` finds them
from the walk itself, and a world runs on a base exactly when the base holds them (`closed_iff_anomalies_given`).

0. THE LAWS are not in this file. `closed_iff_introduced_before_used`: the check this file runs decides
   exactly the principle. `a_track_that_keeps_its_sources_closes` and `a_closing_track_keeps_the_one_home`:
   a track is the least walk that closes and contains its hall. `closed_walks_in_any_order`: walks that
   close can follow each other in any order. `a_pass_never_closes_a_gap`: doing a thing never opens a gap.
1. THE TOWER. A hall holds the files its tutorial prints, the `class_name` they declare, the files a linked
   shared-code page hands it (12), and the files it says it carries. It uses each carried file as held by
   the hall its text names ("Carried unchanged from [Hall]: `file`", 157 such statements), and whatever its
   printed scripts preload, load or extend that it does not hold. A name is a name in a hall.
2. THE TRACKS. The three university tracks, and for every hall the shortest walk that leads to it, each
   twice: by hand (the student wrote every carried file) and with the study folders (a carried file may
   be taken from a folder under `doc/book/studies/` when the hall's own text names one that holds it).
3. THE CONCEPTS. The introduction table, its declared exceptions, and the works that stand early.
4. THE AUTHORED TREE OF WORKS, checked against its own insertion floors.
5. THE GRAMMAR OF THE TIMELINE. What each numbered work has earned, the axes, and the tree of cards,
   with the formulas as they are written on the cards.
6. WHAT AN ACTION LEAVES BEHIND. The files a visitor's own action writes in one hall and a later hall
   finds, read from the tutorials; the tracks walked again on that second relation.

NOT HERE: tallies and rosters (how many engines are seeded, which cards run all they are said to be made
from). No law holds such a number in place and nobody decided it, so it is not stated as a theorem. Each
is kept with its date and the commit it was read at in `formal/knowledge_tree_counts.json`, and the
generator says when one has moved. Quote one only with that commit beside it.

214 halls, 713 names, 14 of them given.
-/

namespace AdaTree

/-! ## The givens

ENGINE: classes the first line of a script extends; no hall can print them
    47  Node3D   (first used on floor 0, Point_Zero)
    44  MeshInstance3D   (first used on floor 3, Point_Lines)
    48  RefCounted   (first used on floor 4, Point_Trace)
    45  Node   (first used on floor 37, Color_Paint)
    51  StaticBody3D   (first used on floor 38, Color_Walls)
    46  Node2D   (first used on floor 59, FormFinding_Descent)
    50  SoftBody3D   (first used on floor 139, SoftBodies_Soft_Body_Deformation)
    49  SceneTree   (first used on floor 203, CriticalAlgorithms_Algorithmic_Bias_Visualization)
    42  CharacterBody3D   (first used on floor 213, Primitives_Prefab_Test)

REPOSITORY: reached in the project, printed in no tutorial
    52  XRToolsPickable   (first used on floor 3, Point_Lines)
   564  res://commons/interactables/push_button.tscn   (first used on floor 108, Shader_10_ReactionDiffusion)
   562  res://algorithms/emergentsystems/ecosystemsimulation/ecosystem.gd   (first used on floor 170, SwarmIntelligence_Swarm_Intelligence_Algorithms)
   563  res://commons/audio/rack_templates/RackTemplates.gd   (first used on floor 179, ML_Evolution)

OUTSIDE: named by a path the text does not print (handed out with a lesson folder)
    43  JetBrainsMono-Medium.ttf   (first used on floor 10, Primitives_Profiles)

-/

/-- The givens: every name some hall loads and no hall prints. -/
def givens : List Nat := [47, 52, 44, 48, 43, 45, 51, 46, 564, 50, 562, 563, 49, 42]

def f000 : Hall := ⟨0, [160], [47]⟩  -- Point_Zero
def f001 : Hall := ⟨1, [390], [47]⟩  -- Point_One
def f002 : Hall := ⟨2, [391], [47]⟩  -- Point_Coordinates
def f003 : Hall := ⟨3, [484, 282, 318], [52, 47, 44]⟩  -- Point_Lines
def f004 : Hall := ⟨4, [672, 673, 488, 320], [484, 318, 47, 48]⟩  -- Point_Trace
def f005 : Hall := ⟨5, [276, 189, 493, 321, 674], [484, 318, 673, 47]⟩  -- Point_Triangle_Context
def f006 : Hall := ⟨6, [277, 322, 675, 190], [318, 673, 189, 47]⟩  -- Primitives_Polythedra
def f007 : Hall := ⟨7, [278, 164, 325, 191], [318, 189, 47]⟩  -- Point_Animatedcube
def f008 : Hall := ⟨8, [279, 333, 192], [318, 189, 47]⟩  -- Primitives_Ignorance
def f009 : Hall := ⟨9, [280, 140, 150], [47, 48]⟩  -- Primitives_Columns
def f010 : Hall := ⟨10, [252, 539], [43, 47, 48]⟩  -- Primitives_Profiles
def f011 : Hall := ⟨11, [253, 284, 139], [318, 140, 47]⟩  -- Primitives_Portals
def f012 : Hall := ⟨12, [254, 408, 287, 188, 163], [484, 318, 189, 164, 47]⟩  -- Primitives_Melencolia
def f013 : Hall := ⟨13, [105, 255], [44, 47]⟩  -- Trans_Pre
def f014 : Hall := ⟨14, [256, 106], [105, 47]⟩  -- Trans_Introduction
def f015 : Hall := ⟨15, [257, 107], [105, 47]⟩  -- Trans_Translation
def f016 : Hall := ⟨16, [258, 108], [105, 47]⟩  -- Trans_Rotation
def f017 : Hall := ⟨17, [695, 109], [105, 47]⟩  -- Trans_Carousel
def f018 : Hall := ⟨18, [691, 110], [105, 47]⟩  -- Trans_BooleanTunnel
def f019 : Hall := ⟨19, [570, 111], [105, 47]⟩  -- Trans_RotationArray
def f020 : Hall := ⟨20, [662, 112], [105, 47]⟩  -- Trans_SymmetrySpin
def f021 : Hall := ⟨21, [259, 113], [105, 47]⟩  -- Trans_Scale
def f022 : Hall := ⟨22, [260, 114], [105, 47]⟩  -- Trans_Body
def f023 : Hall := ⟨23, [261, 115], [105, 47]⟩  -- Trans_Pit
def f024 : Hall := ⟨24, [262, 116], [105, 47]⟩  -- Trans_Playground
def f025 : Hall := ⟨25, [554], [47]⟩  -- Logic_Event
def f026 : Hall := ⟨26, [263], [47]⟩  -- Array
def f027 : Hall := ⟨27, [264], [47]⟩  -- Tutorial_3D
def f028 : Hall := ⟨28, [379, 265], [48, 47]⟩  -- Tutorial_Tiling_Floor
def f029 : Hall := ⟨29, [266], [47]⟩  -- Tutorial_Tiling_Walls
def f030 : Hall := ⟨30, [267, 144], [47, 48]⟩  -- Tutorial_Disco
def f031 : Hall := ⟨31, [268], [47]⟩  -- Color_Context_Placed
def f032 : Hall := ⟨32, [269], [47]⟩  -- Color_Flashlight
def f033 : Hall := ⟨33, [270, 485, 319], [47, 52, 44]⟩  -- Color_Nails
def f034 : Hall := ⟨34, [271, 54], [47, 44]⟩  -- Color_Rainbow
def f035 : Hall := ⟨35, [272, 486], [47, 52]⟩  -- Color_Pillar
def f036 : Hall := ⟨36, [273, 371, 221, 157], [47, 48]⟩  -- Color_Grid_Pallet
def f037 : Hall := ⟨37, [274, 123, 158, 487], [47, 44, 45, 52]⟩  -- Color_Paint
def f038 : Hall := ⟨38, [275, 377, 372, 159], [47, 51, 48]⟩  -- Color_Walls
def f039 : Hall := ⟨39, [543], [47]⟩  -- Color_Optics_Glitch
def f040 : Hall := ⟨40, [336], [47]⟩  -- PatternFullSpace
def f041 : Hall := ⟨41, [368], [47]⟩  -- Pattern_Playground
def f042 : Hall := ⟨42, [8, 373, 222, 489], [47, 48, 52]⟩  -- Tutorial_Pattern
def f043 : Hall := ⟨43, [12, 374, 223, 490], [47, 48, 52]⟩  -- Array_Patterns
def f044 : Hall := ⟨44, [17, 13, 375, 224, 491], [47, 48, 52]⟩  -- Symmetry_Seventeen
def f045 : Hall := ⟨45, [233], [47]⟩  -- Pattern_Machines
def f046 : Hall := ⟨46, [20, 376, 225, 492], [47, 48, 52]⟩  -- Pattern_Temple
def f047 : Hall := ⟨47, [656, 203], [48, 47]⟩  -- Cloth_Factory
def f048 : Hall := ⟨48, [2, 697, 637], [47]⟩  -- Vectors_Act1_WhatAVectorIs
def f049 : Hall := ⟨49, [4, 638], []⟩  -- VFM_05_Launch
def f050 : Hall := ⟨50, [7, 639], []⟩  -- VFM_03_Motion
def f051 : Hall := ⟨51, [11, 703, 640], [47]⟩  -- Vectors_Act3_FieldsAndMotion
def f052 : Hall := ⟨52, [16, 178, 641], [47]⟩  -- Vectors_Act4a_KineticForces
def f053 : Hall := ⟨53, [21, 610, 642], [47]⟩  -- Vectors_Act4b_Oscillation
def f054 : Hall := ⟨54, [24, 380, 643], [47]⟩  -- Change_Choreography
def f055 : Hall := ⟨55, [26, 351, 644], [47]⟩  -- VFM_07_Gravity
def f056 : Hall := ⟨56, [31, 658, 645], [47]⟩  -- VFM_09_Legs
def f057 : Hall := ⟨57, [32, 240, 646], [47]⟩  -- VFM_08_Arena
def f058 : Hall := ⟨58, [669, 36, 211, 647], []⟩  -- Vectors_Act5_ForceAsPlace
def f059 : Hall := ⟨59, [172, 171], [46, 47]⟩  -- FormFinding_Descent
def f060 : Hall := ⟨60, [234, 553], [46]⟩  -- FormFinding_Catenary
def f061 : Hall := ⟨61, [611], [46]⟩  -- FormFinding_Relaxation
def f062 : Hall := ⟨62, [244], [46]⟩  -- FormFinding_Equilibrium
def f063 : Hall := ⟨63, [696], [46]⟩  -- FormFinding_Annealing
def f064 : Hall := ⟨64, [117], [46]⟩  -- FormFinding_Forge
def f065 : Hall := ⟨65, [0], [47]⟩  -- WaveFunctions_Intro
def f066 : Hall := ⟨66, [5], [47]⟩  -- WaveFunctions_Pendulum
def f067 : Hall := ⟨67, [9, 494], [47, 52]⟩  -- WaveFunctions_Sine_Space
def f068 : Hall := ⟨68, [10, 495, 323], [47, 52, 44]⟩  -- WaveFunctions_Unit_Circle
def f069 : Hall := ⟨69, [18, 496, 324], [47, 52, 44]⟩  -- WaveFunctions_3D_Wave_Propagation
def f070 : Hall := ⟨70, [19, 497, 326], [47, 52, 44]⟩  -- WaveFunctions_Effect_Sound
def f071 : Hall := ⟨71, [25, 498, 327], [47, 52, 44]⟩  -- Wavefunctions_Bernini
def f072 : Hall := ⟨72, [27, 360, 499, 328], [47, 48, 52, 44]⟩  -- WaveFunctions_John_Cage
def f073 : Hall := ⟨73, [30, 568, 500, 329], [47, 48, 52, 44]⟩  -- WaveFunctions_AirMusic
def f074 : Hall := ⟨74, [34, 330], [47, 44]⟩  -- Wavefunctions_Sky_Stairs
def f075 : Hall := ⟨75, [37, 501, 331], [47, 52, 44]⟩  -- WaveFunctions_TrigWalkingPath
def f076 : Hall := ⟨76, [39, 502, 332], [47, 52, 44]⟩  -- WaveFunctions_Synthesis_Lab
def f077 : Hall := ⟨77, [175], [47]⟩  -- Random_Definition
def f078 : Hall := ⟨78, [127], [47]⟩  -- Random_Entropies
def f079 : Hall := ⟨79, [152], [48]⟩  -- Random_Entropy
def f080 : Hall := ⟨80, [6, 503], [47, 52]⟩  -- Random_Remove
def f081 : Hall := ⟨81, [14, 504], [47, 52]⟩  -- Randomness_10_PRINT_Algorithm
def f082 : Hall := ⟨82, [15, 505], [47, 52]⟩  -- Random_Cubes
def f083 : Hall := ⟨83, [22, 506], [47, 52]⟩  -- Random_Rotate_Random_XYZ
def f084 : Hall := ⟨84, [23, 507, 334], [47, 52, 44]⟩  -- Random_Walk
def f085 : Hall := ⟨85, [28, 508], [47, 52]⟩  -- Random_Gaussian
def f086 : Hall := ⟨86, [29, 509], [47, 52]⟩  -- Random_Mushrooms
def f087 : Hall := ⟨87, [33, 510], [47, 52]⟩  -- Random_Space_Geometry
def f088 : Hall := ⟨88, [35, 511], [47, 52]⟩  -- Randomness_Examples_of_Randomness
def f089 : Hall := ⟨89, [38, 512], [47, 52]⟩  -- Random_Pheromone
def f090 : Hall := ⟨90, [40, 513], [47, 52]⟩  -- Random_Space
def f091 : Hall := ⟨91, [704, 41, 514], [48, 47, 52]⟩  -- Random_Game
def f092 : Hall := ⟨92, [1, 515], [47, 52]⟩  -- Random_Noise_Types
def f093 : Hall := ⟨93, [3, 594, 516], [47, 44, 52]⟩  -- Noise_Columns
def f094 : Hall := ⟨94, [367, 545], [47]⟩  -- Noise_One
def f095 : Hall := ⟨95, [335, 668], [47]⟩  -- Noise_Voxel
def f096 : Hall := ⟨96, [605, 364], [47]⟩  -- Noise_6_Wall
def f097 : Hall := ⟨97, [104, 705], [47]⟩  -- Noise_Inside_Noise
def f098 : Hall := ⟨98, [352, 702], [47]⟩  -- Noise_Cellular
def f099 : Hall := ⟨99, [692, 176], [47]⟩  -- Noise_Box
def f100 : Hall := ⟨100, [578, 576], [47]⟩  -- Noise_Space_10
def f101 : Hall := ⟨101, [693, 694], [47]⟩  -- Noise_Perlin_Simplex
def f102 : Hall := ⟨102, [204], [47]⟩  -- Lab_Path
def f103 : Hall := ⟨103, [137, 595, 392], [47, 52]⟩  -- Shader_01_Shaping
def f104 : Hall := ⟨104, [138, 596, 393], [47, 52]⟩  -- Shader_05_Patterns
def f105 : Hall := ⟨105, [556, 555, 597, 394], [48, 47, 52]⟩  -- Shader_11_QueerRubber
def f106 : Hall := ⟨106, [706, 598, 395], [47, 52]⟩  -- Shader_09_FBM
def f107 : Hall := ⟨107, [548, 599, 396], [47, 52]⟩  -- Shader_12_PinkExtravaganza
def f108 : Hall := ⟨108, [201, 196, 549, 600, 397], [45, 564, 47, 52]⟩  -- Shader_10_ReactionDiffusion
def f109 : Hall := ⟨109, [580, 398], [47, 52]⟩  -- CA_Introduction
def f110 : Hall := ⟨110, [701, 399], [47, 52]⟩  -- CA_ElementaryRules
def f111 : Hall := ⟨111, [239, 400], [47, 52]⟩  -- CA_GameOfLife
def f112 : Hall := ⟨112, [281, 401], [47, 52]⟩  -- CA_BeyondBinary
def f113 : Hall := ⟨113, [535, 402], [47, 52]⟩  -- CA_ExpandingSpace
def f114 : Hall := ⟨114, [197, 186, 403], [48, 47, 52]⟩  -- CA_SoftRules
def f115 : Hall := ⟨115, [538, 151, 404], [48, 47, 52]⟩  -- CA_AgentsCircuits
def f116 : Hall := ⟨116, [370, 174, 405], [48, 47, 52]⟩  -- CA_EdgeOfChaos
def f117 : Hall := ⟨117, [210, 285], [47, 44]⟩  -- Fractal_Recursion
def f118 : Hall := ⟨118, [685, 406, 286], [47, 52, 44]⟩  -- Fractal_RecursiveTrees
def f119 : Hall := ⟨119, [122, 407], [47, 52]⟩  -- Fractal_CantorSet
def f120 : Hall := ⟨120, [245, 409, 288], [47, 52, 44]⟩  -- Fractal_KochSierpinski
def f121 : Hall := ⟨121, [343, 410], [47, 52]⟩  -- Fractal_MengerSponge
def f122 : Hall := ⟨122, [657, 411], [47, 52]⟩  -- Fractal_GoldenSpiral
def f123 : Hall := ⟨123, [546, 412], [47, 52]⟩  -- Fractal_Synthesis
def f124 : Hall := ⟨124, [216, 590, 413, 289], [48, 47, 52, 44]⟩  -- LSystems_Grammar_Lab
def f125 : Hall := ⟨125, [217, 226, 414, 290], [48, 47, 52, 44]⟩  -- LSystems_Growth
def f126 : Hall := ⟨126, [218, 544, 415, 291], [48, 47, 52, 44]⟩  -- LSystems_Grammars_And_Curves
def f127 : Hall := ⟨127, [219, 208, 55, 416], [48, 47, 52]⟩  -- LSystems_Architecture
def f128 : Hall := ⟨128, [607, 153, 220, 417, 292], [48, 47, 52, 44]⟩  -- LSystems_Competition
def f129 : Hall := ⟨129, [173, 337, 418, 293], [48, 47, 52, 44]⟩  -- LSystems_Living
def f130 : Hall := ⟨130, [193, 195, 419], [48, 47, 52]⟩  -- LSystems_Shape_Grammars
def f131 : Hall := ⟨131, [601, 56, 420], [48, 47, 52]⟩  -- Assemblage_Same_Desire
def f132 : Hall := ⟨132, [185, 589, 421], [48, 47, 52]⟩  -- PG_Genetic_Evolution
def f133 : Hall := ⟨133, [227, 148, 422], [48, 47, 52]⟩  -- PG_Space_Colonization
def f134 : Hall := ⟨134, [228, 118, 423], [48, 47, 52]⟩  -- PG_Branching_Growth
def f135 : Hall := ⟨135, [540, 248, 424], [48, 47, 52]⟩  -- PG_Percolation_Network
def f136 : Hall := ⟨136, [124, 125, 425], [48, 47, 52]⟩  -- PG_Caves_Mazes
def f137 : Hall := ⟨137, [582, 194, 586, 426], [48, 47, 52]⟩  -- PG_Sculpted_Forms
def f138 : Hall := ⟨138, [552, 378, 427], [48, 47, 52]⟩  -- PG_Mirrored_Patterns
def f139 : Hall := ⟨139, [712, 615, 428], [50, 47, 52]⟩  -- SoftBodies_Soft_Body_Deformation
def f140 : Hall := ⟨140, [231, 616, 429], [50, 47, 52]⟩  -- SoftBodies_Cloth_Physics
def f141 : Hall := ⟨141, [617, 232, 430], [47, 50, 52]⟩  -- SoftBodies_Carusell
def f142 : Hall := ⟨142, [536, 618, 431], [50, 47, 52]⟩  -- SoftBodies_Obsticals
def f143 : Hall := ⟨143, [619, 537, 432], [47, 50, 52]⟩  -- SoftBodies_Obsticals_Part2
def f144 : Hall := ⟨144, [620, 698, 433, 608], [47, 48, 52]⟩  -- SoftBodies_Playground_of_Joy
def f145 : Hall := ⟨145, [621, 699, 434, 609], [47, 48, 52]⟩  -- SoftBodies_Affect_Theory_Visualization
def f146 : Hall := ⟨146, [198, 542, 435], [48, 47, 52]⟩  -- ProceduralGeneration_Reaction_Diffusion_Systems
def f147 : Hall := ⟨147, [547, 436], [47, 52]⟩  -- Topology_Entropy_Morphogenesis
def f148 : Hall := ⟨148, [365, 584], [45, 47]⟩  -- ISO_Introduction
def f149 : Hall := ⟨149, [339, 338], [45, 47]⟩  -- ISO_LookupTable
def f150 : Hall := ⟨150, [166, 165], [45, 47]⟩  -- ISO_ShapesGallery
def f151 : Hall := ⟨151, [229, 230], [45, 47]⟩  -- ISO_TorusGyroid
def f152 : Hall := ⟨152, [121, 585], [45, 47]⟩  -- ISO_Sculpting
def f153 : Hall := ⟨153, [167, 369], [45, 47]⟩  -- ISO_FlatTerrain
def f154 : Hall := ⟨154, [366, 247], [45, 47]⟩  -- ISO_PortalLandscape
def f155 : Hall := ⟨155, [389, 388], [45, 47]⟩  -- ISO_Caves
def f156 : Hall := ⟨156, [126, 202], [45, 47]⟩  -- ISO_CaveGeneration
def f157 : Hall := ⟨157, [359, 119], [45, 47]⟩  -- ISO_AnimatedNoise
def f158 : Hall := ⟨158, [344, 345], [45, 47]⟩  -- ISO_Metaballs
def f159 : Hall := ⟨159, [200, 587], [45, 47]⟩  -- ISO_ImplicitModeling
def f160 : Hall := ⟨160, [566, 565], [45, 47]⟩  -- ISO_RhizomeBody
def f161 : Hall := ⟨161, [103, 667], [45, 47]⟩  -- Boolean_Verbs
def f162 : Hall := ⟨162, [242, 162], [47]⟩  -- Boolean_Gallery
def f163 : Hall := ⟨163, [155, 602], [45, 47]⟩  -- Boolean_Works
def f164 : Hall := ⟨164, [676, 622, 437], [48, 564, 47, 52]⟩  -- SwarmIntelligence_PhysarumColony
def f165 : Hall := ⟨165, [199, 623, 438], [48, 564, 47, 52]⟩  -- SwarmIntelligence_FlowFields
def f166 : Hall := ⟨166, [205, 624, 439], [48, 564, 47, 52]⟩  -- SwarmIntelligence_Boids_Algorithm
def f167 : Hall := ⟨167, [209, 440, 625], [48, 52, 564, 47]⟩  -- SwarmIntelligence_Agent_Based_Modeling_ABM
def f168 : Hall := ⟨168, [149, 441, 626], [48, 52, 564, 47]⟩  -- SwarmIntelligence_Ant_Colony_Optimization
def f169 : Hall := ⟨169, [661, 442, 627], [48, 52, 564, 47]⟩  -- SwarmIntelligence_Particle_Swarm_Optimization
def f170 : Hall := ⟨170, [53, 363, 443, 628], [48, 562, 52, 564, 47]⟩  -- SwarmIntelligence_Swarm_Intelligence_Algorithms
def f171 : Hall := ⟨171, [677, 629, 444], [48, 47, 52]⟩  -- GT_Foundations
def f172 : Hall := ⟨172, [249, 630, 678, 445], [48, 47, 52]⟩  -- GT_Layout
def f173 : Hall := ⟨173, [571, 707, 631, 679, 446], [564, 47, 48, 52]⟩  -- GT_Pathfinding
def f174 : Hall := ⟨174, [250, 632, 447, 680, 572], [47, 52, 48]⟩  -- GT_Network_Analysis
def f175 : Hall := ⟨175, [541, 633, 251, 357, 573, 681, 448], [47, 48, 52]⟩  -- GT_Connectivity
def f176 : Hall := ⟨176, [686, 634, 682, 449], [48, 47, 52]⟩  -- GT_Spanning_Trees
def f177 : Hall := ⟨177, [207, 635, 450, 683, 574], [48, 47, 52]⟩  -- GT_Flow
def f178 : Hall := ⟨178, [340, 636, 451, 575, 684], [48, 47, 52]⟩  -- GT_Matching
def f179 : Hall := ⟨179, [517, 181, 452], [451, 48, 563, 47]⟩  -- ML_Evolution
def f180 : Hall := ⟨180, [283, 215, 453], [452, 48, 563, 47]⟩  -- ML_Gradient_Landscape
def f181 : Hall := ⟨181, [145, 146, 454], [453, 48, 563, 47]⟩  -- ML_Classification
def f182 : Hall := ⟨182, [671, 358, 455], [454, 48, 563, 47]⟩  -- ML_Neural_Networks
def f183 : Hall := ⟨183, [456, 521, 525], [52, 48, 563, 47]⟩  -- ML_Perception
def f184 : Hall := ⟨184, [348, 385, 591, 457, 522, 526], [456, 521, 525, 48]⟩  -- ML_Sequence_Memory
def f185 : Hall := ⟨185, [383, 212, 458, 523, 527, 349, 386, 592], [457, 522, 526, 348, 385, 591, 48]⟩  -- ML_Generative
def f186 : Hall := ⟨186, [382, 663, 459, 524, 528, 350, 387, 593, 384, 213], [458, 523, 527, 349, 386, 592, 383, 212, 48]⟩  -- ML_Synthesis
def f187 : Hall := ⟨187, [689, 184, 460, 294], [48, 564, 47, 52, 44]⟩  -- Euclid_Parallel
def f188 : Hall := ⟨188, [660, 659, 690, 461, 295], [564, 47, 48, 52, 44]⟩  -- NonEuclidean_Spaces
def f189 : Hall := ⟨189, [341, 77, 581, 462, 296], [460, 294, 48, 564, 47]⟩  -- Russell_Paradox
def f190 : Hall := ⟨190, [169, 687, 214, 78, 463, 297], [77, 462, 296, 48]⟩  -- Godel_Incompleteness
def f191 : Hall := ⟨191, [235, 182, 79, 464, 298], [77, 462, 296, 48]⟩  -- Escher_Impossible
def f192 : Hall := ⟨192, [708, 120, 80, 465, 299], [77, 462, 296, 48]⟩  -- Brouwer_Intuitionism
def f193 : Hall := ⟨193, [557, 206, 81, 466, 300], [77, 462, 296, 48]⟩  -- Florensky_Paraconsistent
def f194 : Hall := ⟨194, [141, 664, 82, 467, 301, 342, 170, 688, 236, 709, 558], [77, 462, 296, 341, 169, 687, 235, 708, 557, 48]⟩  -- Crisis_Synthesis
def f195 : Hall := ⟨195, [74, 243, 76, 83, 302, 468], [77, 294, 460, 48]⟩  -- QFEP_Introduction
def f196 : Hall := ⟨196, [531, 187, 532, 84, 303, 469], [77, 294, 460, 48]⟩  -- QFEP_F_Term
def f197 : Hall := ⟨197, [529, 179, 530, 85, 304, 470], [77, 294, 460, 48]⟩  -- QFEP_E_Term
def f198 : Hall := ⟨198, [550, 246, 551, 86, 305, 471, 75], [77, 294, 460, 74, 48]⟩  -- QFEP_Lambda_Spectrum
def f199 : Hall := ⟨199, [603, 381, 128, 87, 306, 472], [77, 294, 460, 48]⟩  -- QFEP_Phi_Term
def f200 : Hall := ⟨200, [670, 613, 180, 612, 88, 307, 473], [77, 294, 460, 48]⟩  -- QFEP_Edge_Of_Chaos
def f201 : Hall := ⟨201, [579, 241, 583, 577, 89, 308, 474], [77, 294, 460, 48]⟩  -- QFEP_Sandbox
def f202 : Hall := ⟨202, [347, 665, 346, 90, 309, 475], [77, 294, 460, 48]⟩  -- QFEP_Synthesis
def f203 : Hall := ⟨203, [648, 66, 129, 177, 99, 59, 91, 310, 476, 559], [77, 294, 460, 557, 48, 49]⟩  -- CriticalAlgorithms_Algorithmic_Bias_Visualization
def f204 : Hall := ⟨204, [588, 183, 62, 67, 130, 649, 92, 311, 477], [66, 129, 648, 77, 294, 460, 48]⟩  -- CriticalAlgorithms_Applied_Ethics
def f205 : Hall := ⟨205, [142, 154, 61, 68, 131, 650, 93, 312, 478, 560], [66, 129, 648, 77, 294, 460, 557, 48]⟩  -- SpeculativeComputation_Paraconsistent_Engineering
def f206 : Hall := ⟨206, [700, 604, 64, 69, 132, 651, 94, 313, 479, 143, 561], [66, 129, 648, 77, 294, 460, 142, 557, 48]⟩  -- SpeculativeComputation_Situated_Computation
def f207 : Hall := ⟨207, [156, 147, 60, 70, 133, 652, 95, 314, 480], [66, 129, 648, 77, 294, 460, 48]⟩  -- SpeculativeComputation_Collective_Knowledge
def f208 : Hall := ⟨208, [353, 567, 63, 71, 134, 653, 96, 315, 481], [66, 129, 648, 77, 294, 460, 48]⟩  -- SpeculativeComputation_Rhizome_Network
def f209 : Hall := ⟨209, [100, 518, 361, 57, 58, 72, 135, 654, 97, 316, 482, 354], [66, 129, 648, 77, 294, 460, 353, 48]⟩  -- AdvancedLaboratory_Lab_Equipment_Simulation
def f210 : Hall := ⟨210, [666, 65, 73, 136, 655, 101, 362, 519, 355, 98, 317, 483], [66, 129, 648, 100, 361, 518, 353, 77, 294, 460]⟩  -- PostCrisis_Synthesis
def f211 : Hall := ⟨211, [237, 569, 520, 102, 356], [519, 101, 355, 48, 46]⟩  -- Playground_PrincipalPlaces
def f212 : Hall := ⟨212, [533, 614, 238], [237, 48, 47]⟩  -- Primitives_Prefab_Library
def f213 : Hall := ⟨213, [711, 710, 161, 168, 606, 534], [533, 42, 48, 47]⟩  -- Primitives_Prefab_Test

/-- The tower: all 214 halls from the roof down. -/
def tower : List Hall := [
  f000, f001, f002, f003, f004, f005, f006, f007, f008, f009, f010, f011, f012, f013, f014, f015, f016, f017, f018,
  f019, f020, f021, f022, f023, f024, f025, f026, f027, f028, f029, f030, f031, f032, f033, f034, f035, f036, f037,
  f038, f039, f040, f041, f042, f043, f044, f045, f046, f047, f048, f049, f050, f051, f052, f053, f054, f055, f056,
  f057, f058, f059, f060, f061, f062, f063, f064, f065, f066, f067, f068, f069, f070, f071, f072, f073, f074, f075,
  f076, f077, f078, f079, f080, f081, f082, f083, f084, f085, f086, f087, f088, f089, f090, f091, f092, f093, f094,
  f095, f096, f097, f098, f099, f100, f101, f102, f103, f104, f105, f106, f107, f108, f109, f110, f111, f112, f113,
  f114, f115, f116, f117, f118, f119, f120, f121, f122, f123, f124, f125, f126, f127, f128, f129, f130, f131, f132,
  f133, f134, f135, f136, f137, f138, f139, f140, f141, f142, f143, f144, f145, f146, f147, f148, f149, f150, f151,
  f152, f153, f154, f155, f156, f157, f158, f159, f160, f161, f162, f163, f164, f165, f166, f167, f168, f169, f170,
  f171, f172, f173, f174, f175, f176, f177, f178, f179, f180, f181, f182, f183, f184, f185, f186, f187, f188, f189,
  f190, f191, f192, f193, f194, f195, f196, f197, f198, f199, f200, f201, f202, f203, f204, f205, f206, f207, f208,
  f209, f210, f211, f212, f213
]

/-! ## The tower -/

set_option maxRecDepth 100000 in
/-- Over its givens the tower closes: every carry names a hall above it that holds the file, and no hall
    loads a file another hall prints without saying where it comes from. -/
theorem tower_closes_over_its_givens : Closed givens tower := by decide +kernel

set_option maxRecDepth 100000 in
/-- Over nothing the tower fails on floor 0 (Point_Zero), at `Node3D`. The world was already running. -/
theorem tower_does_not_close_over_nothing : firstGap [] tower = some (0, 47) := by decide +kernel

set_option maxRecDepth 100000 in
/-- Every name is held by one hall only. So when a walk needs a name there is one hall that can give it,
    and a track that cannot be shortened by one hall is the shortest there is. -/
theorem every_name_has_one_home : allDifferent (names tower) = true := by decide +kernel

/-! ### The laws, in this tower

The statements above were computed. These three follow from them by the laws, and they speak of EVERY
choice of halls, not of the tracks this file happens to list. -/

/-- The principle holds in the tower, said without the procedure. -/
theorem in_the_tower_everything_is_introduced_before_it_is_used : IntroducedBeforeUsed givens tower :=
  (closed_iff_introduced_before_used tower givens).mp tower_closes_over_its_givens

/-- Choose any halls of the tower. If with each hall you keep every hall that holds a name it uses, the
    walk closes. -/
theorem in_the_tower_a_track_that_keeps_its_sources_closes (keep : Hall → Bool)
    (sources : ∀ h, h ∈ tower → keep h = true → ∀ u, u ∈ h.uses → u ∉ givens → u ∉ h.intro →
      ∀ g, g ∈ tower → u ∈ g.intro → keep g = true) :
    Closed givens (tower.filter keep) :=
  a_track_that_keeps_its_sources_closes givens tower keep tower_closes_over_its_givens sources

/-- Choose any halls of the tower so that the walk closes. Then for every hall you kept and every name
    it uses, you kept the one hall that holds it. No closing track is shorter than the one listed. -/
theorem in_the_tower_no_closing_track_skips_a_home (keep : Hall → Bool)
    (closed : Closed givens (tower.filter keep))
    (h : Hall) (inTower : h ∈ tower) (kept : keep h = true)
    (u : Nat) (used : u ∈ h.uses) (notGiven : u ∉ givens) (notOwn : u ∉ h.intro)
    (home : Hall) (homeInTower : home ∈ tower) (holds : u ∈ home.intro) : keep home = true :=
  a_closing_track_keeps_the_one_home givens tower keep
    (one_home_of_allDifferent tower every_name_has_one_home) closed h inTower kept u used notGiven notOwn
    home homeInTower holds

/-! ### The anomalies of the tower

`givens` is a list this file was handed. `anomalies tower` is what the walk itself turns up: every use that
nothing above it has introduced. -/

set_option maxRecDepth 100000 in
/-- The walk turns up the same 14 names as the list. The givens are not a choice. -/
theorem the_anomalies_of_the_tower_are_its_givens :
    (anomalies tower).all givens.contains = true ∧ givens.all (anomalies tower).contains = true := by
  decide +kernel

/-- The tower runs on a base exactly when the base holds all 14. -/
theorem the_tower_runs_exactly_on_its_givens (base : List Nat) :
    Closed base tower ↔ ∀ g, g ∈ givens → g ∈ base := by
  rw [closed_iff_anomalies_given]
  have same := the_anomalies_of_the_tower_are_its_givens
  constructor
  · intro all g isGiven
    exact all g (by simpa using List.all_eq_true.mp same.2 g isGiven)
  · intro all u isAnomaly
    exact all u (by simpa using List.all_eq_true.mp same.1 u isAnomaly)

/-- Leave out any one of them and the tower does not run, whatever else it is given. -/
theorem the_tower_runs_on_nothing_less (base : List Nat) (g : Nat) (isGiven : g ∈ givens)
    (missing : g ∉ base) : ¬ Closed base tower :=
  fun closed => missing ((the_tower_runs_exactly_on_its_givens base).mp closed g isGiven)

/-- What a walk lacks beyond the givens: every such name once, in the order the walk meets them.
    `firstGap` stops at the first; this is the whole list. -/
def lacks (walk : List Hall) : List Nat :=
  distinctFrom [] ((anomalies walk).filter (fun u => !givens.contains u))

/-- ⟨floor, name⟩: a carried file of which the hall's own text names a copy in a study folder. -/
def supplied : List (Nat × Nat) := [
  (179, 451), (180, 452), (181, 453), (182, 454), (184, 456), (184, 521), (184, 525), (185, 457), (185, 522),
  (185, 526), (185, 348), (185, 385), (185, 591), (186, 458), (186, 523), (186, 527), (186, 349), (186, 386),
  (186, 592), (186, 383), (186, 212), (195, 77), (195, 294), (195, 460), (196, 77), (196, 294), (196, 460),
  (197, 77), (197, 294), (197, 460), (198, 77), (198, 294), (198, 460), (198, 74), (199, 77), (199, 294), (199, 460),
  (200, 77), (200, 294), (200, 460), (201, 77), (201, 294), (201, 460), (202, 77), (202, 294), (202, 460), (203, 77),
  (203, 294), (203, 460), (203, 557), (204, 66), (204, 129), (204, 648), (204, 77), (204, 294), (204, 460),
  (205, 66), (205, 129), (205, 648), (205, 77), (205, 294), (205, 460), (205, 557), (206, 66), (206, 129),
  (206, 648), (206, 77), (206, 294), (206, 460), (206, 142), (206, 557), (207, 66), (207, 129), (207, 648),
  (207, 77), (207, 294), (207, 460), (208, 66), (208, 129), (208, 648), (208, 77), (208, 294), (208, 460), (209, 66),
  (209, 129), (209, 648), (209, 77), (209, 294), (209, 460), (209, 353), (210, 66), (210, 129), (210, 648),
  (210, 100), (210, 361), (210, 518), (210, 353), (210, 77), (210, 294), (210, 460)
]

/-- The same hall for a student who takes the supplied copies: those uses fall away. -/
def lighten (h : Hall) : Hall :=
  ⟨h.floor, h.intro, h.uses.filter (fun u => !supplied.contains (h.floor, u))⟩

def withFolders (walk : List Hall) : List Hall := walk.map lighten

/-- Nothing to compute: taking supplied copies only takes uses away, and fewer uses never break a walk. -/
theorem the_tower_closes_with_the_study_folders : Closed givens (withFolders tower) :=
  fewer_uses_never_break_a_walk tower lighten (fun _ => rfl)
    (fun _ _ inLight => (List.mem_filter.mp inLight).1) givens tower_closes_over_its_givens

/-! ## The university tracks: a student who takes only these halls, in this order -/

def trackA : List Hall := [f000, f002, f026, f048, f050, f052, f053, f067, f084, f085, f096, f101, f110, f111, f120, f124, f166, f182]

set_option maxRecDepth 100000 in
/-- TrackA, by hand, does not close: floor 182 (ML_Neural_Networks) uses `point_body.gd` as held on floor 181 (ML_Classification), which the track skips. -/
theorem trackA_first_gap_by_hand : firstGap givens trackA = some (182, 454) := by decide +kernel

set_option maxRecDepth 100000 in
/-- Everything TrackA, by hand, lacks, not only the first (1):
      `point_body.gd` as held on floor 181 (ML_Classification)
-/
theorem trackA_lacks_by_hand : lacks trackA = [454] := by decide +kernel

set_option maxRecDepth 100000 in
theorem trackA_closes_with_folders : Closed givens (withFolders trackA) := by decide +kernel

def trackB : List Hall := [f003, f006, f026, f027, f043, f059, f060, f061, f063, f120, f124, f127, f136, f140, f149, f151, f163]

set_option maxRecDepth 100000 in
/-- TrackB, by hand, does not close: floor 6 (Primitives_Polythedra) uses `trace_archive.gd` as held on floor 4 (Point_Trace), which the track skips. -/
theorem trackB_first_gap_by_hand : firstGap givens trackB = some (6, 673) := by decide +kernel

set_option maxRecDepth 100000 in
/-- Everything TrackB, by hand, lacks, not only the first (2):
      `trace_archive.gd` as held on floor 4 (Point_Trace)
      `face_body.gd` as held on floor 5 (Point_Triangle_Context)
-/
theorem trackB_lacks_by_hand : lacks trackB = [673, 189] := by decide +kernel

set_option maxRecDepth 100000 in
/-- TrackB, with the study folders, does not close: floor 6 (Primitives_Polythedra) uses `trace_archive.gd` as held on floor 4 (Point_Trace), which the track skips. -/
theorem trackB_first_gap_with_folders : firstGap givens (withFolders trackB) = some (6, 673) := by decide +kernel

set_option maxRecDepth 100000 in
/-- Everything TrackB, with the study folders, lacks, not only the first (2):
      `trace_archive.gd` as held on floor 4 (Point_Trace)
      `face_body.gd` as held on floor 5 (Point_Triangle_Context)
-/
theorem trackB_lacks_with_folders : lacks (withFolders trackB) = [673, 189] := by decide +kernel

/-- With floors 4 (Point_Trace), 5 (Point_Triangle_Context) taken before, TrackB closes with the study folders. -/
def trackBRepaired : List Hall := [f003, f004, f005, f006, f026, f027, f043, f059, f060, f061, f063, f120, f124, f127, f136, f140, f149, f151, f163]

set_option maxRecDepth 100000 in
theorem trackB_repaired_closes_with_folders : Closed givens (withFolders trackBRepaired) := by decide +kernel

def trackC : List Hall := [f001, f043, f050, f076, f081, f120, f145, f166, f182, f189, f190, f195, f203, f204]

set_option maxRecDepth 100000 in
/-- TrackC, by hand, does not close: floor 182 (ML_Neural_Networks) uses `point_body.gd` as held on floor 181 (ML_Classification), which the track skips. -/
theorem trackC_first_gap_by_hand : firstGap givens trackC = some (182, 454) := by decide +kernel

set_option maxRecDepth 100000 in
/-- Everything TrackC, by hand, lacks, not only the first (4):
      `point_body.gd` as held on floor 181 (ML_Classification)
      `point_body.gd` as held on floor 187 (Euclid_Parallel)
      `line_skin.gd` as held on floor 187 (Euclid_Parallel)
      `reports.gd` as held on floor 193 (Florensky_Paraconsistent)
-/
theorem trackC_lacks_by_hand : lacks trackC = [454, 460, 294, 557] := by decide +kernel

set_option maxRecDepth 100000 in
/-- TrackC, with the study folders, does not close: floor 189 (Russell_Paradox) uses `point_body.gd` as held on floor 187 (Euclid_Parallel), which the track skips. -/
theorem trackC_first_gap_with_folders : firstGap givens (withFolders trackC) = some (189, 460) := by decide +kernel

set_option maxRecDepth 100000 in
/-- Everything TrackC, with the study folders, lacks, not only the first (2):
      `point_body.gd` as held on floor 187 (Euclid_Parallel)
      `line_skin.gd` as held on floor 187 (Euclid_Parallel)
-/
theorem trackC_lacks_with_folders : lacks (withFolders trackC) = [460, 294] := by decide +kernel

/-- With floor 187 (Euclid_Parallel) taken before, TrackC closes with the study folders. -/
def trackCRepaired : List Hall := [f001, f043, f050, f076, f081, f120, f145, f166, f182, f187, f189, f190, f195, f203, f204]

set_option maxRecDepth 100000 in
theorem trackC_repaired_closes_with_folders : Closed givens (withFolders trackCRepaired) := by decide +kernel

/-! ## A track for every hall

For one hall: the halls to take first, itself last. Lean checks that each track closes and that no hall
in it can be left out. By `in_the_tower_no_closing_track_skips_a_home` no closing track is shorter.
-/

/-- The halls on these floors, in tower order. -/
def walkOf (floors : List Nat) : List Hall := tower.filter (fun h => floors.contains h.floor)

/-- By hand: halls that need no other hall first (164). -/
def aloneByHand : List Nat := [
  0, 1, 2, 3, 9, 10, 13, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47,
  48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76,
  77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103,
  104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 116, 117, 118, 119, 120, 121, 122, 123, 124, 125, 126,
  127, 128, 129, 130, 131, 132, 133, 134, 135, 136, 137, 138, 139, 140, 141, 142, 143, 144, 145, 146, 147, 148, 149,
  150, 151, 152, 153, 154, 155, 156, 157, 158, 159, 160, 161, 162, 163, 164, 165, 166, 167, 168, 169, 170, 171, 172,
  173, 174, 175, 176, 177, 178, 183, 187, 188
]

/-- By hand: every other hall (50), with the floors to take, itself last. The longest is floor 213 (Primitives_Prefab_Test): 10 halls. -/
def tracksByHand : List (Nat × List Nat) := [
  (4, [3, 4]),  -- Point_Trace
  (5, [3, 4, 5]),  -- Point_Triangle_Context
  (6, [3, 4, 5, 6]),  -- Primitives_Polythedra
  (7, [3, 4, 5, 7]),  -- Point_Animatedcube
  (8, [3, 4, 5, 8]),  -- Primitives_Ignorance
  (11, [3, 9, 11]),  -- Primitives_Portals
  (12, [3, 4, 5, 7, 12]),  -- Primitives_Melencolia
  (14, [13, 14]),  -- Trans_Introduction
  (15, [13, 15]),  -- Trans_Translation
  (16, [13, 16]),  -- Trans_Rotation
  (17, [13, 17]),  -- Trans_Carousel
  (18, [13, 18]),  -- Trans_BooleanTunnel
  (19, [13, 19]),  -- Trans_RotationArray
  (20, [13, 20]),  -- Trans_SymmetrySpin
  (21, [13, 21]),  -- Trans_Scale
  (22, [13, 22]),  -- Trans_Body
  (23, [13, 23]),  -- Trans_Pit
  (24, [13, 24]),  -- Trans_Playground
  (179, [178, 179]),  -- ML_Evolution
  (180, [178, 179, 180]),  -- ML_Gradient_Landscape
  (181, [178, 179, 180, 181]),  -- ML_Classification
  (182, [178, 179, 180, 181, 182]),  -- ML_Neural_Networks
  (184, [183, 184]),  -- ML_Sequence_Memory
  (185, [183, 184, 185]),  -- ML_Generative
  (186, [183, 184, 185, 186]),  -- ML_Synthesis
  (189, [187, 189]),  -- Russell_Paradox
  (190, [187, 189, 190]),  -- Godel_Incompleteness
  (191, [187, 189, 191]),  -- Escher_Impossible
  (192, [187, 189, 192]),  -- Brouwer_Intuitionism
  (193, [187, 189, 193]),  -- Florensky_Paraconsistent
  (194, [187, 189, 190, 191, 192, 193, 194]),  -- Crisis_Synthesis
  (195, [187, 189, 195]),  -- QFEP_Introduction
  (196, [187, 189, 196]),  -- QFEP_F_Term
  (197, [187, 189, 197]),  -- QFEP_E_Term
  (198, [187, 189, 195, 198]),  -- QFEP_Lambda_Spectrum
  (199, [187, 189, 199]),  -- QFEP_Phi_Term
  (200, [187, 189, 200]),  -- QFEP_Edge_Of_Chaos
  (201, [187, 189, 201]),  -- QFEP_Sandbox
  (202, [187, 189, 202]),  -- QFEP_Synthesis
  (203, [187, 189, 193, 203]),  -- CriticalAlgorithms_Algorithmic_Bias_Visualization
  (204, [187, 189, 193, 203, 204]),  -- CriticalAlgorithms_Applied_Ethics
  (205, [187, 189, 193, 203, 205]),  -- SpeculativeComputation_Paraconsistent_Engineering
  (206, [187, 189, 193, 203, 205, 206]),  -- SpeculativeComputation_Situated_Computation
  (207, [187, 189, 193, 203, 207]),  -- SpeculativeComputation_Collective_Knowledge
  (208, [187, 189, 193, 203, 208]),  -- SpeculativeComputation_Rhizome_Network
  (209, [187, 189, 193, 203, 208, 209]),  -- AdvancedLaboratory_Lab_Equipment_Simulation
  (210, [187, 189, 193, 203, 208, 209, 210]),  -- PostCrisis_Synthesis
  (211, [187, 189, 193, 203, 208, 209, 210, 211]),  -- Playground_PrincipalPlaces
  (212, [187, 189, 193, 203, 208, 209, 210, 211, 212]),  -- Primitives_Prefab_Library
  (213, [187, 189, 193, 203, 208, 209, 210, 211, 212, 213])  -- Primitives_Prefab_Test
]

set_option maxRecDepth 100000 in
theorem alone_by_hand_stand_alone :
    aloneByHand.all (fun f => (firstGap givens (walkOf [f])).isNone) = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem every_track_closes_by_hand :
    tracksByHand.all (fun t => (firstGap givens (walkOf t.2)).isNone) = true := by decide +kernel

set_option maxRecDepth 100000 in
/-- Take any one hall out of a track, other than the hall it leads to, and it no longer closes. -/
theorem no_hall_can_be_left_out_by_hand :
    tracksByHand.all (fun t => t.2.all (fun g =>
      g == t.1 || (firstGap givens (walkOf (t.2.erase g))).isSome)) = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem every_hall_is_counted_by_hand :
    tower.all (fun h => aloneByHand.contains h.floor || tracksByHand.any (fun t => t.1 == h.floor)) = true := by
  decide +kernel

/-- By hand: the track of every hall, as a walk. -/
def allTracksByHand : List (List Hall) :=
  aloneByHand.map (fun f => walkOf [f]) ++ tracksByHand.map (fun t => walkOf t.2)

theorem each_track_closes_by_hand : ∀ w, w ∈ allTracksByHand → Closed givens w := by
  intro w inTracks
  rcases List.mem_append.mp inTracks with isAlone | isLeaning
  · rcases List.mem_map.mp isAlone with ⟨f, inList, same⟩
    rw [← same]
    exact Option.isNone_iff_eq_none.mp (List.all_eq_true.mp alone_by_hand_stand_alone f inList)
  · rcases List.mem_map.mp isLeaning with ⟨t, inList, same⟩
    rw [← same]
    exact Option.isNone_iff_eq_none.mp (List.all_eq_true.mp every_track_closes_by_hand t inList)

/-- Choose any halls, in any order, as often as you like, and take each with its track: the walk closes.
    The tower gives one order; the principle holds in every order that keeps the tracks whole. -/
theorem any_tracks_in_any_order_close_by_hand (chosen : List (List Hall))
    (areTracks : ∀ w, w ∈ chosen → w ∈ allTracksByHand) : Closed givens chosen.flatten :=
  closed_walks_in_any_order givens chosen (fun w inChosen => each_track_closes_by_hand w (areTracks w inChosen))

/-- One such order: the 164 halls that stand alone, walked from the bottom of the tower up. -/
theorem the_alone_halls_close_walked_upward_by_hand :
    Closed givens (aloneByHand.reverse.map (fun f => walkOf [f])).flatten :=
  any_tracks_in_any_order_close_by_hand _ (fun w inChosen => by
    rcases List.mem_map.mp inChosen with ⟨f, inReversed, same⟩
    exact List.mem_append_left _ (List.mem_map.mpr ⟨f, List.mem_reverse.mp inReversed, same⟩))

/-- With the study folders: halls that need no other hall first (187). -/
def aloneWithFolders : List Nat := [
  0, 1, 2, 3, 9, 10, 13, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47,
  48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76,
  77, 78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103,
  104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 116, 117, 118, 119, 120, 121, 122, 123, 124, 125, 126,
  127, 128, 129, 130, 131, 132, 133, 134, 135, 136, 137, 138, 139, 140, 141, 142, 143, 144, 145, 146, 147, 148, 149,
  150, 151, 152, 153, 154, 155, 156, 157, 158, 159, 160, 161, 162, 163, 164, 165, 166, 167, 168, 169, 170, 171, 172,
  173, 174, 175, 176, 177, 178, 179, 180, 181, 182, 183, 184, 185, 186, 187, 188, 195, 196, 197, 198, 199, 200, 201,
  202, 203, 204, 205, 206, 207, 208, 209, 210
]

/-- With the study folders: every other hall (27), with the floors to take, itself last. The longest is floor 194 (Crisis_Synthesis): 7 halls. -/
def tracksWithFolders : List (Nat × List Nat) := [
  (4, [3, 4]),  -- Point_Trace
  (5, [3, 4, 5]),  -- Point_Triangle_Context
  (6, [3, 4, 5, 6]),  -- Primitives_Polythedra
  (7, [3, 4, 5, 7]),  -- Point_Animatedcube
  (8, [3, 4, 5, 8]),  -- Primitives_Ignorance
  (11, [3, 9, 11]),  -- Primitives_Portals
  (12, [3, 4, 5, 7, 12]),  -- Primitives_Melencolia
  (14, [13, 14]),  -- Trans_Introduction
  (15, [13, 15]),  -- Trans_Translation
  (16, [13, 16]),  -- Trans_Rotation
  (17, [13, 17]),  -- Trans_Carousel
  (18, [13, 18]),  -- Trans_BooleanTunnel
  (19, [13, 19]),  -- Trans_RotationArray
  (20, [13, 20]),  -- Trans_SymmetrySpin
  (21, [13, 21]),  -- Trans_Scale
  (22, [13, 22]),  -- Trans_Body
  (23, [13, 23]),  -- Trans_Pit
  (24, [13, 24]),  -- Trans_Playground
  (189, [187, 189]),  -- Russell_Paradox
  (190, [187, 189, 190]),  -- Godel_Incompleteness
  (191, [187, 189, 191]),  -- Escher_Impossible
  (192, [187, 189, 192]),  -- Brouwer_Intuitionism
  (193, [187, 189, 193]),  -- Florensky_Paraconsistent
  (194, [187, 189, 190, 191, 192, 193, 194]),  -- Crisis_Synthesis
  (211, [210, 211]),  -- Playground_PrincipalPlaces
  (212, [210, 211, 212]),  -- Primitives_Prefab_Library
  (213, [210, 211, 212, 213])  -- Primitives_Prefab_Test
]

set_option maxRecDepth 100000 in
theorem alone_with_folders_stand_alone :
    aloneWithFolders.all (fun f => (firstGap givens (withFolders (walkOf [f]))).isNone) = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem every_track_closes_with_folders :
    tracksWithFolders.all (fun t => (firstGap givens (withFolders (walkOf t.2))).isNone) = true := by decide +kernel

set_option maxRecDepth 100000 in
/-- Take any one hall out of a track, other than the hall it leads to, and it no longer closes. -/
theorem no_hall_can_be_left_out_with_folders :
    tracksWithFolders.all (fun t => t.2.all (fun g =>
      g == t.1 || (firstGap givens (withFolders (walkOf (t.2.erase g)))).isSome)) = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem every_hall_is_counted_with_folders :
    tower.all (fun h => aloneWithFolders.contains h.floor || tracksWithFolders.any (fun t => t.1 == h.floor)) = true := by
  decide +kernel

/-- With the study folders: the track of every hall, as a walk. -/
def allTracksWithFolders : List (List Hall) :=
  aloneWithFolders.map (fun f => withFolders (walkOf [f])) ++ tracksWithFolders.map (fun t => withFolders (walkOf t.2))

theorem each_track_closes_with_folders : ∀ w, w ∈ allTracksWithFolders → Closed givens w := by
  intro w inTracks
  rcases List.mem_append.mp inTracks with isAlone | isLeaning
  · rcases List.mem_map.mp isAlone with ⟨f, inList, same⟩
    rw [← same]
    exact Option.isNone_iff_eq_none.mp (List.all_eq_true.mp alone_with_folders_stand_alone f inList)
  · rcases List.mem_map.mp isLeaning with ⟨t, inList, same⟩
    rw [← same]
    exact Option.isNone_iff_eq_none.mp (List.all_eq_true.mp every_track_closes_with_folders t inList)

/-- Choose any halls, in any order, as often as you like, and take each with its track: the walk closes.
    The tower gives one order; the principle holds in every order that keeps the tracks whole. -/
theorem any_tracks_in_any_order_close_with_folders (chosen : List (List Hall))
    (areTracks : ∀ w, w ∈ chosen → w ∈ allTracksWithFolders) : Closed givens chosen.flatten :=
  closed_walks_in_any_order givens chosen (fun w inChosen => each_track_closes_with_folders w (areTracks w inChosen))

/-- One such order: the 187 halls that stand alone, walked from the bottom of the tower up. -/
theorem the_alone_halls_close_walked_upward_with_folders :
    Closed givens (aloneWithFolders.reverse.map (fun f => withFolders (walkOf [f]))).flatten :=
  any_tracks_in_any_order_close_with_folders _ (fun w inChosen => by
    rcases List.mem_map.mp inChosen with ⟨f, inReversed, same⟩
    exact List.mem_append_left _ (List.mem_map.mpr ⟨f, List.mem_reverse.mp inReversed, same⟩))

set_option maxRecDepth 100000 in
/-- The order is not free everywhere: walked from the bottom up, hall by hall, the tower breaks at once.
    Floor 213 (Primitives_Prefab_Test) uses `prefab_stock.gd` as held on floor 212 (Primitives_Prefab_Library). -/
theorem the_tower_walked_upward_breaks : firstGap givens tower.reverse = some (213, 533) := by decide +kernel

/-! ## The stations

A tutorial station (`tutorial_plinth` in `commons/void/rooms.json`) stands on a floor and names one file on
its plaque. 41 stations stand on 32 floors today. Read as introductions: does each stand where its file
is printed, and does a visitor who takes only the floors with a station, from the roof down, meet
everything before it is used?

Against Track A of the syllabus: no station on floor 2 (Point_Coordinates), floor 52 (Vectors_Act4a_KineticForces), floor 53 (Vectors_Act4b_Oscillation), floor 85 (Random_Gaussian), floor 101 (Noise_Perlin_Simplex); a station outside the track on floor 3 (Point_Lines), floor 6 (Primitives_Polythedra), floor 27 (Tutorial_3D), floor 43 (Array_Patterns), floor 60 (FormFinding_Catenary), floor 61 (FormFinding_Relaxation), floor 76 (WaveFunctions_Synthesis_Lab), floor 81 (Randomness_10_PRINT_Algorithm), floor 127 (LSystems_Architecture), floor 136 (PG_Caves_Mazes), floor 140 (SoftBodies_Cloth_Physics), floor 145 (SoftBodies_Affect_Theory_Visualization), floor 151 (ISO_TorusGyroid), floor 163 (Boolean_Works), floor 189 (Russell_Paradox), floor 190 (Godel_Incompleteness), floor 195 (QFEP_Introduction), floor 203 (CriticalAlgorithms_Algorithmic_Bias_Visualization), floor 204 (CriticalAlgorithms_Applied_Ethics).
-/

/-- ⟨floor, name⟩: every station, with the file its plaque names as held on its own floor. -/
def stations : List (Nat × Nat) := [
  (0, 160),  -- tutorial-f000-counter, counter.gd
  (3, 282),  -- tutorial-f003-lines, line.gd
  (6, 277),  -- tutorial-f006-closure, lesson.gd
  (26, 263),  -- tutorial-f026-row, lesson.gd
  (26, 263),  -- tutorial-f026-grid, lesson.gd
  (27, 264),  -- tutorial-f027-flight, lesson.gd
  (43, 12),  -- tutorial-f043-patterns, 04_surface_frame.gd
  (48, 2),  -- tutorial-f048-direction, 01_vectors.gd
  (48, 2),  -- tutorial-f048-addition, 01_vectors.gd
  (48, 2),  -- tutorial-f048-projection, 01_vectors.gd
  (50, 7),  -- tutorial-f050-mass, 03_mass.gd
  (50, 7),  -- tutorial-f050-trolley, 03_mass.gd
  (60, 234),  -- tutorial-f060-catenary, hanging_span.gd
  (61, 611),  -- tutorial-f061-relaxation, spring_history.gd
  (67, 9),  -- tutorial-f067-tray, 03_sine_surface.gd
  (67, 9),  -- tutorial-f067-corridor, 03_sine_surface.gd
  (76, 39),  -- tutorial-f076-synth, 12_five_amounts.gd
  (81, 14),  -- tutorial-f081-tenprint, 04_two_diagonals.gd
  (84, 23),  -- tutorial-f084-terrarium, 07_a_point_keeps_steps.gd
  (96, 605),  -- tutorial-f096-six-steps, six_terms.gd
  (96, 605),  -- tutorial-f096-room, six_terms.gd
  (110, 701),  -- tutorial-f110-ca, volume.gd
  (111, 239),  -- tutorial-f111-history, history.gd
  (120, 245),  -- tutorial-f120-koch, koch.gd
  (120, 245),  -- tutorial-f120-wall, koch.gd
  (124, 216),  -- tutorial-f124-grammar, grammar.gd
  (124, 590),  -- tutorial-f124-flora, sentence.gd
  (127, 55),  -- tutorial-f127-arch, architecture.gd
  (136, 124),  -- tutorial-f136-caves, carver.gd
  (140, 231),  -- tutorial-f140-cloth, hanging_sheet.gd
  (145, 621),  -- tutorial-f145-affect, study.gd
  (151, 229),  -- tutorial-f151-gyroid, gyroid_diagonal.gd
  (163, 155),  -- tutorial-f163-sightline, conical_sightline.gd
  (163, 602),  -- tutorial-f163-recursive, sightline_and_void_3d.gd
  (166, 205),  -- tutorial-f166-lens, flock.gd
  (182, 671),  -- tutorial-f182-network, tiny_network.gd
  (189, 581),  -- tutorial-f189-russell, russell_study.gd
  (190, 214),  -- tutorial-f190-godel, godel_study.gd
  (195, 74),  -- tutorial-f195-qfep, balance.gd
  (203, 99),  -- tutorial-f203-bias, bias_study.gd
  (204, 588)  -- tutorial-f204-ethics, seating.gd
]

/-- Names a hall holds without printing them: carried, or handed by a shared-code page. -/
def heldNotPrinted : List Nat := [
  488, 320, 493, 321, 674, 322, 675, 190, 325, 191, 333, 192, 284, 139, 408, 287, 188, 163, 106, 107, 108, 109, 110,
  111, 112, 113, 114, 115, 116, 637, 638, 639, 640, 641, 642, 643, 644, 645, 646, 211, 647, 452, 453, 454, 455, 457,
  522, 526, 458, 523, 527, 349, 386, 592, 459, 524, 528, 350, 387, 593, 384, 213, 462, 296, 78, 463, 297, 79, 464,
  298, 80, 465, 299, 81, 466, 300, 82, 467, 301, 342, 170, 688, 236, 709, 558, 83, 302, 468, 84, 303, 469, 85, 304,
  470, 86, 305, 471, 75, 87, 306, 472, 88, 307, 473, 89, 308, 474, 90, 309, 475, 91, 310, 476, 559, 67, 130, 649, 92,
  311, 477, 68, 131, 650, 93, 312, 478, 560, 69, 132, 651, 94, 313, 479, 143, 561, 70, 133, 652, 95, 314, 480, 71,
  134, 653, 96, 315, 481, 72, 135, 654, 97, 316, 482, 354, 73, 136, 655, 101, 362, 519, 355, 98, 317, 483, 520, 102,
  356, 238, 534
]

set_option maxRecDepth 100000 in
/-- Every station stands on the floor whose tutorial prints the file it names: it is an introduction,
    not a second showing of something carried in. -/
theorem every_station_stands_where_its_file_is_printed :
    stations.all (fun s => (walkOf [s.1]).any (fun h => h.intro.contains s.2) && !heldNotPrinted.contains s.2)
      = true := by decide +kernel

/-- The floors that have a station, roof first. -/
def stationFloors : List Nat := [0, 3, 6, 26, 27, 43, 48, 50, 60, 61, 67, 76, 81, 84, 96, 110, 111, 120, 124, 127, 136, 140, 145, 151, 163, 166, 182, 189, 190, 195, 203, 204]

set_option maxRecDepth 100000 in
/-- The station walk, by hand, does not close: floor 6 (Primitives_Polythedra) uses `trace_archive.gd` as held on floor 4 (Point_Trace). -/
theorem the_station_walk_first_gap_by_hand : firstGap givens (walkOf stationFloors) = some (6, 673) := by decide +kernel

set_option maxRecDepth 100000 in
/-- Everything the station walk, by hand, lacks, not only the first (6):
      `trace_archive.gd` as held on floor 4 (Point_Trace)
      `face_body.gd` as held on floor 5 (Point_Triangle_Context)
      `point_body.gd` as held on floor 181 (ML_Classification)
      `point_body.gd` as held on floor 187 (Euclid_Parallel)
      `line_skin.gd` as held on floor 187 (Euclid_Parallel)
      `reports.gd` as held on floor 193 (Florensky_Paraconsistent)
-/
theorem the_station_walk_lacks_by_hand : lacks (walkOf stationFloors) = [673, 189, 454, 460, 294, 557] := by decide +kernel

set_option maxRecDepth 100000 in
/-- The station walk, with the study folders, does not close: floor 6 (Primitives_Polythedra) uses `trace_archive.gd` as held on floor 4 (Point_Trace). -/
theorem the_station_walk_first_gap_with_folders : firstGap givens (withFolders (walkOf stationFloors)) = some (6, 673) := by decide +kernel

set_option maxRecDepth 100000 in
/-- Everything the station walk, with the study folders, lacks, not only the first (4):
      `trace_archive.gd` as held on floor 4 (Point_Trace)
      `face_body.gd` as held on floor 5 (Point_Triangle_Context)
      `point_body.gd` as held on floor 187 (Euclid_Parallel)
      `line_skin.gd` as held on floor 187 (Euclid_Parallel)
-/
theorem the_station_walk_lacks_with_folders : lacks (withFolders (walkOf stationFloors)) = [673, 189, 460, 294] := by decide +kernel

/-- The station floors together with every floor their tracks need: 4 (Point_Trace), 5 (Point_Triangle_Context), 178 (GT_Matching), 179 (ML_Evolution), 180 (ML_Gradient_Landscape), 181 (ML_Classification), 187 (Euclid_Parallel), 193 (Florensky_Paraconsistent) added.
    By `in_the_tower_no_closing_track_skips_a_home` no walk through all the stations that closes by hand
    is shorter. -/
def stationFloorsCompleted : List Nat := [0, 3, 4, 5, 6, 26, 27, 43, 48, 50, 60, 61, 67, 76, 81, 84, 96, 110, 111, 120, 124, 127, 136, 140, 145, 151, 163, 166, 178, 179, 180, 181, 182, 187, 189, 190, 193, 195, 203, 204]

set_option maxRecDepth 100000 in
theorem the_completed_station_walk_closes_by_hand : Closed givens (walkOf stationFloorsCompleted) := by
  decide +kernel

/-! ## The concepts: the introduction table and its declared exceptions

`commons/data/ontological_introduction_table.json` names 33 concepts, each with the floor that introduces it,
and 12 declared exceptions ("waivers"), each with a concept, a span of floors, the works it names and a
reason. Its principle: a concept used above the floor that introduces it is stripped, moved, or declared.

An exception is not a given. A given holds on every floor. An exception holds for named works on named
floors and carries its reason, so it has to be checked against the floor file, not only against the table.

The uses below are counted TODAY, from `commons/void/rooms.json`, by the rule the audit itself applies
(`tools/build_runner_manifest.py`, imported by the generator): a work has the level of its catalog kind,
a floor has the level of its chapter, and a work stands early when its level is above its floor's.
That is a rule of levels (ten of them), coarser than the table's 33 concepts. And it only sees a work
whose kind has a level: 794 placed works have one, 988 have none and are not judged here at all.
-/

/-- One introduction: the concept (its row in the table), its floor, its level, its chapter. -/
structure Intro where
  concept : Nat
  floor   : Nat
  level   : Nat
  chapter : Nat

def intros : List Intro := [
  ⟨0, 0, 1, 1⟩,  -- luminance_presence, Point_Zero
  ⟨1, 1, 1, 1⟩,  -- point_0d, Point_One
  ⟨2, 2, 1, 1⟩,  -- coordinates_xyz, Point_Coordinates
  ⟨3, 3, 1, 1⟩,  -- line_1d, Point_Lines
  ⟨4, 4, 1, 1⟩,  -- trace_memory, Point_Trace
  ⟨5, 5, 2, 1⟩,  -- face_2d, Point_Triangle_Context
  ⟨6, 6, 2, 1⟩,  -- solid_3d, Primitives_Polythedra
  ⟨7, 15, 3, 2⟩,  -- translation, Trans_Translation
  ⟨8, 16, 3, 2⟩,  -- rotation, Trans_Rotation
  ⟨9, 21, 3, 2⟩,  -- scale_matrix, Trans_Scale
  ⟨10, 25, 4, 3⟩,  -- logic_condition, Logic_Event
  ⟨11, 26, 4, 4⟩,  -- array_indexing, Array
  ⟨12, 28, 4, 4⟩,  -- tiling_clock, Tutorial_Tiling_Floor
  ⟨13, 31, 5, 5⟩,  -- color_chroma, Color_Context_Placed
  ⟨14, 39, 5, 6⟩,  -- pattern_symmetry, Color_Optics_Glitch
  ⟨15, 48, 6, 7⟩,  -- vectors_forces, Vectors_Act1_WhatAVectorIs
  ⟨16, 59, 6, 8⟩,  -- form_finding, FormFinding_Descent
  ⟨17, 65, 6, 9⟩,  -- wavefunctions, WaveFunctions_Intro
  ⟨18, 77, 7, 10⟩,  -- randomness, Random_Definition
  ⟨19, 92, 7, 11⟩,  -- noise_fields, Random_Noise_Types
  ⟨20, 103, 7, 12⟩,  -- shaders, Shader_01_Shaping
  ⟨21, 109, 8, 13⟩,  -- cellular_automata, CA_Introduction
  ⟨22, 117, 8, 14⟩,  -- fractals, Fractal_Recursion
  ⟨23, 124, 8, 15⟩,  -- l_systems, LSystems_Grammar_Lab
  ⟨24, 132, 8, 16⟩,  -- procedural_generation, PG_Genetic_Evolution
  ⟨25, 139, 9, 17⟩,  -- soft_bodies, SoftBodies_Soft_Body_Deformation
  ⟨26, 148, 9, 18⟩,  -- isosurfaces_mc, ISO_Introduction
  ⟨27, 161, 9, 19⟩,  -- boolean_csg, Boolean_Verbs
  ⟨28, 164, 9, 20⟩,  -- swarm_intelligence, SwarmIntelligence_PhysarumColony
  ⟨29, 171, 9, 21⟩,  -- graph_theory, GT_Foundations
  ⟨30, 179, 10, 22⟩,  -- machine_learning, ML_Evolution
  ⟨31, 187, 10, 23⟩,  -- foundations_crisis, Euclid_Parallel
  ⟨32, 195, 10, 24⟩  -- qfep_formula, QFEP_Introduction
]

/-- Further down the table is further down the tower, and never a lower level or an earlier chapter. -/
def risesFrom (prev : Intro) : List Intro → Bool
  | [] => true
  | b :: rest =>
    Nat.blt prev.floor b.floor && Nat.ble prev.level b.level && Nat.ble prev.chapter b.chapter && risesFrom b rest

def rises : List Intro → Bool
  | [] => true
  | a :: rest => risesFrom a rest

theorem the_gate_rises : rises intros = true := by decide +kernel

/-- The level of each floor, from its chapter, roof first. -/
def levels : List Nat := [
  1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 3, 4, 4, 4, 4, 4, 4, 5, 5, 5, 5, 5, 5, 5,
  5, 5, 5, 5, 5, 5, 5, 5, 5, 5, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6,
  6, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 7, 8, 8, 8, 8, 8,
  8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9,
  9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 9, 10, 10, 10, 10, 10, 10, 10, 10,
  10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 2, 2
]

def pick {α : Type} : List α → Nat → Option α
  | [], _ => none
  | a :: _, 0 => some a
  | _ :: rest, n + 1 => pick rest n

def levelOf (floor : Nat) : Nat := (pick levels floor).getD 0

def neverFallsFrom (prev : Nat) : List Nat → Bool
  | [] => true
  | b :: rest => Nat.ble prev b && neverFallsFrom b rest

def nowhereFalls : List Nat → Bool
  | [] => true
  | a :: rest => neverFallsFrom a rest

/-- From the roof to floor 211 the level never falls. Floor 212 (Primitives_Prefab_Library) is level 2 and stands under
    floor 211 (Playground_PrincipalPlaces), level 10: the halls appended at the foot of the tower are out of order, and the
    tower runs with that. -/
theorem the_levels_rise_to_floor_211 : nowhereFalls (levels.take 212) = true := by decide +kernel

theorem the_appended_halls_fall_back :
    levelOf 211 = 10 ∧ levelOf 212 = 2 ∧ nowhereFalls levels = false := by decide +kernel

/-- A declared exception: the concept it excuses, the floors it holds on, the works it names. -/
structure Waiver where
  concept    : Nat
  lo         : Nat
  hi         : Nat
  works      : List Nat
  structural : Bool   -- the audit applies only these to placed works; the others are rules of colour and stillness

/-- A placed work: its floor, the work, the level of its kind. -/
structure Use where
  floor : Nat
  work  : Nat
  level : Nat

def introFloor (concept : Nat) : Nat := ((intros.find? (fun i => i.concept == concept)).map (·.floor)).getD 0

/-- An exception is sound when it ends before its concept is introduced. -/
def Waiver.sound (x : Waiver) : Bool := Nat.blt x.hi (introFloor x.concept)

def Waiver.covers (x : Waiver) (u : Use) : Bool :=
  x.structural && Nat.ble x.lo u.floor && Nat.ble u.floor x.hi && x.works.contains u.work

/-! ### The law, before any data -/

/-- A sound exception is only ever spent above the introduction: it cannot excuse a use that needed
    no excuse. -/
theorem a_sound_exception_is_spent_before_the_introduction (x : Waiver) (u : Use)
    (sound : x.sound = true) (covers : x.covers u = true) : u.floor < introFloor x.concept := by
  simp [Waiver.sound, Waiver.covers, Nat.blt_eq, Nat.ble_eq] at sound covers
  omega

def waivers : List Waiver := [
  ⟨13, 0, 30, [], false⟩,  -- W01_LUMINANCE_BEFORE_COLOR
  ⟨13, 0, 30, [241, 172, 700, 699, 375, 713, 711, 712, 665, 666, 667, 668, 669, 707, 696], false⟩,  -- W02_SINGLE_RED_SIGNAL_BEFORE_COLOR
  ⟨7, 0, 14, [], false⟩,  -- W03_STATIC_PLACEMENT_BEFORE_TRANSLATION
  ⟨18, 0, 76, [235], true⟩,  -- W04_GPU_SCATTER_IN_SPHERE_FIELD
  ⟨15, 2, 47, [5, 734], true⟩,  -- W05_COORDINATE_AXES_BEFORE_VECTORS
  ⟨17, 3, 64, [423], true⟩,  -- W06_MODULOR_SCALE_GAUGE_BEFORE_WAVES
  ⟨17, 0, 64, [29], true⟩,  -- W07_AMBIENT_AUDIO_RACK_BEFORE_WAVES
  ⟨27, 18, 18, [693], true⟩,  -- W08_BOOLEAN_TUNNEL_OMEN_IN_TRANSFORMATION
  ⟨20, 39, 102, [725, 209], true⟩,  -- W09_PATTERN_CLOTH_SHADERS_BEFORE_SHADER_CHAPTER
  ⟨25, 59, 64, [393, 689, 286, 189, 399, 588, 311], true⟩,  -- W10_FORM_FINDING_RELAXATION_BEFORE_SOFT_BODIES
  ⟨24, 77, 102, [650, 531, 534, 515, 524, 484, 526, 516, 25, 88, 583, 474, 191, 198, 169, 9], true⟩,  -- W11_RANDOMNESS_PROCEDURAL_GENERATORS
  ⟨19, 59, 59, [694], true⟩  -- W12_VOID_DESCENT_PERLIN_IN_FORM_FINDING
]

theorem every_exception_ends_before_its_concept_begins : waivers.all Waiver.sound = true := by decide +kernel

/-- Every placed work whose kind has a level: ⟨floor, work, level⟩. -/
def uses : List Use := [
  ⟨1, 487, 1⟩, ⟨2, 5, 6⟩, ⟨2, 241, 1⟩, ⟨2, 119, 1⟩, ⟨2, 172, 1⟩, ⟨2, 235, 1⟩, ⟨2, 29, 6⟩, ⟨3, 46, 1⟩, ⟨3, 327, 1⟩,
  ⟨3, 722, 1⟩, ⟨3, 423, 6⟩, ⟨3, 309, 1⟩, ⟨3, 378, 1⟩, ⟨3, 617, 1⟩, ⟨3, 724, 1⟩, ⟨3, 684, 1⟩, ⟨3, 647, 1⟩,
  ⟨3, 646, 1⟩, ⟨3, 376, 1⟩, ⟨4, 324, 1⟩, ⟨4, 235, 1⟩, ⟨4, 423, 6⟩, ⟨4, 563, 8⟩, ⟨4, 486, 1⟩, ⟨5, 680, 1⟩,
  ⟨6, 721, 1⟩, ⟨7, 227, 1⟩, ⟨7, 226, 1⟩, ⟨7, 235, 1⟩, ⟨7, 153, 1⟩, ⟨7, 634, 1⟩, ⟨8, 553, 1⟩, ⟨8, 102, 1⟩,
  ⟨8, 494, 1⟩, ⟨8, 274, 1⟩, ⟨8, 273, 1⟩, ⟨8, 230, 1⟩, ⟨8, 655, 1⟩, ⟨8, 565, 1⟩, ⟨8, 733, 1⟩, ⟨11, 235, 1⟩,
  ⟨12, 410, 1⟩, ⟨12, 185, 1⟩, ⟨15, 635, 6⟩, ⟨16, 643, 3⟩, ⟨16, 427, 3⟩, ⟨18, 693, 9⟩, ⟨21, 449, 3⟩, ⟨21, 58, 3⟩,
  ⟨21, 81, 3⟩, ⟨23, 677, 3⟩, ⟨25, 396, 3⟩, ⟨25, 398, 3⟩, ⟨25, 397, 3⟩, ⟨26, 499, 1⟩, ⟨27, 55, 4⟩, ⟨27, 627, 1⟩,
  ⟨28, 673, 4⟩, ⟨29, 673, 4⟩, ⟨29, 723, 4⟩, ⟨30, 164, 4⟩, ⟨30, 636, 1⟩, ⟨30, 493, 4⟩, ⟨31, 125, 5⟩, ⟨32, 445, 5⟩,
  ⟨32, 15, 5⟩, ⟨32, 160, 5⟩, ⟨32, 685, 5⟩, ⟨32, 113, 5⟩, ⟨32, 112, 5⟩, ⟨32, 232, 5⟩, ⟨33, 129, 5⟩, ⟨33, 85, 5⟩,
  ⟨34, 510, 5⟩, ⟨34, 221, 5⟩, ⟨34, 124, 5⟩, ⟨34, 512, 5⟩, ⟨35, 691, 5⟩, ⟨35, 483, 5⟩, ⟨35, 302, 5⟩, ⟨35, 30, 5⟩,
  ⟨35, 127, 5⟩, ⟨36, 629, 5⟩, ⟨36, 321, 5⟩, ⟨37, 44, 5⟩, ⟨38, 511, 6⟩, ⟨38, 122, 5⟩, ⟨38, 641, 5⟩, ⟨38, 128, 5⟩,
  ⟨38, 312, 5⟩, ⟨38, 577, 9⟩, ⟨38, 575, 9⟩, ⟨38, 576, 9⟩, ⟨39, 28, 5⟩, ⟨39, 123, 5⟩, ⟨39, 631, 5⟩, ⟨39, 331, 5⟩,
  ⟨39, 310, 5⟩, ⟨39, 603, 5⟩, ⟨39, 604, 5⟩, ⟨39, 126, 5⟩, ⟨39, 308, 5⟩, ⟨39, 307, 5⟩, ⟨39, 130, 5⟩, ⟨39, 419, 5⟩,
  ⟨39, 657, 5⟩, ⟨39, 299, 5⟩, ⟨39, 42, 5⟩, ⟨39, 432, 5⟩, ⟨39, 131, 5⟩, ⟨39, 26, 5⟩, ⟨39, 639, 5⟩, ⟨39, 165, 5⟩,
  ⟨39, 114, 5⟩, ⟨39, 446, 5⟩, ⟨42, 459, 1⟩, ⟨42, 465, 1⟩, ⟨42, 464, 1⟩, ⟨42, 466, 1⟩, ⟨42, 498, 1⟩, ⟨43, 461, 1⟩,
  ⟨43, 719, 1⟩, ⟨43, 210, 1⟩, ⟨43, 464, 1⟩, ⟨43, 672, 1⟩, ⟨43, 465, 1⟩, ⟨43, 467, 8⟩, ⟨43, 462, 1⟩, ⟨43, 463, 1⟩,
  ⟨44, 726, 5⟩, ⟨44, 725, 7⟩, ⟨44, 718, 1⟩, ⟨44, 466, 1⟩, ⟨44, 671, 1⟩, ⟨44, 458, 5⟩, ⟨45, 457, 5⟩, ⟨46, 460, 5⟩,
  ⟨47, 209, 7⟩, ⟨47, 292, 5⟩, ⟨47, 352, 5⟩, ⟨47, 676, 5⟩, ⟨47, 664, 5⟩, ⟨49, 371, 6⟩, ⟨49, 87, 6⟩, ⟨49, 267, 6⟩,
  ⟨49, 269, 6⟩, ⟨49, 103, 6⟩, ⟨49, 262, 6⟩, ⟨49, 332, 6⟩, ⟨49, 225, 6⟩, ⟨50, 255, 6⟩, ⟨50, 264, 6⟩, ⟨50, 257, 6⟩,
  ⟨50, 247, 6⟩, ⟨51, 265, 6⟩, ⟨51, 35, 6⟩, ⟨51, 731, 6⟩, ⟨51, 270, 6⟩, ⟨51, 318, 6⟩, ⟨52, 253, 6⟩, ⟨52, 251, 6⟩,
  ⟨52, 690, 6⟩, ⟨52, 108, 6⟩, ⟨53, 259, 6⟩, ⟨53, 469, 6⟩, ⟨53, 261, 6⟩, ⟨53, 249, 6⟩, ⟨53, 633, 6⟩, ⟨54, 268, 6⟩,
  ⟨55, 256, 6⟩, ⟨55, 254, 6⟩, ⟨55, 263, 6⟩, ⟨55, 252, 6⟩, ⟨55, 448, 6⟩, ⟨56, 260, 6⟩, ⟨57, 248, 6⟩, ⟨57, 266, 6⟩,
  ⟨57, 258, 6⟩, ⟨57, 425, 6⟩, ⟨57, 437, 6⟩, ⟨58, 285, 6⟩, ⟨58, 244, 6⟩, ⟨58, 688, 6⟩, ⟨58, 246, 6⟩, ⟨58, 188, 6⟩,
  ⟨58, 243, 6⟩, ⟨58, 250, 6⟩, ⟨59, 694, 7⟩, ⟨60, 97, 6⟩, ⟨60, 104, 2⟩, ⟨60, 328, 2⟩, ⟨60, 372, 1⟩, ⟨61, 393, 9⟩,
  ⟨61, 689, 9⟩, ⟨61, 286, 9⟩, ⟨62, 98, 6⟩, ⟨62, 284, 8⟩, ⟨62, 654, 1⟩, ⟨63, 189, 9⟩, ⟨63, 399, 9⟩, ⟨63, 338, 1⟩,
  ⟨64, 588, 9⟩, ⟨64, 311, 9⟩, ⟨64, 67, 6⟩, ⟨64, 240, 6⟩, ⟨64, 287, 6⟩, ⟨65, 615, 6⟩, ⟨65, 580, 6⟩, ⟨65, 616, 6⟩,
  ⟨65, 675, 6⟩, ⟨65, 482, 6⟩, ⟨65, 60, 6⟩, ⟨66, 18, 6⟩, ⟨66, 275, 6⟩, ⟨66, 584, 6⟩, ⟨66, 366, 6⟩, ⟨66, 34, 6⟩,
  ⟨66, 36, 6⟩, ⟨66, 1, 6⟩, ⟨67, 610, 6⟩, ⟨67, 614, 6⟩, ⟨67, 613, 6⟩, ⟨67, 638, 6⟩, ⟨68, 687, 6⟩, ⟨68, 27, 6⟩,
  ⟨68, 17, 6⟩, ⟨69, 139, 6⟩, ⟨69, 365, 6⟩, ⟨69, 729, 6⟩, ⟨70, 1, 6⟩, ⟨70, 23, 6⟩, ⟨70, 326, 6⟩, ⟨70, 674, 6⟩,
  ⟨70, 6, 6⟩, ⟨70, 12, 6⟩, ⟨70, 728, 6⟩, ⟨70, 13, 6⟩, ⟨70, 34, 6⟩, ⟨70, 19, 6⟩, ⟨70, 22, 6⟩, ⟨70, 21, 6⟩,
  ⟨70, 509, 6⟩, ⟨70, 97, 6⟩, ⟨70, 366, 6⟩, ⟨71, 7, 6⟩, ⟨71, 61, 6⟩, ⟨71, 63, 6⟩, ⟨71, 62, 6⟩, ⟨72, 177, 6⟩,
  ⟨72, 357, 6⟩, ⟨72, 569, 6⟩, ⟨73, 554, 6⟩, ⟨73, 43, 6⟩, ⟨73, 366, 6⟩, ⟨73, 20, 6⟩, ⟨73, 31, 6⟩, ⟨73, 1, 6⟩,
  ⟨74, 609, 6⟩, ⟨74, 395, 6⟩, ⟨74, 635, 6⟩, ⟨74, 612, 6⟩, ⟨74, 618, 6⟩, ⟨75, 59, 6⟩, ⟨75, 611, 6⟩, ⟨75, 379, 6⟩,
  ⟨75, 32, 6⟩, ⟨75, 727, 6⟩, ⟨76, 41, 6⟩, ⟨76, 43, 6⟩, ⟨76, 571, 6⟩, ⟨76, 379, 6⟩, ⟨76, 323, 6⟩, ⟨76, 330, 6⟩,
  ⟨76, 184, 6⟩, ⟨76, 66, 6⟩, ⟨76, 45, 6⟩, ⟨76, 542, 6⟩, ⟨76, 584, 6⟩, ⟨76, 632, 6⟩, ⟨76, 33, 6⟩, ⟨76, 29, 6⟩,
  ⟨76, 478, 8⟩, ⟨76, 111, 6⟩, ⟨76, 417, 6⟩, ⟨76, 56, 6⟩, ⟨76, 171, 6⟩, ⟨76, 110, 6⟩, ⟨76, 429, 6⟩, ⟨77, 706, 7⟩,
  ⟨77, 528, 7⟩, ⟨77, 496, 7⟩, ⟨77, 520, 7⟩, ⟨77, 619, 7⟩, ⟨77, 705, 7⟩, ⟨77, 704, 7⟩, ⟨77, 518, 7⟩, ⟨77, 533, 7⟩,
  ⟨77, 525, 7⟩, ⟨77, 522, 7⟩, ⟨77, 519, 7⟩, ⟨79, 601, 7⟩, ⟨79, 196, 7⟩, ⟨79, 195, 7⟩, ⟨79, 491, 7⟩, ⟨79, 199, 7⟩,
  ⟨79, 193, 7⟩, ⟨79, 325, 7⟩, ⟨79, 191, 8⟩, ⟨79, 198, 8⟩, ⟨80, 552, 1⟩, ⟨80, 572, 7⟩, ⟨80, 526, 8⟩, ⟨81, 552, 1⟩,
  ⟨81, 652, 7⟩, ⟨81, 650, 8⟩, ⟨81, 133, 7⟩, ⟨81, 656, 7⟩, ⟨81, 651, 7⟩, ⟨81, 649, 7⟩, ⟨82, 521, 7⟩, ⟨82, 516, 8⟩,
  ⟨83, 325, 7⟩, ⟨83, 24, 1⟩, ⟨83, 25, 8⟩, ⟨84, 531, 8⟩, ⟨84, 534, 8⟩, ⟨84, 532, 7⟩, ⟨84, 515, 8⟩, ⟨84, 524, 8⟩,
  ⟨84, 484, 8⟩, ⟨84, 530, 1⟩, ⟨84, 136, 7⟩, ⟨85, 169, 8⟩, ⟨85, 9, 8⟩, ⟨85, 290, 7⟩, ⟨85, 289, 7⟩, ⟨85, 168, 7⟩,
  ⟨85, 163, 7⟩, ⟨85, 137, 7⟩, ⟨85, 452, 7⟩, ⟨85, 120, 7⟩, ⟨85, 293, 7⟩, ⟨85, 294, 7⟩, ⟨86, 88, 8⟩, ⟨86, 607, 7⟩,
  ⟨86, 140, 7⟩, ⟨87, 583, 8⟩, ⟨87, 474, 8⟩, ⟨87, 200, 8⟩, ⟨87, 156, 8⟩, ⟨87, 529, 1⟩, ⟨87, 581, 8⟩, ⟨87, 523, 7⟩,
  ⟨87, 570, 7⟩, ⟨87, 438, 7⟩, ⟨88, 488, 8⟩, ⟨88, 426, 7⟩, ⟨88, 208, 8⟩, ⟨88, 626, 7⟩, ⟨90, 439, 8⟩, ⟨90, 732, 8⟩,
  ⟨90, 527, 7⟩, ⟨90, 601, 7⟩, ⟨90, 535, 7⟩, ⟨91, 526, 8⟩, ⟨91, 514, 8⟩, ⟨91, 170, 7⟩, ⟨91, 720, 7⟩, ⟨91, 327, 1⟩,
  ⟨92, 536, 1⟩, ⟨92, 703, 8⟩, ⟨92, 37, 8⟩, ⟨92, 16, 8⟩, ⟨92, 298, 8⟩, ⟨92, 550, 7⟩, ⟨93, 14, 8⟩, ⟨94, 442, 8⟩,
  ⟨95, 717, 8⟩, ⟨95, 476, 8⟩, ⟨96, 597, 8⟩, ⟨97, 441, 8⟩, ⟨98, 107, 8⟩, ⟨98, 105, 8⟩, ⟨98, 715, 8⟩, ⟨99, 80, 8⟩,
  ⟨99, 78, 8⟩, ⟨100, 440, 8⟩, ⟨101, 475, 8⟩, ⟨101, 473, 8⟩, ⟨101, 608, 8⟩, ⟨103, 589, 7⟩, ⟨103, 599, 7⟩,
  ⟨104, 590, 7⟩, ⟨104, 598, 7⟩, ⟨104, 319, 7⟩, ⟨104, 222, 7⟩, ⟨104, 99, 7⟩, ⟨104, 709, 3⟩, ⟨104, 708, 3⟩,
  ⟨104, 288, 3⟩, ⟨105, 61, 6⟩, ⟨105, 593, 7⟩, ⟨105, 596, 7⟩, ⟨105, 223, 7⟩, ⟨106, 591, 7⟩, ⟨107, 61, 6⟩,
  ⟨107, 594, 7⟩, ⟨107, 595, 7⟩, ⟨107, 581, 8⟩, ⟨108, 600, 7⟩, ⟨108, 592, 7⟩, ⟨108, 683, 7⟩, ⟨109, 477, 8⟩,
  ⟨109, 93, 8⟩, ⟨109, 369, 8⟩, ⟨109, 377, 8⟩, ⟨109, 95, 8⟩, ⟨109, 567, 8⟩, ⟨110, 640, 8⟩, ⟨111, 89, 8⟩, ⟨111, 91, 8⟩,
  ⟨111, 420, 8⟩, ⟨112, 291, 8⟩, ⟨112, 424, 8⟩, ⟨112, 329, 8⟩, ⟨112, 92, 8⟩, ⟨113, 161, 8⟩, ⟨113, 142, 8⟩,
  ⟨113, 90, 8⟩, ⟨113, 106, 8⟩, ⟨114, 660, 8⟩, ⟨114, 141, 8⟩, ⟨114, 370, 8⟩, ⟨114, 96, 8⟩, ⟨114, 568, 8⟩,
  ⟨115, 93, 8⟩, ⟨115, 605, 8⟩, ⟨116, 586, 8⟩, ⟨116, 94, 8⟩, ⟨116, 166, 8⟩, ⟨116, 714, 8⟩, ⟨117, 283, 8⟩,
  ⟨117, 203, 8⟩, ⟨117, 155, 8⟩, ⟨117, 545, 8⟩, ⟨117, 547, 8⟩, ⟨117, 154, 8⟩, ⟨117, 211, 8⟩, ⟨118, 549, 8⟩,
  ⟨118, 548, 8⟩, ⟨118, 381, 1⟩, ⟨118, 280, 8⟩, ⟨118, 341, 8⟩, ⟨118, 152, 8⟩, ⟨118, 695, 8⟩, ⟨118, 421, 10⟩,
  ⟨119, 100, 8⟩, ⟨119, 205, 8⟩, ⟨119, 204, 8⟩, ⟨119, 277, 8⟩, ⟨119, 637, 8⟩, ⟨120, 278, 8⟩, ⟨120, 606, 8⟩,
  ⟨120, 543, 8⟩, ⟨120, 79, 8⟩, ⟨120, 151, 8⟩, ⟨120, 150, 8⟩, ⟨120, 605, 8⟩, ⟨120, 361, 8⟩, ⟨120, 359, 8⟩,
  ⟨120, 362, 8⟩, ⟨120, 363, 8⟩, ⟨120, 364, 8⟩, ⟨121, 219, 8⟩, ⟨121, 412, 8⟩, ⟨121, 411, 8⟩, ⟨122, 212, 8⟩,
  ⟨122, 301, 8⟩, ⟨122, 662, 8⟩, ⟨122, 213, 8⟩, ⟨122, 561, 8⟩, ⟨122, 562, 8⟩, ⟨123, 281, 8⟩, ⟨123, 730, 8⟩,
  ⟨123, 100, 8⟩, ⟨123, 548, 8⟩, ⟨123, 282, 8⟩, ⟨123, 360, 8⟩, ⟨123, 606, 8⟩, ⟨123, 277, 8⟩, ⟨123, 561, 8⟩,
  ⟨123, 212, 8⟩, ⟨124, 385, 8⟩, ⟨124, 414, 8⟩, ⟨124, 313, 8⟩, ⟨124, 387, 8⟩, ⟨124, 279, 8⟩, ⟨124, 386, 8⟩,
  ⟨125, 453, 8⟩, ⟨125, 4, 8⟩, ⟨125, 0, 8⟩, ⟨125, 387, 8⟩, ⟨125, 422, 8⟩, ⟨125, 388, 8⟩, ⟨126, 659, 8⟩, ⟨126, 3, 8⟩,
  ⟨126, 628, 8⟩, ⟨126, 11, 8⟩, ⟨126, 374, 8⟩, ⟨126, 159, 8⟩, ⟨126, 158, 8⟩, ⟨127, 384, 8⟩, ⟨127, 174, 8⟩,
  ⟨127, 2, 8⟩, ⟨127, 314, 8⟩, ⟨127, 573, 9⟩, ⟨127, 578, 9⟩, ⟨127, 83, 8⟩, ⟨128, 8, 8⟩, ⟨128, 82, 8⟩, ⟨128, 315, 8⟩,
  ⟨129, 296, 8⟩, ⟨129, 387, 8⟩, ⟨129, 82, 8⟩, ⟨129, 388, 8⟩, ⟨130, 272, 8⟩, ⟨130, 271, 8⟩, ⟨131, 653, 7⟩,
  ⟨131, 320, 8⟩, ⟨131, 458, 5⟩, ⟨131, 173, 8⟩, ⟨131, 389, 5⟩, ⟨134, 451, 10⟩, ⟨138, 556, 10⟩, ⟨138, 467, 8⟩,
  ⟨139, 355, 9⟩, ⟨139, 353, 6⟩, ⟨139, 356, 6⟩, ⟨139, 470, 6⟩, ⟨139, 218, 9⟩, ⟨139, 354, 9⟩, ⟨140, 118, 6⟩,
  ⟨140, 117, 6⟩, ⟨140, 574, 9⟩, ⟨140, 577, 9⟩, ⟨140, 116, 9⟩, ⟨141, 233, 9⟩, ⟨141, 118, 6⟩, ⟨141, 555, 6⟩,
  ⟨142, 625, 6⟩, ⟨142, 84, 6⟩, ⟨142, 231, 6⟩, ⟨143, 625, 6⟩, ⟨143, 620, 9⟩, ⟨144, 566, 6⟩, ⟨144, 286, 9⟩,
  ⟨144, 623, 9⟩, ⟨144, 621, 9⟩, ⟨144, 622, 9⟩, ⟨144, 624, 9⟩, ⟨145, 183, 6⟩, ⟨146, 682, 8⟩, ⟨146, 539, 8⟩,
  ⟨146, 540, 8⟩, ⟨146, 538, 8⟩, ⟨146, 661, 9⟩, ⟨148, 698, 9⟩, ⟨148, 716, 8⟩, ⟨149, 697, 9⟩, ⟨149, 214, 8⟩,
  ⟨149, 663, 9⟩, ⟨149, 401, 8⟩, ⟨149, 415, 8⟩, ⟨150, 349, 9⟩, ⟨150, 407, 8⟩, ⟨150, 409, 8⟩, ⟨150, 406, 8⟩,
  ⟨150, 322, 8⟩, ⟨151, 345, 9⟩, ⟨151, 409, 8⟩, ⟨151, 10, 9⟩, ⟨151, 716, 8⟩, ⟨152, 348, 9⟩, ⟨152, 406, 8⟩,
  ⟨152, 276, 8⟩, ⟨153, 351, 9⟩, ⟨153, 402, 8⟩, ⟨153, 404, 8⟩, ⟨153, 408, 8⟩, ⟨154, 347, 9⟩, ⟨154, 392, 9⟩,
  ⟨155, 342, 9⟩, ⟨155, 405, 8⟩, ⟨155, 403, 8⟩, ⟨155, 507, 8⟩, ⟨155, 557, 8⟩, ⟨155, 537, 8⟩, ⟨155, 344, 9⟩,
  ⟨155, 343, 9⟩, ⟨156, 350, 9⟩, ⟨156, 390, 9⟩, ⟨156, 391, 9⟩, ⟨156, 297, 9⟩, ⟨157, 350, 9⟩, ⟨157, 47, 8⟩,
  ⟨157, 400, 8⟩, ⟨158, 346, 9⟩, ⟨158, 220, 9⟩, ⟨158, 415, 8⟩, ⟨158, 537, 8⟩, ⟨158, 430, 8⟩, ⟨158, 416, 9⟩,
  ⟨158, 503, 9⟩, ⟨158, 502, 9⟩, ⟨159, 337, 9⟩, ⟨159, 336, 9⟩, ⟨159, 335, 9⟩, ⟨161, 149, 9⟩, ⟨161, 148, 9⟩,
  ⟨161, 147, 9⟩, ⟨161, 658, 9⟩, ⟨161, 73, 9⟩, ⟨162, 147, 9⟩, ⟨162, 149, 9⟩, ⟨162, 148, 9⟩, ⟨162, 642, 9⟩,
  ⟨162, 121, 9⟩, ⟨162, 551, 8⟩, ⟨162, 216, 9⟩, ⟨163, 146, 9⟩, ⟨163, 642, 9⟩, ⟨163, 630, 6⟩, ⟨163, 544, 8⟩,
  ⟨163, 145, 9⟩, ⟨163, 72, 9⟩, ⟨163, 582, 8⟩, ⟨163, 74, 9⟩, ⟨163, 76, 9⟩, ⟨163, 121, 9⟩, ⟨163, 217, 9⟩,
  ⟨163, 546, 9⟩, ⟨164, 49, 9⟩, ⟨164, 710, 9⟩, ⟨164, 481, 9⟩, ⟨165, 237, 9⟩, ⟨165, 52, 9⟩, ⟨165, 238, 9⟩,
  ⟨165, 236, 9⟩, ⟨166, 71, 9⟩, ⟨166, 68, 8⟩, ⟨166, 175, 9⟩, ⟨166, 228, 9⟩, ⟨166, 70, 9⟩, ⟨166, 69, 9⟩, ⟨167, 38, 9⟩,
  ⟨167, 51, 9⟩, ⟨167, 380, 9⟩, ⟨167, 431, 9⟩, ⟨167, 50, 9⟩, ⟨168, 53, 9⟩, ⟨168, 54, 9⟩, ⟨169, 455, 9⟩, ⟨169, 670, 9⟩,
  ⟨169, 229, 9⟩, ⟨169, 587, 8⟩, ⟨170, 489, 9⟩, ⟨171, 686, 9⟩, ⟨172, 245, 9⟩, ⟨173, 334, 9⟩, ⟨173, 456, 9⟩,
  ⟨175, 648, 9⟩, ⟨176, 428, 9⟩, ⟨177, 316, 9⟩, ⟨177, 500, 9⟩, ⟨178, 394, 9⟩, ⟨178, 182, 9⟩, ⟨178, 40, 9⟩,
  ⟨179, 701, 10⟩, ⟨179, 443, 10⟩, ⟨179, 202, 10⟩, ⟨180, 702, 10⟩, ⟨180, 382, 10⟩, ⟨181, 190, 10⟩, ⟨181, 645, 10⟩,
  ⟨181, 644, 10⟩, ⟨181, 517, 10⟩, ⟨181, 162, 10⟩, ⟨181, 115, 10⟩, ⟨182, 434, 10⟩, ⟨182, 435, 10⟩, ⟨182, 224, 10⟩,
  ⟨182, 433, 10⟩, ⟨182, 436, 10⟩, ⟨183, 134, 10⟩, ⟨183, 138, 10⟩, ⟨183, 692, 10⟩, ⟨183, 472, 10⟩, ⟨183, 471, 10⟩,
  ⟨184, 383, 10⟩, ⟨184, 678, 10⟩, ⟨185, 295, 10⟩, ⟨186, 48, 10⟩, ⟨186, 358, 10⟩, ⟨186, 207, 10⟩, ⟨188, 444, 2⟩,
  ⟨188, 157, 2⟩, ⟨188, 186, 2⟩, ⟨188, 333, 2⟩, ⟨188, 559, 2⟩, ⟨189, 585, 10⟩, ⟨189, 57, 10⟩, ⟨189, 373, 10⟩,
  ⟨190, 300, 10⟩, ⟨190, 495, 10⟩, ⟨190, 497, 10⟩, ⟨190, 340, 10⟩, ⟨191, 485, 9⟩, ⟨191, 339, 10⟩, ⟨191, 201, 10⟩,
  ⟨192, 135, 10⟩, ⟨193, 77, 10⟩, ⟨194, 368, 10⟩, ⟨194, 480, 10⟩, ⟨194, 505, 10⟩, ⟨195, 304, 10⟩, ⟨195, 368, 10⟩,
  ⟨195, 480, 10⟩, ⟨195, 501, 10⟩, ⟨195, 447, 10⟩, ⟨195, 505, 10⟩, ⟨195, 303, 10⟩, ⟨195, 305, 10⟩, ⟨196, 368, 10⟩,
  ⟨196, 602, 10⟩, ⟨196, 143, 10⟩, ⟨197, 418, 10⟩, ⟨197, 194, 10⟩, ⟨197, 490, 10⟩, ⟨197, 513, 10⟩, ⟨197, 454, 10⟩,
  ⟨197, 368, 10⟩, ⟨198, 504, 1⟩, ⟨198, 144, 10⟩, ⟨198, 181, 10⟩, ⟨198, 450, 10⟩, ⟨198, 109, 10⟩, ⟨198, 479, 10⟩,
  ⟨198, 65, 10⟩, ⟨198, 167, 10⟩, ⟨198, 132, 10⟩, ⟨199, 560, 10⟩, ⟨199, 239, 10⟩, ⟨199, 480, 10⟩, ⟨199, 492, 10⟩,
  ⟨199, 679, 10⟩, ⟨199, 367, 10⟩, ⟨200, 187, 10⟩, ⟨200, 681, 10⟩, ⟨200, 178, 10⟩, ⟨200, 368, 10⟩, ⟨200, 176, 9⟩,
  ⟨200, 180, 10⟩, ⟨201, 368, 10⟩, ⟨201, 480, 10⟩, ⟨201, 506, 10⟩, ⟨201, 541, 10⟩, ⟨201, 505, 10⟩, ⟨202, 304, 10⟩,
  ⟨202, 505, 10⟩, ⟨202, 508, 8⟩, ⟨202, 192, 10⟩, ⟨202, 197, 10⟩, ⟨202, 317, 1⟩, ⟨202, 303, 10⟩, ⟨202, 305, 10⟩,
  ⟨202, 306, 10⟩, ⟨203, 64, 8⟩, ⟨203, 215, 9⟩, ⟨204, 206, 10⟩, ⟨204, 564, 10⟩, ⟨205, 413, 10⟩, ⟨205, 602, 10⟩,
  ⟨205, 101, 10⟩, ⟨206, 242, 9⟩, ⟨207, 468, 10⟩, ⟨208, 558, 10⟩, ⟨208, 557, 8⟩, ⟨209, 234, 9⟩, ⟨209, 75, 9⟩,
  ⟨209, 86, 9⟩, ⟨210, 179, 10⟩, ⟨210, 505, 10⟩, ⟨210, 39, 10⟩, ⟨212, 579, 1⟩
]

def early (u : Use) : Bool := Nat.blt (levelOf u.floor) u.level
def excused (u : Use) : Bool := waivers.any (fun x => x.covers u)

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: How many placed works stand on a
--    floor before the concept of their kind is introduced.

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: How many of the works that stand
--    early a declared exception excuses.

/-! The 42 early works no declared exception covers, by floor:

  floor   4  Point_Trace                          room_grammar                       kind procedural, level 8 on a level 1 floor
  floor  15  Trans_Translation                    stair_caster                       kind wavefunctions, level 6 on a level 3 floor
  floor  38  Color_Walls                          rainbow_hallway                    kind waves, level 6 on a level 5 floor
  floor  38  Color_Walls                          scaffold_net_tied                  kind soft_bodies, level 9 on a level 5 floor
  floor  38  Color_Walls                          scaffold_net_orange                kind soft_bodies, level 9 on a level 5 floor
  floor  38  Color_Walls                          scaffold_net_overlap               kind soft_bodies, level 9 on a level 5 floor
  floor  43  Array_Patterns                       pattern_tunnel_machine             kind procedural, level 8 on a level 5 floor
  floor  62  FormFinding_Equilibrium              fractal_truss_tower                kind fractals, level 8 on a level 6 floor
  floor  76  WaveFunctions_Synthesis_Lab          petri_dish_worms                   kind emergence, level 8 on a level 6 floor
  floor  87  Random_Space_Geometry                env_one                            kind procedural, level 8 on a level 7 floor
  floor  87  Random_Space_Geometry                curl_noise_particles               kind procedural, level 8 on a level 7 floor
  floor  87  Random_Space_Geometry                sculpt_one                         kind procedural, level 8 on a level 7 floor
  floor  88  Randomness_Examples_of_Randomness    pollock_painting_in_3d             kind procedural, level 8 on a level 7 floor
  floor  88  Randomness_Examples_of_Randomness    extreme_randomness                 kind procedural, level 8 on a level 7 floor
  floor  90  Random_Space                         noise_mixer                        kind procedural, level 8 on a level 7 floor
  floor  90  Random_Space                         worley_noise                       kind procedural, level 8 on a level 7 floor
  floor  91  Random_Game                          random_doors                       kind procedural, level 8 on a level 7 floor
  floor  92  Random_Noise_Types                   void_noise_spacing                 kind emergence, level 8 on a level 7 floor
  floor  92  Random_Noise_Types                   WhiteNoiseGallery                  kind procedural, level 8 on a level 7 floor
  floor  92  Random_Noise_Types                   NoiseColors3D                      kind procedural, level 8 on a level 7 floor
  floor  92  Random_Noise_Types                   geometry_noise                     kind procedural, level 8 on a level 7 floor
  floor  93  Noise_Columns                        MeltingBerniniScene                kind procedural, level 8 on a level 7 floor
  floor  94  Noise_One                            noisetorus                         kind procedural, level 8 on a level 7 floor
  floor  95  Noise_Voxel                          voxelnoise                         kind procedural, level 8 on a level 7 floor
  floor  95  Noise_Voxel                          perlin_terrain_sculptor            kind procedural, level 8 on a level 7 floor
  floor  96  Noise_6_Wall                         shader_noise_space                 kind procedural, level 8 on a level 7 floor
  floor  97  Noise_Inside_Noise                   noisesphere                        kind procedural, level 8 on a level 7 floor
  floor  98  Noise_Cellular                       cellular_womb_space                kind procedural, level 8 on a level 7 floor
  floor  98  Noise_Cellular                       cellular_atrium_space              kind procedural, level 8 on a level 7 floor
  floor  98  Noise_Cellular                       voronoi_strands                    kind procedural, level 8 on a level 7 floor
  floor  99  Noise_Box                            box_shell_space                    kind procedural, level 8 on a level 7 floor
  floor  99  Noise_Box                            box_atrium_space                   kind procedural, level 8 on a level 7 floor
  floor 100  Noise_Space_10                       noise_space                        kind procedural, level 8 on a level 7 floor
  floor 101  Noise_Perlin_Simplex                 perlin_noise_terrain               kind procedural, level 8 on a level 7 floor
  floor 101  Noise_Perlin_Simplex                 perlin_noise                       kind procedural, level 8 on a level 7 floor
  floor 101  Noise_Perlin_Simplex                 simplex_noise                      kind procedural, level 8 on a level 7 floor
  floor 107  Shader_12_PinkExtravaganza           sculpt_one                         kind procedural, level 8 on a level 7 floor
  floor 118  Fractal_RecursiveTrees               mobius_world                       kind non_euclidean, level 10 on a level 8 floor
  floor 127  LSystems_Architecture                scaffold_net_frame                 kind soft_bodies, level 9 on a level 8 floor
  floor 127  LSystems_Architecture                scaffold_net_tower                 kind soft_bodies, level 9 on a level 8 floor
  floor 134  PG_Branching_Growth                  organic_space                      kind non_euclidean, level 10 on a level 8 floor
  floor 138  PG_Mirrored_Patterns                 rhizomatic_maze_space              kind non_euclidean, level 10 on a level 8 floor
-/

set_option maxRecDepth 100000 in
/-- The declared exceptions do not cover the tower: these ⟨floor, work⟩ stand early and undeclared. -/
theorem the_exceptions_do_not_cover_the_tower :
    (uses.filter (fun u => early u && !excused u)).map (fun u => (u.floor, u.work)) = [
      (4, 563), (15, 635), (38, 511), (38, 577), (38, 575), (38, 576), (43, 467), (62, 284), (76, 478), (87, 200),
      (87, 156), (87, 581), (88, 488), (88, 208), (90, 439), (90, 732), (91, 514), (92, 703), (92, 37), (92, 16),
      (92, 298), (93, 14), (94, 442), (95, 717), (95, 476), (96, 597), (97, 441), (98, 107), (98, 105), (98, 715),
      (99, 80), (99, 78), (100, 440), (101, 475), (101, 473), (101, 608), (107, 581), (118, 421), (127, 573),
      (127, 578), (134, 451), (138, 556)
    ] := by decide +kernel

/-- Exceptions that excuse no work standing in the tower today: W04_GPU_SCATTER_IN_SPHERE_FIELD. -/
theorem exceptions_spent_on_nothing :
    [3].all (fun i => match pick waivers i with
      | some x => !(uses.any (fun u => early u && x.covers u))
      | none => false) = true := by decide +kernel

/-- The same walk as for the names, with levels in place of names: a floor introduces its level when it
    is the first of that level, and uses the levels of the works on it. Over nothing it breaks on
    floor 2 (Point_Coordinates), which holds a work of level 6. Exceptions cannot mend a walk: they are not givens. -/
def levelWalk : List Hall := [
  ⟨0, [1], []⟩, ⟨1, [], [1]⟩, ⟨2, [], [1, 6]⟩, ⟨3, [], [1, 6]⟩, ⟨4, [], [1, 6, 8]⟩, ⟨5, [2], [1]⟩, ⟨6, [], [1]⟩,
  ⟨7, [], [1]⟩, ⟨8, [], [1]⟩, ⟨9, [], []⟩, ⟨10, [], []⟩, ⟨11, [], [1]⟩, ⟨12, [], [1]⟩, ⟨13, [3], []⟩, ⟨14, [], []⟩,
  ⟨15, [], [6]⟩, ⟨16, [], [3]⟩, ⟨17, [], []⟩, ⟨18, [], [9]⟩, ⟨19, [], []⟩, ⟨20, [], []⟩, ⟨21, [], [3]⟩, ⟨22, [], []⟩,
  ⟨23, [], [3]⟩, ⟨24, [], []⟩, ⟨25, [4], [3]⟩, ⟨26, [], [1]⟩, ⟨27, [], [1, 4]⟩, ⟨28, [], [4]⟩, ⟨29, [], [4]⟩,
  ⟨30, [], [1, 4]⟩, ⟨31, [5], [5]⟩, ⟨32, [], [5]⟩, ⟨33, [], [5]⟩, ⟨34, [], [5]⟩, ⟨35, [], [5]⟩, ⟨36, [], [5]⟩,
  ⟨37, [], [5]⟩, ⟨38, [], [5, 6, 9]⟩, ⟨39, [], [5]⟩, ⟨40, [], []⟩, ⟨41, [], []⟩, ⟨42, [], [1]⟩, ⟨43, [], [1, 8]⟩,
  ⟨44, [], [1, 5, 7]⟩, ⟨45, [], [5]⟩, ⟨46, [], [5]⟩, ⟨47, [], [5, 7]⟩, ⟨48, [6], []⟩, ⟨49, [], [6]⟩, ⟨50, [], [6]⟩,
  ⟨51, [], [6]⟩, ⟨52, [], [6]⟩, ⟨53, [], [6]⟩, ⟨54, [], [6]⟩, ⟨55, [], [6]⟩, ⟨56, [], [6]⟩, ⟨57, [], [6]⟩,
  ⟨58, [], [6]⟩, ⟨59, [], [7]⟩, ⟨60, [], [1, 2, 6]⟩, ⟨61, [], [9]⟩, ⟨62, [], [1, 6, 8]⟩, ⟨63, [], [1, 9]⟩,
  ⟨64, [], [6, 9]⟩, ⟨65, [], [6]⟩, ⟨66, [], [6]⟩, ⟨67, [], [6]⟩, ⟨68, [], [6]⟩, ⟨69, [], [6]⟩, ⟨70, [], [6]⟩,
  ⟨71, [], [6]⟩, ⟨72, [], [6]⟩, ⟨73, [], [6]⟩, ⟨74, [], [6]⟩, ⟨75, [], [6]⟩, ⟨76, [], [6, 8]⟩, ⟨77, [7], [7]⟩,
  ⟨78, [], []⟩, ⟨79, [], [7, 8]⟩, ⟨80, [], [1, 7, 8]⟩, ⟨81, [], [1, 7, 8]⟩, ⟨82, [], [7, 8]⟩, ⟨83, [], [1, 7, 8]⟩,
  ⟨84, [], [1, 7, 8]⟩, ⟨85, [], [7, 8]⟩, ⟨86, [], [7, 8]⟩, ⟨87, [], [1, 7, 8]⟩, ⟨88, [], [7, 8]⟩, ⟨89, [], []⟩,
  ⟨90, [], [7, 8]⟩, ⟨91, [], [1, 7, 8]⟩, ⟨92, [], [1, 7, 8]⟩, ⟨93, [], [8]⟩, ⟨94, [], [8]⟩, ⟨95, [], [8]⟩,
  ⟨96, [], [8]⟩, ⟨97, [], [8]⟩, ⟨98, [], [8]⟩, ⟨99, [], [8]⟩, ⟨100, [], [8]⟩, ⟨101, [], [8]⟩, ⟨102, [], []⟩,
  ⟨103, [], [7]⟩, ⟨104, [], [3, 7]⟩, ⟨105, [], [6, 7]⟩, ⟨106, [], [7]⟩, ⟨107, [], [6, 7, 8]⟩, ⟨108, [], [7]⟩,
  ⟨109, [8], [8]⟩, ⟨110, [], [8]⟩, ⟨111, [], [8]⟩, ⟨112, [], [8]⟩, ⟨113, [], [8]⟩, ⟨114, [], [8]⟩, ⟨115, [], [8]⟩,
  ⟨116, [], [8]⟩, ⟨117, [], [8]⟩, ⟨118, [], [1, 8, 10]⟩, ⟨119, [], [8]⟩, ⟨120, [], [8]⟩, ⟨121, [], [8]⟩,
  ⟨122, [], [8]⟩, ⟨123, [], [8]⟩, ⟨124, [], [8]⟩, ⟨125, [], [8]⟩, ⟨126, [], [8]⟩, ⟨127, [], [8, 9]⟩, ⟨128, [], [8]⟩,
  ⟨129, [], [8]⟩, ⟨130, [], [8]⟩, ⟨131, [], [5, 7, 8]⟩, ⟨132, [], []⟩, ⟨133, [], []⟩, ⟨134, [], [10]⟩, ⟨135, [], []⟩,
  ⟨136, [], []⟩, ⟨137, [], []⟩, ⟨138, [], [8, 10]⟩, ⟨139, [9], [6, 9]⟩, ⟨140, [], [6, 9]⟩, ⟨141, [], [6, 9]⟩,
  ⟨142, [], [6]⟩, ⟨143, [], [6, 9]⟩, ⟨144, [], [6, 9]⟩, ⟨145, [], [6]⟩, ⟨146, [], [8, 9]⟩, ⟨147, [], []⟩,
  ⟨148, [], [8, 9]⟩, ⟨149, [], [8, 9]⟩, ⟨150, [], [8, 9]⟩, ⟨151, [], [8, 9]⟩, ⟨152, [], [8, 9]⟩, ⟨153, [], [8, 9]⟩,
  ⟨154, [], [9]⟩, ⟨155, [], [8, 9]⟩, ⟨156, [], [9]⟩, ⟨157, [], [8, 9]⟩, ⟨158, [], [8, 9]⟩, ⟨159, [], [9]⟩,
  ⟨160, [], []⟩, ⟨161, [], [9]⟩, ⟨162, [], [8, 9]⟩, ⟨163, [], [6, 8, 9]⟩, ⟨164, [], [9]⟩, ⟨165, [], [9]⟩,
  ⟨166, [], [8, 9]⟩, ⟨167, [], [9]⟩, ⟨168, [], [9]⟩, ⟨169, [], [8, 9]⟩, ⟨170, [], [9]⟩, ⟨171, [], [9]⟩,
  ⟨172, [], [9]⟩, ⟨173, [], [9]⟩, ⟨174, [], []⟩, ⟨175, [], [9]⟩, ⟨176, [], [9]⟩, ⟨177, [], [9]⟩, ⟨178, [], [9]⟩,
  ⟨179, [10], [10]⟩, ⟨180, [], [10]⟩, ⟨181, [], [10]⟩, ⟨182, [], [10]⟩, ⟨183, [], [10]⟩, ⟨184, [], [10]⟩,
  ⟨185, [], [10]⟩, ⟨186, [], [10]⟩, ⟨187, [], []⟩, ⟨188, [], [2]⟩, ⟨189, [], [10]⟩, ⟨190, [], [10]⟩,
  ⟨191, [], [9, 10]⟩, ⟨192, [], [10]⟩, ⟨193, [], [10]⟩, ⟨194, [], [10]⟩, ⟨195, [], [10]⟩, ⟨196, [], [10]⟩,
  ⟨197, [], [10]⟩, ⟨198, [], [1, 10]⟩, ⟨199, [], [10]⟩, ⟨200, [], [9, 10]⟩, ⟨201, [], [10]⟩, ⟨202, [], [1, 8, 10]⟩,
  ⟨203, [], [8, 9]⟩, ⟨204, [], [10]⟩, ⟨205, [], [10]⟩, ⟨206, [], [9]⟩, ⟨207, [], [10]⟩, ⟨208, [], [8, 10]⟩,
  ⟨209, [], [9]⟩, ⟨210, [], [10]⟩, ⟨211, [], []⟩, ⟨212, [], [1]⟩, ⟨213, [], []⟩
]

set_option maxRecDepth 100000 in
theorem the_level_walk_first_breaks : firstGap [] levelWalk = some (2, 6) := by decide +kernel

/-! ## The authored tree of works

`commons/void/capacity-artifacts.json` (updated 2026-10-28): 354 works, of which 268 are inserted in a hall of
today's tower (25 halls, floors 0 to 65), and 411 develop / combine edges. Its own rule: an edge is an
editorial choice, not proof of code inheritance. Here a hall introduces the works inserted in it and uses
the works its own are developed from or combined out of; the 151 associate edges run sideways and are
not read. The tree is checked against its own insertion floors, not against where works stand today.

LATE: used on a floor above the one that inserts it
    36  construction_cube   (inserted on floor 7, Point_Animatedcube; used on floor 6, Primitives_Polythedra)

UNPLACED: a source of an edge that is inserted in no hall
    50  grab_trihedron   (first used on floor 6, Primitives_Polythedra)
   152  tetrahedron_blocker   (first used on floor 8, Primitives_Ignorance)
   151  tc   (first used on floor 15, Trans_Translation)
    78  pallet_hand_kit   (first used on floor 25, Logic_Event)
   121  row_3_x   (first used on floor 26, Array)

-/

def worksTree : List Hall := [
  ⟨0, [48],
     []⟩,  -- Point_Zero
  ⟨1, [101],
     [48]⟩,  -- Point_One
  ⟨2, [100],
     [101]⟩,  -- Point_Coordinates
  ⟨3, [55, 53, 54, 264, 38, 266, 51, 156, 157, 158, 52, 2, 259, 56, 150, 148, 149, 147, 130, 131, 87, 85],
     [100]⟩,  -- Point_Lines
  ⟨4, [40, 99, 263, 160, 162, 161, 255],
     [48, 100, 101, 156, 150]⟩,  -- Point_Trace
  ⟨5, [41, 258, 120, 37, 146, 153, 154, 155, 262, 8, 3, 257, 122, 123, 126, 80, 270, 267],
     [40, 55, 162, 130, 131]⟩,  -- Point_Triangle_Context
  ⟨6, [272, 0, 1, 119, 35, 163, 79, 124, 125, 89, 86, 265, 49],
     [50, 36, 130, 131]⟩,  -- Primitives_Polythedra
  ⟨7, [102, 268, 36, 62, 63, 64, 61, 66, 144, 269, 39, 9, 46, 271, 82, 83, 88],
     [50, 272, 263, 101, 160, 146, 257]⟩,  -- Point_Animatedcube
  ⟨8, [95, 143, 98, 93, 97, 94, 96, 136, 137, 138, 139, 140, 141, 142, 5],
     [152, 36, 101, 162]⟩,  -- Primitives_Ignorance
  ⟨9, [10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 84, 47, 77, 81],
     [36, 143]⟩,  -- Primitives_Columns
  ⟨10, [261, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 116, 117, 118, 7, 59, 260],
     [263, 272, 36, 153]⟩,  -- Primitives_Profiles
  ⟨11, [104, 105, 103],
     [112]⟩,  -- Primitives_Portals
  ⟨12, [45, 44, 42, 43, 74, 72, 71, 73, 70, 75],
     [37, 36, 272, 153, 158, 156, 130, 131, 122, 124, 125, 123, 126]⟩,  -- Primitives_Melencolia
  ⟨13, [176, 173, 179, 177, 178, 174, 175, 169, 170, 171, 172, 166, 167, 164, 165, 168],
     [36, 157]⟩,  -- Trans_Pre
  ⟨14, [235, 222, 223, 180, 253],
     [268, 36]⟩,  -- Trans_Introduction
  ⟨15, [230, 231, 229, 233, 228, 232, 234, 224, 225, 227, 226, 76, 145, 4, 92, 91, 256, 242, 247, 251, 252, 248, 250, 249, 246, 244, 243, 238, 236, 239, 240, 245, 237, 254, 135],
     [36, 272, 153, 72, 157, 162, 158, 38, 151]⟩,  -- Trans_Translation
  ⟨16, [183, 184, 181, 185, 186, 189, 188, 187, 192, 182, 190, 193, 191, 241],
     [36, 157]⟩,  -- Trans_Rotation
  ⟨21, [202, 194, 199, 197, 198, 196, 200, 195, 201],
     [36, 157]⟩,  -- Trans_Scale
  ⟨22, [207, 204, 205, 203, 206, 208],
     [36]⟩,  -- Trans_Body
  ⟨23, [216, 218, 217, 211, 209, 220, 219, 212, 210, 214, 215, 213, 221],
     [36, 157]⟩,  -- Trans_Pit
  ⟨24, [128, 129, 127],
     [75]⟩,  -- Trans_Playground
  ⟨25, [67, 69, 68, 58, 57],
     [66, 261, 78]⟩,  -- Logic_Event
  ⟨26, [60],
     [121]⟩,  -- Array
  ⟨48, [65],
     []⟩,  -- Vectors_Act1_WhatAVectorIs
  ⟨65, [133, 132, 134, 159, 90, 6],
     [157, 36, 153]⟩  -- WaveFunctions_Intro
]

def worksGivens : List Nat := [36, 50, 152, 151, 78, 121]

set_option maxRecDepth 100000 in
/-- Over nothing the works tree first breaks on floor 6 (Primitives_Polythedra), at `grab_trihedron`. -/
theorem the_works_tree_first_breaks : firstGap [] worksTree = some (6, 50) := by decide +kernel

set_option maxRecDepth 100000 in
/-- With the 1 late and 5 unplaced works given, it closes. -/
theorem the_works_tree_closes_over_its_givens : Closed worksGivens worksTree := by decide +kernel

set_option maxRecDepth 100000 in
/-- And on nothing less: those 6 works are exactly what the tree uses before it has them. -/
theorem the_anomalies_of_the_works_tree_are_its_givens :
    (anomalies worksTree).all worksGivens.contains = true ∧ worksGivens.all (anomalies worksTree).contains = true := by
  decide +kernel

/-! ## The grammar of the timeline: what each work has earned

`commons/modular/grammar.json` (Palle, 2026-11-09: "make a grammar that can work throughout the whole spine")
names the operations, each with a signature. A CARD (`commons/modular/terms.json`) is the step that introduces an
operation, with a formula; `tools/artifact_timeline.py` places it before the first numbered work made of the
form. The rule (Palle, 2026-11-08: each floor only what it has earned): a work may use an operation only after
the card that introduces it. Read through the functions of `tools/grammar.py`, so a term has one reading.
1101 numbered works, 81 with a form; 44 cards, 43 placed (not placed: pallet_sorted).
The terms file as a whole: 275 terms, 428 `from` edges, none to a name that is no term; made from nothing: point, mesh_color, collider, grabbable, fractal_studio_stage.

THE OPERATIONS
    0  genesis      () -> point
    1  extension    form -> body
    2  distance     (point, point) -> line
    3  association  (form, name) -> named object
    4  config       (form, values) -> one of its kind
    5  trail        (moving point, time) -> path
    6  closure      (edges or faces) -> inside
    7  times        (form, n, placement) -> copies
    8  step         (body, physics) -> moving body
    9  hand         body -> held body
   10  transform    (body, at|rot|scale) -> moved body
   11  drive        (form, f(t)) -> motion
   12  tie          (body, body) -> joint
   13  assemblage   (part kinds ...) -> one thing
   14  decide       (input, input ...) -> output
   15  array        (form, n, dims) -> addressed copies
   16  sort         (parts, measure) -> reading
   17  sample       (form, distribution) -> drawn value
   18  field        (space -> value) -> field
   19  rule         (cells, neighbours -> next) -> states
   20  recurse      (form, production, depth) -> self-similar form
   21  rewrite      (axiom, productions, n) -> sentence -> form
   22  boolean      (solid, solid) -> union | difference | intersection
   23  connect      (nodes, edges) -> graph
   24  reflect      (system) -> a rule about its rules

THE CARDS, in the order they are met: the number of the work each stands before, the floor, the operation,
the formula as written
    0  #0006  floor   1  genesis     point
    1  #0010  floor   2  extension   extension(point) = black point
    2  #0026  floor   3  distance    line = distance(point, point)
    3  #0033  floor   3  association measuring stick = association(config(line))
    4  #0034  floor   3  extension   extension(line) = plank
    5  #0056  floor   4  trail       trace = trail(point, time)
    6  #0056  floor   4  trail       hand trace = trail(hand, time)
    7  #0066  floor   5  closure     triangle = closure(line × 3)
    8  #0066  floor   5  times       quad = triangle × 2
    9  #0082  floor   6  closure     box = closure(quad × 6)
   10  #0091  floor   7  extension   extension(box) = cube
   11  #0096  floor   7  step        step(cube, physics) = falling cube
   12  #0096  floor   7  hand        hand(cube) = pick-up cube
   13  #0155  floor  13  transform   transform(cube, at) = moved cube
   14  #0156  floor  13  drive       drive(point, sin t) = movement
   15  #0180  floor  14  tie         tie(cube, sphere) = pendulum
   16  #0181  floor  14  assemblage  assemblage(sphere, plank) = elevated plank
   17  #0184  floor  15  assemblage  assemblage(deck, truck × 2, wheel × 4) = skateboard
   18  #0230  floor  25  step        domino = step(plank on edge, a push)
   19  #0245  floor  25  decide      decide(input, input) = and
   20  #0248  floor  26  array       array(cube, n) = cube row
   21  #0257  floor  26  array       array(cube row, n, 3d) = lattice
   22  #0271  floor  31  config      rainbow row = config(cube row, i → hue)
   23  #0308  floor  39  times       pattern = times(motif, a symmetry group)
   24  #0384  floor  48  distance    arrow = distance(point → point)
   25  #0449  floor  59  step        catenary = step(chain, gravity) until it rests
   26  #0477  floor  65  drive       wave = drive(ball × 15, sin(x − t))
   27  #0569  floor  77  sample      random sizes = sample(box × 6, size)
   28  #0658  floor  92  field       noise = field(sample, near values close)
   29  #0684  floor 103  field       shader = field(pixel, light, view, t)
   30  #0705  floor 109  rule        life = rule(cell, neighbours → next)
   31  #0742  floor 117  recurse     sierpinski = recurse(triangle, 3 halves)
   32  #0784  floor 124  rewrite     koch = rewrite(F → F+F−−F+F)
   33  #0820  floor 132  sample      percolation = sample(tile × 64, keep 0.6)
   34  #0834  floor 139  tie         soft cube = tie(ball × 27, springs)
   35  #0866  floor 148  field       metaballs = field(point, point, …)
   36  #0907  floor 161  boolean     union = boolean(box, sphere)
   37  #0926  floor 164  drive       flock = drive(ball × 27, neighbours)
   38  #0952  floor 171  connect     graph = connect(point × 7, edges)
   39  #0966  floor 179  decide      net = decide(inputs, weights ← error)
   40  #0989  floor 187  reflect     reflect(parallel axiom) = another geometry
   41  #1033  floor 195  assemblage  QFE = F − λ·E(S) + φ·dE(S,t)
   42  #1091  floor 208  connect     rhizome = connect(point × 24, nearest earlier)

THE AXIS LEVELS
  0 body:1, 1 body:2, 2 body:3, 3 chance:1, 4 chance:2, 5 chance:3, 6 direction:1, 7 drive:1, 8 drive:2, 9 drive:3, 10 form:1, 11 form:2, 12 form:3, 13 form:4, 14 form:5, 15 joint:1, 16 joint:2, 17 light:1, 18 many:1, 19 many:2, 20 many:3, 21 name:1, 22 parts:1, 23 parts:2, 24 parts:3, 25 path:1, 26 place:1, 27 react:1, 28 react:2, 29 react:3, 30 relation:1, 31 relation:2, 32 rest:1, 33 rule:1, 34 rule:2, 35 rule:3, 36 rule:4, 37 start:1, 38 value:1, 39 value:2
-/

/-- The numbered works that have a card before them or a form of their own (74 of 1101). `floor` is the
    work's number on the timeline, `intro` the operations its cards introduce, `uses` the operations its
    form uses. -/
def earnedWalk : List Hall := [
  ⟨6, [0], [0]⟩,  -- point_absent, floor 1; card: point
  ⟨7, [], [0]⟩,  -- point_visible, floor 1
  ⟨8, [], [0]⟩,  -- point_solid, floor 1
  ⟨9, [], [0]⟩,  -- point_pedestal, floor 1
  ⟨10, [1], [0, 1]⟩,  -- point_held, floor 2; card: black_point
  ⟨26, [2], [0, 2]⟩,  -- line, floor 3; card: line
  ⟨33, [3, 4], [0, 2, 3, 4]⟩,  -- mod_measuring_stick, floor 3; card: measuring_stick
  ⟨34, [1], [0, 1, 2]⟩,  -- timber_plank_4m, floor 3; card: plank
  ⟨48, [], [0, 1, 2]⟩,  -- timber_plank_1m, floor 3
  ⟨56, [5], []⟩,  -- bubble_brush, floor 4; card: trace, hand_trace
  ⟨66, [6, 7], [0, 2, 3, 4, 6, 7]⟩,  -- mod_wooden_board, floor 5; card: triangle, quad
  ⟨67, [], [0, 2, 3, 4, 6, 7]⟩,  -- mod_warning_triangle, floor 5
  ⟨78, [], [0, 2, 3, 4, 6, 7]⟩,  -- mod_gem, floor 6
  ⟨79, [], [0, 2, 3, 6, 7]⟩,  -- mod_walk_ramp, floor 6
  ⟨81, [], [0, 2, 3, 4, 6, 7]⟩,  -- mod_door_stop, floor 6
  ⟨82, [6], []⟩,  -- void_polyhedra_closure, floor 6; card: box
  ⟨91, [1], [0, 1, 2, 6, 7]⟩,  -- mod_brick, floor 7; card: cube
  ⟨92, [], [0, 1, 2, 3, 6, 7]⟩,  -- mod_cardboard_box, floor 7
  ⟨93, [], [0, 1, 2, 3, 4, 6, 7]⟩,  -- mod_dice, floor 7
  ⟨94, [], [0, 1, 2, 3, 4, 6, 7]⟩,  -- mod_domino_tile, floor 7
  ⟨95, [], [0, 1, 2, 3, 4, 6, 7]⟩,  -- mod_cinder_block, floor 7
  ⟨96, [8, 9], []⟩,  -- cube_sorting_line, floor 7; card: falling_cube, pick_up_cube
  ⟨100, [], [0, 1, 2, 3, 4, 6, 7]⟩,  -- mod_wooden_block, floor 7
  ⟨101, [], [0, 1, 2, 3, 6, 7]⟩,  -- mod_wooden_box, floor 7
  ⟨103, [], [0, 1, 2, 6, 7]⟩,  -- void_primitive_cube, floor 7
  ⟨105, [], [0, 2, 6, 7]⟩,  -- pyramid, floor 7
  ⟨112, [], [0, 3, 4]⟩,  -- mod_beach_ball, floor 8
  ⟨128, [], [0, 1, 2, 3, 4, 6, 7]⟩,  -- mod_fire_extinguisher, floor 9
  ⟨129, [], [0, 1, 2, 3, 4, 6, 7]⟩,  -- mod_oil_drum, floor 9
  ⟨131, [], [0, 1, 2, 3, 4, 6, 7]⟩,  -- mod_tin_can, floor 9
  ⟨134, [], [0, 2, 3, 4]⟩,  -- mod_marble_chute, floor 10
  ⟨135, [], [0, 1, 2, 3, 4, 6, 7]⟩,  -- mod_tyre, floor 10
  ⟨139, [], [0, 1, 2, 3, 4, 6, 7]⟩,  -- mod_bowling_pin, floor 10
  ⟨155, [10], []⟩,  -- invariant_tape, floor 13; card: moved_cube
  ⟨156, [11], []⟩,  -- y_translation_cube, floor 13; card: sine_movement
  ⟨180, [12], [0, 1, 2, 6, 7, 8, 12]⟩,  -- physics_play_pendulum, floor 14; card: pendulum
  ⟨181, [13], [0, 1, 2, 6, 13]⟩,  -- physics_play_plank_ball, floor 14; card: elevated_plank
  ⟨184, [13], [0, 1, 2, 3, 6, 7, 12]⟩,  -- mod_skateboard, floor 15; card: skateboard_3
  ⟨185, [], [0, 1, 2, 3, 6, 7]⟩,  -- mod_wheel, floor 15
  ⟨202, [], [0, 2, 3, 4, 6, 7]⟩,  -- mod_hinge, floor 16
  ⟨230, [8], []⟩,  -- physics_play_dominoes, floor 25; card: domino
  ⟨245, [14], [0, 1, 2, 6, 7, 8, 14]⟩,  -- matter_spring_and, floor 25; card: and_gate
  ⟨248, [15], [0, 1, 2, 6, 7, 15]⟩,  -- row_3_x, floor 26; card: cube_row
  ⟨257, [15], [0, 1, 2, 6, 7, 15]⟩,  -- grid_3d_4x4x4, floor 26; card: lattice
  ⟨271, [4], []⟩,  -- chroma_stack, floor 31; card: rainbow_row
  ⟨308, [7], []⟩,  -- void_pattern_floor, floor 39; card: reflection_tiling
  ⟨384, [2], []⟩,  -- force_point_direction, floor 48; card: arrow
  ⟨391, [], [0, 1, 2, 6, 7, 15]⟩,  -- launch_arc, floor 49
  ⟨449, [8], []⟩,  -- descent_landscape_lab, floor 59; card: catenary
  ⟨477, [11], []⟩,  -- pickup_cube_rotating, floor 65; card: standing_wave
  ⟨569, [17], []⟩,  -- film_prng_register, floor 77; card: random_sizes
  ⟨658, [18], []⟩,  -- randompoint, floor 92; card: noise_heights
  ⟨679, [], [0, 11, 15, 17, 18]⟩,  -- noise_space, floor 100
  ⟨684, [18], []⟩,  -- shader_01_shaping, floor 103; card: glow_cube
  ⟨705, [19], []⟩,  -- ca_rule_explorer, floor 109; card: lingering_cells
  ⟨742, [20], []⟩,  -- example_8_3_recursion_circles_vr, floor 117; card: sierpinski
  ⟨760, [], [0, 2, 6, 7, 20]⟩,  -- cantor_set, floor 119
  ⟨783, [], [0, 2, 21]⟩,  -- koch_curve, floor 123
  ⟨784, [21], []⟩,  -- lsystem_editor, floor 124; card: koch_curve
  ⟨820, [17], []⟩,  -- GeneticProgramming, floor 132; card: percolation
  ⟨834, [12], []⟩,  -- jelly_cube, floor 139; card: soft_cube
  ⟨866, [18], []⟩,  -- void_iso_workshop_console, floor 148; card: metaballs
  ⟨870, [], [0, 18]⟩,  -- metaball_world, floor 149
  ⟨901, [], [0, 18]⟩,  -- metaballs, floor 158
  ⟨907, [22], []⟩,  -- csg_union_demo, floor 161; card: bool_union
  ⟨926, [11], []⟩,  -- physarum_trace_gallery, floor 164; card: boids
  ⟨952, [23], []⟩,  -- two_travelers, floor 171; card: graph
  ⟨966, [14], []⟩,  -- void_ml_evolved_creatures, floor 179; card: neural_net
  ⟨989, [24], []⟩,  -- angle_sum_triangle, floor 187; card: euclid_vs_sphere
  ⟨991, [], [0, 2, 3, 7]⟩,  -- parallel_lines, floor 187
  ⟨1033, [13], []⟩,  -- grab_sphere_lambda, floor 195; card: lambda_route
  ⟨1043, [], [0, 1, 2, 6, 7, 15, 20, 23]⟩,  -- entropy_fan, floor 197
  ⟨1046, [], [0, 1, 2, 6, 7, 15, 17]⟩,  -- random_cubes, floor 197
  ⟨1091, [23], []⟩  -- rhizome_grower, floor 208; card: rhizome
]

set_option maxRecDepth 100000 in
/-- The first work that takes what it has not earned: #783 koch_curve (floor 123) uses `rewrite`. -/
theorem the_timeline_first_takes_unearned : firstGap [] earnedWalk = some (783, 21) := by decide +kernel

set_option maxRecDepth 100000 in
/-- The whole list of operations used before their card: `rewrite`. -/
theorem all_the_timeline_takes_unearned : distinctFrom [] (anomalies earnedWalk) = [21] := by decide +kernel

set_option maxRecDepth 100000 in
/-- Given that one, every work uses only what a card before it has introduced. -/
theorem the_rest_of_the_timeline_is_earned : Closed [21] earnedWalk := by decide +kernel

/-- One hall per placed card: the axis levels it raises. To raise a level it uses the level below. -/
def axesWalk : List Hall := [
  ⟨6, [37], []⟩,  -- point
  ⟨10, [0], []⟩,  -- black_point
  ⟨26, [10], []⟩,  -- line
  ⟨33, [21, 38], []⟩,  -- measuring_stick
  ⟨34, [0], []⟩,  -- plank
  ⟨56, [25], []⟩,  -- trace
  ⟨56, [25], []⟩,  -- hand_trace
  ⟨66, [11], [10]⟩,  -- triangle
  ⟨66, [11], [10]⟩,  -- quad
  ⟨82, [12], [11]⟩,  -- box
  ⟨91, [0], []⟩,  -- cube
  ⟨96, [1], [0]⟩,  -- falling_cube
  ⟨96, [2], [1]⟩,  -- pick_up_cube
  ⟨155, [26], []⟩,  -- moved_cube
  ⟨156, [7], []⟩,  -- sine_movement
  ⟨180, [15], []⟩,  -- pendulum
  ⟨181, [22], []⟩,  -- elevated_plank
  ⟨184, [23], [22]⟩,  -- skateboard_3
  ⟨230, [27], []⟩,  -- domino
  ⟨245, [28], [27]⟩,  -- and_gate
  ⟨248, [18], []⟩,  -- cube_row
  ⟨257, [19], [18]⟩,  -- lattice
  ⟨271, [39], [38]⟩,  -- rainbow_row
  ⟨308, [20], [19]⟩,  -- reflection_tiling
  ⟨384, [6], []⟩,  -- arrow
  ⟨449, [32], []⟩,  -- catenary
  ⟨477, [8], [7]⟩,  -- standing_wave
  ⟨569, [3], []⟩,  -- random_sizes
  ⟨658, [4], [3]⟩,  -- noise_heights
  ⟨684, [17], []⟩,  -- glow_cube
  ⟨705, [33], []⟩,  -- lingering_cells
  ⟨742, [34], [33]⟩,  -- sierpinski
  ⟨784, [35], [34]⟩,  -- koch_curve
  ⟨820, [5], [4]⟩,  -- percolation
  ⟨834, [16], [15]⟩,  -- soft_cube
  ⟨866, [13], [12]⟩,  -- metaballs
  ⟨907, [14], [13]⟩,  -- bool_union
  ⟨926, [9], [8]⟩,  -- boids
  ⟨952, [30], []⟩,  -- graph
  ⟨966, [29], [28]⟩,  -- neural_net
  ⟨989, [36], [35]⟩,  -- euclid_vs_sphere
  ⟨1033, [24], [23]⟩,  -- lambda_route
  ⟨1091, [31], [30]⟩  -- rhizome
]

set_option maxRecDepth 100000 in
/-- No axis skips a level. -/
theorem the_axes_rise_one_level_at_a_time : Closed [] axesWalk := by decide +kernel

/-- One hall per placed card, in the order met: the card, and the cards it is made from (its nearest carded
    parts through `from`). -/
def cardTree : List Hall := [
  ⟨6, [0], []⟩,  -- point
  ⟨10, [1], [0]⟩,  -- extension(point) = black point
  ⟨26, [2], [0]⟩,  -- line = distance(point, point)
  ⟨33, [3], [2]⟩,  -- measuring stick = association(config(line))
  ⟨34, [4], [2]⟩,  -- extension(line) = plank
  ⟨56, [5], [0]⟩,  -- trace = trail(point, time)
  ⟨56, [6], [0]⟩,  -- hand trace = trail(hand, time)
  ⟨66, [7], [2]⟩,  -- triangle = closure(line × 3)
  ⟨66, [8], [7]⟩,  -- quad = triangle × 2
  ⟨82, [9], [8]⟩,  -- box = closure(quad × 6)
  ⟨91, [10], [8]⟩,  -- extension(box) = cube
  ⟨96, [11], [10]⟩,  -- step(cube, physics) = falling cube
  ⟨96, [12], [10]⟩,  -- hand(cube) = pick-up cube
  ⟨155, [13], [10]⟩,  -- transform(cube, at) = moved cube
  ⟨156, [14], [0]⟩,  -- drive(point, sin t) = movement
  ⟨180, [15], [10, 0]⟩,  -- tie(cube, sphere) = pendulum
  ⟨181, [16], [0, 4]⟩,  -- assemblage(sphere, plank) = elevated plank
  ⟨184, [17], [8, 4]⟩,  -- assemblage(deck, truck × 2, wheel × 4) = skateboard
  ⟨230, [18], [4]⟩,  -- domino = step(plank on edge, a push)
  ⟨245, [19], [4, 10, 0]⟩,  -- decide(input, input) = and
  ⟨248, [20], [10]⟩,  -- array(cube, n) = cube row
  ⟨257, [21], [9, 20]⟩,  -- array(cube row, n, 3d) = lattice
  ⟨271, [22], [20]⟩,  -- rainbow row = config(cube row, i → hue)
  ⟨308, [23], [8]⟩,  -- pattern = times(motif, a symmetry group)
  ⟨384, [24], [2]⟩,  -- arrow = distance(point → point)
  ⟨449, [25], [15, 0]⟩,  -- catenary = step(chain, gravity) until it rests
  ⟨477, [26], [0, 14]⟩,  -- wave = drive(ball × 15, sin(x − t))
  ⟨569, [27], [9, 0, 10]⟩,  -- random sizes = sample(box × 6, size)
  ⟨658, [28], [0, 14]⟩,  -- noise = field(sample, near values close)
  ⟨684, [29], [10]⟩,  -- shader = field(pixel, light, view, t)
  ⟨705, [30], [0, 10]⟩,  -- life = rule(cell, neighbours → next)
  ⟨742, [31], [7]⟩,  -- sierpinski = recurse(triangle, 3 halves)
  ⟨784, [32], [2]⟩,  -- koch = rewrite(F → F+F−−F+F)
  ⟨820, [33], [9, 27]⟩,  -- percolation = sample(tile × 64, keep 0.6)
  ⟨834, [34], [0, 15, 21]⟩,  -- soft cube = tie(ball × 27, springs)
  ⟨866, [35], [0]⟩,  -- metaballs = field(point, point, …)
  ⟨907, [36], [9, 35]⟩,  -- union = boolean(box, sphere)
  ⟨926, [37], [0, 28]⟩,  -- flock = drive(ball × 27, neighbours)
  ⟨952, [38], [0, 2]⟩,  -- graph = connect(point × 7, edges)
  ⟨966, [39], [38]⟩,  -- net = decide(inputs, weights ← error)
  ⟨989, [40], [7, 0, 2]⟩,  -- reflect(parallel axiom) = another geometry
  ⟨1033, [41], [20, 0, 10]⟩,  -- QFE = F − λ·E(S) + φ·dE(S,t)
  ⟨1091, [42], [38]⟩  -- rhizome = connect(point × 24, nearest earlier)
]

set_option maxRecDepth 100000 in
/-- Every card is made of cards met before it. The tree of cards runs on nothing: it has no anomaly. -/
theorem every_card_is_made_of_cards_before_it : Closed [] cardTree := by decide +kernel

set_option maxRecDepth 100000 in
/-- One card is made of no card: `point`. (Palle, 2026-11-08: "The point is genesis.") -/
theorem the_card_tree_has_one_root :
    (cardTree.filter (fun h => h.uses.isEmpty)).map (·.intro) = [[0]] := by decide +kernel

set_option maxRecDepth 100000 in
/-- And every card descends from it. -/
theorem every_card_descends_from_the_point :
    cardTree.all (fun h => h.intro.all (descendants [0] cardTree).contains) = true := by decide +kernel

/-! ## The cards as terms: what is said

Every placed card written as a term of Lean (Palle, 2026-11-08: "a short sentence and the formula"): the
card's own operation applied to the term's own `from` list, kept as written, repeats and all, so a triangle is
`closure [line, line, line]`. A term that has no card and stands inside one is `uncarded [...]` (31 of them).
A term with no card and no `from` is LENT: the said tree takes it, and nothing in it makes it (collider, mesh_color, grabbable).

Each `def` below can name only a `def` above it. That is Lean's own rule, and it is the principle: nothing
is used before it is introduced. Where the data would name a card that stands later, or nowhere, the
generator writes `unmet "name"`, so that the file still reads and a statement can say whether there is one.

The comment beside each card is its formula as written. The term is the data. Where they differ, both show.
-/

/-- The operations of the grammar. -/
inductive Op where
  | genesis | extension | distance | association | config | trail | closure | times | step | hand
  | transform | drive | tie | assemblage | decide | array | sort | sample | field | rule | recurse
  | rewrite | boolean | connect | reflect
  deriving DecidableEq

/-- What the said tree takes and nothing in it makes. -/
inductive Lent where
  | collider | mesh_color | grabbable
  deriving DecidableEq

/-- A form as it is said. -/
inductive Form where
  | lent : Lent → Form               -- taken, made by nothing
  | unmet : String → Form            -- a card that does not stand above
  | uncarded : List Form → Form      -- a term without a card: its parts, and no new operation
  | made : Op → List Form → Form     -- a card: one operation applied to parts

/-- So that a card reads as its formula does: `extension [point]`. -/
instance : CoeFun Op (fun _ => List Form → Form) := ⟨Form.made⟩
instance : Coe Lent Form := ⟨Form.lent⟩

mutual
  /-- How many points a form is, unfolded all the way down. -/
  def Form.points : Form → Nat
    | .lent _ => 0
    | .unmet _ => 0
    | .uncarded parts => Form.pointsAll parts
    | .made op parts => (if op = Op.genesis then 1 else 0) + Form.pointsAll parts
  def Form.pointsAll : List Form → Nat
    | [] => 0
    | f :: rest => f.points + Form.pointsAll rest
end

mutual
  /-- How many times a card's operation is applied inside it. -/
  def Form.operations : Form → Nat
    | .lent _ => 0
    | .unmet _ => 0
    | .uncarded parts => Form.operationsAll parts
    | .made _ parts => 1 + Form.operationsAll parts
  def Form.operationsAll : List Form → Nat
    | [] => 0
    | f :: rest => f.operations + Form.operationsAll rest
end

mutual
  /-- The longest chain of cards from the form down to a point. -/
  def Form.depth : Form → Nat
    | .lent _ => 0
    | .unmet _ => 0
    | .uncarded parts => Form.depthAll parts
    | .made _ parts => 1 + Form.depthAll parts
  def Form.depthAll : List Form → Nat
    | [] => 0
    | f :: rest => Nat.max f.depth (Form.depthAll rest)
end

mutual
  /-- What a form is lent, wherever inside it. -/
  def Form.lentIn : Form → List Lent
    | .lent l => [l]
    | .unmet _ => []
    | .uncarded parts => Form.lentInAll parts
    | .made _ parts => Form.lentInAll parts
  def Form.lentInAll : List Form → List Lent
    | [] => []
    | f :: rest => f.lentIn ++ Form.lentInAll rest
end

mutual
  /-- No part of it, at any depth, is a card that does not stand above. -/
  def Form.standsOnWhatIsAbove : Form → Bool
    | .lent _ => true
    | .unmet _ => false
    | .uncarded parts => Form.standsAll parts
    | .made _ parts => Form.standsAll parts
  def Form.standsAll : List Form → Bool
    | [] => true
    | f :: rest => f.standsOnWhatIsAbove && Form.standsAll rest
end

mutual
  /-- Nothing in it is made from no parts, except by genesis. -/
  def Form.rooted : Form → Bool
    | .lent _ => true
    | .unmet _ => true
    | .uncarded parts => !parts.isEmpty && Form.rootedAll parts
    | .made op parts => (!parts.isEmpty || op == Op.genesis) && Form.rootedAll parts
  def Form.rootedAll : List Form → Bool
    | [] => true
    | f :: rest => f.rooted && Form.rootedAll rest
end

namespace Said
open Op Lent

def point : Form := genesis []                                            -- point
def black_point : Form := extension [point]                               -- extension(point) = black point
def line : Form := distance [point, point]                                -- line = distance(point, point)
def measuring_stick : Form := association [line]                          -- measuring stick = association(config(line))
def plank : Form := extension [line, collider]                            -- extension(line) = plank
def sphere_collider : Form := .uncarded [point, mesh_color, collider]
def trace : Form := trail [sphere_collider]                               -- trace = trail(point, time)
def hand_trace : Form := trail [sphere_collider]                          -- hand trace = trail(hand, time)
def triangle : Form := closure [line, line, line]                         -- triangle = closure(line × 3)
def triangle_face : Form := .uncarded [triangle]
def quad : Form := times [triangle_face, triangle_face]                   -- quad = triangle × 2
def box : Form := closure [quad]                                          -- box = closure(quad × 6)
def cube : Form := extension [quad, quad, quad, quad, quad, quad]         -- extension(box) = cube
def falling_cube : Form := step [cube]                                    -- step(cube, physics) = falling cube
def pick_up_cube : Form := hand [cube, grabbable]                         -- hand(cube) = pick-up cube
def moved_cube : Form := transform [cube]                                 -- transform(cube, at) = moved cube
def sine_movement : Form := drive [point]                                 -- drive(point, sin t) = movement
def pendulum : Form := tie [cube, sphere_collider]                        -- tie(cube, sphere) = pendulum
def elevated_plank : Form := assemblage [sphere_collider, sphere_collider, plank]  -- assemblage(sphere, plank) = elevated plank
def ply : Form := .uncarded [quad]
def deck : Form := .uncarded [plank]
def deck_7 : Form := .uncarded [ply, deck]
def cylinder : Form := .uncarded [quad]
def truck : Form := .uncarded [cylinder]
def bolt : Form := .uncarded [cylinder]
def truck_3 : Form := .uncarded [truck, bolt]
def wheel : Form := .uncarded [cylinder]
def wheel_54 : Form := .uncarded [cylinder, wheel]
def bearing : Form := .uncarded [cylinder]
def wheel_3 : Form := .uncarded [wheel_54, bearing]
def skateboard_2 : Form := .uncarded [deck, truck, wheel_54]
def skateboard_3 : Form := assemblage [deck_7, truck_3, wheel_3, skateboard_2]  -- assemblage(deck, truck × 2, wheel × 4) = skateboard
def domino : Form := step [plank]                                         -- domino = step(plank on edge, a push)
def and_frame : Form := .uncarded [plank, cube]
def ball : Form := .uncarded [sphere_collider]
def and_gate : Form := decide [and_frame, ball]                           -- decide(input, input) = and
def cube_row : Form := array [cube]                                       -- array(cube, n) = cube row
def lattice : Form := array [box, cube_row]                               -- array(cube row, n, 3d) = lattice
def rainbow_row : Form := config [cube_row]                               -- rainbow row = config(cube row, i → hue)
def reflection_tiling : Form := times [quad]                              -- pattern = times(motif, a symmetry group)
def arrow : Form := distance [line]                                       -- arrow = distance(point → point)
def bead_chain : Form := .uncarded [pendulum, point, sphere_collider]
def catenary : Form := step [bead_chain]                                  -- catenary = step(chain, gravity) until it rests
def grid : Form := .uncarded [point]
def sine_surface : Form := .uncarded [grid, sine_movement]
def standing_wave : Form := drive [sphere_collider, sine_surface]         -- wave = drive(ball × 15, sin(x − t))
def grid_prefabs : Form := .uncarded [grid, cube]
def random_cubes : Form := .uncarded [grid_prefabs]
def random_sizes : Form := sample [box, random_cubes]                     -- random sizes = sample(box × 6, size)
def noise_space : Form := .uncarded [sine_surface]
def noise_heights : Form := field [sphere_collider, noise_space]          -- noise = field(sample, near values close)
def glow_cube : Form := field [cube]                                      -- shader = field(pixel, light, view, t)
def wooden_box : Form := .uncarded [cube]
def physics_test : Form := .uncarded [wooden_box, sphere_collider]
def logic : Form := .uncarded [physics_test]
def lingering_cells : Form := rule [grid, logic]                          -- life = rule(cell, neighbours → next)
def sierpinski : Form := recurse [triangle_face]                          -- sierpinski = recurse(triangle, 3 halves)
def koch_curve : Form := rewrite [line]                                   -- koch = rewrite(F → F+F−−F+F)
def percolation : Form := sample [box, random_sizes]                      -- percolation = sample(tile × 64, keep 0.6)
def spring_oscillator : Form := .uncarded [point, sphere_collider, pendulum]
def soft_cube : Form := tie [spring_oscillator, lattice]                  -- soft cube = tie(ball × 27, springs)
def metaballs : Form := field [point]                                     -- metaballs = field(point, point, …)
def bool_union : Form := boolean [box, metaballs]                         -- union = boolean(box, sphere)
def boids : Form := drive [sphere_collider, noise_heights]                -- flock = drive(ball × 27, neighbours)
def graph : Form := connect [point, line]                                 -- graph = connect(point × 7, edges)
def neural_net : Form := decide [graph]                                   -- net = decide(inputs, weights ← error)
def unit_circle : Form := .uncarded [point]
def tape : Form := .uncarded [line]
def parallel_lines : Form := .uncarded [tape, tape]
def spherical_triangle : Form := .uncarded [unit_circle, parallel_lines]
def euclid_vs_sphere : Form := reflect [triangle, spherical_triangle]     -- reflect(parallel axiom) = another geometry
def lambda_route : Form := assemblage [cube_row, random_cubes]            -- QFE = F − λ·E(S) + φ·dE(S,t)
def spanning_tree : Form := .uncarded [graph]
def rhizome : Form := connect [graph, spanning_tree]                      -- rhizome = connect(point × 24, nearest earlier)

end Said

/-- The placed cards in the order they are met, numbered as in `cardTree`. -/
def theCards : List (Nat × Form) := [
  (0, Said.point), (1, Said.black_point), (2, Said.line), (3, Said.measuring_stick), (4, Said.plank),
  (5, Said.trace), (6, Said.hand_trace), (7, Said.triangle), (8, Said.quad), (9, Said.box), (10, Said.cube),
  (11, Said.falling_cube), (12, Said.pick_up_cube), (13, Said.moved_cube), (14, Said.sine_movement),
  (15, Said.pendulum), (16, Said.elevated_plank), (17, Said.skateboard_3), (18, Said.domino), (19, Said.and_gate),
  (20, Said.cube_row), (21, Said.lattice), (22, Said.rainbow_row), (23, Said.reflection_tiling), (24, Said.arrow),
  (25, Said.catenary), (26, Said.standing_wave), (27, Said.random_sizes), (28, Said.noise_heights),
  (29, Said.glow_cube), (30, Said.lingering_cells), (31, Said.sierpinski), (32, Said.koch_curve),
  (33, Said.percolation), (34, Said.soft_cube), (35, Said.metaballs), (36, Said.bool_union), (37, Said.boids),
  (38, Said.graph), (39, Said.neural_net), (40, Said.euclid_vs_sphere), (41, Said.lambda_route), (42, Said.rhizome)
]

set_option maxRecDepth 100000 in
/-- Every card is made only of what stands above it, all the way down. -/
theorem every_card_names_only_what_stands_above_it :
    theCards.all (fun c => c.2.standsOnWhatIsAbove) = true := by decide +kernel

set_option maxRecDepth 100000 in
/-- Only genesis makes from nothing: every other card, and every cardless term inside one, has parts. -/
theorem only_genesis_makes_from_nothing : theCards.all (fun c => c.2.rooted) = true := by decide +kernel

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: Each card unfolded: how many points
--    it is, how many operations, how deep.

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: The cards that are points and
--    operations and nothing else (28 of 43): nothing lent, at any depth.

set_option maxRecDepth 100000 in
/-- The cube as it is said: 72 points, 127 operations, 5 deep, nothing lent. -/
theorem the_cube_as_it_is_said :
    (Said.cube.points, Said.cube.operations, Said.cube.depth, Said.cube.lentIn) = (72, 127, 5, []) := by
  decide +kernel

/-! ## What is said and what runs

`commons/modular/terms.json` gives every term twice. `from` is what the thing is SAID to be made of: the
knowledge tree. `build` is what `commons/modular/composite.gd` composes when the thing is made: other terms
(`t`) and the primitives of the engine (`p`). Palle, 2026-12-08: "in a world there are already anomalies for
the world to exist and run at all."

275 terms in the lesson order of `tools/modular_path.py` (a topological order of `from`; Palle, 2026-10-23:
"the reason for this is also to sculpt out the tutorial path"). A term's number is its place in that order.

THE PRIMITIVES, in the order the builds first name them
  1000 point, 1001 mesh, 1002 collider, 1003 grabbable, 1004 body, 1005 label, 1006 prefab, 1007 electric_floor, 1008 sweep, 1009 boolean_passage, 1010 portal_piece
THE ENGINES, in the order the builds first name them
  3000 trace, 3001 hand, 3002 physics, 3003 logic, 3004 sine, 3005 sine_field, 3006 random, 3007 noise, 3008 tween, 3009 flock, 3010 trail, 3011 pso, 3012 cells
-/

/-- One term, as the file gives it twice. -/
structure Thing where
  n : Nat             -- its place in the lesson order
  said : List Nat     -- the terms it is made `from`
  runs : List Nat     -- the terms its `build` names
  takes : List Nat    -- the primitives its `build` names
  drives : List Nat   -- the kinds of engine its `build` names: what moves it

def things : List Thing := [
  ⟨0, [], [], [1000], []⟩,  -- point (card)
  ⟨1, [0], [0, 4], [1001, 1002], []⟩,  -- black_point (card)
  ⟨2, [], [], [1001], []⟩,  -- mesh_color
  ⟨3, [], [], [1002], []⟩,  -- collider
  ⟨4, [], [], [1003], []⟩,  -- grabbable
  ⟨5, [0, 2, 3], [0, 2, 3], [1004], []⟩,  -- sphere_collider
  ⟨6, [5, 4], [0, 2, 3, 4], [], []⟩,  -- grab_sphere
  ⟨7, [0], [0], [1001], []⟩,  -- line (card)
  ⟨8, [7], [7], [1001], []⟩,  -- tape
  ⟨9, [7, 3], [7], [1001, 1002, 1004], []⟩,  -- plank (card)
  ⟨10, [9], [9], [], []⟩,  -- plank_sizes
  ⟨11, [9, 4], [7, 4], [1001, 1002], []⟩,  -- stick
  ⟨12, [5], [5], [], [3000]⟩,  -- trace (card)
  ⟨13, [5], [5], [], [3001]⟩,  -- hand_trace (card)
  ⟨14, [8], [8], [], []⟩,  -- walk_line
  ⟨15, [8], [8], [], []⟩,  -- red_line
  ⟨16, [8], [8], [], []⟩,  -- parallel_lines
  ⟨17, [8], [8], [], []⟩,  -- line_plus
  ⟨18, [8], [8], [], []⟩,  -- cross_lines
  ⟨19, [17], [17], [], []⟩,  -- heath_mesh
  ⟨20, [18], [18], [], []⟩,  -- danger_x
  ⟨21, [7], [7], [], []⟩,  -- triangle (card)
  ⟨22, [21], [21], [], []⟩,  -- triangle_ruler
  ⟨23, [21], [21], [1001], []⟩,  -- triangle_face
  ⟨24, [23], [7], [1001], []⟩,  -- quad (card)
  ⟨25, [24], [24], [1001, 1002, 1004], []⟩,  -- wooden_plane
  ⟨26, [24], [25], [], []⟩,  -- walls
  ⟨27, [23], [23], [1001, 1002, 1004], []⟩,  -- tetrahedron
  ⟨28, [27], [], [1001, 1002, 1004], []⟩,  -- plastic_cone
  ⟨29, [23, 24], [], [1001, 1002, 1004], []⟩,  -- pyramid
  ⟨30, [23, 24], [], [1001, 1002, 1004], []⟩,  -- wedge
  ⟨31, [30, 8], [30, 8], [], []⟩,  -- walk_ramp
  ⟨32, [24], [], [1001, 1002, 1004], []⟩,  -- cube (card)
  ⟨33, [32], [32], [], []⟩,  -- wooden_box
  ⟨34, [32], [32], [], []⟩,  -- concrete_block
  ⟨35, [32], [32], [], []⟩,  -- cardboard_box
  ⟨36, [32], [32], [], []⟩,  -- warhol_box
  ⟨37, [5, 9], [5, 9], [], []⟩,  -- elevated_plank (card)
  ⟨38, [33, 5], [33, 5], [], [3002]⟩,  -- physics_test
  ⟨39, [9, 33, 35, 31], [31, 33, 35, 9], [], []⟩,  -- stuff
  ⟨40, [5, 27], [5, 27], [1001], []⟩,  -- melancolia
  ⟨41, [32, 4], [4], [1001, 1002], []⟩,  -- pick_up_cube (card)
  ⟨42, [41, 26], [26, 41], [], []⟩,  -- game_spaces
  ⟨43, [0], [0], [], []⟩,  -- grid
  ⟨44, [43, 32], [32], [], []⟩,  -- grid_prefabs
  ⟨45, [43, 5], [5], [], [3002]⟩,  -- balls_test_grid
  ⟨46, [38], [38], [], [3003]⟩,  -- logic
  ⟨47, [0], [5], [], [3004]⟩,  -- sine_movement (card)
  ⟨48, [43, 47], [5], [], [3005]⟩,  -- sine_surface
  ⟨49, [32, 12], [32, 5], [], [3000]⟩,  -- trace_test
  ⟨50, [45, 48], [48, 45], [], []⟩,  -- topology_test
  ⟨51, [44], [44], [], [3006]⟩,  -- random_cubes
  ⟨52, [48], [5], [], [3007]⟩,  -- noise_space
  ⟨53, [24], [], [1001, 1002, 1004], []⟩,  -- cylinder
  ⟨54, [53], [53], [], []⟩,  -- wheel
  ⟨55, [9, 54], [9, 54], [], []⟩,  -- skateboard
  ⟨56, [32, 9], [9, 32], [], []⟩,  -- eu_pallet
  ⟨57, [9, 5], [9, 5, 32], [], [3002]⟩,  -- tilt_gate
  ⟨58, [56, 32, 9], [32, 9], [], []⟩,  -- pallet_sorted
  ⟨59, [56, 9], [9, 32], [], []⟩,  -- tied_pallet
  ⟨60, [56, 9, 32], [], [1001, 1002, 1003], []⟩,  -- pallet_hand_kit
  ⟨61, [60], [], [1001, 1002, 1003], []⟩,  -- handmade_pallet_5d236d1265a1ffe9
  ⟨62, [32, 5], [32, 5], [], [3002]⟩,  -- pendulum (card)
  ⟨63, [60], [], [1001, 1002, 1003, 1004], []⟩,  -- handmade_pallet_9655afc4589e93d0
  ⟨64, [60], [], [1001, 1002, 1003, 1004], []⟩,  -- handmade_pallet_a877e9c8746ffbbf
  ⟨65, [60], [], [1001, 1002, 1003, 1004], []⟩,  -- handmade_pallet_af08aa9ab896c3c8
  ⟨66, [60], [], [1001, 1002, 1003, 1004], []⟩,  -- handmade_pallet_7d9c97a2adc3ed2d
  ⟨67, [60], [], [1001, 1002, 1003, 1004], []⟩,  -- handmade_pallet_db7252106477db66
  ⟨68, [60], [], [1001, 1002, 1003, 1004], []⟩,  -- handmade_pallet_64e72e25950ef277
  ⟨69, [9], [], [1001, 1002, 1004], []⟩,  -- deck
  ⟨70, [53], [], [1001], []⟩,  -- truck
  ⟨71, [53, 54], [53], [], []⟩,  -- wheel_54
  ⟨72, [69, 70, 71], [69, 70, 71], [], []⟩,  -- skateboard_2
  ⟨73, [24], [], [1001], []⟩,  -- ply
  ⟨74, [73, 69], [73], [1001, 1002, 1004], []⟩,  -- deck_7
  ⟨75, [53], [], [1001], []⟩,  -- bolt
  ⟨76, [70, 75], [75], [1001], []⟩,  -- truck_3
  ⟨77, [53], [53], [], []⟩,  -- bearing
  ⟨78, [71, 77], [71, 77], [], []⟩,  -- wheel_3
  ⟨79, [74, 76, 78, 72], [74, 76, 78], [], []⟩,  -- skateboard_3 (card)
  ⟨80, [60], [], [1001, 1002, 1003, 1004], []⟩,  -- handmade_pallet_396e98dd840e21a0
  ⟨81, [28, 43], [28], [], [3006]⟩,  -- cone_field
  ⟨82, [5, 43, 62], [5], [], []⟩,  -- net
  ⟨83, [82, 32], [32, 82], [], [3002]⟩,  -- net_over_cube
  ⟨84, [82, 0], [0, 5], [], [3002]⟩,  -- curtain
  ⟨85, [62, 0, 5], [0, 5], [], [3002]⟩,  -- bead_chain
  ⟨86, [5], [], [1001, 1002, 1004], []⟩,  -- ball
  ⟨87, [32], [], [1001, 1002, 1004], []⟩,  -- brick
  ⟨88, [9], [], [1001, 1002, 1004], []⟩,  -- domino (card)
  ⟨89, [9, 32], [], [1001, 1002, 1004], []⟩,  -- or_frame
  ⟨90, [89, 86], [89, 86], [], [3002]⟩,  -- or_gate
  ⟨91, [9, 32], [], [1001, 1002, 1004], []⟩,  -- and_frame
  ⟨92, [91, 86], [91, 86], [], [3002]⟩,  -- and_gate (card)
  ⟨93, [9, 32], [], [1001, 1002, 1004], []⟩,  -- not_frame
  ⟨94, [93, 86, 87], [93, 86], [], [3002]⟩,  -- not_gate
  ⟨95, [9, 32], [], [1001, 1002, 1004], []⟩,  -- branch_frame
  ⟨96, [95, 86], [95, 86], [], [3002]⟩,  -- branch_gate
  ⟨97, [9], [], [1001, 1002, 1004], []⟩,  -- domino_frame
  ⟨98, [97, 88, 86], [97, 88, 86], [], [3002]⟩,  -- domino_line
  ⟨99, [24], [], [1001], []⟩,  -- box (card)
  ⟨100, [32], [32], [], [3002]⟩,  -- falling_cube (card)
  ⟨101, [32], [32], [], []⟩,  -- cube_row (card)
  ⟨102, [99, 101], [99], [], []⟩,  -- lattice (card)
  ⟨103, [32], [32], [], []⟩,  -- exhibit_cube
  ⟨104, [7], [7], [], []⟩,  -- pentagon
  ⟨105, [23], [23], [1001, 1002, 1004], []⟩,  -- octahedron
  ⟨106, [23], [23], [1001, 1002, 1004], []⟩,  -- icosahedron
  ⟨107, [104], [104], [1001, 1002, 1004], []⟩,  -- dodecahedron
  ⟨108, [27, 99, 105, 107, 106], [27, 99, 105, 107, 106], [], []⟩,  -- platonic_solids
  ⟨109, [32], [32], [], []⟩,  -- moved_cube (card)
  ⟨110, [32], [32], [], []⟩,  -- turned_cube
  ⟨111, [32], [32], [], []⟩,  -- scaled_cube
  ⟨112, [32], [32], [], []⟩,  -- combined_move
  ⟨113, [109, 110, 111], [32], [], []⟩,  -- trs_cube
  ⟨114, [109], [32], [], [3008]⟩,  -- travelling_cube
  ⟨115, [110], [32], [], [3008]⟩,  -- turning_cube
  ⟨116, [111], [32], [], [3008]⟩,  -- growing_cube
  ⟨117, [43, 5], [5], [], [3005]⟩,  -- disco_grid
  ⟨118, [101], [32], [], []⟩,  -- rainbow_row (card)
  ⟨119, [99, 43], [99], [], []⟩,  -- color_grid
  ⟨120, [53], [53], [], []⟩,  -- color_nails
  ⟨121, [99], [99], [], []⟩,  -- alpha_steps
  ⟨122, [119], [99], [], []⟩,  -- checker_tiling
  ⟨123, [122], [99], [], []⟩,  -- stripe_tiling
  ⟨124, [24], [24], [], []⟩,  -- reflection_tiling (card)
  ⟨125, [23], [23], [], []⟩,  -- star_tiling
  ⟨126, [99, 101], [99], [], []⟩,  -- rate_steps
  ⟨127, [126], [99], [], []⟩,  -- accumulation
  ⟨128, [126], [99], [], []⟩,  -- parabola_arch
  ⟨129, [7], [7], [1001], []⟩,  -- arrow (card)
  ⟨130, [129], [129], [], []⟩,  -- vector_sum
  ⟨131, [5, 128], [5], [], []⟩,  -- launch_arc
  ⟨132, [0, 5, 62], [0, 5], [], [3002]⟩,  -- spring_oscillator
  ⟨133, [85], [0, 5], [], [3002]⟩,  -- catenary (card)
  ⟨134, [0, 5, 128], [0, 5], [], []⟩,  -- gradient_descent
  ⟨135, [0], [0], [], []⟩,  -- unit_circle
  ⟨136, [0, 127], [0], [], []⟩,  -- sine_graph
  ⟨137, [135, 136], [135, 136], [], []⟩,  -- circle_to_graph
  ⟨138, [5, 48], [5], [], [3005]⟩,  -- standing_wave (card)
  ⟨139, [136], [0], [], []⟩,  -- beat_graph
  ⟨140, [7, 43], [7], [], [3006]⟩,  -- ten_print
  ⟨141, [99, 51], [99], [], [3006]⟩,  -- random_sizes (card)
  ⟨142, [127], [99], [], []⟩,  -- gaussian_bins
  ⟨143, [5, 52], [5], [], [3007]⟩,  -- noise_heights (card)
  ⟨144, [143], [5], [], [3007]⟩,  -- layered_noise
  ⟨145, [23], [], [1001], []⟩,  -- sierpinski (card)
  ⟨146, [99], [], [1001], []⟩,  -- cantor_set
  ⟨147, [99], [], [1001], []⟩,  -- fractal_tree
  ⟨148, [99], [], [1001], []⟩,  -- sierpinski_carpet
  ⟨149, [0], [], [1001], []⟩,  -- phyllotaxis
  ⟨150, [7], [], [1001], []⟩,  -- lsystem_plant
  ⟨151, [7], [], [], []⟩,  -- dragon_curve
  ⟨152, [7, 145], [], [], []⟩,  -- sierpinski_arrowhead
  ⟨153, [7], [], [], []⟩,  -- koch_curve (card)
  ⟨154, [0], [], [], []⟩,  -- metaballs (card)
  ⟨155, [154], [], [], []⟩,  -- gyroid
  ⟨156, [154], [], [], []⟩,  -- torus_field
  ⟨157, [154, 143], [], [], []⟩,  -- noise_blobs
  ⟨158, [143, 154], [], [], []⟩,  -- field_terrain
  ⟨159, [99, 154], [], [], []⟩,  -- bool_union (card)
  ⟨160, [159], [], [], []⟩,  -- bool_subtract
  ⟨161, [159], [], [], []⟩,  -- bool_intersect
  ⟨162, [154], [], [], []⟩,  -- smooth_union
  ⟨163, [160], [], [], []⟩,  -- smooth_subtract
  ⟨164, [32], [32], [], []⟩,  -- glow_cube (card)
  ⟨165, [5], [5], [], []⟩,  -- rim_sphere
  ⟨166, [165, 164], [32, 5], [1001], []⟩,  -- pink_extravaganza
  ⟨167, [147], [], [1001], []⟩,  -- bush
  ⟨168, [160, 158], [], [], []⟩,  -- cave_chamber
  ⟨169, [99, 154], [99], [], []⟩,  -- voxel_sphere
  ⟨170, [99, 141], [99], [], [3006]⟩,  -- percolation (card)
  ⟨171, [132, 102], [5], [], [3002]⟩,  -- soft_cube (card)
  ⟨172, [5, 143], [5], [], [3009]⟩,  -- boids (card)
  ⟨173, [0, 7], [0], [], []⟩,  -- graph (card)
  ⟨174, [173, 135], [0], [], []⟩,  -- graph_circle
  ⟨175, [173], [0], [], []⟩,  -- spanning_tree
  ⟨176, [173, 43], [0], [], []⟩,  -- grid_graph
  ⟨177, [0, 7], [7], [1001], []⟩,  -- line_fit
  ⟨178, [0, 119], [], [1001], []⟩,  -- kmeans
  ⟨179, [173], [0], [], []⟩,  -- neural_net (card)
  ⟨180, [135, 16], [0], [1001], []⟩,  -- spherical_triangle
  ⟨181, [99], [], [1001], []⟩,  -- impossible_triangle
  ⟨182, [99, 145], [], [1001], []⟩,  -- self_containing_box
  ⟨183, [101, 44], [32], [], []⟩,  -- same_total
  ⟨184, [173, 175], [0], [], []⟩,  -- rhizome (card)
  ⟨185, [21, 104], [7], [1001], []⟩,  -- circle_limit
  ⟨186, [24, 99], [], [1001], []⟩,  -- cube_assembly
  ⟨187, [53], [], [1001], []⟩,  -- column
  ⟨188, [187], [187], [], []⟩,  -- column_family
  ⟨189, [158, 157], [], [], []⟩,  -- terrain_overhang
  ⟨190, [154], [], [], []⟩,  -- rhizome_body
  ⟨191, [160], [], [], []⟩,  -- csg_order
  ⟨192, [161, 160, 159], [], [], []⟩,  -- csg_tree
  ⟨193, [176], [], [1000], []⟩,  -- traversal_pair
  ⟨194, [176], [], [1000], []⟩,  -- route_after_stone
  ⟨195, [175], [], [1000], []⟩,  -- one_more_route
  ⟨196, [173], [], [1000], []⟩,  -- matching_block
  ⟨197, [173], [], [1000], []⟩,  -- centrality_pair
  ⟨198, [7, 127], [], [1001, 1000], []⟩,  -- flow_field
  ⟨199, [21, 180], [7, 180], [], []⟩,  -- euclid_vs_sphere (card)
  ⟨200, [145], [], [1001], []⟩,  -- generations
  ⟨201, [154], [], [], []⟩,  -- field_gallery
  ⟨202, [134], [0], [1001], []⟩,  -- two_basins
  ⟨203, [140, 12], [], [], [3010]⟩,  -- pheromone_mark
  ⟨204, [203], [], [], [3010]⟩,  -- record_vs_signal
  ⟨205, [203], [], [], [3010]⟩,  -- evaporation_pair
  ⟨206, [203], [], [1001], [3010]⟩,  -- physarum
  ⟨207, [203], [], [1001], [3010]⟩,  -- ant_colony
  ⟨208, [172, 202], [], [], [3011]⟩,  -- particle_swarm
  ⟨209, [208], [], [], [3011]⟩,  -- swarm_memory_pair
  ⟨210, [62, 115], [32, 5], [1001], [3002]⟩,  -- carousel
  ⟨211, [210], [32, 5], [1001], [3002]⟩,  -- carousel_pair
  ⟨212, [173, 129], [], [1001, 1000], []⟩,  -- a_way_back
  ⟨213, [173, 129], [], [1001, 1005, 1000], []⟩,  -- preflow_excess
  ⟨214, [213], [], [1001, 1005, 1000], []⟩,  -- max_flow
  ⟨215, [147, 183], [], [1000], []⟩,  -- entropy_fan
  ⟨216, [101, 51], [32], [1001, 1005], [3006]⟩,  -- lambda_route (card)
  ⟨217, [43, 46], [], [], [3012]⟩,  -- lingering_cells (card)
  ⟨218, [217, 143], [], [], [3012]⟩,  -- difference_spread
  ⟨219, [101, 182], [], [1001, 1005], []⟩,  -- choice_sequence
  ⟨220, [219, 43], [], [1001, 1005], []⟩,  -- diagonal_witness
  ⟨221, [26, 46], [], [1001, 1002, 1004, 1005], []⟩,  -- two_reports
  ⟨222, [109], [], [1004, 1001, 1002, 1006], []⟩,  -- lab_packed
  ⟨223, [110], [], [1004, 1001, 1002, 1006], []⟩,  -- lab_radial
  ⟨224, [111], [], [1004, 1001, 1002, 1006], []⟩,  -- lab_growing
  ⟨225, [222, 223], [], [1007, 1006, 1004, 1001, 1002], []⟩,  -- lab_warehouse
  ⟨226, [224], [], [1004, 1001, 1002], []⟩,  -- lab_model_stand
  ⟨227, [226, 110], [226], [1005, 1008, 1001], []⟩,  -- s_descent_model
  ⟨228, [32], [], [1009], []⟩,  -- boolean_tunnel_section
  ⟨229, [226, 228], [226], [1005, 1009, 1008, 1001], []⟩,  -- boolean_s_descent_model
  ⟨230, [228, 226], [226], [1005, 1010, 1008, 1001], []⟩,  -- s_portal_copies_model
  ⟨231, [228, 226], [226], [1005, 1010, 1008, 1001], []⟩,  -- portal_lab_item
  ⟨232, [53], [4], [1001, 1002], []⟩,  -- fire_extinguisher
  ⟨233, [0], [4], [1001, 1002], []⟩,  -- rubber_ball
  ⟨234, [7], [4], [1001, 1002], []⟩,  -- measuring_stick (card)
  ⟨235, [21], [4], [1001, 1002], []⟩,  -- warning_triangle
  ⟨236, [30], [4], [1001, 1002], []⟩,  -- door_stop
  ⟨237, [27], [4], [1001, 1002], []⟩,  -- gem
  ⟨238, [32], [4], [1001, 1002], []⟩,  -- dice
  ⟨239, [0], [4], [1001, 1002], []⟩,  -- beach_ball
  ⟨240, [53], [4], [1001, 1002], []⟩,  -- tyre
  ⟨241, [53], [4], [1001, 1002], []⟩,  -- oil_drum
  ⟨242, [53], [4], [1001, 1002], []⟩,  -- tin_can
  ⟨243, [53], [4], [1001, 1002], []⟩,  -- bowling_pin
  ⟨244, [0], [4], [1001, 1002], []⟩,  -- marble
  ⟨245, [7], [4], [1001, 1002], []⟩,  -- marble_chute
  ⟨246, [32], [4], [1001, 1002], []⟩,  -- wooden_block
  ⟨247, [32], [4], [1001, 1002], []⟩,  -- domino_tile
  ⟨248, [32], [4], [1001, 1002], []⟩,  -- cinder_block
  ⟨249, [24], [4], [1001, 1002], []⟩,  -- wooden_board
  ⟨250, [24], [4], [1001, 1002], []⟩,  -- hinge
  ⟨251, [222, 225], [], [], []⟩,  -- lab_backrooms
  ⟨252, [222], [], [], []⟩,  -- lab_domino
  ⟨253, [251], [], [], []⟩,  -- lab_thresholds
  ⟨254, [251], [], [], []⟩,  -- lab_turning_passage
  ⟨255, [251], [], [], []⟩,  -- lab_branching
  ⟨256, [222], [], [], []⟩,  -- lab_seeded_field
  ⟨257, [255, 223, 224], [], [], []⟩,  -- lab_fractal_assembly
  ⟨258, [257], [], [], []⟩,  -- lab_sphere_fractal
  ⟨259, [], [], [1006], []⟩,  -- fractal_studio_stage
  ⟨260, [53], [], [1001], []⟩,  -- prism_n
  ⟨261, [260, 110], [], [1001], []⟩,  -- symmetry_fan
  ⟨262, [261, 32], [261], [1001], []⟩,  -- symmetry_shutter
  ⟨263, [228, 110], [], [1001], []⟩,  -- boolean_tunnel_run
  ⟨264, [110, 43], [], [1001], []⟩,  -- rotation_array_study
  ⟨265, [260, 108], [260], [1001], []⟩,  -- symmetry_dissolution
  ⟨266, [111, 32], [], [1001], []⟩,  -- scale_witness_pair
  ⟨267, [99, 101], [], [1001], []⟩,  -- care_unit_cabinet
  ⟨268, [99, 7], [], [1001], []⟩,  -- care_clearance_frame
  ⟨269, [260, 8], [], [1001], []⟩,  -- care_tape_spool
  ⟨270, [260, 261], [], [1001], []⟩,  -- care_tether_turnstile
  ⟨271, [260, 267], [], [1001], []⟩,  -- care_cup_plinth
  ⟨272, [99, 101], [], [1001], []⟩,  -- care_battery_dock
  ⟨273, [260, 272], [], [1001], []⟩,  -- care_power_cell
  ⟨274, [272, 268], [], [1001], []⟩  -- care_wake_cradle
]

/-- The knowledge tree: each term introduces itself and uses what it is said to be made from. -/
def saidWalk : List Hall := things.map (fun t => ⟨t.n, [t.n], t.said⟩)

/-- The running world: each term introduces itself and uses what its build names. -/
def runWalk : List Hall := things.map (fun t => ⟨t.n, [t.n], t.runs ++ t.takes⟩)

set_option maxRecDepth 100000 in
/-- What is said closes over nothing: every term is said to be made of terms before it. -/
theorem what_is_said_runs_on_nothing : Closed [] saidWalk := by decide +kernel

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: The terms said to be made from
--    nothing: point, mesh_color, collider, grabbable, fractal_studio_stage.

/-- What the running world takes that no term before it has made, in the order met:
    the primitives point, mesh, collider, grabbable, body, label, prefab, electric_floor, sweep, boolean_passage, portal_piece; and the term `grabbable`, which a build names before the lesson order reaches it. -/
def runGivens : List Nat := [1000, 4, 1001, 1002, 1003, 1004, 1005, 1006, 1007, 1008, 1009, 1010]

set_option maxRecDepth 100000 in
/-- The run turns up exactly that list, each once: 11 primitives and 1 term taken early. -/
theorem all_the_running_world_takes : distinctFrom [] (anomalies runWalk) = runGivens := by decide +kernel

set_option maxRecDepth 100000 in
theorem the_running_world_takes_exactly_these :
    (anomalies runWalk).all runGivens.contains = true ∧ runGivens.all (anomalies runWalk).contains = true := by
  decide +kernel

/-- The world runs on a base exactly when the base holds all 12. What is said needs none of them. -/
theorem the_running_world_runs_exactly_on_them (base : List Nat) :
    Closed base runWalk ↔ ∀ g, g ∈ runGivens → g ∈ base := by
  rw [closed_iff_anomalies_given]
  have same := the_running_world_takes_exactly_these
  constructor
  · intro all g isGiven
    exact all g (by simpa using List.all_eq_true.mp same.2 g isGiven)
  · intro all u isAnomaly
    exact all u (by simpa using List.all_eq_true.mp same.1 u isAnomaly)

/-- Its build names every term it is said to be made from. -/
def Thing.runsAllItSays (t : Thing) : Bool := !t.said.isEmpty && t.said.all t.runs.contains

/-- Its build names none of the terms it is said to be made from. -/
def Thing.runsNoneItSays (t : Thing) : Bool := !t.said.isEmpty && t.said.all (fun s => !t.runs.contains s)

/-- Its build names no term and no primitive: a field, a rewriting rule, an engine, or a study whose
    source comes as an argument (by the first word of the build: field 16, spatial_study 7, compose 4, engine 3, rewrite 2, transform 1, room_chain 1). -/
def Thing.buildNamesNothing (t : Thing) : Bool := t.runs.isEmpty && t.takes.isEmpty

/-- The placed cards, by their place in the lesson order. -/
def cardPlaces : List Nat := [
  0, 1, 7, 9, 12, 13, 21, 24, 32, 37, 41, 47, 62, 79, 88, 92, 99, 100, 101, 102, 109, 118, 124, 129, 133, 138, 141,
  143, 145, 153, 154, 159, 164, 170, 171, 172, 173, 179, 184, 199, 216, 217, 234
]

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: Of the 270 terms said to be made
--    from something, 69 name all of it in their build and 159 name none of it. 34 builds name no term and no
--    primitive.

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: 14 of the 43 placed cards:
--    black_point, line, trace, hand_trace, triangle, elevated_plank, pendulum, and_gate, falling_cube, cube_row,
--    moved_cube, reflection_tiling, arrow, glow_cube.

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: 17 of the 43 placed cards: quad,
--    cube, sine_movement, domino, box, rainbow_row, catenary, sierpinski, koch_curve, metaballs, bool_union,
--    soft_cube, neural_net, rhizome, lambda_route, lingering_cells, measuring_stick.

set_option maxRecDepth 100000 in
/-- The cube. Said: quad. Its build names no term, and takes mesh, collider, body. -/
theorem the_cube_as_it_runs :
    (things.filter (fun t => t.n == 32)).map (fun t => (t.said, t.runs, t.takes)) = [([24], [], [1001, 1002, 1004])] := by
  decide +kernel

set_option maxRecDepth 100000 in
/-- The black point. Said: point. Its build names point, grabbable, and takes mesh, collider. -/
theorem the_black_point_as_it_runs :
    (things.filter (fun t => t.n == 1)).map (fun t => (t.said, t.runs, t.takes)) = [([0], [0, 4], [1001, 1002])] := by
  decide +kernel

/-! ### What moves, and what it is given

A term that moves is moved by an engine, and no term makes an engine. A build writes one as a node with a
`kind`, the thing it moves (`of`), and beside those whatever the engine is given. The table below is every
such node: 63 engines in 48 terms, in the lesson order.

WHAT THE BUILDS WRITE BESIDE EACH KIND
  3000 trace       nothing
  3001 hand        nothing
  3002 physics     free, drive
  3003 logic       gates
  3004 sine        amplitude, period
  3005 sine_field  amplitude, period
  3006 random      jitter, seed, lift, term, vary_scale, angles, turn, keep
  3007 noise       amplitude, seed, frequency
  3008 tween       at, period, rot, scale
  3009 flock       bounds, height, radius, seed, term
  3010 trail       agents, angle, cells, deposit, diffuse, evaporate, follow, saturate, seed, sense, size, turn, wander, warm, anchor_deposit, anchors, edge, exclusive, speed, channels, fade, food, nest, reach
  3011 pso         cycle, height, particles, peaks, rate, seed, size, warm, social
  3012 cells       birth, cells, density, mode, rate, seed, size, states, survive, warm, delta, eps, r

WHAT THE ENGINES DO WITH IT, read from the kernel's source when this file was made (commons/modular/:
mod_behaviour.gd, mod_trail.gd, mod_pso.gd, mod_cells.gd). A reading of code, not a statement below.
  A seed starts a generator. All 5 random generators in those files are seeded from the build's `seed`,
  and no line draws from the unseeded global one (`noise` uses its seed as an offset into a fixed hash).
  The same seed draws the same start again.
  `physics` and `trace` free the bodies (mod_behaviour.gd:124): a static body becomes a rigid one, and it falls.
  What pulls it down is the engine's gravity. No build gives it a number and no term is called gravity; the word is in the formula of `catenary`.
  A controller is named only inside the engine called hand (mod_behaviour.gd:523, mod_behaviour.gd:527). No other engine reads a body.
-/

/-- One engine, as a build writes it. -/
structure Mover where
  n : Nat              -- the term whose build names it: its place in the lesson order
  kind : Nat           -- which engine
  seed : Option Nat    -- the number its chance starts from, when the build writes one
  period : Option Nat  -- its period in milliseconds, when the build writes one
  numbers : Nat        -- how many numbers the build writes for it in all, outside the thing it moves

def movers : List Mover := [
  ⟨12, 3000, none, none, 0⟩,  -- trace, trace
  ⟨13, 3001, none, none, 0⟩,  -- hand_trace, hand
  ⟨38, 3002, none, none, 0⟩,  -- physics_test, physics
  ⟨45, 3002, none, none, 0⟩,  -- balls_test_grid, physics
  ⟨46, 3003, none, none, 0⟩,  -- logic, logic
  ⟨47, 3004, none, some 2000, 2⟩,  -- sine_movement, sine
  ⟨48, 3005, none, some 2000, 2⟩,  -- sine_surface, sine_field
  ⟨49, 3000, none, none, 0⟩,  -- trace_test, trace
  ⟨51, 3006, some 7, none, 2⟩,  -- random_cubes, random
  ⟨52, 3007, some 3, none, 2⟩,  -- noise_space, noise
  ⟨57, 3002, none, none, 0⟩,  -- tilt_gate, physics
  ⟨62, 3002, none, none, 0⟩,  -- pendulum, physics
  ⟨81, 3006, some 7, none, 3⟩,  -- cone_field, random
  ⟨83, 3002, none, none, 0⟩,  -- net_over_cube, physics
  ⟨84, 3002, none, none, 0⟩,  -- curtain, physics
  ⟨85, 3002, none, none, 0⟩,  -- bead_chain, physics
  ⟨90, 3002, none, none, 0⟩,  -- or_gate, physics
  ⟨92, 3002, none, none, 0⟩,  -- and_gate, physics
  ⟨94, 3002, none, none, 0⟩,  -- not_gate, physics
  ⟨96, 3002, none, none, 0⟩,  -- branch_gate, physics
  ⟨98, 3002, none, none, 0⟩,  -- domino_line, physics
  ⟨100, 3002, none, none, 0⟩,  -- falling_cube, physics
  ⟨114, 3008, none, some 4000, 4⟩,  -- travelling_cube, tween
  ⟨115, 3008, none, some 4000, 4⟩,  -- turning_cube, tween
  ⟨116, 3008, none, some 4000, 2⟩,  -- growing_cube, tween
  ⟨117, 3005, none, some 2000, 2⟩,  -- disco_grid, sine_field
  ⟨132, 3002, none, none, 0⟩,  -- spring_oscillator, physics
  ⟨133, 3002, none, none, 0⟩,  -- catenary, physics
  ⟨138, 3005, none, some 1600, 2⟩,  -- standing_wave, sine_field
  ⟨140, 3006, some 10, none, 5⟩,  -- ten_print, random
  ⟨141, 3006, some 3, none, 3⟩,  -- random_sizes, random
  ⟨143, 3007, some 2, none, 2⟩,  -- noise_heights, noise
  ⟨144, 3007, some 2, none, 3⟩,  -- layered_noise, noise
  ⟨144, 3007, some 11, none, 3⟩,  -- layered_noise, noise
  ⟨170, 3006, some 5, none, 4⟩,  -- percolation, random
  ⟨171, 3002, none, none, 0⟩,  -- soft_cube, physics
  ⟨172, 3009, some 4, none, 6⟩,  -- boids, flock
  ⟨203, 3010, some 3, none, 15⟩,  -- pheromone_mark, trail
  ⟨204, 3010, some 3, none, 15⟩,  -- record_vs_signal, trail
  ⟨204, 3010, some 3, none, 15⟩,  -- record_vs_signal, trail
  ⟨205, 3010, some 3, none, 15⟩,  -- evaporation_pair, trail
  ⟨205, 3010, some 3, none, 15⟩,  -- evaporation_pair, trail
  ⟨206, 3010, some 5, none, 27⟩,  -- physarum, trail
  ⟨207, 3010, some 7, none, 23⟩,  -- ant_colony, trail
  ⟨208, 3011, some 3, none, 27⟩,  -- particle_swarm, pso
  ⟨209, 3011, some 3, none, 28⟩,  -- swarm_memory_pair, pso
  ⟨209, 3011, some 3, none, 27⟩,  -- swarm_memory_pair, pso
  ⟨210, 3002, none, none, 5⟩,  -- carousel, physics
  ⟨211, 3002, none, none, 0⟩,  -- carousel_pair, physics
  ⟨211, 3002, none, none, 5⟩,  -- carousel_pair, physics
  ⟨216, 3006, some 12, none, 6⟩,  -- lambda_route, random
  ⟨216, 3006, some 13, none, 6⟩,  -- lambda_route, random
  ⟨216, 3006, some 14, none, 6⟩,  -- lambda_route, random
  ⟨216, 3006, some 15, none, 6⟩,  -- lambda_route, random
  ⟨216, 3006, some 16, none, 6⟩,  -- lambda_route, random
  ⟨216, 3006, some 17, none, 6⟩,  -- lambda_route, random
  ⟨216, 3006, some 18, none, 6⟩,  -- lambda_route, random
  ⟨216, 3006, some 19, none, 6⟩,  -- lambda_route, random
  ⟨216, 3006, some 20, none, 6⟩,  -- lambda_route, random
  ⟨216, 3006, some 21, none, 6⟩,  -- lambda_route, random
  ⟨217, 3012, some 2, none, 12⟩,  -- lingering_cells, cells
  ⟨218, 3012, some 4, none, 9⟩,  -- difference_spread, cells
  ⟨218, 3012, some 4, none, 9⟩  -- difference_spread, cells
]

def engineKinds : List Nat := [3000, 3001, 3002, 3003, 3004, 3005, 3006, 3007, 3008, 3009, 3010, 3011, 3012]

/-- Given no number at all. -/
def Mover.bare (m : Mover) : Bool := m.numbers == 0

set_option maxRecDepth 100000 in
/-- A kind draws or it does not. random, noise, flock, trail, pso, cells carry a seed every time a build names them;
    the other 7 kinds never do. -/
theorem a_kind_is_seeded_always_or_never :
    movers.all (fun m => m.seed.isSome == [3006, 3007, 3009, 3010, 3011, 3012].contains m.kind) = true := by decide +kernel

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: All the chance the terms hold: 33
--    engines draw, from 17 different numbers (in the order met). The number 3 starts 10 of them.

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: How many engines of each kind, and
--    how many of those are given no number: trace 2 of 2, hand 1 of 1, physics 17 of 19, logic 1 of 1. Every other
--    engine is given at least one.

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: The first engine a build gives a
--    number: term 47, `sine_movement`, kind sine, a period of 2 seconds. Before it 5 engines are given none: trace
--    (12, trace), hand_trace (13, hand), physics_test (38, physics), balls_test_grid (45, physics), logic (46,
--    logic). The first seed is at term 51, `random_cubes`.

/-! ### The engine called hand

Palle, 2026-12-08: "The input of the hand is as important as a reading alongside the algorithm, the body
input is not an algorithm or a somewhat complex one, the trace introduces something we can not recreate jet."

The builds name 13 kinds of engine (by the number of terms each drives: physics 18, random 6, trail 5, tween 3, sine_field 3, noise 3, trace 2, pso 2, cells 2, sine 1, logic 1, hand 1, flock 1).
One of them is called `hand`.
The seventh pass of this file read that name and said the engine takes its input from outside the file. The
eighth pass read the engine, and on the afternoon of 2026-12-08 it did not. It walked a written curve
(commons/modular/mod_behaviour.gd:570):

    pts.append(Vector3(-0.6 + 1.2 * u, 0.25 * sin(u * 6.3) + 0.3, 0.15 * cos(u * 4.0)))

41 points of a sine and a cosine, walked once every 4 seconds: the hand's NAME, on a curve anyone can draw again.

Palle's answer was two words: "real hand". Since that evening the engine reads the visitor's hand
(`_hand_near`, mod_behaviour.gd:515). While a tracked controller is within reach of the piece, the sphere is
where the hand is. When the hand has gone the sphere plays back what the hand did, sample for sample (20 a second, the last 8 seconds).
Where no hand has been it walks the written curve. The builds still give this engine no number
(`the_engines_given_no_number`), and now for another reason: what moves it is in no file.

The other place a hand can come in is the primitive `grabbable`: the thing becomes a body a hand can take, and what the
hand then does with it is written nowhere. The statements below say what stands on that door, what stands on
an engine, and whether any term stands on both.
-/

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: The engine called hand drives 1
--    term: `hand_trace` (hand_movement(sphere_path) = trace).

set_option maxRecDepth 100000 in
/-- Nothing is said to be made from it. -/
theorem nothing_is_said_to_be_made_from_what_it_drives :
    things.all (fun t => t.said.all (fun s => ![13].contains s)) = true := by decide +kernel

/-- What a hand can take: the terms whose build names `grabbable`, or names a term that does. -/
def taken : List Nat := (distinctFrom [] (descendants [1003, 4] runWalk)).filter (fun x => decide (x < 1000))

/-- What an engine moves: the terms whose build names an engine, or names a term that does. -/
def moved : List Nat :=
  (distinctFrom [] (descendants [3000, 3001, 3002, 3003, 3004, 3005, 3006, 3007, 3008, 3009, 3010, 3011, 3012]
    (things.map (fun t => ⟨t.n, [t.n], t.runs ++ t.drives⟩)))).filter (fun x => decide (x < 1000))

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: 34 terms can be taken by a hand, 49
--    are moved by an engine.

set_option maxRecDepth 100000 in
/-- No term is both. Nothing a hand can take is moved by an engine, and nothing an engine moves can be
    taken. The one term where a hand moves a thing through an engine is `hand_trace`, and there the
    hand does not take the thing: the thing follows the hand. (A thing a hand has taken and let go does
    fall, `mod_grabbable.gd`; no build names that fall either.) -/
theorem nothing_a_hand_can_take_is_moved_by_an_engine :
    taken.all (fun x => !moved.contains x) = true := by decide +kernel

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: In the tower a hand is read: floor
--    4, Point_Trace, is where the visitor's own hand draws (its works `hand_line`, `hand_telemetry_diptych`,
--    `hand_canvas`, `mod_hand_trace`). And there the trace is built on. The halls that descend from floor 4,
--    Point_Trace (they carry what it holds, or what a hall that carries it holds): F005 Point_Triangle_Context, F006
--    Primitives_Polythedra, F007 Point_Animatedcube, F008 Primitives_Ignorance, F012 Primitives_Melencolia. The same
--    halls whose track by hand passes through it.

/-! ### Where the motion comes from

Every engine a build names is moved by one of four things. Which one is read from the kernel's source
(commons/modular/, on the day this file is made) and from the build.

  0  what is written   its own code and the clock: logic, sine, sine_field, tween
  1  a seed            a number in the build starts its chance: random, noise, flock, trail, pso, cells
  2  the fall          the kind frees the bodies and the engine's gravity takes them: trace, physics
  3  a body            the kind reads a tracked hand: hand

The first three are decided by what the files hold: the code, a number, the engine's gravity.
The fourth is not. What moves it is in no file. It has been in the terms since the evening of 2026-12-08
(Palle: "real hand"); until then that engine walked a written curve and counted under 0.
-/

/-- The kinds that free the bodies: what they move falls (mod_behaviour.gd:124). -/
def fallers : List Nat := [3000, 3002]

/-- The kinds that read a tracked hand (`_hand_near`, mod_behaviour.gd:515). -/
def tracers : List Nat := [3001]

/-- The kinds a build always seeds (`a_kind_is_seeded_always_or_never`). -/
def drawers : List Nat := [3006, 3007, 3009, 3010, 3011, 3012]

/-- The kinds left: moved by nothing but their code and the clock. -/
def writers : List Nat := [3003, 3004, 3005, 3008]

/-- Where an engine's motion comes from. 0: what is written. 1: a seed. 2: the fall. 3: a body. -/
def Mover.source (m : Mover) : Nat :=
  if tracers.contains m.kind then 3 else if fallers.contains m.kind then 2 else if m.seed.isSome then 1 else 0

set_option maxRecDepth 100000 in
/-- No engine has two: none that falls or follows a body is given a seed, and no kind does both. -/
theorem no_engine_has_two_sources :
    movers.all (fun m => !(tracers.contains m.kind && fallers.contains m.kind)
      && !(m.seed.isSome && (tracers.contains m.kind || fallers.contains m.kind))) = true := by decide +kernel

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: Of the 63 engines: 8 moved by what
--    is written, 33 moved by a seed, 21 moved by the fall, 1 moved by a body.

set_option maxRecDepth 100000 in
/-- The order they arrive in, down the lesson order:
      the fall, at term 12, `trace`
      a body, at term 13, `hand_trace`
      what is written, at term 46, `logic`
      a seed, at term 51, `random_cubes`
    A body is the second thing that moves anything in the terms, before any code does and before any
    chance. Until 2026-12-08 that second place was held by a written curve under the hand's name. -/
theorem the_order_the_sources_arrive_in :
    (distinctFrom [] (movers.map (·.source)),
     (distinctFrom [] (movers.map (·.source))).map (fun s => (movers.find? (fun m => m.source == s)).map (·.n)))
      = ([2, 3, 0, 1], [some 12, some 13, some 46, some 51]) := by decide +kernel

/-- The terms that stand on one of these kinds: their build names it, or names a term that does. -/
def standingOn (kinds : List Nat) : List Nat :=
  (distinctFrom [] (descendants kinds (things.map (fun t => ⟨t.n, [t.n], t.runs ++ t.drives⟩)))).filter
    (fun x => decide (x < 1000))

/-- The placed cards in the order the timeline meets them: the work each stands before, its floor, and its
    place in the lesson order. -/
def cardsAsMet : List (Nat × Nat × Nat) := [
  (6, 1, 0), (10, 2, 1), (26, 3, 7), (33, 3, 234), (34, 3, 9), (56, 4, 12), (56, 4, 13), (66, 5, 21), (66, 5, 24),
  (82, 6, 99), (91, 7, 32), (96, 7, 100), (96, 7, 41), (155, 13, 109), (156, 13, 47), (180, 14, 62), (181, 14, 37),
  (184, 15, 79), (230, 25, 88), (245, 25, 92), (248, 26, 101), (257, 26, 102), (271, 31, 118), (308, 39, 124),
  (384, 48, 129), (449, 59, 133), (477, 65, 138), (569, 77, 141), (658, 92, 143), (684, 103, 164), (705, 109, 217),
  (742, 117, 145), (784, 124, 153), (820, 132, 170), (834, 139, 171), (866, 148, 154), (907, 161, 159),
  (926, 164, 172), (952, 171, 173), (966, 179, 179), (989, 187, 199), (1033, 195, 216), (1091, 208, 184)
]

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: The placed cards each one moves,
--    through every term a card's build names (in the statement by their place in the lesson order; here with the
--    work each stands before, and its floor). What is written: sine_movement (#156, F013), standing_wave (#477,
--    F065). A seed: random_sizes (#569, F077), noise_heights (#658, F092), percolation (#820, F132), boids (#926,
--    F164), lambda_route (#1033, F195), lingering_cells (#705, F109). The fall: trace (#56, F004), pendulum (#180,
--    F014), and_gate (#245, F025), falling_cube (#96, F007), catenary (#449, F059), soft_cube (#834, F139). A body:
--    hand_trace (#56, F004).

set_option maxRecDepth 100000 in
/-- A body moves 1 term: `hand_trace`. Nothing is built on it. Of the cards, a body moves hand_trace (#56, F004). -/
theorem what_a_body_moves :
    ((standingOn tracers).reverse, (standingOn tracers).filter cardPlaces.contains) = ([13], [13]) := by decide +kernel

/-- The rows of the tower that place a term a body moves: (floor, term). `hand-trace-term-f004` on floor 4, Point_Trace. -/
def tracedInTheTower : List (Nat × Nat) := [(4, 13)]

set_option maxRecDepth 100000 in
/-- The first card on the timeline that moves anything is `trace`, before work #56 on floor 4, Point_Trace.
    The term a body moves hangs on that floor. This was arranged, not found: the row was placed on
    2026-12-08 with the first fact already known, and the statement guards it (move the row and it
    fails). `where_the_opera_first_finds_the_body`, below, gives the same floor, and that one was found. -/
theorem where_the_traced_term_hangs :
    (tracedInTheTower.map (·.1),
     (cardsAsMet.find? (fun c => (standingOn engineKinds).contains c.2.2)).map (fun c => (c.1, c.2.1)))
      = ([4], some (56, 4)) := by decide +kernel

/-! ### The body axis, said and shown

The grammar's body axis has three levels: 1 "a boundary: it collides"; 2 "mass: it falls"; 3 "a hand: it can be taken".
SAID is the level a card raises. SHOWN is what its build composes, through every term it names: a collider
is level 1, an engine that frees the bodies (`physics`, `trace`) is level 2, a grabbable is level 3 (the reading of
`tools/capacity_track.py`: colliders, a rigid body, a pickable). The levels are numbered as in
`axesWalk`: 0 body:1, 1 body:2, 2 body:3.
-/

/-- One hall per placed card: the body levels its card raises, and the body levels its build shows. -/
def bodyWalk : List Hall := [
  ⟨6, [], []⟩,  -- point
  ⟨10, [0], [0, 2]⟩,  -- black_point
  ⟨26, [], []⟩,  -- line
  ⟨33, [], [0, 2]⟩,  -- measuring_stick
  ⟨34, [0], [0]⟩,  -- plank
  ⟨56, [], [0, 1]⟩,  -- trace
  ⟨56, [], [0]⟩,  -- hand_trace
  ⟨66, [], []⟩,  -- triangle
  ⟨66, [], []⟩,  -- quad
  ⟨82, [], []⟩,  -- box
  ⟨91, [0], [0]⟩,  -- cube
  ⟨96, [1], [0, 1]⟩,  -- falling_cube
  ⟨96, [2], [0, 2]⟩,  -- pick_up_cube
  ⟨155, [], [0]⟩,  -- moved_cube
  ⟨156, [], [0]⟩,  -- sine_movement
  ⟨180, [], [0, 1]⟩,  -- pendulum
  ⟨181, [], [0]⟩,  -- elevated_plank
  ⟨184, [], [0]⟩,  -- skateboard_3
  ⟨230, [], [0]⟩,  -- domino
  ⟨245, [], [0, 1]⟩,  -- and_gate
  ⟨248, [], [0]⟩,  -- cube_row
  ⟨257, [], []⟩,  -- lattice
  ⟨271, [], [0]⟩,  -- rainbow_row
  ⟨308, [], []⟩,  -- reflection_tiling
  ⟨384, [], []⟩,  -- arrow
  ⟨449, [], [0, 1]⟩,  -- catenary
  ⟨477, [], [0]⟩,  -- standing_wave
  ⟨569, [], []⟩,  -- random_sizes
  ⟨658, [], [0]⟩,  -- noise_heights
  ⟨684, [], [0]⟩,  -- glow_cube
  ⟨705, [], []⟩,  -- lingering_cells
  ⟨742, [], []⟩,  -- sierpinski
  ⟨784, [], []⟩,  -- koch_curve
  ⟨820, [], []⟩,  -- percolation
  ⟨834, [], [0, 1]⟩,  -- soft_cube
  ⟨866, [], []⟩,  -- metaballs
  ⟨907, [], []⟩,  -- bool_union
  ⟨926, [], [0]⟩,  -- boids
  ⟨952, [], []⟩,  -- graph
  ⟨966, [], []⟩,  -- neural_net
  ⟨989, [], []⟩,  -- euclid_vs_sphere
  ⟨1033, [], [0]⟩,  -- lambda_route
  ⟨1091, [], []⟩  -- rhizome
]

set_option maxRecDepth 100000 in
/-- The first card whose build shows a body level no card has raised yet: `black_point` (before work #10)
    shows body 3. The card that raises it, `pick_up_cube`, stands before work #96. -/
theorem the_body_first_shown_before_it_is_said : firstGap [] bodyWalk = some (10, 2) := by decide +kernel

set_option maxRecDepth 100000 in
/-- All of it: 3 cards (black_point #10, measuring_stick #33, trace #56), and the levels shown early: body 3, body 2. -/
theorem all_the_body_shown_before_it_is_said :
    ((anomalies bodyWalk).length, distinctFrom [] (anomalies bodyWalk)) = (3, [2, 1]) := by decide +kernel

set_option maxRecDepth 100000 in
/-- Grant those levels, and every other build shows only what a card has already said. -/
theorem the_rest_of_the_body_is_shown_as_said : Closed [2, 1] bodyWalk := by decide +kernel

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: The cards in whose build something
--    falls, by the work they stand before: trace #56, falling_cube #96, pendulum #180, and_gate #245, catenary #449,
--    soft_cube #834. The card that says "mass: it falls" is `falling_cube`, before work #96.

/-! ### One number apart

The term the card `trace` stands on and the term a body moves, `hand_trace`, are said from the same term and
built on the same term. Their rows in `things` differ in one number, the engine.

    ⟨12, [5], [5], [], [3000]⟩   trace        3000 trace: the fall
    ⟨13, [5], [5], [], [3001]⟩   hand_trace   3001 hand: a body

(A row keeps the terms, the primitives and the engines a build names. The two builds differ in 1 more
place, which a row does not keep: `of.at` is [-0.5, 0.6, 0] for `trace` and not written for `hand_trace`.)

What follows is NOT the terms file. It is the terms read again with that one number changed: the build
of `trace` naming the engine `hand`. The change is made to a copy in memory on the day this file is made and
read by the same functions as everything above; nothing in commons/modular/ is written. That reading
differs from the real one in three places and no more: one number in `things`, one in `movers`, and the
card `trace` no longer shows the fall. The definitions below make those three changes to the real lists,
and the kernel checks each statement against the numbers the changed reading gave.

Whether the card should be built that way is not for this file to say.
With nobody near, the engine `hand` walks a written curve (mod_behaviour.gd:570). The fall needs nobody.
-/

set_option maxRecDepth 100000 in
/-- The two rows: what each is said from, what its build names, what it takes, and what moves it. -/
theorem the_two_traces_are_one_number_apart :
    (things.filter (fun t => t.n == 12 || t.n == 13)).map (fun t => (t.said, t.runs, t.takes, t.drives))
      = [([5], [5], [], [3000]), ([5], [5], [], [3001])] := by decide +kernel

/-- Both have a card (`trace = trail(point, time)`; `hand trace = trail(hand, time)`), and as they are SAID the two cards are one term: the same
    operation applied to the same parts. Nothing that is said tells a hand from the fall. They part in what
    runs, by the one number above. -/
theorem the_two_traces_are_said_alike : Said.trace = Said.hand_trace := rfl

/-! Everything in `WhatIf` is about a file that is not the file. It has a namespace of its own so that
nobody who skims, or greps for a theorem, takes it for a fact about the tower (Antigravity, forum
261208-gdaep). -/

namespace WhatIf

/-- The terms, with the build of `trace` naming the engine `hand`. Not the terms file. -/
def thingsTraced : List Thing := things.map (fun t => if t.n == 12 then { t with drives := [3001] } else t)

/-- The engines of those terms. -/
def moversTraced : List Mover := movers.map (fun m => if m.n == 12 then { m with kind := 3001 } else m)

/-- The body axis of those terms: the card `trace` (before work #56) no longer shows the fall. -/
def bodyWalkTraced : List Hall :=
  bodyWalk.map (fun h => if h.floor == 56 then { h with uses := h.uses.filter (fun x => x != 1) } else h)

/-- `standingOn`, over those terms. -/
def standingOnTraced (kinds : List Nat) : List Nat :=
  (distinctFrom [] (descendants kinds (thingsTraced.map (fun t => ⟨t.n, [t.n], t.runs ++ t.drives⟩)))).filter
    (fun x => decide (x < 1000))

set_option maxRecDepth 100000 in
/-- Then, of the 63 engines: 8 moved by what is written, 33 moved by a seed, 20 moved by the fall, 2 moved by a body.
    And the order they would arrive in, down the lesson order:
      a body, at term 12, `trace`
      the fall, at term 38, `physics_test`
      what is written, at term 46, `logic`
      a seed, at term 51, `random_cubes`
    A body would be the first thing that moves anything in the terms. -/
theorem traced_a_body_moves_first :
    ([0, 1, 2, 3].map (fun s => (moversTraced.filter (fun m => m.source == s)).length),
     distinctFrom [] (moversTraced.map (·.source)),
     (distinctFrom [] (moversTraced.map (·.source))).map (fun s => (moversTraced.find? (fun m => m.source == s)).map (·.n)))
      = ([8, 33, 20, 2], [3, 2, 0, 1], [some 12, some 38, some 46, some 51]) := by decide +kernel

set_option maxRecDepth 100000 in
/-- Then a body would move 2 terms (`trace`, `hand_trace`), and among them the placed cards `trace` (#56, F004), `hand_trace` (#56, F004).
    As the file stands a body moves the card `hand_trace` (`what_a_body_moves`). -/
theorem traced_a_hand_moves_a_card :
    ((standingOnTraced tracers).reverse, ((standingOnTraced tracers).filter cardPlaces.contains).reverse)
      = ([12, 13], [12, 13]) := by decide +kernel

set_option maxRecDepth 100000 in
/-- Then 2 cards (black_point #10, measuring_stick #33) would show a body level before a card says it, and the level shown early would be: body 3.
    Grant that one, and every build shows only what a card has already said. As the file stands the levels
    are body 3, body 2 (`all_the_body_shown_before_it_is_said`). -/
theorem traced_only_the_hand_is_given :
    ((anomalies bodyWalkTraced).length, distinctFrom [] (anomalies bodyWalkTraced)) = (2, [2])
      ∧ Closed [2] bodyWalkTraced := by decide +kernel

set_option maxRecDepth 100000 in
/-- Then the first card whose build shows the fall would be `falling_cube` (#96), the card that says it.
    As the file stands it is `trace` (#56), which does not. -/
theorem traced_the_fall_is_first_shown_where_it_is_said :
    ((bodyWalkTraced.find? (fun h => h.uses.contains 1)).map (fun h => (h.floor, h.intro.contains 1)),
     (bodyWalk.find? (fun h => h.uses.contains 1)).map (fun h => (h.floor, h.intro.contains 1)))
      = (some (96, true), some (56, false)) := by decide +kernel

end WhatIf

/-! ### Chance, said and shown

The grammar's chance axis has three levels: 1 "a value drawn"; 2 "chance at every point of space"; 3 "chance kept where a rule allows it".
SAID is the level a card raises. SHOWN, in this file's reading, is level 1 wherever an engine in the card's
build, through every term it names, is given a seed. Numbered: 3 chance:1, 4 chance:2, 5 chance:3.
-/

/-- One hall per placed card: the chance levels its card raises, and whether its build draws. -/
def chanceWalk : List Hall := [
  ⟨6, [], []⟩,  -- point
  ⟨10, [], []⟩,  -- black_point
  ⟨26, [], []⟩,  -- line
  ⟨33, [], []⟩,  -- measuring_stick
  ⟨34, [], []⟩,  -- plank
  ⟨56, [], []⟩,  -- trace
  ⟨56, [], []⟩,  -- hand_trace
  ⟨66, [], []⟩,  -- triangle
  ⟨66, [], []⟩,  -- quad
  ⟨82, [], []⟩,  -- box
  ⟨91, [], []⟩,  -- cube
  ⟨96, [], []⟩,  -- falling_cube
  ⟨96, [], []⟩,  -- pick_up_cube
  ⟨155, [], []⟩,  -- moved_cube
  ⟨156, [], []⟩,  -- sine_movement
  ⟨180, [], []⟩,  -- pendulum
  ⟨181, [], []⟩,  -- elevated_plank
  ⟨184, [], []⟩,  -- skateboard_3
  ⟨230, [], []⟩,  -- domino
  ⟨245, [], []⟩,  -- and_gate
  ⟨248, [], []⟩,  -- cube_row
  ⟨257, [], []⟩,  -- lattice
  ⟨271, [], []⟩,  -- rainbow_row
  ⟨308, [], []⟩,  -- reflection_tiling
  ⟨384, [], []⟩,  -- arrow
  ⟨449, [], []⟩,  -- catenary
  ⟨477, [], []⟩,  -- standing_wave
  ⟨569, [3], [3]⟩,  -- random_sizes
  ⟨658, [4], [3]⟩,  -- noise_heights
  ⟨684, [], []⟩,  -- glow_cube
  ⟨705, [], [3]⟩,  -- lingering_cells
  ⟨742, [], []⟩,  -- sierpinski
  ⟨784, [], []⟩,  -- koch_curve
  ⟨820, [5], [3]⟩,  -- percolation
  ⟨834, [], []⟩,  -- soft_cube
  ⟨866, [], []⟩,  -- metaballs
  ⟨907, [], []⟩,  -- bool_union
  ⟨926, [], [3]⟩,  -- boids
  ⟨952, [], []⟩,  -- graph
  ⟨966, [], []⟩,  -- neural_net
  ⟨989, [], []⟩,  -- euclid_vs_sphere
  ⟨1033, [], [3]⟩,  -- lambda_route
  ⟨1091, [], []⟩  -- rhizome
]

set_option maxRecDepth 100000 in
/-- On the timeline no card's build draws before a card has said chance. The cards that say it: random_sizes #569, noise_heights #658, percolation #820.
    The cards whose build draws: random_sizes #569, noise_heights #658, lingering_cells #705, percolation #820, boids #926, lambda_route #1033. -/
theorem chance_is_drawn_only_after_it_is_said :
    Closed [] chanceWalk ∧ (chanceWalk.filter (fun h => !h.uses.isEmpty)).map (·.floor) = [569, 658, 705, 820, 926, 1033] := by
  decide +kernel

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: In the lesson order it is the other
--    way round. Before the card that says chance (`random_sizes`, term 141) 4 engines already draw: random_cubes
--    (51), noise_space (52), cone_field (81), ten_print (140). The card is said to be made from `box`,
--    `random_cubes`.

/-! ## The opera: what each floor finds

`commons/data/opera/journey.json` (Palle, 19 November 2026: "The songs should be read as one coherent journey,
the story of discovering what forms are possible, what topologies, what spaces, bodies, organizational
structures and their edges."). One stop for a floor. A stop says what it carries from the stop before and what
it discovers, in prose, which is not put here. It also names which of six words it is about, and how many
entries of the outline it touches: those are data.
213 stops, 208 of them floors of the tower, in tower order (not floors: Pattern_Disco, Pattern_Foundry, Ribbon_Patterns_01, Ribbon_Patterns_02, Ribbon_Patterns_03); tower floors without a stop: Color_Optics_Glitch, PatternFullSpace, Pattern_Playground, Pattern_Machines, Cloth_Factory, Primitives_Prefab_Test.

THE SIX WORDS
  0  form          what can stand, from a point to a family grown from a recipe
  1  topology      what is open, closed or connected: gaps, holes, necks, a way back
  2  space         where things are: references, addresses, fields, rooms
  3  body          what has width and weight, and has to fit, stand, cross and return
  4  organization  how many become one arrangement: rules, neighbours, counts, scores
  5  edge          where a form, a rule or a record can say no more
-/

/-- One stop of the journey. -/
structure Stop where
  floor : Nat          -- the floor of the tower
  finds : List Nat     -- which of the six words it is about
  touches : Nat        -- how many entries of the outline the hand meets there

def journey : List Stop := [
  ⟨0, [2], 5⟩,  -- Point_Zero
  ⟨1, [0], 3⟩,  -- Point_One
  ⟨2, [2], 2⟩,  -- Point_Coordinates
  ⟨3, [0, 5], 7⟩,  -- Point_Lines
  ⟨4, [0, 3], 3⟩,  -- Point_Trace
  ⟨5, [0, 1], 3⟩,  -- Point_Triangle_Context
  ⟨6, [0, 3], 3⟩,  -- Primitives_Polythedra
  ⟨7, [0, 4], 3⟩,  -- Point_Animatedcube
  ⟨8, [0, 5], 3⟩,  -- Primitives_Ignorance
  ⟨9, [0, 1], 3⟩,  -- Primitives_Columns
  ⟨10, [0], 3⟩,  -- Primitives_Profiles
  ⟨11, [1, 5], 3⟩,  -- Primitives_Portals
  ⟨12, [2, 4], 3⟩,  -- Primitives_Melencolia
  ⟨13, [0], 3⟩,  -- Trans_Pre
  ⟨14, [2, 5], 2⟩,  -- Trans_Introduction
  ⟨15, [0, 2], 3⟩,  -- Trans_Translation
  ⟨16, [0, 3], 3⟩,  -- Trans_Rotation
  ⟨17, [2, 4], 2⟩,  -- Trans_Carousel
  ⟨18, [1, 3], 2⟩,  -- Trans_BooleanTunnel
  ⟨19, [0, 4], 3⟩,  -- Trans_RotationArray
  ⟨20, [0, 5], 3⟩,  -- Trans_SymmetrySpin
  ⟨21, [3, 2], 3⟩,  -- Trans_Scale
  ⟨22, [3, 5], 3⟩,  -- Trans_Body
  ⟨23, [5, 2], 3⟩,  -- Trans_Pit
  ⟨24, [2, 4], 2⟩,  -- Trans_Playground
  ⟨25, [4, 5], 3⟩,  -- Logic_Event
  ⟨26, [4, 2], 4⟩,  -- Array
  ⟨27, [2, 4], 3⟩,  -- Tutorial_3D
  ⟨28, [4, 0], 2⟩,  -- Tutorial_Tiling_Floor
  ⟨29, [5, 0], 3⟩,  -- Tutorial_Tiling_Walls
  ⟨30, [4, 2], 3⟩,  -- Tutorial_Disco
  ⟨31, [4, 0], 3⟩,  -- Color_Context_Placed
  ⟨32, [2, 5], 3⟩,  -- Color_Flashlight
  ⟨33, [3], 3⟩,  -- Color_Nails
  ⟨34, [4], 2⟩,  -- Color_Rainbow
  ⟨35, [2], 3⟩,  -- Color_Pillar
  ⟨36, [2, 4], 3⟩,  -- Color_Grid_Pallet
  ⟨37, [3, 5], 3⟩,  -- Color_Paint
  ⟨38, [2, 5], 3⟩,  -- Color_Walls
  ⟨42, [0, 4], 2⟩,  -- Tutorial_Pattern
  ⟨43, [2, 5], 2⟩,  -- Array_Patterns
  ⟨44, [4, 0], 3⟩,  -- Symmetry_Seventeen
  ⟨46, [2, 4], 2⟩,  -- Pattern_Temple
  ⟨48, [0, 2], 3⟩,  -- Vectors_Act1_WhatAVectorIs
  ⟨49, [3, 2], 2⟩,  -- VFM_05_Launch
  ⟨50, [3], 2⟩,  -- VFM_03_Motion
  ⟨51, [2, 4], 3⟩,  -- Vectors_Act3_FieldsAndMotion
  ⟨52, [2, 3], 2⟩,  -- Vectors_Act4a_KineticForces
  ⟨53, [3, 5], 2⟩,  -- Vectors_Act4b_Oscillation
  ⟨54, [4], 2⟩,  -- Change_Choreography
  ⟨55, [4, 3], 2⟩,  -- VFM_07_Gravity
  ⟨56, [3], 2⟩,  -- VFM_09_Legs
  ⟨57, [3, 4], 2⟩,  -- VFM_08_Arena
  ⟨58, [2], 2⟩,  -- Vectors_Act5_ForceAsPlace
  ⟨59, [2, 5], 2⟩,  -- FormFinding_Descent
  ⟨60, [0], 2⟩,  -- FormFinding_Catenary
  ⟨61, [0, 5], 2⟩,  -- FormFinding_Relaxation
  ⟨62, [3, 0], 2⟩,  -- FormFinding_Equilibrium
  ⟨63, [4, 5], 2⟩,  -- FormFinding_Annealing
  ⟨64, [4, 0], 2⟩,  -- FormFinding_Forge
  ⟨65, [0, 3], 2⟩,  -- WaveFunctions_Intro
  ⟨66, [0, 5], 2⟩,  -- WaveFunctions_Pendulum
  ⟨67, [2, 3], 2⟩,  -- WaveFunctions_Sine_Space
  ⟨68, [0], 2⟩,  -- WaveFunctions_Unit_Circle
  ⟨69, [4], 2⟩,  -- WaveFunctions_3D_Wave_Propagation
  ⟨70, [4, 5], 2⟩,  -- WaveFunctions_Effect_Sound
  ⟨71, [0], 2⟩,  -- Wavefunctions_Bernini
  ⟨72, [4, 5], 2⟩,  -- WaveFunctions_John_Cage
  ⟨73, [3], 2⟩,  -- WaveFunctions_AirMusic
  ⟨74, [3, 2], 2⟩,  -- Wavefunctions_Sky_Stairs
  ⟨75, [0, 4], 2⟩,  -- WaveFunctions_TrigWalkingPath
  ⟨76, [4, 5], 2⟩,  -- WaveFunctions_Synthesis_Lab
  ⟨77, [4, 5], 2⟩,  -- Random_Definition
  ⟨78, [4], 3⟩,  -- Random_Entropies
  ⟨79, [5, 4], 2⟩,  -- Random_Entropy
  ⟨80, [4, 5], 2⟩,  -- Random_Remove
  ⟨81, [2, 1], 2⟩,  -- Randomness_10_PRINT_Algorithm
  ⟨82, [0, 4], 2⟩,  -- Random_Cubes
  ⟨83, [0], 2⟩,  -- Random_Rotate_Random_XYZ
  ⟨84, [3, 5], 2⟩,  -- Random_Walk
  ⟨85, [4, 0], 2⟩,  -- Random_Gaussian
  ⟨86, [3, 4], 2⟩,  -- Random_Mushrooms
  ⟨87, [2], 2⟩,  -- Random_Space_Geometry
  ⟨88, [4], 2⟩,  -- Randomness_Examples_of_Randomness
  ⟨89, [4, 3], 2⟩,  -- Random_Pheromone
  ⟨90, [2, 5], 2⟩,  -- Random_Space
  ⟨91, [5, 3], 2⟩,  -- Random_Game
  ⟨92, [4, 5], 2⟩,  -- Random_Noise_Types
  ⟨93, [3, 0], 2⟩,  -- Noise_Columns
  ⟨94, [0, 5], 2⟩,  -- Noise_One
  ⟨95, [5, 1], 2⟩,  -- Noise_Voxel
  ⟨96, [2, 3], 2⟩,  -- Noise_6_Wall
  ⟨97, [2], 2⟩,  -- Noise_Inside_Noise
  ⟨98, [1, 2], 2⟩,  -- Noise_Cellular
  ⟨99, [5, 0], 2⟩,  -- Noise_Box
  ⟨100, [3, 2], 2⟩,  -- Noise_Space_10
  ⟨101, [4], 2⟩,  -- Noise_Perlin_Simplex
  ⟨102, [3, 5], 2⟩,  -- Lab_Path
  ⟨103, [5, 0], 2⟩,  -- Shader_01_Shaping
  ⟨104, [5, 2], 2⟩,  -- Shader_05_Patterns
  ⟨105, [3, 5], 2⟩,  -- Shader_11_QueerRubber
  ⟨106, [2, 3], 2⟩,  -- Shader_09_FBM
  ⟨107, [4, 3], 2⟩,  -- Shader_12_PinkExtravaganza
  ⟨108, [4, 5], 2⟩,  -- Shader_10_ReactionDiffusion
  ⟨109, [4], 2⟩,  -- CA_Introduction
  ⟨110, [4, 2], 2⟩,  -- CA_ElementaryRules
  ⟨111, [2, 3], 2⟩,  -- CA_GameOfLife
  ⟨112, [0, 5], 2⟩,  -- CA_BeyondBinary
  ⟨113, [3, 5], 2⟩,  -- CA_ExpandingSpace
  ⟨114, [4], 2⟩,  -- CA_SoftRules
  ⟨115, [0, 5], 2⟩,  -- CA_AgentsCircuits
  ⟨116, [5, 4], 2⟩,  -- CA_EdgeOfChaos
  ⟨117, [0, 5], 3⟩,  -- Fractal_Recursion
  ⟨118, [0, 3], 2⟩,  -- Fractal_RecursiveTrees
  ⟨119, [1, 5], 2⟩,  -- Fractal_CantorSet
  ⟨120, [5, 1], 2⟩,  -- Fractal_KochSierpinski
  ⟨121, [1, 3], 2⟩,  -- Fractal_MengerSponge
  ⟨122, [0, 2], 3⟩,  -- Fractal_GoldenSpiral
  ⟨123, [4, 5], 2⟩,  -- Fractal_Synthesis
  ⟨124, [0, 4], 2⟩,  -- LSystems_Grammar_Lab
  ⟨125, [4, 0], 2⟩,  -- LSystems_Growth
  ⟨126, [5, 4], 2⟩,  -- LSystems_Grammars_And_Curves
  ⟨127, [2, 3], 2⟩,  -- LSystems_Architecture
  ⟨128, [4, 5], 2⟩,  -- LSystems_Competition
  ⟨129, [5, 0], 2⟩,  -- LSystems_Living
  ⟨130, [0, 4], 2⟩,  -- LSystems_Shape_Grammars
  ⟨131, [1, 3], 2⟩,  -- Assemblage_Same_Desire
  ⟨132, [4, 3], 2⟩,  -- PG_Genetic_Evolution
  ⟨133, [4, 2], 2⟩,  -- PG_Space_Colonization
  ⟨134, [4, 0], 2⟩,  -- PG_Branching_Growth
  ⟨135, [1, 5], 2⟩,  -- PG_Percolation_Network
  ⟨136, [2, 3], 2⟩,  -- PG_Caves_Mazes
  ⟨137, [0, 5], 2⟩,  -- PG_Sculpted_Forms
  ⟨138, [1, 2], 2⟩,  -- PG_Mirrored_Patterns
  ⟨139, [3], 2⟩,  -- SoftBodies_Soft_Body_Deformation
  ⟨140, [5, 3], 2⟩,  -- SoftBodies_Cloth_Physics
  ⟨141, [3, 4], 2⟩,  -- SoftBodies_Carusell
  ⟨142, [2, 3], 2⟩,  -- SoftBodies_Obsticals
  ⟨143, [3, 5], 2⟩,  -- SoftBodies_Obsticals_Part2
  ⟨144, [0, 3], 2⟩,  -- SoftBodies_Playground_of_Joy
  ⟨145, [3, 5], 2⟩,  -- SoftBodies_Affect_Theory_Visualization
  ⟨146, [4, 0], 2⟩,  -- ProceduralGeneration_Reaction_Diffusion_Systems
  ⟨147, [4, 5], 2⟩,  -- Topology_Entropy_Morphogenesis
  ⟨148, [5, 1], 2⟩,  -- ISO_Introduction
  ⟨149, [4, 5], 2⟩,  -- ISO_LookupTable
  ⟨150, [3, 0], 2⟩,  -- ISO_ShapesGallery
  ⟨151, [1, 3], 2⟩,  -- ISO_TorusGyroid
  ⟨152, [1, 3], 2⟩,  -- ISO_Sculpting
  ⟨153, [1, 2], 2⟩,  -- ISO_FlatTerrain
  ⟨154, [1, 5], 2⟩,  -- ISO_PortalLandscape
  ⟨155, [2, 1], 2⟩,  -- ISO_Caves
  ⟨156, [2, 4], 2⟩,  -- ISO_CaveGeneration
  ⟨157, [5, 0], 2⟩,  -- ISO_AnimatedNoise
  ⟨158, [1, 3], 2⟩,  -- ISO_Metaballs
  ⟨159, [0, 5], 2⟩,  -- ISO_ImplicitModeling
  ⟨160, [1, 3], 2⟩,  -- ISO_RhizomeBody
  ⟨161, [1, 0], 3⟩,  -- Boolean_Verbs
  ⟨162, [0, 5], 2⟩,  -- Boolean_Gallery
  ⟨163, [2, 1], 2⟩,  -- Boolean_Works
  ⟨164, [4, 2], 2⟩,  -- SwarmIntelligence_PhysarumColony
  ⟨165, [4], 2⟩,  -- SwarmIntelligence_FlowFields
  ⟨166, [4, 3], 2⟩,  -- SwarmIntelligence_Boids_Algorithm
  ⟨167, [3, 4], 2⟩,  -- SwarmIntelligence_Agent_Based_Modeling_ABM
  ⟨168, [4, 3], 2⟩,  -- SwarmIntelligence_Ant_Colony_Optimization
  ⟨169, [4, 5], 2⟩,  -- SwarmIntelligence_Particle_Swarm_Optimization
  ⟨170, [4, 5], 2⟩,  -- SwarmIntelligence_Swarm_Intelligence_Algorithms
  ⟨171, [1, 4], 2⟩,  -- GT_Foundations
  ⟨172, [1, 2], 2⟩,  -- GT_Layout
  ⟨173, [1, 5], 2⟩,  -- GT_Pathfinding
  ⟨174, [4, 5], 2⟩,  -- GT_Network_Analysis
  ⟨175, [1, 3], 2⟩,  -- GT_Connectivity
  ⟨176, [1, 4], 2⟩,  -- GT_Spanning_Trees
  ⟨177, [4, 2], 2⟩,  -- GT_Flow
  ⟨178, [4, 3], 2⟩,  -- GT_Matching
  ⟨179, [4, 3], 2⟩,  -- ML_Evolution
  ⟨180, [2, 4], 2⟩,  -- ML_Gradient_Landscape
  ⟨181, [5, 3], 2⟩,  -- ML_Classification
  ⟨182, [4], 2⟩,  -- ML_Neural_Networks
  ⟨183, [3, 5], 2⟩,  -- ML_Perception
  ⟨184, [3, 4], 2⟩,  -- ML_Sequence_Memory
  ⟨185, [3, 5], 2⟩,  -- ML_Generative
  ⟨186, [5, 4], 2⟩,  -- ML_Synthesis
  ⟨187, [0, 5], 2⟩,  -- Euclid_Parallel
  ⟨188, [2, 0], 2⟩,  -- NonEuclidean_Spaces
  ⟨189, [4, 5], 2⟩,  -- Russell_Paradox
  ⟨190, [5], 2⟩,  -- Godel_Incompleteness
  ⟨191, [1, 3], 2⟩,  -- Escher_Impossible
  ⟨192, [4, 5], 2⟩,  -- Brouwer_Intuitionism
  ⟨193, [4, 5], 2⟩,  -- Florensky_Paraconsistent
  ⟨194, [5, 2], 2⟩,  -- Crisis_Synthesis
  ⟨195, [4, 5], 2⟩,  -- QFEP_Introduction
  ⟨196, [5, 4], 2⟩,  -- QFEP_F_Term
  ⟨197, [2, 5], 2⟩,  -- QFEP_E_Term
  ⟨198, [2, 3], 2⟩,  -- QFEP_Lambda_Spectrum
  ⟨199, [5, 0], 2⟩,  -- QFEP_Phi_Term
  ⟨200, [4, 5], 2⟩,  -- QFEP_Edge_Of_Chaos
  ⟨201, [4, 5], 2⟩,  -- QFEP_Sandbox
  ⟨202, [3, 5], 2⟩,  -- QFEP_Synthesis
  ⟨203, [5, 2], 2⟩,  -- CriticalAlgorithms_Algorithmic_Bias_Visualization
  ⟨204, [2, 4], 2⟩,  -- CriticalAlgorithms_Applied_Ethics
  ⟨205, [4, 5], 2⟩,  -- SpeculativeComputation_Paraconsistent_Engineering
  ⟨206, [5, 3], 2⟩,  -- SpeculativeComputation_Situated_Computation
  ⟨207, [4], 2⟩,  -- SpeculativeComputation_Collective_Knowledge
  ⟨208, [1, 3], 2⟩,  -- SpeculativeComputation_Rhizome_Network
  ⟨209, [3, 4], 2⟩,  -- AdvancedLaboratory_Lab_Equipment_Simulation
  ⟨210, [3, 5], 2⟩,  -- PostCrisis_Synthesis
  ⟨211, [2, 4], 2⟩,  -- Playground_PrincipalPlaces
  ⟨212, [0, 4], 2⟩  -- Primitives_Prefab_Library
]

/-- The journey as a walk in which nothing is introduced: every word a stop finds is then an anomaly, and
    the anomalies in the order met are the order of finding. -/
def findingWalk : List Hall := journey.map (fun s => ⟨s.floor, [], s.finds⟩)

set_option maxRecDepth 100000 in
/-- The order in which the opera finds its six words: space, form, edge, body, topology, organization. -/
theorem the_order_the_opera_finds_its_words :
    distinctFrom [] (anomalies findingWalk) = [2, 0, 5, 3, 1, 4] := by decide +kernel

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: Where each is first found: space on
--    F000 Point_Zero, form on F001 Point_One, edge on F003 Point_Lines, body on F004 Point_Trace, topology on F005
--    Point_Triangle_Context, organization on F007 Point_Animatedcube.

-- A COUNT, kept dated in formal/knowledge_tree_counts.json and not stated here: The body ("what has width and
--    weight, and has to fit, stand, cross and return") is first found on floor 4, Point_Trace.

set_option maxRecDepth 100000 in
/-- No stop is without the hand: every one touches at least two entries of the outline, and is about one
    or two of the six words. -/
theorem every_stop_is_touched :
    journey.all (fun s => decide (2 ≤ s.touches) && (s.finds.length == 1 || s.finds.length == 2)) = true := by
  decide +kernel

/-! ## What an action leaves behind

The second relation (`KnowledgeTreeLaws.lean`, its last part). A STATE is a file under `user://` that a
tutorial names. A hall TOUCHES it when the tutorial names the path, or when a script it prints calls a
function of a store it preloads. The HOME of a state is the first hall, in tower order, that touches it;
it counts only when a script that hall prints writes a file at all. A later hall that touches it FINDS it.

   0  user://ada_student_trace.scn   left on floor 4, Point_Trace
        found on floor 5, Point_Triangle_Context, which calls Archive.load_drawing() of trace_archive.gd
        found on floor 6, Primitives_Polythedra, which calls Archive.load_drawing() of trace_archive.gd
   1  user://ada_array_pattern.png   left on floor 28, Tutorial_Tiling_Floor
        found on floor 29, Tutorial_Tiling_Walls, which names the path
   2  user://ada_student_pose_v1.json   left on floor 183, ML_Perception
   3  user://ada_student_phrase_ab_v1.json   left on floor 184, ML_Sequence_Memory
        found on floor 186, ML_Synthesis, which names the path
   4  user://ada_student_phrase_v1.json   left on floor 184, ML_Sequence_Memory
        found on floor 185, ML_Generative, which names the path
   5  user://ada_student_generation_takes_v1.json   left on floor 185, ML_Generative
   6  user://ada_student_synthesis_ab_v1.json   left on floor 186, ML_Synthesis
   7  user://ada_student_synthesis_checks_v1.json   left on floor 186, ML_Synthesis
   8  user://ada_foundations_trials_v1.json   left on floor 190, Godel_Incompleteness
        found on floor 194, Crisis_Synthesis, which calls TrialArchive.new() of trial_archive.gd
   9  user://ada_postcrisis_observation_v1.json   left on floor 209, AdvancedLaboratory_Lab_Equipment_Simulation
        found on floor 210, PostCrisis_Synthesis, which calls Observation.new() of observation.gd
  10  user://ada_postcrisis_pose_v1.json   left on floor 209, AdvancedLaboratory_Lab_Equipment_Simulation
        found on floor 210, PostCrisis_Synthesis, which calls PoseFile.new() of pose_file.gd
        found on floor 211, Playground_PrincipalPlaces, which calls Pose.new() of pose_file.gd
  11  user://ada_absent_postcrisis_test_folder/pose.json   left on floor 210, PostCrisis_Synthesis
  12  user://ada_postcrisis_assert_only.json   left on floor 210, PostCrisis_Synthesis
  13  user://ada_postcrisis_note_assert_only.json   left on floor 210, PostCrisis_Synthesis

Named, and first by a hall whose printed scripts write no file, so not counted: user://entropy-study.json.

NOT READ. Whether the hall offers another way: ML_Generative says "IMPORT reads that file ... Or CAPTURE at
least three separate takes here", and Primitives_Polythedra stops at "Bring a drawing from Trace." Both are
a `finds` below. And what the file must hold: Codex-OneSkin (forum 261208-gdaep) found that the drawing
must also have the three corners the student chose, and that they must not lie on one line.
-/

/-- Every hall that leaves a state or finds one, in tower order. `intro`: the states acting here leaves.
    `uses`: the states it finds, left by the action of an earlier hall. -/
def leavings : List Hall := [
  ⟨4, [0], []⟩,  -- Point_Trace
  ⟨5, [], [0]⟩,  -- Point_Triangle_Context
  ⟨6, [], [0]⟩,  -- Primitives_Polythedra
  ⟨28, [1], []⟩,  -- Tutorial_Tiling_Floor
  ⟨29, [], [1]⟩,  -- Tutorial_Tiling_Walls
  ⟨183, [2], []⟩,  -- ML_Perception
  ⟨184, [4, 3], []⟩,  -- ML_Sequence_Memory
  ⟨185, [5], [4]⟩,  -- ML_Generative
  ⟨186, [7, 6], [3]⟩,  -- ML_Synthesis
  ⟨190, [8], []⟩,  -- Godel_Incompleteness
  ⟨194, [], [8]⟩,  -- Crisis_Synthesis
  ⟨209, [10, 9], []⟩,  -- AdvancedLaboratory_Lab_Equipment_Simulation
  ⟨210, [13, 12, 11], [10, 9]⟩,  -- PostCrisis_Synthesis
  ⟨211, [], [10]⟩  -- Playground_PrincipalPlaces
]

/-- The halls among these floors that leave or find something, in the order the floors are given. -/
def leavingsAlong (floors : List Nat) : List Hall := floors.filterMap (fun f => leavings.find? (fun h => h.floor == f))

/-- This one is arranged by the reading, not found: a state's home is the first hall that touches it, so
    in tower order nothing is found before it is left. It is the ground the next statements stand on: a
    visitor who walks every floor and does everything lacks nothing. -/
theorem doing_everything_in_tower_order_lacks_nothing : Closed [] (leftBehind (actedEverywhere leavings)) := by
  decide +kernel

/-- Pass one hall without doing the thing, and do everything else. For each hall whose action somebody
    later finds (floors 4, 28, 184, 190, 209): the floor where the walk then stops, and the state it lacks. -/
theorem pass_one_hall_and_a_later_one_stops :
    [4, 28, 184, 190, 209].map (fun f => firstGap [] (leftBehind (leavings.map (fun h => ⟨h, h.floor != f⟩)))) =
      [some (5, 0), some (29, 1), some (185, 4), some (194, 8), some (210, 10)] := by decide +kernel

/-- A visitor who does nothing anywhere must be handed every state any hall finds. By
    `a_visit_closes_exactly_on_what_it_inherits` this is the least such a visitor needs of what others did,
    and with it the visit closes. -/
theorem what_a_visitor_who_only_passes_must_inherit :
    distinctFrom [] (anomalies (leftBehind (passedEverywhere leavings))) = [0, 1, 4, 3, 8, 10, 9]
      ∧ Closed [0, 1, 4, 3, 8, 10, 9] (leftBehind (passedEverywhere leavings)) := by decide +kernel

/-- The university tracks, walked on this second relation with everything done: where each first finds a
    state nothing on the track left. A repaired track is the one the file relation asked for above. -/
theorem the_tracks_on_what_an_action_leaves :
    [trackA, trackB, trackBRepaired, trackC, trackCRepaired].map (fun t => firstGap [] (leavingsAlong (t.map (·.floor)))) =
      [none, some (6, 0), none, none, none] := by decide +kernel

/-- By hand: the halls whose own track closes on the files and still lacks a state somewhere along it.
    First those that need no other hall, then those that lean on others. A student who wrote every carried file walked the halls they came from. -/
theorem the_tracks_by_hand_that_lack_what_an_action_left :
    (aloneByHand.filter (fun f => (firstGap [] (leavingsAlong [f])).isSome),
     (tracksByHand.filter (fun t => (firstGap [] (leavingsAlong t.2)).isSome)).map (·.1)) =
      ([29], []) := by decide +kernel

/-- With the study folders: the halls whose own track closes on the files and still lacks a state somewhere along it.
    First those that need no other hall, then those that lean on others. A folder can hand over a script. It cannot hand over what the student did. -/
theorem the_tracks_with_folders_that_lack_what_an_action_left :
    (aloneWithFolders.filter (fun f => (firstGap [] (leavingsAlong [f])).isSome),
     (tracksWithFolders.filter (fun t => (firstGap [] (leavingsAlong t.2)).isSome)).map (·.1)) =
      ([29, 185, 186, 210], [211, 212, 213]) := by decide +kernel

/-! ## What each statement rests on -/

#print axioms tower_closes_over_its_givens
#print axioms tower_does_not_close_over_nothing
#print axioms every_name_has_one_home
#print axioms in_the_tower_everything_is_introduced_before_it_is_used
#print axioms in_the_tower_a_track_that_keeps_its_sources_closes
#print axioms in_the_tower_no_closing_track_skips_a_home
#print axioms the_anomalies_of_the_tower_are_its_givens
#print axioms the_tower_runs_exactly_on_its_givens
#print axioms the_tower_runs_on_nothing_less
#print axioms the_tower_closes_with_the_study_folders
#print axioms trackA_first_gap_by_hand
#print axioms trackA_lacks_by_hand
#print axioms trackA_closes_with_folders
#print axioms trackB_first_gap_by_hand
#print axioms trackB_lacks_by_hand
#print axioms trackB_first_gap_with_folders
#print axioms trackB_lacks_with_folders
#print axioms trackB_repaired_closes_with_folders
#print axioms trackC_first_gap_by_hand
#print axioms trackC_lacks_by_hand
#print axioms trackC_first_gap_with_folders
#print axioms trackC_lacks_with_folders
#print axioms trackC_repaired_closes_with_folders
#print axioms alone_by_hand_stand_alone
#print axioms every_track_closes_by_hand
#print axioms no_hall_can_be_left_out_by_hand
#print axioms every_hall_is_counted_by_hand
#print axioms each_track_closes_by_hand
#print axioms any_tracks_in_any_order_close_by_hand
#print axioms the_alone_halls_close_walked_upward_by_hand
#print axioms alone_with_folders_stand_alone
#print axioms every_track_closes_with_folders
#print axioms no_hall_can_be_left_out_with_folders
#print axioms every_hall_is_counted_with_folders
#print axioms each_track_closes_with_folders
#print axioms any_tracks_in_any_order_close_with_folders
#print axioms the_alone_halls_close_walked_upward_with_folders
#print axioms the_tower_walked_upward_breaks
#print axioms every_station_stands_where_its_file_is_printed
#print axioms the_station_walk_first_gap_by_hand
#print axioms the_station_walk_lacks_by_hand
#print axioms the_station_walk_first_gap_with_folders
#print axioms the_station_walk_lacks_with_folders
#print axioms the_completed_station_walk_closes_by_hand
#print axioms the_levels_rise_to_floor_211
#print axioms the_appended_halls_fall_back
#print axioms the_gate_rises
#print axioms a_sound_exception_is_spent_before_the_introduction
#print axioms every_exception_ends_before_its_concept_begins
#print axioms the_exceptions_do_not_cover_the_tower
#print axioms exceptions_spent_on_nothing
#print axioms the_level_walk_first_breaks
#print axioms the_works_tree_first_breaks
#print axioms the_works_tree_closes_over_its_givens
#print axioms the_anomalies_of_the_works_tree_are_its_givens
#print axioms the_timeline_first_takes_unearned
#print axioms all_the_timeline_takes_unearned
#print axioms the_rest_of_the_timeline_is_earned
#print axioms the_axes_rise_one_level_at_a_time
#print axioms every_card_is_made_of_cards_before_it
#print axioms the_card_tree_has_one_root
#print axioms every_card_descends_from_the_point
#print axioms every_card_names_only_what_stands_above_it
#print axioms only_genesis_makes_from_nothing
#print axioms the_cube_as_it_is_said
#print axioms what_is_said_runs_on_nothing
#print axioms all_the_running_world_takes
#print axioms the_running_world_takes_exactly_these
#print axioms the_running_world_runs_exactly_on_them
#print axioms the_cube_as_it_runs
#print axioms the_black_point_as_it_runs
#print axioms a_kind_is_seeded_always_or_never
#print axioms nothing_is_said_to_be_made_from_what_it_drives
#print axioms nothing_a_hand_can_take_is_moved_by_an_engine
#print axioms no_engine_has_two_sources
#print axioms the_order_the_sources_arrive_in
#print axioms what_a_body_moves
#print axioms where_the_traced_term_hangs
#print axioms the_body_first_shown_before_it_is_said
#print axioms all_the_body_shown_before_it_is_said
#print axioms the_rest_of_the_body_is_shown_as_said
#print axioms the_two_traces_are_one_number_apart
#print axioms the_two_traces_are_said_alike
#print axioms WhatIf.traced_a_body_moves_first
#print axioms WhatIf.traced_a_hand_moves_a_card
#print axioms WhatIf.traced_only_the_hand_is_given
#print axioms WhatIf.traced_the_fall_is_first_shown_where_it_is_said
#print axioms chance_is_drawn_only_after_it_is_said
#print axioms the_order_the_opera_finds_its_words
#print axioms every_stop_is_touched
#print axioms doing_everything_in_tower_order_lacks_nothing
#print axioms pass_one_hall_and_a_later_one_stops
#print axioms what_a_visitor_who_only_passes_must_inherit
#print axioms the_tracks_on_what_an_action_leaves
#print axioms the_tracks_by_hand_that_lack_what_an_action_left
#print axioms the_tracks_with_folders_that_lack_what_an_action_left

end AdaTree
