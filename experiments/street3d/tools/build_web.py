"""Rebuild the same playable street for the local Codex browser panel."""
from pathlib import Path
import shutil,json,subprocess,sys
ROOT=Path(__file__).resolve().parents[3]
STAGE=ROOT/".test-runs/street-web-project"
OUTPUT=ROOT/".test-runs/street-web"
GODOT=Path.home()/"Desktop/Godot_v4.7.1-stable_win64.exe"
def copy(f,target):
 target.parent.mkdir(parents=True,exist_ok=True)
 shutil.copy2(f,target)
def main():
 scene="main_village" if "--village" in sys.argv else "playable_street"
 STAGE.mkdir(parents=True,exist_ok=True);OUTPUT.mkdir(parents=True,exist_ok=True)
 for folder in ["scripts","scenes","content","tools","shaders"]:
  for f in (ROOT/folder).rglob("*"):
   if f.is_file() and f.suffix in [".gd",".gdshader",".tscn",".tres",".json",".cfg",".png",".svg"]:
    copy(f,STAGE/f.relative_to(ROOT))
 allowed=set()
 for manifest in (ROOT/"assets/characters").rglob("manifest.json"):
  try:
   doc=json.loads(manifest.read_text(encoding="utf-8"))
   for name,clip in doc.get("clips",{}).items():
    if name in ["idle","walk","elder_idle","elder_walk","chair_idle","sit_down","stand_up","floor_idle"]:
     for file in clip.get("pages",[clip.get("file","")]):allowed.add((manifest.parent/file).resolve())
  except (ValueError,TypeError):pass
 for f in (ROOT/"assets").rglob("*"):
  if not f.is_file() or f.suffix.lower() not in [".png",".jpg",".webp",".json",".gdshader",".tres",".svg",".ttf",".otf",".ogg",".wav"]:continue
  if "characters" in f.parts and f.suffix!=".json" and f.resolve() not in allowed and not any(part in f.parts for part in ["generated","work","player"]):continue
  if "shared_library" in f.parts and f.suffix!=".json":continue
  copy(f,STAGE/f.relative_to(ROOT))
 for f in (ROOT/"experiments/street3d").rglob("*"):
  if not f.is_file() or any(part in f.parts for part in [".godot","__pycache__","tools"]):continue
  if f.suffix not in [".gd",".gdshader",".tscn",".png",".json",".glb",".wav"]:continue
  target=STAGE/f.relative_to(ROOT)
  if f.suffix==".glb":target=target.with_suffix(".glb.raw")
  copy(f,target)
 (STAGE/"project.godot").write_text(f"""config_version=5
[application]
config/name="Tanrilarin Cagi - Sokak Web"
run/main_scene="res://experiments/street3d/{scene}.tscn"
config/features=PackedStringArray("4.7", "GL Compatibility")
[display]
window/size/viewport_width=1280
window/size/viewport_height=720
window/stretch/mode="canvas_items"
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
textures/vram_compression/import_s3tc_bptc=true
""",encoding="utf-8")
 (STAGE/"export_presets.cfg").write_text("""[preset.0]
name="Web"
platform="Web"
runnable=true
export_filter="all_resources"
include_filter="*.json,*.raw"
exclude_filter=""
export_path="../street-web/index.html"
script_export_mode=2
[preset.0.options]
variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=false
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
progressive_web_app/enabled=false
""",encoding="utf-8")
 for args in [["--editor","--import"],["--export-release","Web"]]:
  subprocess.run([str(GODOT),"--headless","--path",str(STAGE),*args],check=True,creationflags=getattr(subprocess,"CREATE_NO_WINDOW",0))
 print("Web ready:",OUTPUT/"index.html")
if __name__=="__main__":main()
