# Multi-room furnished homes implementation

Goal: Five rich and three normal ready homes, reference-layout rich_1, two-storey dergah with livable upstairs, controllable lamps and configurable indoor rain ambience.
Architecture: Add data-driven floorplans to existing ready presets. Keep property identity and existing saved layouts. Runtime floor switching captures each floor separately. Real textured partitions and traversable doors, floor-aware navigation; existing gameplay stays attached to property. Atmosphere is a separate bounded component.
Tech: Godot 4.7.1 GDScript, PNG, JSON, JS Toolkit.
Spec: User-approved reference layout and direct implementation request 2026-10-23.
Constraints: No reset/clean/force. Preserve saves and unrelated files. Existing rooms unchanged until preset explicitly applied. Use existing worktree. Normal push main after tests.
Review focus: floor saves, stairs reachability, closed-door NPC paths, repeated ambience node creation, edited furniture not overwritten.

- [x] Runtime: new FloorplanRooms.gd helper, V07Home hooks, BuildingInteriors/InteriorLighting navigation walls, persistent per-floor layout and door states. Test every room reachable with doors open, blocked when closed; stairs roundtrip and save/restore.
- [x] Content/Toolkit: floorplans.json rich_1..5 normal_1..3 dergah_2floor; floors contain rooms {rect, floor, wall}, walls rects, doors {id,rect}, stairs {id,rect,target}, items. Root coordinates use ROOM Rect2(180,190,920,410); first rich plan central hall with four side rooms. Rich_1 reference means kitchen upper-left, storage upper-right, bedroom lower-left, study lower-right. Ready preset floorplan points to ID. Toolkit presets automatically furnish. Validate all references and distinct floorplans.
- [x] Atmosphere: independent InteriorAtmosphere.gd, configurable source JSON; per-lamp on/off state, indoor rain low-pass audio, day/night window illumination; settings UI. Hook through runtime agent with exact API agreed. Test silence dry, gain/cutoff transitions, persistence and no duplicate nodes.
- [x] Integration: import, relevant tests, actual screenshots, review then normal commit and push main.
