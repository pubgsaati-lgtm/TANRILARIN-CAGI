extends Node
## Quiet procedural room foley; streams are built once, never on lamp toggles.
var room
var players: Dictionary={}
var previous: Dictionary={}
var stride=0.0
var cooldown=0.0
var cup_keys: Array=[]
var venue=""
var gain=0.6
static var streams: Dictionary={}
static func levels(inside: bool, fire: bool, people: int, speech: bool) -> Vector2:
	if not inside: return Vector2.ZERO
	return Vector2(0.22 if fire else 0.0,clampf((people-1)*0.012,0,0.12)*(0.2 if speech else 1.0))
static func make_stream(kind: String) -> AudioStreamWAV:
	if streams.has(kind): return streams[kind]
	var rate=22050
	var duration=8.0 if kind in ["fire","murmur"] else 0.3
	var samples=int(rate*duration)
	var bytes=PackedByteArray()
	bytes.resize(samples*2)
	var rng=RandomNumberGenerator.new()
	rng.seed=abs(kind.hash())
	var low=0.0
	var pop=0.0
	for i in range(samples):
		var t=float(i)/rate
		var noise=rng.randf_range(-1,1)
		low=lerpf(low,noise,0.08)
		var value=0.0
		match kind:
			"step": value=(sin(TAU*145*t)*0.55+noise*0.3)*exp(-t*26.0)
			"clink": value=(sin(TAU*2350*t)+sin(TAU*3710*t)*0.35)*exp(-t*20.0)*0.35
			"fire":
				if rng.randf()<0.0007: pop=rng.randf_range(0.15,0.6)
				pop*=0.91
				value=low*0.65+noise*pop
			"murmur":
				# Indistinct soft syllabic texture, no intelligible dialogue or TTS.
				for voice in range(5):
					var phase=TAU*t*(120+voice*31)
					var envelope=pow(maxf(0,sin(TAU*t*(0.75+voice*0.125)+voice)),2)
					value+=(sin(phase)+sin(phase*2)*0.3)*envelope*0.025
				value+=low*0.12
		var edge=minf(1.0,minf(t,duration-t)*40.0)
		bytes.encode_s16(i*2,int(clampf(value*edge,-1,1)*24000))
	var stream=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=rate
	stream.data=bytes
	if kind in ["fire","murmur"]: stream.loop_mode=AudioStreamWAV.LOOP_FORWARD; stream.loop_end=samples
	streams[kind]=stream
	return stream
func setup(home) -> void:
	room=home
	var saved=ConfigFile.new()
	if saved.load("user://room_life_audio.cfg")==OK: gain=clampf(float(saved.get_value("audio","gain",0.6)),0,1)
	for kind in ["step","clink","fire","murmur"]:
		var player=AudioStreamPlayer.new()
		player.stream=make_stream(kind)
		add_child(player)
		players[kind]=player
func set_gain(value: float) -> void:
	gain=clampf(value,0,1)
	var saved=ConfigFile.new()
	saved.set_value("audio","gain",gain)
	saved.save("user://room_life_audio.cfg")
func one_shot(kind: String, volume: float) -> void:
	if gain<=0: return
	players[kind].volume_db=linear_to_db(maxf(0.00001,volume*gain))
	players[kind].play()
func _process(delta: float) -> void:
	if room==null or room.life==null: return
	var inside=room.visible and room.life.game.inside_home
	if not inside:
		for player in players.values(): player.stop()
		previous.clear(); venue=""; stride=0; return
	var here=str(room.life.home_id)
	if venue!=here:
		venue=here; previous.clear(); cup_keys=[]; stride=0
		if room.life.lodge.is_lodge(): cup_keys=room.life.lodge.room().cups.keys()
	var positions: Dictionary=room.guest_positions.duplicate()
	positions["player"]=room.actor_position
	var travelled=0.0
	for key in positions:
		if previous.has(key):
			var distance: float=positions[key].distance_to(previous[key])
			if distance<30: travelled=maxf(travelled,distance)
	previous=positions
	stride+=travelled
	cooldown=maxf(0,cooldown-delta)
	if stride>=26 and cooldown<=0:
		one_shot("step",0.12); stride=0; cooldown=0.24
	if room.life.lodge.is_lodge():
		var keys: Array=room.life.lodge.room().cups.keys()
		if keys!=cup_keys: one_shot("clink",0.18)
		cup_keys=keys
	var fire=false
	for item in room.furniture:
		if int(item.get("type",-1))==4 or item.get("behavior","")=="fireplace" or item.get("effect",{}).get("kind","")=="fire":
			if room.fire_lit and item.get("lamp_on",true) and item.get("effect",{}).get("enabled",true): fire=true
	var speech=room.life.conversation.player_speaking() or room.life.conversation.social.remaining>0
	var target=levels(inside,fire,room.guest_positions.size(),speech)*gain
	for spec in [["fire",target.x],["murmur",target.y]]:
		var player: AudioStreamPlayer=players[spec[0]]
		var volume: float=spec[1]
		if volume<=0.0001: player.stop()
		else:
			player.volume_db=lerpf(player.volume_db,linear_to_db(volume),minf(1,delta*5)) if player.playing else linear_to_db(volume)
			if not player.playing: player.play()
