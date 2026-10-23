# Living village chapter implementation
Goal: Complete approved seasonal survival, funeral, religious progression and mystery gameplay; playable UI verification.
Architecture: Extend existing LifeService modules, powers/state persistence and Godot4.7.1 UI, do not duplicate economy, weather, deaths or knowledge. Root integrates lifecycle and saves. Existing user saves untouched.
User explicitly authorized direct implementation and ordinary main push. Reuse current worktree ff3297f. No force/reset/clean. Stage only intentional source changes, no generated import churn.

- [x] Seasons: indoor/outdoor temperatures, time/day influence, clothing/wetness/cold exposure, heating/fuel, household seasonal purchasing/stocks, shortage warnings/help, shelters before mortality/migration; disease separate from cold. Configurable toolkit data; persisted safe defaults. Boundary tests long skips, poverty, occupied homes, repeat hours.
- [x] Funerals: queued imam invitation, decline/timeout substitute, movement/carry/dig/shroud/cover/tombstone stages, player start/Amin, 10 game-minute prayer, pause only decisions and resume prior state; grief and routines restored. No duplicate rewards/deaths or immortal waiting.
- [x] Mystery: expand existing research/exploration with sourced in-world symbols and ritual conditions, short playable dream on sleep, lost sacred place/interior route and supernatural/rational outcomes. No infinite loot; save/exit and visible access. Configuration in Toolkit.
- [x] Career: accepting eligible job grants lodge use key, robe/turban inventory and visible equip preserving old clothes; unlocked create-cult capability; actual equipped visual, persistent keys, existing cult saves not revoked. Lodge upstairs functional, no ownership theft.
- [x] Code integration/QA: Godot import, main startup, regression suite, automated UI/input checks, save restoration and long simulation pass. Manual playthrough/visual acceptance delegated to user by latest instruction. Normal push follows verification.

User scope update: final hands-on playthrough and visual acceptance will be performed by the user. Agent completes code, automated UI/simulation/save/toolkit checks and normal push. No claim of a completed manual playthrough.

Verification: V08_TEST.ps1 on Godot 4.7.1 completed 107 tasks with exit 0, including import/startup. Node FuneralToolkitTest, LivingChapterToolkitTest, FloorplanCatalogTest and ReadyBuildingsToolkitTest pass. Thermal damage tested at frame-sized and bulk steps and across JSON save restoration. Test log directory: .test-runs/565906640b1643699bfab2f1df2fca3b (local, ignored).
