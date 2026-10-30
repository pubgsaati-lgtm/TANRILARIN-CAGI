extends RefCounted
## Screen-space travel per complete FBX cycle at 128px / 1.36m, sprite scale .65.
## Measured from root travel (moving clips) or half the relative foot path (in-place).
const STRIDES := {"walk":29.59,"elder_walk":9.78,"injured_walk":48.54,"sad_walk":39.01}
static func stride(clip: String, movement: Vector2, scale_ratio: float = 1.0) -> float:
 var projection := lerpf(1.0,0.4706,absf(movement.normalized().y))
 return float(STRIDES.get(clip,29.59))*projection*scale_ratio

## Keep displacement and feet at the same cadence, at most 1.4375x source speed.
const DURATIONS := {"walk":1.166667,"elder_walk":1.266667,"injured_walk":1.2,"sad_walk":1.466667}
static func pace(clip: String, movement: Vector2, scale_ratio: float = 1.0) -> float:
 return stride(clip,movement,scale_ratio)/float(DURATIONS.get(clip,1.166667))*1.4375
