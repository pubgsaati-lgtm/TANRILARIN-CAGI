# Main village 3D integration

Goal: render the authored Karakuyu map with Trellis buildings and its existing residents, preserving interior identities, ownership, routines and saves.
Architecture: a 3D presentation adapter over the existing Game and LifeSystem. Convert pixels to metres at 24:1. Use real property/door records and authored roads, not street-preview positions. Share one navigation footprint between NPCs and player. Reuse the tested weather and character rendering.

- [ ] Add integration regression tests for authored founder/home coordinates, identity preservation, all door routes, weather shelter, save path, and enter/exit.
- [ ] Implement map projection and cached building instances, main-map terrain, fields and trees.
- [ ] Attach live Game backend; project its NPCs with camera-relative animation, preserve access rules and interiors; connect weather and mouse interaction.
- [ ] Add main-village launcher and start-screen route, build web, verify headless and side-panel play, then commit/push only task files.

Constraints: no native game windows; no unrelated working-tree edits; existing saves and Toolkit layouts stay intact; mouse navigation only; zoom 18..22. Review: authored doors, private-house access, model overlap, interior exit location, NPC visibility, graphics cost, and UI click-through.
