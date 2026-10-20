# Shared branch rules

- This checkout is the new Godot 4.7.1 game at the repository root on `graphics-painterly`.
- Do not modify or push `main`. Preserve `graphics-painterly-OLD-BACKUP`.
- Keep history: no force push, reset, clean, or rewriting another contributor's commits.
- Fetch `origin/graphics-painterly` before starting and before pushing. Inspect incoming changes; merge them without discarding either contributor's work. Repeat affected tests after merging.
- Never delete, move, migrate or overwrite existing user saves unless the user explicitly asks for a separate migration task. Test with a separate Godot profile.
- Keep all required PNGs, scenes, scripts, resources, shaders and attribution files together. Do not commit `.godot`, test profiles, EXE/PCK/ZIP builds or export credentials.
- Run `RunTests.ps1 -GodotPath <Godot 4.7.1 executable>` after changes. For visual changes, also inspect an actual GPU-rendered preview.
- Existing game mechanics remain in the backup branch; do not claim that they have been ported until implemented and tested here.
