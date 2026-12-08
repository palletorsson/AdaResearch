/-!
# Ada Research as a dependent knowledge tree

Written by `formal/build_knowledge_tree.py` from the hall tutorials as printed; do not edit by hand.
Check it: `lean formal/AdaKnowledgeTree.lean` (Lean 4 core only, no Mathlib).

The principle (Palle, 2026-12-08): a thing is introduced and placed before it is used. A world that runs
at all already uses things nothing in it introduced. Those are the GIVENS below. Lean is asked three things:
does the tower close over its givens, does it close over nothing, and does each university track close
when a student takes only that track.

A hall INTRODUCES the files its tutorial prints and the `class_name` they declare, and it is handed the
files of a shared-code page its text links (12 uses are met that way). A hall USES the files
its printed scripts preload, load or extend by path, and the classes they `extends`. Names only: a file
printed again under the same name is the same thing here, and a class used as a type is not read.
214 halls, 329 names, 14 of them given.
-/

namespace AdaTree

/-- One hall: its floor, the names it introduces, the names its printed code uses from outside itself. -/
structure Hall where
  floor  : Nat
  intro  : List Nat
  uses   : List Nat

/-- Walk the halls in order, holding what has been introduced so far. `none` when every use was met;
    otherwise the first floor and name where something is used that nothing held has introduced. -/
def firstGap (held : List Nat) : List Hall → Option (Nat × Nat)
  | [] => none
  | h :: rest =>
    match h.uses.find? (fun f => !(h.intro ++ held).contains f) with
    | some f => some (h.floor, f)
    | none => firstGap (h.intro ++ held) rest

/-- A walk closes over its givens when no use comes before its introduction. -/
def Closed (base : List Nat) (walk : List Hall) : Prop := firstGap base walk = none

instance (base : List Nat) (walk : List Hall) : Decidable (Closed base walk) := by
  unfold Closed; infer_instance

/-! ## The law, before any data -/

/-- If the first hall uses a name it does not itself introduce, no walk that starts there closes over
    nothing. For a world to start, something is already given. -/
theorem a_first_use_forces_a_given (h : Hall) (rest : List Hall) (f : Nat)
    (used : f ∈ h.uses) (notOwn : f ∉ h.intro) : ¬ Closed [] (h :: rest) := by
  unfold Closed firstGap
  cases found : h.uses.find? (fun g => !(h.intro ++ ([] : List Nat)).contains g) with
  | some g => simp
  | none =>
    have none_missing := List.find?_eq_none.mp found f used
    simp [notOwn] at none_missing

/-! ## The names

ENGINE: classes the first line of a script extends; no hall can print them
    46  Node3D   (first used on floor 0, Point_Zero)
    43  MeshInstance3D   (first used on floor 3, Point_Lines)
    47  RefCounted   (first used on floor 4, Point_Trace)
    44  Node   (first used on floor 37, Color_Paint)
    50  StaticBody3D   (first used on floor 38, Color_Walls)
    45  Node2D   (first used on floor 59, FormFinding_Descent)
    49  SoftBody3D   (first used on floor 139, SoftBodies_Soft_Body_Deformation)
    48  SceneTree   (first used on floor 203, CriticalAlgorithms_Algorithmic_Bias_Visualization)
    41  CharacterBody3D   (first used on floor 213, Primitives_Prefab_Test)

REPOSITORY: reached in the project, printed in no tutorial
    51  XRToolsPickable   (first used on floor 3, Point_Lines)
   247  res://commons/interactables/push_button.tscn   (first used on floor 108, Shader_10_ReactionDiffusion)
   245  res://algorithms/emergentsystems/ecosystemsimulation/ecosystem.gd   (first used on floor 170, SwarmIntelligence_Swarm_Intelligence_Algorithms)
   246  res://commons/audio/rack_templates/RackTemplates.gd   (first used on floor 179, ML_Evolution)

OUTSIDE: named by a path the text does not print (handed out with a lesson folder)
    42  JetBrainsMono-Medium.ttf   (first used on floor 10, Primitives_Profiles)

-/

/-- The givens: every name some hall uses and no hall introduces. -/
def givens : List Nat := [46, 51, 43, 47, 42, 44, 50, 45, 247, 49, 245, 246, 48, 41]

def f000 : Hall := ⟨0, [104], [46]⟩  -- Point_Zero
def f001 : Hall := ⟨1, [214], [46]⟩  -- Point_One
def f002 : Hall := ⟨2, [214], [46]⟩  -- Point_Coordinates
def f003 : Hall := ⟨3, [215, 172, 174], [51, 46, 43]⟩  -- Point_Lines
def f004 : Hall := ⟨4, [301, 302], [215, 174, 46, 47]⟩  -- Point_Trace
def f005 : Hall := ⟨5, [170, 130], [215, 302, 46, 174]⟩  -- Point_Triangle_Context
def f006 : Hall := ⟨6, [170], [302, 130, 46]⟩  -- Primitives_Polythedra
def f007 : Hall := ⟨7, [170, 107], [46, 130]⟩  -- Point_Animatedcube
def f008 : Hall := ⟨8, [170], [130, 46]⟩  -- Primitives_Ignorance
def f009 : Hall := ⟨9, [170, 88, 96], [46, 47]⟩  -- Primitives_Columns
def f010 : Hall := ⟨10, [170, 228], [42, 46, 47]⟩  -- Primitives_Profiles
def f011 : Hall := ⟨11, [170], [88, 174, 46]⟩  -- Primitives_Portals
def f012 : Hall := ⟨12, [170], [107, 215, 46]⟩  -- Primitives_Melencolia
def f013 : Hall := ⟨13, [73, 170], [43, 46]⟩  -- Trans_Pre
def f014 : Hall := ⟨14, [170], [73, 46]⟩  -- Trans_Introduction
def f015 : Hall := ⟨15, [170], [73, 46]⟩  -- Trans_Translation
def f016 : Hall := ⟨16, [170], [73, 46]⟩  -- Trans_Rotation
def f017 : Hall := ⟨17, [313], [73, 46]⟩  -- Trans_Carousel
def f018 : Hall := ⟨18, [309], [73, 46]⟩  -- Trans_BooleanTunnel
def f019 : Hall := ⟨19, [253], [73, 46]⟩  -- Trans_RotationArray
def f020 : Hall := ⟨20, [294], [73, 46]⟩  -- Trans_SymmetrySpin
def f021 : Hall := ⟨21, [170], [73, 46]⟩  -- Trans_Scale
def f022 : Hall := ⟨22, [170], [73, 46]⟩  -- Trans_Body
def f023 : Hall := ⟨23, [170], [73, 46]⟩  -- Trans_Pit
def f024 : Hall := ⟨24, [170], [73, 46]⟩  -- Trans_Playground
def f025 : Hall := ⟨25, [241], [46]⟩  -- Logic_Event
def f026 : Hall := ⟨26, [170], [46]⟩  -- Array
def f027 : Hall := ⟨27, [170], [46]⟩  -- Tutorial_3D
def f028 : Hall := ⟨28, [206, 170], [47, 46]⟩  -- Tutorial_Tiling_Floor
def f029 : Hall := ⟨29, [170], [46]⟩  -- Tutorial_Tiling_Walls
def f030 : Hall := ⟨30, [170, 91], [46, 47]⟩  -- Tutorial_Disco
def f031 : Hall := ⟨31, [170], [46]⟩  -- Color_Context_Placed
def f032 : Hall := ⟨32, [170], [46]⟩  -- Color_Flashlight
def f033 : Hall := ⟨33, [170, 215, 174], [46, 51, 43]⟩  -- Color_Nails
def f034 : Hall := ⟨34, [170, 53], [46, 43]⟩  -- Color_Rainbow
def f035 : Hall := ⟨35, [170, 215], [46, 51]⟩  -- Color_Pillar
def f036 : Hall := ⟨36, [170, 203, 150, 103], [46, 47]⟩  -- Color_Grid_Pallet
def f037 : Hall := ⟨37, [170, 80, 103, 215], [46, 43, 44, 51]⟩  -- Color_Paint
def f038 : Hall := ⟨38, [170, 204, 203, 103], [46, 50, 47]⟩  -- Color_Walls
def f039 : Hall := ⟨39, [232], [46]⟩  -- Color_Optics_Glitch
def f040 : Hall := ⟨40, [176], [46]⟩  -- PatternFullSpace
def f041 : Hall := ⟨41, [200], [46]⟩  -- Pattern_Playground
def f042 : Hall := ⟨42, [8, 203, 150, 215], [46, 47, 51]⟩  -- Tutorial_Pattern
def f043 : Hall := ⟨43, [12, 203, 150, 215], [46, 47, 51]⟩  -- Array_Patterns
def f044 : Hall := ⟨44, [16, 12, 203, 150, 215], [46, 47, 51]⟩  -- Symmetry_Seventeen
def f045 : Hall := ⟨45, [154], [46]⟩  -- Pattern_Machines
def f046 : Hall := ⟨46, [19, 203, 150, 215], [46, 47, 51]⟩  -- Pattern_Temple
def f047 : Hall := ⟨47, [288, 137], [47, 46]⟩  -- Cloth_Factory
def f048 : Hall := ⟨48, [2, 315, 286], [46]⟩  -- Vectors_Act1_WhatAVectorIs
def f049 : Hall := ⟨49, [4, 286], []⟩  -- VFM_05_Launch
def f050 : Hall := ⟨50, [7, 286], []⟩  -- VFM_03_Motion
def f051 : Hall := ⟨51, [11, 320, 286], [46]⟩  -- Vectors_Act3_FieldsAndMotion
def f052 : Hall := ⟨52, [15, 120, 286], [46]⟩  -- Vectors_Act4a_KineticForces
def f053 : Hall := ⟨53, [20, 281, 286], [46]⟩  -- Vectors_Act4b_Oscillation
def f054 : Hall := ⟨54, [23, 207, 286], [46]⟩  -- Change_Choreography
def f055 : Hall := ⟨55, [25, 188, 286], [46]⟩  -- VFM_07_Gravity
def f056 : Hall := ⟨56, [30, 290, 286], [46]⟩  -- VFM_09_Legs
def f057 : Hall := ⟨57, [31, 159, 286], [46]⟩  -- VFM_08_Arena
def f058 : Hall := ⟨58, [298, 35, 145, 286], []⟩  -- Vectors_Act5_ForceAsPlace
def f059 : Hall := ⟨59, [114, 113], [45, 46]⟩  -- FormFinding_Descent
def f060 : Hall := ⟨60, [155, 240], [45]⟩  -- FormFinding_Catenary
def f061 : Hall := ⟨61, [282], [45]⟩  -- FormFinding_Relaxation
def f062 : Hall := ⟨62, [163], [45]⟩  -- FormFinding_Equilibrium
def f063 : Hall := ⟨63, [314], [45]⟩  -- FormFinding_Annealing
def f064 : Hall := ⟨64, [74], [45]⟩  -- FormFinding_Forge
def f065 : Hall := ⟨65, [0], [46]⟩  -- WaveFunctions_Intro
def f066 : Hall := ⟨66, [5], [46]⟩  -- WaveFunctions_Pendulum
def f067 : Hall := ⟨67, [9, 215], [46, 51]⟩  -- WaveFunctions_Sine_Space
def f068 : Hall := ⟨68, [10, 215, 174], [46, 51, 43]⟩  -- WaveFunctions_Unit_Circle
def f069 : Hall := ⟨69, [17, 215, 174], [46, 51, 43]⟩  -- WaveFunctions_3D_Wave_Propagation
def f070 : Hall := ⟨70, [18, 215, 174], [46, 51, 43]⟩  -- WaveFunctions_Effect_Sound
def f071 : Hall := ⟨71, [24, 215, 174], [46, 51, 43]⟩  -- Wavefunctions_Bernini
def f072 : Hall := ⟨72, [26, 193, 215, 174], [46, 47, 51, 43]⟩  -- WaveFunctions_John_Cage
def f073 : Hall := ⟨73, [29, 251, 215, 174], [46, 47, 51, 43]⟩  -- WaveFunctions_AirMusic
def f074 : Hall := ⟨74, [33, 174], [46, 43]⟩  -- Wavefunctions_Sky_Stairs
def f075 : Hall := ⟨75, [36, 215, 174], [46, 51, 43]⟩  -- WaveFunctions_TrigWalkingPath
def f076 : Hall := ⟨76, [38, 215, 174], [46, 51, 43]⟩  -- WaveFunctions_Synthesis_Lab
def f077 : Hall := ⟨77, [117], [46]⟩  -- Random_Definition
def f078 : Hall := ⟨78, [84], [46]⟩  -- Random_Entropies
def f079 : Hall := ⟨79, [98], [47]⟩  -- Random_Entropy
def f080 : Hall := ⟨80, [6, 215], [46, 51]⟩  -- Random_Remove
def f081 : Hall := ⟨81, [13, 215], [46, 51]⟩  -- Randomness_10_PRINT_Algorithm
def f082 : Hall := ⟨82, [14, 215], [46, 51]⟩  -- Random_Cubes
def f083 : Hall := ⟨83, [21, 215], [46, 51]⟩  -- Random_Rotate_Random_XYZ
def f084 : Hall := ⟨84, [22, 215, 174], [46, 51, 43]⟩  -- Random_Walk
def f085 : Hall := ⟨85, [27, 215], [46, 51]⟩  -- Random_Gaussian
def f086 : Hall := ⟨86, [28, 215], [46, 51]⟩  -- Random_Mushrooms
def f087 : Hall := ⟨87, [32, 215], [46, 51]⟩  -- Random_Space_Geometry
def f088 : Hall := ⟨88, [34, 215], [46, 51]⟩  -- Randomness_Examples_of_Randomness
def f089 : Hall := ⟨89, [37, 215], [46, 51]⟩  -- Random_Pheromone
def f090 : Hall := ⟨90, [39, 215], [46, 51]⟩  -- Random_Space
def f091 : Hall := ⟨91, [321, 40, 215], [47, 46, 51]⟩  -- Random_Game
def f092 : Hall := ⟨92, [1, 215], [46, 51]⟩  -- Random_Noise_Types
def f093 : Hall := ⟨93, [3, 271, 215], [46, 43, 51]⟩  -- Noise_Columns
def f094 : Hall := ⟨94, [199, 234], [46]⟩  -- Noise_One
def f095 : Hall := ⟨95, [175, 297], [46]⟩  -- Noise_Voxel
def f096 : Hall := ⟨96, [277, 196], [46]⟩  -- Noise_6_Wall
def f097 : Hall := ⟨97, [72, 322], [46]⟩  -- Noise_Inside_Noise
def f098 : Hall := ⟨98, [189, 319], [46]⟩  -- Noise_Cellular
def f099 : Hall := ⟨99, [310, 118], [46]⟩  -- Noise_Box
def f100 : Hall := ⟨100, [257, 255], [46]⟩  -- Noise_Space_10
def f101 : Hall := ⟨101, [311, 312], [46]⟩  -- Noise_Perlin_Simplex
def f102 : Hall := ⟨102, [138], [46]⟩  -- Lab_Path
def f103 : Hall := ⟨103, [87, 272, 215], [46, 51]⟩  -- Shader_01_Shaping
def f104 : Hall := ⟨104, [87, 272, 215], [46, 51]⟩  -- Shader_05_Patterns
def f105 : Hall := ⟨105, [243, 242, 272, 215], [47, 46, 51]⟩  -- Shader_11_QueerRubber
def f106 : Hall := ⟨106, [323, 272, 215], [46, 51]⟩  -- Shader_09_FBM
def f107 : Hall := ⟨107, [236, 272, 215], [46, 51]⟩  -- Shader_12_PinkExtravaganza
def f108 : Hall := ⟨108, [135, 133, 236, 272, 215], [44, 247, 46, 51]⟩  -- Shader_10_ReactionDiffusion
def f109 : Hall := ⟨109, [259, 215], [46, 51]⟩  -- CA_Introduction
def f110 : Hall := ⟨110, [318, 215], [46, 51]⟩  -- CA_ElementaryRules
def f111 : Hall := ⟨111, [158, 215], [46, 51]⟩  -- CA_GameOfLife
def f112 : Hall := ⟨112, [171, 215], [46, 51]⟩  -- CA_BeyondBinary
def f113 : Hall := ⟨113, [225, 215], [46, 51]⟩  -- CA_ExpandingSpace
def f114 : Hall := ⟨114, [133, 128, 215], [47, 46, 51]⟩  -- CA_SoftRules
def f115 : Hall := ⟨115, [227, 97, 215], [47, 46, 51]⟩  -- CA_AgentsCircuits
def f116 : Hall := ⟨116, [202, 116, 215], [47, 46, 51]⟩  -- CA_EdgeOfChaos
def f117 : Hall := ⟨117, [144, 174], [46, 43]⟩  -- Fractal_Recursion
def f118 : Hall := ⟨118, [305, 215, 174], [46, 51, 43]⟩  -- Fractal_RecursiveTrees
def f119 : Hall := ⟨119, [79, 215], [46, 51]⟩  -- Fractal_CantorSet
def f120 : Hall := ⟨120, [164, 215, 174], [46, 51, 43]⟩  -- Fractal_KochSierpinski
def f121 : Hall := ⟨121, [182, 215], [46, 51]⟩  -- Fractal_MengerSponge
def f122 : Hall := ⟨122, [289, 215], [46, 51]⟩  -- Fractal_GoldenSpiral
def f123 : Hall := ⟨123, [235, 215], [46, 51]⟩  -- Fractal_Synthesis
def f124 : Hall := ⟨124, [149, 269, 215, 174], [47, 46, 51, 43]⟩  -- LSystems_Grammar_Lab
def f125 : Hall := ⟨125, [149, 151, 215, 174], [47, 46, 51, 43]⟩  -- LSystems_Growth
def f126 : Hall := ⟨126, [149, 233, 215, 174], [47, 46, 51, 43]⟩  -- LSystems_Grammars_And_Curves
def f127 : Hall := ⟨127, [149, 142, 54, 215], [47, 46, 51]⟩  -- LSystems_Architecture
def f128 : Hall := ⟨128, [279, 99, 149, 215, 174], [47, 46, 51, 43]⟩  -- LSystems_Competition
def f129 : Hall := ⟨129, [115, 177, 215, 174], [47, 46, 51, 43]⟩  -- LSystems_Living
def f130 : Hall := ⟨130, [131, 132, 215], [47, 46, 51]⟩  -- LSystems_Shape_Grammars
def f131 : Hall := ⟨131, [273, 55, 215], [47, 46, 51]⟩  -- Assemblage_Same_Desire
def f132 : Hall := ⟨132, [127, 268, 215], [47, 46, 51]⟩  -- PG_Genetic_Evolution
def f133 : Hall := ⟨133, [151, 95, 215], [47, 46, 51]⟩  -- PG_Space_Colonization
def f134 : Hall := ⟨134, [151, 75, 215], [47, 46, 51]⟩  -- PG_Branching_Growth
def f135 : Hall := ⟨135, [229, 167, 215], [47, 46, 51]⟩  -- PG_Percolation_Network
def f136 : Hall := ⟨136, [81, 82, 215], [47, 46, 51]⟩  -- PG_Caves_Mazes
def f137 : Hall := ⟨137, [261, 131, 265, 215], [47, 46, 51]⟩  -- PG_Sculpted_Forms
def f138 : Hall := ⟨138, [239, 205, 215], [47, 46, 51]⟩  -- PG_Mirrored_Patterns
def f139 : Hall := ⟨139, [328, 286, 215], [49, 46, 51]⟩  -- SoftBodies_Soft_Body_Deformation
def f140 : Hall := ⟨140, [154, 286, 215], [49, 46, 51]⟩  -- SoftBodies_Cloth_Physics
def f141 : Hall := ⟨141, [286, 154, 215], [46, 49, 51]⟩  -- SoftBodies_Carusell
def f142 : Hall := ⟨142, [226, 286, 215], [49, 46, 51]⟩  -- SoftBodies_Obsticals
def f143 : Hall := ⟨143, [286, 226, 215], [46, 49, 51]⟩  -- SoftBodies_Obsticals_Part2
def f144 : Hall := ⟨144, [286, 316, 215, 280], [46, 47, 51]⟩  -- SoftBodies_Playground_of_Joy
def f145 : Hall := ⟨145, [286, 316, 215, 280], [46, 47, 51]⟩  -- SoftBodies_Affect_Theory_Visualization
def f146 : Hall := ⟨146, [133, 231, 215], [47, 46, 51]⟩  -- ProceduralGeneration_Reaction_Diffusion_Systems
def f147 : Hall := ⟨147, [235, 215], [46, 51]⟩  -- Topology_Entropy_Morphogenesis
def f148 : Hall := ⟨148, [197, 263], [44, 46]⟩  -- ISO_Introduction
def f149 : Hall := ⟨149, [179, 178], [44, 46]⟩  -- ISO_LookupTable
def f150 : Hall := ⟨150, [109, 108], [44, 46]⟩  -- ISO_ShapesGallery
def f151 : Hall := ⟨151, [152, 153], [44, 46]⟩  -- ISO_TorusGyroid
def f152 : Hall := ⟨152, [78, 264], [44, 46]⟩  -- ISO_Sculpting
def f153 : Hall := ⟨153, [110, 201], [44, 46]⟩  -- ISO_FlatTerrain
def f154 : Hall := ⟨154, [198, 166], [44, 46]⟩  -- ISO_PortalLandscape
def f155 : Hall := ⟨155, [213, 212], [44, 46]⟩  -- ISO_Caves
def f156 : Hall := ⟨156, [83, 136], [44, 46]⟩  -- ISO_CaveGeneration
def f157 : Hall := ⟨157, [192, 76], [44, 46]⟩  -- ISO_AnimatedNoise
def f158 : Hall := ⟨158, [183, 184], [44, 46]⟩  -- ISO_Metaballs
def f159 : Hall := ⟨159, [134, 266], [44, 46]⟩  -- ISO_ImplicitModeling
def f160 : Hall := ⟨160, [249, 248], [44, 46]⟩  -- ISO_RhizomeBody
def f161 : Hall := ⟨161, [71, 296], [44, 46]⟩  -- Boolean_Verbs
def f162 : Hall := ⟨162, [161, 106], [46]⟩  -- Boolean_Gallery
def f163 : Hall := ⟨163, [101, 274], [44, 46]⟩  -- Boolean_Works
def f164 : Hall := ⟨164, [303, 286, 215], [47, 247, 46, 51]⟩  -- SwarmIntelligence_PhysarumColony
def f165 : Hall := ⟨165, [133, 286, 215], [47, 247, 46, 51]⟩  -- SwarmIntelligence_FlowFields
def f166 : Hall := ⟨166, [139, 286, 215], [47, 247, 46, 51]⟩  -- SwarmIntelligence_Boids_Algorithm
def f167 : Hall := ⟨167, [143, 215, 286], [47, 51, 247, 46]⟩  -- SwarmIntelligence_Agent_Based_Modeling_ABM
def f168 : Hall := ⟨168, [95, 215, 286], [47, 51, 247, 46]⟩  -- SwarmIntelligence_Ant_Colony_Optimization
def f169 : Hall := ⟨169, [293, 215, 286], [47, 51, 247, 46]⟩  -- SwarmIntelligence_Particle_Swarm_Optimization
def f170 : Hall := ⟨170, [52, 195, 215, 286], [47, 245, 51, 247, 46]⟩  -- SwarmIntelligence_Swarm_Intelligence_Algorithms
def f171 : Hall := ⟨171, [304, 286, 215], [47, 46, 51]⟩  -- GT_Foundations
def f172 : Hall := ⟨172, [168, 286, 304, 215], [47, 46, 51]⟩  -- GT_Layout
def f173 : Hall := ⟨173, [254, 324, 286, 304, 215], [247, 46, 47, 51]⟩  -- GT_Pathfinding
def f174 : Hall := ⟨174, [169, 286, 215, 304, 254], [46, 51, 47]⟩  -- GT_Network_Analysis
def f175 : Hall := ⟨175, [230, 286, 169, 191, 254, 304, 215], [46, 47, 51]⟩  -- GT_Connectivity
def f176 : Hall := ⟨176, [306, 286, 304, 215], [47, 46, 51]⟩  -- GT_Spanning_Trees
def f177 : Hall := ⟨177, [141, 286, 215, 304, 254], [47, 46, 51]⟩  -- GT_Flow
def f178 : Hall := ⟨178, [180, 286, 215, 254, 304], [47, 46, 51]⟩  -- GT_Matching
def f179 : Hall := ⟨179, [216, 123], [47, 215, 246, 46]⟩  -- ML_Evolution
def f180 : Hall := ⟨180, [173, 148], [47, 215, 246, 46]⟩  -- ML_Gradient_Landscape
def f181 : Hall := ⟨181, [92, 93], [47, 215, 246, 46]⟩  -- ML_Classification
def f182 : Hall := ⟨182, [300, 191], [47, 215, 246, 46]⟩  -- ML_Neural_Networks
def f183 : Hall := ⟨183, [215, 218, 219], [51, 47, 246, 46]⟩  -- ML_Perception
def f184 : Hall := ⟨184, [187, 211, 270], [47, 219]⟩  -- ML_Sequence_Memory
def f185 : Hall := ⟨185, [210, 146], [187, 47, 270]⟩  -- ML_Generative
def f186 : Hall := ⟨186, [209, 295], [47, 270]⟩  -- ML_Synthesis
def f187 : Hall := ⟨187, [308, 126, 215, 174], [47, 247, 46, 51, 43]⟩  -- Euclid_Parallel
def f188 : Hall := ⟨188, [292, 291, 308, 215, 174], [247, 46, 47, 51, 43]⟩  -- NonEuclidean_Spaces
def f189 : Hall := ⟨189, [181, 68, 260], [47, 215, 174, 247, 46]⟩  -- Russell_Paradox
def f190 : Hall := ⟨190, [112, 307, 147], [47, 68]⟩  -- Godel_Incompleteness
def f191 : Hall := ⟨191, [156, 124], [47, 68]⟩  -- Escher_Impossible
def f192 : Hall := ⟨192, [325, 77], [47, 68]⟩  -- Brouwer_Intuitionism
def f193 : Hall := ⟨193, [244, 140], [47, 68]⟩  -- Florensky_Paraconsistent
def f194 : Hall := ⟨194, [89, 295], [181, 112, 156, 325, 244, 307, 47, 68]⟩  -- Crisis_Synthesis
def f195 : Hall := ⟨195, [66, 162, 67], [47, 68]⟩  -- QFEP_Introduction
def f196 : Hall := ⟨196, [222, 129, 223], [47, 68]⟩  -- QFEP_F_Term
def f197 : Hall := ⟨197, [220, 121, 221], [47, 68]⟩  -- QFEP_E_Term
def f198 : Hall := ⟨198, [237, 165, 238], [66, 47, 68]⟩  -- QFEP_Lambda_Spectrum
def f199 : Hall := ⟨199, [275, 208, 85], [47, 68]⟩  -- QFEP_Phi_Term
def f200 : Hall := ⟨200, [299, 284, 122, 283], [47, 68]⟩  -- QFEP_Edge_Of_Chaos
def f201 : Hall := ⟨201, [258, 160, 262, 256], [47, 68]⟩  -- QFEP_Sandbox
def f202 : Hall := ⟨202, [186, 295, 185], [47, 68]⟩  -- QFEP_Synthesis
def f203 : Hall := ⟨203, [287, 65, 86, 119, 69, 58], [68, 47, 48]⟩  -- CriticalAlgorithms_Algorithmic_Bias_Visualization
def f204 : Hall := ⟨204, [267, 125, 61], [47, 287, 65]⟩  -- CriticalAlgorithms_Applied_Ethics
def f205 : Hall := ⟨205, [90, 100, 60], [244, 47, 287, 65]⟩  -- SpeculativeComputation_Paraconsistent_Engineering
def f206 : Hall := ⟨206, [317, 276, 63], [90, 47, 287, 65]⟩  -- SpeculativeComputation_Situated_Computation
def f207 : Hall := ⟨207, [102, 94, 59], [47, 287, 65]⟩  -- SpeculativeComputation_Collective_Knowledge
def f208 : Hall := ⟨208, [190, 250, 62], [47, 287, 65]⟩  -- SpeculativeComputation_Rhizome_Network
def f209 : Hall := ⟨209, [70, 217, 194, 56, 57], [190, 47, 287, 65]⟩  -- AdvancedLaboratory_Lab_Equipment_Simulation
def f210 : Hall := ⟨210, [295, 64], [287, 70, 217, 194, 65]⟩  -- PostCrisis_Synthesis
def f211 : Hall := ⟨211, [157, 252], [47, 217, 45]⟩  -- Playground_PrincipalPlaces
def f212 : Hall := ⟨212, [224, 285], [47, 157, 46]⟩  -- Primitives_Prefab_Library
def f213 : Hall := ⟨213, [327, 326, 105, 111, 278], [41, 47, 224, 46]⟩  -- Primitives_Prefab_Test

/-- The tower: all 214 halls from the roof down. -/
def tower : List Hall := [f000, f001, f002, f003, f004, f005, f006, f007, f008, f009, f010, f011, f012, f013, f014, f015, f016, f017, f018, f019, f020, f021, f022, f023, f024, f025, f026, f027, f028, f029, f030, f031, f032, f033, f034, f035, f036, f037, f038, f039, f040, f041, f042, f043, f044, f045, f046, f047, f048, f049, f050, f051, f052, f053, f054, f055, f056, f057, f058, f059, f060, f061, f062, f063, f064, f065, f066, f067, f068, f069, f070, f071, f072, f073, f074, f075, f076, f077, f078, f079, f080, f081, f082, f083, f084, f085, f086, f087, f088, f089, f090, f091, f092, f093, f094, f095, f096, f097, f098, f099, f100, f101, f102, f103, f104, f105, f106, f107, f108, f109, f110, f111, f112, f113, f114, f115, f116, f117, f118, f119, f120, f121, f122, f123, f124, f125, f126, f127, f128, f129, f130, f131, f132, f133, f134, f135, f136, f137, f138, f139, f140, f141, f142, f143, f144, f145, f146, f147, f148, f149, f150, f151, f152, f153, f154, f155, f156, f157, f158, f159, f160, f161, f162, f163, f164, f165, f166, f167, f168, f169, f170, f171, f172, f173, f174, f175, f176, f177, f178, f179, f180, f181, f182, f183, f184, f185, f186, f187, f188, f189, f190, f191, f192, f193, f194, f195, f196, f197, f198, f199, f200, f201, f202, f203, f204, f205, f206, f207, f208, f209, f210, f211, f212, f213]

/-! ## The tower -/

set_option maxRecDepth 100000 in
/-- Over its givens the tower closes: on every floor, everything used was introduced above it or is given. -/
theorem tower_closes_over_its_givens : Closed givens tower := by decide

set_option maxRecDepth 100000 in
/-- Over nothing the tower fails on floor 0 (Point_Zero), at `Node3D`. The world was already running. -/
theorem tower_does_not_close_over_nothing : firstGap [] tower = some (0, 46) := by decide

/-! ## The tracks: a student who takes only these halls, in this order -/

def trackA : List Hall := [f000, f002, f026, f048, f050, f052, f053, f067, f084, f085, f096, f101, f110, f111, f120, f124, f166, f182]

set_option maxRecDepth 100000 in
theorem trackA_closes : Closed givens trackA := by decide

def trackB : List Hall := [f003, f006, f026, f027, f043, f059, f060, f061, f063, f120, f124, f127, f136, f140, f149, f151, f163]

set_option maxRecDepth 100000 in
/-- TrackB does not close: floor 6 (Primitives_Polythedra) uses `trace_archive.gd`, introduced on floor 4 (Point_Trace), which the track skips. -/
theorem trackB_first_gap : firstGap givens trackB = some (6, 302) := by decide

/-- With floors 4 (Point_Trace), 5 (Point_Triangle_Context) taken before it, TrackB closes. -/
def trackBRepaired : List Hall := [f003, f004, f005, f006, f026, f027, f043, f059, f060, f061, f063, f120, f124, f127, f136, f140, f149, f151, f163]

set_option maxRecDepth 100000 in
theorem trackB_repaired_closes : Closed givens trackBRepaired := by decide

def trackC : List Hall := [f001, f043, f050, f076, f081, f120, f145, f166, f182, f189, f190, f195, f203, f204]

set_option maxRecDepth 100000 in
theorem trackC_closes : Closed givens trackC := by decide

/-! ## What each statement rests on -/

#print axioms a_first_use_forces_a_given
#print axioms tower_does_not_close_over_nothing
#print axioms tower_closes_over_its_givens
#print axioms trackA_closes
#print axioms trackB_first_gap
#print axioms trackB_repaired_closes
#print axioms trackC_closes

end AdaTree
