extends "res://scripts/life/LifeService.gd"
const SCHEMA = preload("res://scripts/life/LeadershipSchema.gd")
var suppressed_actor = null
var suppressed_uid := ""
var suppressed_process := true
var suppressed_physics := false
var suppressed_visible := true
var visual_identity := ""
const KINDS := ["sermon","help","meeting","construction","mediation","research"]
func data() -> Dictionary:
	var root: Dictionary=life.powers.data()
	if not root.has("leadership"): root.leadership=SCHEMA.defaults()
	return root.leadership
# Trusted completion hooks only. No UI button calls event; IDs survive saving and never expire.
func event(key: String, kind: String) -> bool:
	if game.game_over or kind not in KINDS or key.is_empty() or key.length()>150 or data().events.size()>=10000: return false
	var token: String=kind+":"+key
	if data().events.has(token): return false
	data().events[token]=true
	data().xp=mini(1000000,int(data().xp)+1)
	data().earned=mini(1000000,int(data().earned)+1)
	return true
func unlock(branch: String) -> Dictionary:
	if busy() or not game.cult_created or not SCHEMA.BRANCHES.has(branch): return result(false,"Topluluğunu kur ve mevcut işini bitir.")
	if data().abilities.has(branch): return result(false,"Bu yetenek zaten açık.")
	if int(data().xp)<3: return result(false,"3 deneyim gerekir; gerçek yardım, vaaz, toplantı ve inşa deneyim kazandırır.")
	data().xp-=3
	data().abilities[branch]=true
	return result(true,str(SCHEMA.BRANCHES[branch])+" açıldı; yeni eylemini kullanabilirsin.")
func qualified(person) -> bool:
	return person!=null and not person.data.get("dead",false) and int(person.data.get("hp",100))>0 and person.data.get("follower",false) and int(person.data.get("age",0))>=18 and int(person.data.get("trust",0))>=60 and int(person.data.get("loyalty",0))>=60 and person.data.get("community_role","") in ["spokesperson","steward","teacher"] and not data().used.has(str(person.data.uid)) and str(person.data.uid)!=str(data().represented_by_player) and not life.operations.reserved(str(person.data.uid))
func nominate(identifier: int) -> Dictionary:
	var person=npc(identifier)
	if busy() or not game.cult_created or not nearby(person) or not known(person) or not qualified(person): return result(false,"Yüz yüze: yaşayan yetişkin mürit, görev, güven ve sadakat en az 60 gerekir. Daha önce devralan tekrar seçilemez.")
	if str(data().heir)==str(person.data.uid): return result(false,"Bu kişi zaten halefin.")
	data().heir=str(person.data.uid)
	record("nomination:"+data().heir,"Halef belirlendi",str(person.data.name)+" meclis liderliği için aday gösterildi.")
	return result(true,str(person.data.name)+" halefin oldu; rakip desteğini mecliste takip et.")
func heir():
	for person in game.villagers:
		if str(person.data.uid)==str(data().heir): return person
	return null
func support(person) -> int:
	if person==null: return 0
	var influence: int=int(life.doctrine.data().delegates.get(str(person.data.uid),{}).get("influence",0))
	return int(person.data.get("trust",0))+int(person.data.get("loyalty",0))+influence
func candidates() -> Array:
	var found: Array=[]
	for person in game.villagers:
		if qualified(person) and known(person): found.append(person)
	return found
func eligibility() -> Dictionary:
	var person=heir()
	if not game.cult_created or not qualified(person): return result(false,"Yaşayan, görevli ve güvenilir bir halef gerekli; başka bölgedeki halefe dönmelisin.")
	if data().earned<8: return result(false,"Bu kuşak en az 8 gerçek olay tamamlamalı (%d/8)." % int(data().earned))
	if data().generation>0 and state.now()<float(data().since)+10080: return result(false,"Yeni kuşak için en az 7 gün geçmeli.")
	if data().past.size()>=100: return result(false,"Hanedan kaydı dolu.")
	for rival in candidates():
		if rival!=person and support(rival)>support(person): return result(false,str(rival.data.name)+" daha çok destek görüyor. Halefine görev ve güven kazandır.")
	return result(true,"Meclis halefini destekliyor.")
func succeed() -> Dictionary:
	if not game.game_over or game.player_hp>0: return result(false,"Ölüm sonrası devam seçeneği yalnız oyun bittiğinde kullanılabilir.")
	return transition(true)
func retire() -> Dictionary:
	if busy(): return result(false,"Sakin zamanda meclise görev devredebilirsin.")
	return transition(false)
func transition(dead: bool) -> Dictionary:
	if (dead and (not game.game_over or game.player_hp>0)) or (not dead and busy()): return result(false,"Devir için uygun zaman değil.")
	var check: Dictionary=eligibility()
	if not check.ok: return check
	var person=heir()
	if dead: mark_death()
	else:
		for previous_actor in game.villagers:
			if represented(previous_actor.data):
				previous_actor.data.hp=game.player_hp
				previous_actor.position=game.player.position
				previous_actor.visible=true
				previous_actor.set_process(true)
				previous_actor.set_physics_process(true)
				previous_actor.go_to(game.player.position,"routine")
	life.relationships.change_protagonist(str(data().represented_by_player),person.data,dead)
	data().past.append({"identity":str(data().identity),"name":str(data().name),"fate":"dead" if dead else "retired"})
	data().used[str(person.data.uid)]=true
	data().council=str(person.data.uid)
	person.data.follower=false
	person.data.community_role=""
	life.doctrine.data().delegates.erase(str(person.data.uid))
	data().generation+=1
	data().identity=str(person.data.uid)
	data().represented_by_player=str(person.data.uid)
	data().name=str(person.data.name)
	data().heir=""
	data().since=state.now()
	data().xp=0; data().earned=0; data().abilities.clear()
	game.player_hp=clampi(int(person.data.get("hp",100)),1,100); game.player_age=int(person.data.age); game.stamina=100
	life.needs.initialize()
	state.data.needs.player={"hunger":clampf(float(person.data.get("life_hunger",0)),0,100),"thirst":0.0,"damage":0.0,"last_at":state.now()}
	game.game_over=false; game.player.sermon_locked=false
	# Preserve the heir profile while representing that identity with the player actor.
	game.player.position=person.position
	sync_actor()
	if game.has_method("_leadership_resume"): game._leadership_resume()
	record("succession:"+str(data().generation),"Yeni kuşak",str(data().name)+" yeni lider olarak göreve başladı. Önceki karakter geri dirilmedi.")
	return result(true,"Yeni lider "+str(person.data.name)+" olarak devam ediyorsun. Önceki karakter "+("hayatını kaybetti." if dead else "emekli oldu."))
func record(key: String, title: String, detail: String) -> void:
	if life.get("history")!=null: life.history.record(key,title,detail,"event")
func advance(_now: float) -> void:
	advance_orders(_now)
	if not data().heir.is_empty():
		var person=heir()
		if person!=null and person.data.get("dead",false):
			record("heir-death:"+data().heir,"Halef kaybedildi",str(person.data.name)+" öldü; yeni halef seçmelisin.")
			data().heir=""
func action(branch: String, identifier: int = -1) -> Dictionary:
	if (busy() and branch!="diplomacy") or game.game_over or not data().abilities.has(branch): return result(false,"Önce ilgili yeteneği aç ve mevcut işini bitir.")
	var person=npc(identifier)
	match branch:
		"management": return mutual_aid(person)
		"wisdom": return verify_account(person)
		"organization": return joint_meeting()
		"hitabet": return public_answer(person)
		"diplomacy":
			if person==null or not known(person) or person.data.get("dead",false) or game.inside_home or not person.visible or person.position.distance_to(game.player.position)>80 or not preload("res://scripts/life/InteractionResolver.gd").clear_path(game,person.position): return result(false,"Kavga eden tanıdığın kişiye dışarıda yaklaş.")
			var opponent=npc(int(person.data.get("attack_target",-1)))
			if opponent==null or opponent.data.get("dead",false) or person.data.get("lethal",false) or int(person.data.get("trust",0))<60: return result(false,"Yalnız güveni 60 olan kişinin ölümcül olmayan köylü kavgasına aracılık edebilirsin.")
			if game.coins<2 or game.stamina<10: return result(false,"Uzlaşma için 2 altın tazminat ve 10 güç gerekir.")
			var token: String=str(person.data.uid)+":"+str(game.day)+":"+str(person.data.get("combat_started",-1))
			game.coins-=2; game.stamina-=10
			opponent.data.money=int(opponent.data.get("money",0))+2
			game.conflict.disengage(person)
			person.say("Tazminatı ve barışı kabul ediyorum.",4)
			event(token,"mediation")
			record("mediation:"+token,"Arabuluculuk",str(person.data.name)+" ile "+str(opponent.data.name)+" arasındaki kavga tazminatla sona erdi.")
			return result(true,"2 altın karşı tarafa ödendi; kavga sona erdi.")
		"planning": return courier(person)
	return result(false,"Yetenek bulunamadı.")


func represented(profile: Dictionary) -> bool:
	return not str(data().represented_by_player).is_empty() and str(profile.get("uid",""))==str(data().represented_by_player)

func mark_death() -> void:
	if str(data().represented_by_player).is_empty(): return
	var profile: Dictionary=life.operations.profile(str(data().represented_by_player))
	if not profile.is_empty():
		profile.dead=true
		profile.hp=0

func current_age() -> int:
	if str(data().represented_by_player).is_empty(): return 26+maxi(0,int(floorf(float(game.day-12)/360.0)))
	var profile: Dictionary=life.operations.profile(str(data().represented_by_player))
	if profile.is_empty(): return maxi(1,int(game.player_age))
	var today: int=int(floorf(state.now()/1440))
	if not profile.has("birth_day"): profile.birth_day=today-int(profile.get("age",game.player_age))*360
	return maxi(0,int(floorf(float(today-int(profile.birth_day))/360.0)))

func sync_actor() -> void:
	var identity: String=str(data().represented_by_player)
	# Loading an older save can reuse these exact Node instances with new profile data.
	if is_instance_valid(suppressed_actor) and (suppressed_uid!=identity or not game.villagers.has(suppressed_actor)):
		suppressed_actor.set_process(suppressed_process)
		suppressed_actor.set_physics_process(suppressed_physics)
		suppressed_actor.visible=suppressed_visible and not suppressed_actor.data.get("dead",false)
		suppressed_actor=null
		suppressed_uid=""
	var profile: Dictionary=life.operations.profile(identity) if not identity.is_empty() else {}
	var visual_key: String=identity+":"+preload("res://scripts/CharacterVisual.gd").kind(profile,int(profile.get("id",0)))
	if visual_identity!=visual_key:
		preload("res://scripts/CharacterVisual.gd").setup(game.player.sprite,profile,int(profile.get("id",0)))
		visual_identity=visual_key
	for actor in game.villagers:
		if represented(actor.data):
			if not is_instance_valid(suppressed_actor) or suppressed_actor!=actor:
				suppressed_actor=actor
				suppressed_uid=identity
				suppressed_process=actor.is_processing()
				suppressed_physics=actor.is_physics_processing()
				suppressed_visible=actor.visible
			actor.visible=false
			actor.set_process(false)
			actor.set_physics_process(false)
			game.audience.erase(actor)
			game.pending_audience.erase(actor)
			if game.selected==actor: game.selected=null
			if game.visitor==actor: game.visitor=null
			if game.follower_choice==actor: game.follower_choice=null

func ready_person(person) -> bool:
	return person!=null and known(person) and nearby(person) and not represented(person.data)

func mutual_aid(recipient) -> Dictionary:
	if not ready_person(recipient) or int(life.requests.describe(int(recipient.data.id)).get("money",0))<2: return result(false,"En az 2 altın ihtiyacı olan tanıdığın kişiye yaklaş.")
	var key: String="mutual:"+str(int(state.now()/1440))+":"+str(recipient.data.uid)
	if data().events.has("help:"+key) or game.stamina<10: return result(false,"Bugünkü dayanışma tamamlandı veya 10 güç eksik.")
	for donor in game.villagers:
		if donor==recipient or not ready_person(donor) or not donor.data.get("follower",false) or int(donor.data.get("loyalty",0))<65 or int(donor.data.get("money",0))<12: continue
		donor.data.money-=2; recipient.data.money+=2; game.stamina-=10
		life.community.remember(recipient.data,key,str(donor.data.name)+" meclis aracılığıyla bana 2 altın yardım etti.",1)
		event(key,"help")
		return result(true,str(donor.data.name)+" gönüllü 2 altını doğrudan ihtiyaç sahibine verdi.")
	return result(false,"Yakında en az 12 altını ve 65 sadakati olan tanıdık bağışçı gerekli.")

func public_answer(person) -> Dictionary:
	if not ready_person(person) or game.stamina<15: return result(false,"Sorusu olan kişiye yaklaş; 15 güç gerekir.")
	var question: Dictionary=life.doctrine.data().questions.get(str(person.data.uid),{})
	if question.is_empty() or question.get("answered",false): return result(false,"Kamuya açıklanacak açık soru yok.")
	var listeners: Array=[]
	for other in game.villagers:
		if ready_person(other): listeners.append(other)
	if listeners.size()<2: return result(false,"Açıklama için en az iki tanıdık dinleyici gerekli.")
	var outcome: Dictionary=life.doctrine.answer(int(person.data.id),"honest")
	if not outcome.ok: return outcome
	game.stamina-=15
	for listener in listeners:
		life.community.remember(listener.data,"public-answer:"+str(question.at)+":"+str(person.data.uid),str(person.data.name)+" sorusuna verilen açıklamayı bizzat dinledim.",0)
		life.doctrine.trace("Sorunun yanıtını bizzat dinledim: "+str(question.text),"witness",str(listener.data.uid),str(person.data.uid))
	return result(true,"Açıklama "+str(listeners.size())+" kişinin doğrudan tanıklığına geçti; soru kapandı.")

func verify_account(person) -> Dictionary:
	if not ready_person(person) or game.stamina<10: return result(false,"Söylentiyi duyan kişiye yaklaş; 10 güç gerekir.")
	for rumor in life.doctrine.data().rumors:
		if rumor.kind!="hearsay" or str(rumor.listener)!=str(person.data.uid): continue
		if str(rumor.text).begins_with("Tanığıyla doğrulandı; "): continue
		for witness in game.villagers:
			if witness==person or not ready_person(witness) or str(witness.data.uid)!=str(rumor.source): continue
			for original in life.doctrine.data().rumors:
				if original.kind!="witness" or str(original.listener)!=str(witness.data.uid) or str(original.text).trim_prefix("Kesin değil; ")!=str(rumor.text).trim_prefix("Kesin değil; "): continue
				game.stamina-=10
				rumor.text=("Tanığıyla doğrulandı; "+str(original.text)).left(500)
				life.community.remember(person.data,"verified:"+str(rumor.text).sha256_text(),"Söylentiyi olayın tanığıyla yüz yüze doğruladım: "+str(original.text),0)
				event(str(person.data.uid)+":"+str(original.text).sha256_text(),"research")
				return result(true,"Asıl tanıkla yüz yüze doğrulandı; dinleyenin olayı bizzat görmediği bilgisi korunuyor.")
	return result(false,"Söylenti ile onu aktaran asıl tanık aynı yerde bulunmalı.")

func joint_meeting() -> Dictionary:
	if game.coins<2: return result(false,"Ortak meclis hazırlığı 2 altın gerektirir.")
	var invited: Array=[]
	for person in game.villagers:
		if ready_person(person) and person.data.get("follower",false): invited.append(int(person.data.id))
	if invited.size()<2: return result(false,"Ortak meclis için yanında en az iki tanıdık mürit olmalı.")
	var outcome: Dictionary=life.gatherings.schedule("12:00",1,"sohbet","square",false)
	if not outcome.ok: return outcome
	game.coins-=2
	life.gatherings.announce(str(outcome.id),invited)
	return result(true,"Yarın 12:00 ortak meclis planlandı; "+str(invited.size())+" mürit yüz yüze davet edildi.")

func courier(actor) -> Dictionary:
	if not ready_person(actor) or not actor.data.get("follower",false) or life.operations.reserved(str(actor.data.uid)) or game.inside_home: return result(false,"Dışarıda boşta olan tanıdık bir müride yaklaş.")
	if life.economy.count("food.bread")<1: return result(false,"Kuryeye teslim etmek için çantanda 1 ekmek gerekli.")
	for order in data().orders.values():
		if order.status=="pending": return result(false,"Önce yoldaki yardım kuryesinin dönmesini bekle.")
	if data().orders.size()>=100: return result(false,"Kurye defteri dolu.")
	for recipient in game.villagers:
		if recipient==actor or represented(recipient.data) or recipient.data.get("dead",false) or int(recipient.data.get("life_hunger",0))<15 or not known(recipient): continue
		var key: String="courier:"+str(data().orders.size()+1)
		game.omens.rules.set_amount("food.bread",life.economy.count("food.bread")-1)
		data().orders[key]={"actor":str(actor.data.uid),"target":str(recipient.data.uid),"due":state.now()+60,"status":"pending"}
		actor.go_to(recipient.position,"life_meeting")
		return result(true,"1 ekmek kuryeye teslim edildi; 60 dakika sonra "+str(recipient.data.name)+" için teslimat denenecek.")
	return result(false,"Bilinen, yaşayan bir ihtiyaç sahibi bulunamadı.")

func advance_orders(now: float) -> void:
	for key in data().orders:
		var order: Dictionary=data().orders[key]
		if order.status!="pending" or now<float(order.due): continue
		var actor: Dictionary=life.operations.profile(str(order.actor))
		var target: Dictionary=life.operations.profile(str(order.target))
		if actor.is_empty() or target.is_empty() or actor.get("dead",false) or target.get("dead",false) or not actor.get("follower",false):
			order.status="failed"
			record(key,"Kurye yardımı kesildi","Kurye veya alıcı artık uygun değil; taşınan ekmek teslim edilemedi.")
			continue
		var actor_node=null
		var target_node=null
		for candidate in game.villagers:
			if str(candidate.data.uid)==str(order.actor): actor_node=candidate
			if str(candidate.data.uid)==str(order.target): target_node=candidate
		if actor_node==null or target_node==null or not actor_node.visible or not target_node.visible or actor_node.position.distance_to(target_node.position)>80:
			if now>float(order.due)+180:
				order.status="failed"
				record(key,"Kurye ulaşamadı","Üç saat içinde yüz yüze teslimat sağlanamadı.")
			elif actor_node!=null and target_node!=null: actor_node.go_to(target_node.position,"life_meeting")
			continue
		target.life_hunger=maxi(0,int(target.get("life_hunger",0))-15)
		order.status="delivered"
		life.community.remember(target,key,str(actor.name)+" planlanan ekmeği getirdi.",1)
		event(key,"help")
		record(key,"Kurye yardımı ulaştı",str(actor.name)+" bir ekmeği "+str(target.name)+" kişisine teslim etti.")

func reserved(uid: String) -> bool:
	for order in data().orders.values():
		if order.status=="pending" and str(order.actor)==uid: return true
	return false
