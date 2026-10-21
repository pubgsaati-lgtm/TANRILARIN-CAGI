extends "res://scripts/life/LifeService.gd"

const TITLES := {"aid":"İhtiyaç sahibine yardım","heal":"Hastaya şifa","hauling":"Muhtarlık için taşıma","prayer":"Topluluk için ibadet","mediate":"Komşuyla gerilimi azalt"}

func data() -> Dictionary:
	var root: Dictionary = life.powers.data()
	if not root.has("stories"): root.stories = {}
	return root.stories

func key(identifier: int, kind: String) -> String:
	var person = npc(identifier)
	return str(person.data.uid)+":"+kind if person!=null else ""

func accept(identifier: int, kind: String) -> Dictionary:
	var person = npc(identifier)
	if not TITLES.has(kind) or not nearby(person) or busy(): return result(false,"Görevi konuşmak için kişiye yaklaş.")
	if not known(person): return life.personality.refuse(person,"promise","Önce kim olduğunu öğreneyim. Henüz birbirimizi tanımadan sözüne güvenemem.")
	if life.personality.reluctant(person.data): return life.personality.refuse(person,"promise","Önceki sözün tutulmadı. Şimdi yeni bir sözden önce yardımını görmek istiyorum.")
	var identifier_key := key(identifier,kind)
	if data().has(identifier_key): return result(false,"Bu hikâye zaten günlüğünde.")
	var need: Dictionary = life.requests.describe(identifier)
	if kind=="aid" and not (int(need.get("money",0))>0 or int(need.get("food",0))>0): return result(false,"Şu an yardım ihtiyacı yok.")
	if kind=="heal" and not need.get("health",false): return result(false,"Tedavi gerektiren hastalık yok.")
	if kind=="mediate" and int(person.data.get("hostility",0))<30: return result(false,"Arabuluculuk gerektiren gerilim yok.")
	if kind in ["hauling","prayer"] and str(person.data.uid) not in life.civic_links.officials().values(): return result(false,"Bu görevi köy muhtarı verir.")
	data()[identifier_key] = {"giver":str(person.data.uid),"kind":kind,"region":str(state.data.region_id),"status":"active","due":state.now()+4320,"progress":0}
	return result(true,TITLES[kind]+" — üç oyun günü içinde tamamla ve geri dön.")

func record(event: String, target: String) -> void:
	for quest in data().values():
		if quest.status!="active" or state.now()>float(quest.due) or quest.kind!=event or quest.region!=state.data.region_id: continue
		if event in ["aid","heal","mediate"] and quest.giver!=target: continue
		quest.progress = 1

func claim(identifier: int, kind: String) -> Dictionary:
	var person = npc(identifier)
	var quest: Dictionary = data().get(key(identifier,kind),{})
	if not nearby(person) or not known(person) or busy() or quest.get("status")!="active": return result(false,"Tamamlanabilir görev yok; tanıdığın görev verenle yüz yüze konuş.")
	if state.now()>float(quest.due):
		advance(state.now())
		return result(false,"Görevin süresi dolmuş.")
	if int(quest.progress)<1: return result(false,"Görevin koşulu henüz gerçekleşmedi.")
	quest.status = "completed"
	life.community.remember(person.data,"quest:"+key(identifier,kind),"Verdiği sözü tuttu.",3)
	game.respect = mini(100,game.respect+1)
	return result(true,"Görev tamamlandı. Güven +3, saygınlık +1.")

func mediate(identifier: int) -> Dictionary:
	var person = npc(identifier)
	var quest: Dictionary = data().get(key(identifier,"mediate"),{})
	if not nearby(person) or not known(person) or busy() or quest.get("status")!="active" or int(quest.get("progress",0))>0 or state.now()>float(quest.get("due",0)): return result(false,"Aktif arabuluculuk sözü ve yüz yüze konuşma gerekiyor.")
	if int(person.data.get("trust",0))<30 or int(person.data.get("fear",0))>=60: return result(false,"Şu anda seninle güven içinde konuşmak istemiyor.")
	person.data.hostility = maxi(0,int(person.data.get("hostility",0))-10)
	record("mediate",str(person.data.uid))
	person.say("Konuşabiliriz; bu her konuda anlaştığımız anlamına gelmez.",5)
	return result(true,"Gerilim azaldı. Düşmanlık -10; üyelik veya mülkiyet değişmedi.")

func advance(now: float) -> void:
	for identifier in data():
		var quest: Dictionary = data()[identifier]
		if quest.status!="active" or now<=float(quest.due): continue
		quest.status = "expired"
		var person: Dictionary = life.operations.profile(quest.giver)
		if not person.is_empty(): life.community.remember(person,"quest_failed:"+identifier,"Yardım sözü zamanında tutulmadı.",-2)
