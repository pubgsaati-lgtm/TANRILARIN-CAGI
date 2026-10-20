# Character artwork provenance

Created 20 October 2026 using the built-in image_gen tool, not CLI. All PNGs are original generated source files, kept intact. CharacterVisual.gd slices, alpha-cleans, resizes, and foot-aligns the source cells at runtime; old kurucu/koylu assets remain available for save/tool compatibility. Runtime walking grid is 4x4 (down, left, right, up); seated grid is four directions. Left walking profiles mirror the verified right profiles to avoid the generator's inconsistent left-facing frame.

Source prompts:

adult.png: Production 2D village game character sprite atlas; exactly 4 columns x 4 rows; same friendly medieval Anatolian villager, brown short hair, cream shirt, muted teal vest, brown trousers and boots; warm hand-painted pixel art, transparent background. Rows down, left, right, up; columns neutral standing, left foot forward, passing neutral, right foot forward. Entire body, consistent anatomy, clothing and foot alignment, no grid/text/shadows/floor.

woman.png: Exactly 4x4 transparent sprite atlas; same young female Anatolian medieval resident, brown braid, cream blouse, burgundy waistcoat, dark green split skirt and brown shoes. Warm hand-painted pixel art. Rows down, left, right, up; idle and three walk poses; full body, consistent scale and baseline, no labels/grid/floor/shadows.

child.png: Exactly 4x4 transparent game sprite atlas; same small child, brown bowl haircut, round clean-shaven face, ochre tunic, blue trousers and brown shoes. Warm hand-painted pixel art village asset. Rows down, left, right, up; idle and three walk poses. Clear anatomy and gutters, no labels/grid/props/shadows.

seated.png: Production transparent game sprite atlas, 4 columns x 3 rows; twelve seated sprites, knees bent 90 degrees, thighs horizontal, feet on floor, upright torso on invisible chair. Row1 adult teal vest, row2 woman burgundy waistcoat/green skirt, row3 child ochre tunic/blue pants. Four facing directions. No chairs/furniture/grid/labels/shadows. Source columns came out down/right/left/up; runtime explicitly remaps them and uses inspected cell bounds.

Validation: tests/CharacterVisualTest.gd checks all runtime foot anchors, empty gutters, and direction mapping. tests/PreviewCharacters.gd renders a GPU comparison; tests/PreviewSeats.gd renders actual home guests. Work animation uses bounded existing procedural hand/tool motion over the generated torso, with directional flip and rear-facing occlusion. Sitting uses genuine generated bent-knee art. Walk cycles use the generated four frames (not interpolated skeletal motion).


## Identity diversity expansion (20 October 2026)

Built-in image_gen, using adult.png as a style reference; three original 1254x1254 transparent PNGs copied intact from the generated_images output. No palette substitution or externally sourced character art. Generated source session: 01a15ace-dbef-7472-928f-95fc388d4714.

- elder.png: exec-2da7669d-272f-407f-a6e3-2d528c2f8523.png
- farmer.png: exec-be264ea4-453b-4afc-804b-fbad004c17b2.png
- smith.png: exec-c32f4ac7-1ec8-451d-8c6e-de3e824d4a7f.png

Prompts requested the same painterly pixel village style and exact 4-column x 5-row transparent atlas. First four rows: down/front, left profile, right profile, up/back, columns idle, left step, idle, right step. Fifth row: seated front/left/right/back with bent knees, visible feet and no chair. Same identity/outfit/scale, full body, transparent gutters, feet aligned, no floor, shadow, labels or background.

elder.png character prompt: elderly stocky Anatolian village craftsman, bald crown with silver side hair, thick silver mustache, round weathered friendly face, plum long vest, cream sleeves, wide brown leather apron with small hammer at waist, sturdy brown shoes. Distinct broad silhouette readable at 52px.

farmer.png character prompt: tall slim adult Anatolian woman farmer/herbalist, warm brown skin, long dark braid emerging under ochre headscarf, sage green dress, cream work apron with pockets, rust-red crossbody harvest satchel and dark boots. Recognizable slim silhouette and face, readable at 52px.

smith.png character prompt: broad-shouldered strong dark-skinned young male blacksmith, close-cropped black curly hair, clean-shaven square face, russet rolled-sleeve shirt, charcoal leather apron, brass buckle, waist tool pouch and dark brown boots. Distinct athletic wide silhouette; no weapon, readable at 52px.

Visual inspection found nonuniform row spacing; SOURCE_ROWS explicitly records transparent gutters. Elder/smith seated profiles generated right then left and are remapped. Farmer seated directions already match. Runtime retains sources, cleans low-alpha fringe and normalizes to the existing 64px cell/60px foot anchor. Adult standing height remains 52px and seated 42px; children remain 42px/34px. CharacterDiversityTest validates all 120 poses, six separate rendered images and silhouettes, deterministic UID selection, child/elder/job priority, legacy skin fallback, unchanged profile dictionaries; it writes an atlas preview into .test-runs/diversity-atlases.png.


Chair-pose QA correction: the fifth rows of elder/farmer/smith generated folded legs, so they are retained in the original files but NOT consumed by the runtime. A dedicated seated_diverse.png (source exec-48385b36-ce0e-475c-b77a-06a42ec70eec.png, same built-in imagegen session) replaces them. Its exact identity references were all three new atlases. Prompt: new 4-column x 3-row sheet, rows elder/farmer/smith, columns front/left/right/back; seated on an invisible chair with hips elevated, thighs horizontal, knees bent 90 degrees, shins vertical and boots on ground; legs not crossed/tucked/folded, not sitting on floor; upright torso, hands on lap, same heads/clothes/body shapes, no furniture/background/shadows/labels, common scale and alpha gutters. Inspected row boundaries [0,410,818,1254]; directions matched directly. Runtime preview was rechecked after replacing the folded poses.
