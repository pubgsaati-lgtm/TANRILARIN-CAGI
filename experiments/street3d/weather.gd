extends Node
signal weather_selected(index: int)
var external_climate: Dictionary={}
const PRESETS=[
 {"name":"Açık","rain":0.0,"wind":0.05,"cloud":0.0,"thunder":false},
 {"name":"Bulutlu","rain":0.0,"wind":0.2,"cloud":0.55,"thunder":false},
 {"name":"Yağmur","rain":0.35,"wind":0.3,"cloud":0.65,"thunder":false},
 {"name":"Sağanak","rain":0.85,"wind":0.45,"cloud":0.8,"thunder":false},
 {"name":"Fırtına","rain":0.65,"wind":0.9,"cloud":0.85,"thunder":false},
 {"name":"Gök gürültülü fırtına","rain":1.0,"wind":1.0,"cloud":0.95,"thunder":true}]
var street
var mode := 0
var intensity := 0.0
var wind := 0.05
var cloud := 0.0
var rain: CPUParticles3D
var flash: DirectionalLight3D
var rain_audio: AudioStreamPlayer
var wind_audio: AudioStreamPlayer
var thunder_audio: AudioStreamPlayer
var next_lightning := 10.0
var flash_left := 0.0
var thunder_wait := -1.0
var muted := false
var menu: OptionButton
var flash_button: Button
var sound_button: Button
var panel: HBoxContainer

func audio(file: String, loop: bool) -> AudioStreamPlayer:
 var player=AudioStreamPlayer.new()
 var path="res://experiments/street3d/assets/weather/"+file
 var stream: AudioStreamWAV=load(path) if ResourceLoader.exists(path) else AudioStreamWAV.load_from_file(path)
 if loop:
  stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
  stream.loop_begin=0
  stream.loop_end=int(stream.get_length()*stream.mix_rate)
 player.stream=stream
 player.volume_db=-60
 add_child(player)
 if loop: player.play()
 return player

func _ready() -> void:
 rain=CPUParticles3D.new()
 rain.amount=120
 rain.lifetime=1.25
 rain.preprocess=.8
 rain.emitting=false
 rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
 rain.emission_box_extents=Vector3(15,1,15)
 rain.direction=Vector3(.12,-1,.06)
 rain.spread=4
 rain.gravity=Vector3(1,-12,.3)
 rain.initial_velocity_min=12
 rain.initial_velocity_max=17
 var drop=QuadMesh.new()
 drop.size=Vector2(.014,.55)
 var material=StandardMaterial3D.new()
 material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 material.albedo_color=Color(.66,.75,.84,.36)
 material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
 material.no_depth_test=false
 drop.material=material
 rain.mesh=drop
 street.world.add_child(rain)
 flash=DirectionalLight3D.new()
 flash.rotation_degrees=Vector3(-65,30,0)
 flash.light_color=Color(.72,.8,1)
 flash.light_energy=0
 street.world.add_child(flash)
 rain_audio=audio("rain.wav",true)
 wind_audio=audio("wind.wav",true)
 thunder_audio=audio("thunder.wav",false)
 panel=HBoxContainer.new()
 panel.position=Vector2(20,38)
 panel.add_theme_constant_override("separation",8)
 menu=OptionButton.new()
 menu.custom_minimum_size=Vector2(250,42)
 menu.add_theme_font_size_override("font_size",20)
 for preset in PRESETS: menu.add_item(preset.name)
 menu.item_selected.connect(set_weather)
 menu.focus_mode=Control.FOCUS_NONE
 panel.add_child(menu)
 flash_button=Button.new()
 flash_button.text="Şimşeği dene"
 flash_button.add_theme_font_size_override("font_size",20)
 flash_button.disabled=true
 flash_button.focus_mode=Control.FOCUS_NONE
 flash_button.pressed.connect(trigger_lightning)
 panel.add_child(flash_button)
 sound_button=Button.new()
 sound_button.text="Ses: açık"
 sound_button.add_theme_font_size_override("font_size",20)
 sound_button.focus_mode=Control.FOCUS_NONE
 sound_button.pressed.connect(func():
  muted=not muted
  sound_button.text="Ses: kapalı" if muted else "Ses: açık")
 panel.add_child(sound_button)
 street.help.get_parent().add_child(panel)
 set_weather(0)

func set_weather(index: int) -> void:
 external_climate.clear()
 mode=clampi(index,0,PRESETS.size()-1)
 weather_selected.emit(mode)
 menu.select(mode)
 rain.amount=maxi(80,int(float(PRESETS[mode].rain)*1600))
 flash_button.disabled=not bool(PRESETS[mode].thunder)
 next_lightning=randf_range(6,13)
 if not PRESETS[mode].thunder:
  flash_left=0
  flash.light_energy=0
  thunder_wait=-1
  thunder_audio.stop()

func trigger_lightning() -> void:
 if not (PRESETS[mode] if external_climate.is_empty() else external_climate).get("thunder",false): return
 flash_left=.42
 thunder_wait=randf_range(.8,2.4)
 next_lightning=randf_range(8,18)

func _process(delta: float) -> void:
 var preset: Dictionary=PRESETS[mode] if external_climate.is_empty() else external_climate
 intensity=move_toward(intensity,float(preset.rain),delta*.4)
 wind=move_toward(wind,float(preset.wind),delta*.4)
 cloud=move_toward(cloud,float(preset.cloud),delta*.3)
 street.wet_target=clampf(intensity*1.4,0,1)
 street._update_sun()
 street.sun.light_energy*=1-cloud*.72
 street.env.ambient_light_energy*=1-cloud*.22
 street.env.fog_enabled=cloud>.1
 street.env.fog_density=cloud*.007
 street.env.fog_light_color=Color(.35,.4,.44)
 rain.visible=not street.indoors
 rain.emitting=intensity>.02 and not street.indoors
 rain.position=street.actor.position+Vector3(0,10,0)
 rain.direction=Vector3(wind*.6,-1,wind*.15).normalized()
 street.leaf_material.set_shader_parameter("wind",wind)
 for material in street.building_materials:
  material.roughness=lerpf(.88,.52,street.wet)
 var damp=-16.0 if street.indoors else 0.0
 rain_audio.volume_db=-60 if muted or intensity<.01 else linear_to_db(intensity*.5)+damp
 wind_audio.volume_db=-60 if muted else linear_to_db(maxf(.001,wind*.2))+damp
 if preset.get("thunder",false):
  next_lightning-=delta
  if next_lightning<=0: trigger_lightning()
 if flash_left>0:
  flash_left=maxf(0,flash_left-delta)
  flash.light_energy=(2.8 if flash_left>.28 or (flash_left<.2 and flash_left>.12) else .25) if not street.indoors else 0.0
 else: flash.light_energy=0
 if thunder_wait>=0:
  thunder_wait-=delta
  if thunder_wait<0 and not muted:
   thunder_audio.volume_db=-8+damp
   thunder_audio.play()
 if street.game!=null and street.indoors and external_climate.is_empty():
  street.game.climate.rain=intensity
  street.game.climate.snowfall=0.0
  street.game.climate.fog=cloud*.3
