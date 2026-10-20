# Village props visual pass — 2026-10-20

Replaces the remaining flat village props with generated transparent PNG artwork:
well, speaker platform, produce tables, planted fields, pond with fishing dock,
quarry, lumber, vacant stone foundations and timber construction frames.
The source atlases are included in assets/visual/sources/village-*.png.
Individual alpha-trimmed sprites are in assets/visual/props. Artwork was produced
with the built-in OpenAI image generation tool for this project. Source briefs:
front-facing oblique medieval village props, weathered stone/oak, earth palette,
transparent silhouettes; landscape brief adds cabbage/wheat furrows, a natural
pond with a dock reaching its center, quarry rocks and cut logs.

World retains the original interaction points, routes, collision geometry,
fishing/field resource centers, save schema and NPC logic. Market tables now
participate in the world's Y sort. One water-zone renderer owns the pond;
resource markers no longer draw duplicate water/field patches. Random cosmetic
plants are excluded from fields/water, and decorative trees from water.
The bench PNG is included for reuse; the apparent benches in the reported
square screenshot were market-table placeholders and are now produce tables.
Construction keeps its original simulation stages; visuals distinguish empty
foundation from an active timber frame. Fire and damage overlays remain.

Verification: Godot 4.7.1 import, 96 GDScript checks, main-scene boot and six Node
checks: 104/104 passed. After the field-overlay cleanup, targeted regression
checks and a second GPU capture were run. PreviewVillageProps.gd reproduces
actual game screenshots of square, farms and dock using an isolated test profile.
Existing character art and environmental terrain shader remain unchanged.
