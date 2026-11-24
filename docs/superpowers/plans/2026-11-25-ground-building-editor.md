# Natural ground and authored 3D buildings

Goal: replace painted-looking lawns with varied ground and small grass geometry, and let the existing Map Studio place the actual 16 building models.

Constraints: do not open the game/browser; no changes to user map/save data; preserve property identities and existing doors. User has opted out of design approval questions. Keep existing Godot + local Toolkit architecture. Terrain and editor UI are independent work streams; parent owns runtime integration.

- [x] Terrain: multiscale irregular grass/soil blending; deterministic budgeted spatial grass batches; roads, fields, buildings and entrances excluded; wet/snow support.
- [x] Toolkit: model_3d 0..15, scale_3d .5..2 on building items; thumbnails, click placement, move, undo, project save; matching JS/Godot validation.
- [x] Runtime: honor authored model/size/angle and linked door even for existing saved property records; preserve uniform model proportions; rotate collision and door anchor together.
- [x] Tests: invalid schema values, save roundtrip, persisted-property override, rotations/collision/door anchor, terrain exclusion/budget, existing village integration. Headless only.
- [ ] Inspect changes, commit only task files, push main (previously authorized).

Validation: headless main village (27 buildings, 10 NPCs, region transition), authored model/validator, rotated geometry, grass exclusion and 120-unit orthographic visibility tests passed. Node editor tests passed for placement, move/undo/redo, scale preview/hit testing and server validation. Existing LivingZoneEditorTest has an unrelated outdated fixture; not modified. No game/browser was opened. Fresh review found no P1/P2 issues.
