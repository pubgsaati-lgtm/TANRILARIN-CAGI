extends "res://scripts/life/LifeService.gd"
# Travel is physical. Only invited, arrived guests enter the existing gathering system.
var pending: Dictionary = {}
var sound: AudioStreamPlayer
func active() -> bool:
	return not pending.is_empty()
func reserved(profile: Dictionary) -> bool:
	return not pending.is_empty() and str(profile.get("uid","")) in [str(pending.get("uid","")),str(pending.get("companion",""))]
func available(person, introduced: bool=false) -> bool:
	if person==null or person.data.get("dead",false) or (not introduced and not known(person)): return false
	if person.move_mode not in ["routine","morning","market","life_home_visit"]: return false
	if person.data.get("inside",false) or person.data.has("gathering_venue"): return false
	if life.escort.reserved(person.data) or life.operations.reserved(str(person.data.uid)) or life.property_links.reserved(person.data) or life.gatherings.reserved(int(person.data.id)): return false
	if game.omens.reserved(person): return false
	return true
func request(identifier: int) -> Dictionary:
	var person = npc(identifier)
	if active() or busy() or not game.inside_home or not life.visits.active_id.is_empty() or not available(person): return result(false,"Ziyaret için uygun değil.")
	var property: Dictionary = state.data.properties.get(life.home_id,{})
	if not life.gatherings.venue_valid(life.home_id) or property.has("secret_parent"): return result(false,"Bu kapı ziyaret için uygun değil.")
	pending = {"id":identifier,"uid":str(person.data.uid),"home":life.home_id,"region":state.data.region_id,"stage":"travel","until":state.now()+180}
	life.powers.data().cooldowns["door_visit:"+str(person.data.uid)] = state.now()+2880
	person.go_to(point(property),"life_home_visit")
	return result(true,"Ziyaretçi yola çıktı.")
func tick() -> void:
	if pending.is_empty():
		for orphan in game.villagers:
			if orphan.move_mode=="life_home_visit": orphan.go_to(orphan.position,"routine")
		if not game.inside_home or busy() or life.quick.visible or life.panel.visible or life.sleeping.active: return
		if int(game.minute/60)<8 or int(game.minute/60)>=21: return
		var referral: Dictionary=life.lodge.habits.due_referral()
		if not referral.is_empty():
			var host=null
			var friend=null
			for person in game.villagers:
				if str(person.data.uid)==referral.host: host=person
				if str(person.data.uid)==referral.friend: friend=person
			if host!=null and friend!=null and request(int(host.data.id)).ok:
				pending.companion=str(friend.data.uid)
				pending.referral=referral.duplicate(true)
				referral.retry=state.now()+180
				friend.go_to(point(state.data.properties.get(life.home_id,{}))+Vector2(28,0),"life_home_visit")
				return
		for person in game.villagers:
			if int(person.data.get("trust",0))<45 or not available(person): continue
			if float(life.powers.data().cooldowns.get("door_visit:"+str(person.data.uid),0))>state.now(): continue
			if request(int(person.data.id)).ok: return
		return
	var person = npc(int(pending.id))
	if person==null or str(person.data.uid)!=pending.uid or state.data.region_id!=pending.region:
		pending.clear()
		return
	if not game.inside_home or life.home_id!=pending.home or busy() or not available(person) or state.now()>=float(pending.until):
		dismiss()
		return
	if pending.stage=="travel":
		var entrance := point(state.data.properties.get(pending.home,{}))
		if person.position.distance_to(entrance)>40:
			if person.move_mode!="life_home_visit": person.go_to(entrance,"life_home_visit")
			return
		pending.stage = "knock"
		pending.until = state.now()+30
		pending.reason=life.lodge.habits.visit_reason(person)
		knock()
		game._toast("Kapı çalıyor: "+str(person.data.name)+". Davet et veya cevap vermeden bekle.",8)
	if pending.stage=="knock" and not life.quick.visible and not life.panel.visible:
		life.quick.clear("Kapıda "+str(person.data.name))
		life.quick.feedback.text = str(pending.get("reason","Sohbet için geldim."))+("\nYanımda tanıştırmak istediğim bir arkadaşım var." if pending.has("companion") else "")
		life.quick.button("İçeri davet et",func():
			var outcome := invite()
			if outcome.ok: life.quick.hide()
			else: life.quick.feedback.text=outcome.reason
			game._toast(outcome.reason))
		life.quick.button("Kapıda halini sor",func():
			var visitor=npc(int(pending.get("id",-1)))
			if visitor==null or pending.is_empty(): life.quick.hide(); return
			life.quick.feedback.text=str(visitor.data.name)+": "+str(pending.get("reason","Sohbet için uğradım."))+"\nİstersen içeri davet et; yardım için ayrıca konuşmalısın."
			life.visit_reputation.record(visitor.data,"listened"))
		life.quick.button("Bugün müsait değilim",func(): dismiss(); life.quick.hide())
		life.quick.button("Cevap verme",func():
			pending.stage = "ignored"
			life.quick.hide())
		pending.stage = "offered"
func invite() -> Dictionary:
	if pending.is_empty() or pending.stage not in ["knock","offered"]: return result(false,"Kapıda bekleyen yok.")
	var person = npc(int(pending.id))
	if not game.inside_home or life.home_id!=pending.home or not available(person) or state.now()>=float(pending.until):
		dismiss()
		return result(false,"Ziyaret artık uygun değil.")
	var property: Dictionary = state.data.properties.get(pending.home,{})
	if person.position.distance_to(point(property))>40: return result(false,"Henüz kapıya ulaşmadı.")
	var seats: Array = life.gatherings.slots({"venue":life.home_id,"region":state.data.region_id})
	var companion=null
	if pending.has("companion"):
		for candidate in game.villagers:
			if str(candidate.data.uid)==pending.companion: companion=candidate
		if companion==null or not available(companion,true): dismiss(); return result(false,"Arkadaşının ziyareti artık uygun değil.")
		if companion.position.distance_to(point(property))>65: return result(false,"Arkadaşım da kapıya gelsin, birlikte girelim.")
		if seats.size()<2: return result(false,"İki ziyaretçi için erişilebilir yer gerekiyor.")
	if seats.is_empty(): return result(false,"İçeride erişilebilir yer yok.")
	var outcome: Dictionary = life.messages.schedule(state.data.region_id,state.now()+1,90)
	if not outcome.ok: return outcome
	var meeting: Dictionary = state.data.meetings[outcome.id]
	var identifier: int = int(person.data.id)
	meeting.merge({"custom":true,"venue":life.home_id,"kind":"sohbet","repeat":false,"decisions":{str(identifier):"Katılıyorum."},"positions":{str(identifier):seats[0]},"leader_present":false,"rewarded":true,"door_visit":true},true)
	meeting.status = "gathering"
	meeting.notified_ids = [identifier]
	meeting.attendee_ids = [identifier]
	person.data.gathering_venue = life.home_id
	person.visible = false
	person.go_to(person.position,"life_gathering")
	person.say(str(pending.get("reason","Sohbet için uğradım.")),5)
	if companion!=null:
		var other=int(companion.data.id)
		meeting.notified_ids.append(other); meeting.attendee_ids.append(other)
		meeting.positions[str(other)]=seats[1]
		meeting.decisions[str(other)]="Arkadaşımın davetiyle geldim."
		companion.data.gathering_venue=life.home_id
		companion.visible=false
		companion.go_to(companion.position,"life_gathering")
		life.powers.data().cooldowns["door_visit:"+str(companion.data.uid)]=state.now()+2880
		for referral in life.lodge.habits.data().referrals.duplicate():
			if referral==pending.get("referral",{} ) or (referral.host==pending.uid and referral.friend==pending.companion): life.lodge.habits.data().referrals.erase(referral)
	pending.clear()
	return result(true,"İçeri girdi. Yanına yaklaşarak konuşabilirsin.")
func dismiss() -> void:
	if pending.is_empty(): return
	for companion in game.villagers:
		if str(companion.data.uid)==str(pending.get("companion","")) and companion.move_mode=="life_home_visit": companion.go_to(companion.position,"routine")
	var person = npc(int(pending.id))
	if person!=null and str(person.data.uid)==pending.uid and person.move_mode=="life_home_visit":
		person.go_to(Vector2(float(person.data.get("home_x",person.position.x)),float(person.data.get("home_y",person.position.y))),"routine")
	pending.clear()
func knock() -> void:
	if sound==null or not is_instance_valid(sound):
		sound = AudioStreamPlayer.new()
		life.add_child(sound)
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = 22050
		var samples := PackedByteArray()
		samples.resize(22050)
		for index in range(11025):
			var time := float(index)/22050.0
			var phase := fmod(time,0.18)
			var value := sin(phase*TAU*170)*exp(-phase*65)*0.5 if time<0.42 else 0.0
			samples.encode_s16(index*2,int(value*32767))
		wav.data = samples
		sound.stream = wav
		sound.volume_db = -8
	sound.play()

