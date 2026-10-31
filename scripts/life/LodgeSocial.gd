extends RefCounted
## Room speech is serialized; greetings and replies never interrupt the speaker.
var owner_ref: WeakRef
var chat:
	get: return owner_ref.get_ref()
var queue: Array=[]
var reactions: Array=[]
var speaking=-1
var remaining=0.0
func setup(owner) -> void: owner_ref=weakref(owner)
func clear_speaker() -> void:
	if speaking>=0:
		var person=chat.npc(speaking)
		if person!=null: person.bubble_timer=0; person.bubble.text=""
	speaking=-1
	remaining=0
func reset() -> void:
	clear_speaker()
	queue.clear()
	reactions.clear()
func say(id: int, text: String) -> void:
	clear_speaker()
	var person=chat.npc(id)
	if person==null: return
	speaking=id
	remaining=clampf(text.length()/16.0,2.5,7.0)
	person.say(text,remaining)
func enqueue(id: int, text: String, introduction: bool=false) -> void:
	var person=chat.npc(id)
	if person!=null and queue.size()<32: queue.append({"id":id,"uid":str(person.data.uid),"text":text,"introduction":introduction})
func greet(id: int) -> void:
	var person=chat.npc(id)
	if person==null: return
	if chat.known(person): enqueue(id,chat.life.personality.greeting(person.data))
	elif int(person.data.get("interest",0))>=40 and int(person.data.get("trust",0))>=35:
		enqueue(id,"Selamünaleyküm, ben "+str(person.data.name)+". Sohbetini dinlemeye geldim.",true)
	else: enqueue(id,"Selamünaleyküm. Biraz dinlemek istiyorum.")
func react_to_topic() -> void:
	reactions.clear()
	for id in chat.audience():
		var person=chat.npc(id)
		var kind=""
		if chat.life.personality.reluctant(person.data) or int(person.data.get("doubt",0))>=60: kind="disappointed"
		elif not chat.question_for(person).is_empty() and int(person.data.get("interest",0))>=40: kind="nod"
		if not kind.is_empty(): reactions.append({"id":id,"kind":kind,"after":0.5+float(posmod((str(person.data.uid)+str(chat.data().serial)).hash(),60))/10.0})
func tick(delta: float) -> void:
	remaining=maxf(0,remaining-delta)
	if remaining<=0: clear_speaker()
	for event in reactions.duplicate():
		event.after-=delta
		if event.after<=0:
			if event.id in chat.audience(): chat.game.v07_home.react_guest(event.id,event.kind)
			reactions.erase(event)
	if chat.player_speaking() or remaining>0 or not chat.data().pending.is_empty(): return
	while not queue.is_empty():
		var item: Dictionary=queue.pop_front()
		if item.id not in chat.audience(): continue
		var person=chat.npc(item.id)
		if person==null or str(person.data.uid)!=str(item.uid): continue
		if item.introduction: chat.state.data.known_people[str(person.data.uid)]=true
		chat.add_line(str(person.data.name) if chat.known(person) else "Bir ziyaretçi",item.text)
		say(item.id,item.text)
		break
static func seat_score(profile: Dictionary, known_person: bool, slot: Dictionary, speaker: Vector2) -> float:
	var distance=Vector2(slot.x,slot.y).distance_to(speaker)
	var cautious=not known_person or int(profile.get("trust",0))<40 or int(profile.get("doubt",0))>=60
	return (100000.0 if slot.get("standing",false) else 0.0)+(float(-slot.y) if cautious else distance)
