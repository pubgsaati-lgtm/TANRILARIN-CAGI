# Character artwork provenance

Created 20 October 2026 using the built-in image_gen tool, not CLI. All PNGs are original generated source files, kept intact. CharacterVisual.gd slices, alpha-cleans, resizes, and foot-aligns the source cells at runtime; old kurucu/koylu assets remain available for save/tool compatibility. Runtime walking grid is 4x4 (down, left, right, up); seated grid is four directions. Left walking profiles mirror the verified right profiles to avoid the generator's inconsistent left-facing frame.

Source prompts:

adult.png: Production 2D village game character sprite atlas; exactly 4 columns x 4 rows; same friendly medieval Anatolian villager, brown short hair, cream shirt, muted teal vest, brown trousers and boots; warm hand-painted pixel art, transparent background. Rows down, left, right, up; columns neutral standing, left foot forward, passing neutral, right foot forward. Entire body, consistent anatomy, clothing and foot alignment, no grid/text/shadows/floor.

woman.png: Exactly 4x4 transparent sprite atlas; same young female Anatolian medieval resident, brown braid, cream blouse, burgundy waistcoat, dark green split skirt and brown shoes. Warm hand-painted pixel art. Rows down, left, right, up; idle and three walk poses; full body, consistent scale and baseline, no labels/grid/floor/shadows.

child.png: Exactly 4x4 transparent game sprite atlas; same small child, brown bowl haircut, round clean-shaven face, ochre tunic, blue trousers and brown shoes. Warm hand-painted pixel art village asset. Rows down, left, right, up; idle and three walk poses. Clear anatomy and gutters, no labels/grid/props/shadows.

seated.png: Production transparent game sprite atlas, 4 columns x 3 rows; twelve seated sprites, knees bent 90 degrees, thighs horizontal, feet on floor, upright torso on invisible chair. Row1 adult teal vest, row2 woman burgundy waistcoat/green skirt, row3 child ochre tunic/blue pants. Four facing directions. No chairs/furniture/grid/labels/shadows. Source columns came out down/right/left/up; runtime explicitly remaps them and uses inspected cell bounds.

Validation: tests/CharacterVisualTest.gd checks all runtime foot anchors, empty gutters, and direction mapping. tests/PreviewCharacters.gd renders a GPU comparison; tests/PreviewSeats.gd renders actual home guests. Work animation uses bounded existing procedural hand/tool motion over the generated torso, with directional flip and rear-facing occlusion. Sitting uses genuine generated bent-knee art. Walk cycles use the generated four frames (not interpolated skeletal motion).
