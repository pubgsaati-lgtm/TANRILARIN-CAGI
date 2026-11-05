extends Node
## Opt-in entertainment fixture; no state is written to normal saves.
var game
var dancing := false
var music: AudioStreamPlayer
var clips: Dictionary = {}
var venue := ""
func _ready() -> void:
	music=AudioStreamPlayer.new()
	add_child(music)
	var parsed=JSON.parse_string(FileAccess.get_file_as_string("res://content/living/dance_demo.json"))
	if parsed is Dictionary: clips=parsed
	venue=game.life.home_id
func command(text: String) -> Dictionary:
	var value=text.strip_edges().to_lower().replace("ı","i")
	for mark in ["!",".","?"]: value=value.replace(mark,"")
	if value not in ["dans edin lan köpekler","oynayin","durun"]: return {}
	if not game.inside_home or game.life.home_id!=venue or not game.life.conversation.data().active:
		return {"ok":false,"reason":"Önce dergâhtaki sohbeti aç."}
	dancing=value!="durun"
	game.life.conversation.data().pending.clear()
	game.life.conversation.add_line("Sen",text)
	if not dancing: reset_poses()
	return {"ok":true,"reason":"Dans başladı!" if dancing else "Dans bitti; dinlemeye dönüyorlar."}
func reset_poses() -> void:
	for anim in game.v07_home.guest_animations.values():
		anim.requested_action=""
		anim.reaction=""
func animate_guest(home, guest: Dictionary, delta: float) -> bool:
	if not dancing: return false
	var key=str(guest.id)
	var person=game.life.requests.npc(int(guest.id))
	if person==null: return false
	var model: String=preload("res://scripts/visual/SharedCharacterAnimation.gd").actor_for(person.data)
	if not clips.has(model): return false
	if not home.guest_animations.has(key): home.guest_animations[key]=preload("res://scripts/visual/SharedCharacterAnimation.gd").new()
	var anim=home.guest_animations[key]
	anim.actor=model
	anim.reaction=""
	anim.requested_action=str(clips[model])
	anim.update(person.data,delta,Vector2.ZERO,false,false)
	anim.facing=0
	home.guest_sitting[key]=0.0
	if not home.guest_positions.has(key): home.guest_positions[key]=Vector2(guest.x,guest.y)
	return true
func play_music(mode: String, volume: int) -> String:
	if mode=="normal": return "Megafon veya Mikrofon / hoparlör seç."
	if not game.life.broadcast_equipment.audible(mode): return "Önce seçili cihazı kur ve aç."
	game.life.voice.stop()
	game.life.voice.configure(mode,volume)
	music.stream=AudioStreamMP3.load_from_file("res://assets/audio/demo/lodge_party.mp3")
	if music.stream==null: return "Şarkı dosyası açılamadı."
	music.bus=game.life.voice.bus_name
	music.volume_db=linear_to_db(maxf(0.001,float(volume)/100.0))
	music.play()
	return "Şarkı çalıyor. Oynayın yazınca dans başlar."
func stop_music() -> void:
	music.stop()
func _process(_delta: float) -> void:
	if not game.inside_home or game.life.home_id!=venue or not game.life.conversation.data().active:
		if dancing: dancing=false; reset_poses()
		music.stop()
