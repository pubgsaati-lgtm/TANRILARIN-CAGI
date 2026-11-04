extends RefCounted
## Screen-space travel per complete FBX cycle at 128px / 1.36m, sprite scale .65.
## Measured from root travel (moving clips) or half the relative foot path (in-place).
const STRIDES := {"walk":29.59,"elder_walk":9.78,"injured_walk":48.54,"sad_walk":39.01}
static func stride(clip: String, _movement: Vector2, scale_ratio: float = 1.0) -> float:
 # Travel speed is normalized, so all directions share the same cycle distance.
 return float(STRIDES.get(clip,29.59))*scale_ratio

## World travel and foot cadence are direction independent.
const DURATIONS := {"walk":1.166667,"elder_walk":1.266667,"injured_walk":1.2,"sad_walk":1.466667}
static func pace(clip: String, _movement: Vector2, scale_ratio: float = 1.0) -> float:
 return float(STRIDES.get(clip,29.59))*scale_ratio/float(DURATIONS.get(clip,1.166667))*1.4375

static var settings_path := "res://content/living/movement.json"
static var next_settings_read := 0
static var cached_multiplier := 1.0
static var cached_animation := 1.0
static func read_multiplier(path: String) -> float:
 if not FileAccess.file_exists(path): return 1.0
 var doc = JSON.parse_string(FileAccess.get_file_as_string(path))
 if not doc is Dictionary or doc.get("schema_version",0)!=1: return 1.0
 var value = doc.get("walk_multiplier",1.0)
 if typeof(value) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(value)) or float(value)<0.5 or float(value)>3.0: return 1.0
 return float(value)
static func multiplier() -> float:
 if Time.get_ticks_msec()>=next_settings_read:
  next_settings_read=Time.get_ticks_msec()+500
  cached_multiplier=read_multiplier(settings_path)
  cached_animation=read_animation_multiplier(settings_path)
 return cached_multiplier

static func read_animation_multiplier(path: String) -> float:
 if not FileAccess.file_exists(path): return 1.0
 var doc = JSON.parse_string(FileAccess.get_file_as_string(path))
 if not doc is Dictionary or doc.get("schema_version",0)!=1: return 1.0
 var value = doc.get("animation_multiplier",1.0)
 if typeof(value) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(value)) or float(value)<0.25 or float(value)>2.0: return 1.0
 return float(value)
static func animation_multiplier() -> float:
 multiplier()
 return cached_animation
